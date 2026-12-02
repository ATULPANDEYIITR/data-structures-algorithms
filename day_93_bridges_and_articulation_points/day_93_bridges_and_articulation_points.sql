/*
 * BRIDGES AND ARTICULATION POINTS
 * PostgreSQL 14+
 *
 * Persistent graph storage and Tarjan low-link analysis.
 *
 * Features:
 *   - Graphs and vertices
 *   - Undirected edges and parallel edges
 *   - DFS discovery and low-link values
 *   - Bridge identification
 *   - Articulation point identification
 *   - Disconnected graph support
 *   - Self-loop support
 *   - Analysis history
 *   - Transactional analysis
 *   - Reporting and validation
 *
 * Algorithm complexity: O(V + E)
 */

BEGIN;

CREATE SCHEMA IF NOT EXISTS graph_analysis;

SET search_path TO graph_analysis, public;


/* ============================================================
   1. DOMAIN TABLES
   ============================================================ */

CREATE TABLE IF NOT EXISTS graphs (
    graph_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_name VARCHAR(150) NOT NULL UNIQUE,
    description TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT graph_name_not_empty
        CHECK (length(trim(graph_name)) > 0)
);


CREATE TABLE IF NOT EXISTS vertices (
    vertex_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL REFERENCES graphs(graph_id)
        ON DELETE CASCADE,
    vertex_label VARCHAR(100) NOT NULL,

    CONSTRAINT vertex_label_not_empty
        CHECK (length(trim(vertex_label)) > 0),

    CONSTRAINT unique_vertex_label
        UNIQUE (graph_id, vertex_label),

    CONSTRAINT unique_vertex_graph_pair
        UNIQUE (graph_id, vertex_id)
);


CREATE TABLE IF NOT EXISTS edges (
    edge_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL REFERENCES graphs(graph_id)
        ON DELETE CASCADE,

    source_vertex BIGINT NOT NULL,
    target_vertex BIGINT NOT NULL,

    edge_weight NUMERIC(12, 4) NOT NULL DEFAULT 1,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT edge_weight_positive
        CHECK (edge_weight >= 0),

    CONSTRAINT edge_source_exists
        FOREIGN KEY (graph_id, source_vertex)
        REFERENCES vertices(graph_id, vertex_id)
        ON DELETE CASCADE,

    CONSTRAINT edge_target_exists
        FOREIGN KEY (graph_id, target_vertex)
        REFERENCES vertices(graph_id, vertex_id)
        ON DELETE CASCADE,

    CONSTRAINT unique_edge_identifier
        UNIQUE (graph_id, edge_id)
);


/*
 * Parallel edges are permitted because edge_id identifies an
 * individual connection. Self-loops are also permitted.
 *
 * Neither case is automatically classified as a bridge.
 */


/* ============================================================
   2. ANALYSIS TABLES
   ============================================================ */

CREATE TABLE IF NOT EXISTS analysis_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    graph_id BIGINT NOT NULL REFERENCES graphs(graph_id)
        ON DELETE CASCADE,

    algorithm VARCHAR(50) NOT NULL DEFAULT 'TARJAN_LOW_LINK',

    status VARCHAR(20) NOT NULL DEFAULT 'RUNNING',

    vertex_count INTEGER NOT NULL DEFAULT 0,
    edge_count INTEGER NOT NULL DEFAULT 0,
    component_count INTEGER NOT NULL DEFAULT 0,

    started_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,

    CONSTRAINT valid_algorithm
        CHECK (algorithm = 'TARJAN_LOW_LINK'),

    CONSTRAINT valid_run_status
        CHECK (status IN ('RUNNING', 'COMPLETED', 'FAILED')),

    CONSTRAINT nonnegative_run_counts
        CHECK (
            vertex_count >= 0
            AND edge_count >= 0
            AND component_count >= 0
        )
);


CREATE TABLE IF NOT EXISTS vertex_metrics (
    run_id BIGINT NOT NULL REFERENCES analysis_runs(run_id)
        ON DELETE CASCADE,

    vertex_id BIGINT NOT NULL REFERENCES vertices(vertex_id)
        ON DELETE CASCADE,

    discovery_time INTEGER NOT NULL,
    low_link INTEGER NOT NULL,

    parent_vertex BIGINT REFERENCES vertices(vertex_id),
    parent_edge BIGINT,

    child_count INTEGER NOT NULL DEFAULT 0,

    is_articulation BOOLEAN NOT NULL DEFAULT FALSE,

    PRIMARY KEY (run_id, vertex_id),

    CONSTRAINT valid_discovery_time
        CHECK (discovery_time >= 0),

    CONSTRAINT valid_low_link
        CHECK (
            low_link >= 0
            AND low_link <= discovery_time
        ),

    CONSTRAINT valid_child_count
        CHECK (child_count >= 0)
);


CREATE TABLE IF NOT EXISTS bridge_results (
    run_id BIGINT NOT NULL REFERENCES analysis_runs(run_id)
        ON DELETE CASCADE,

    edge_id BIGINT NOT NULL REFERENCES edges(edge_id)
        ON DELETE CASCADE,

    PRIMARY KEY (run_id, edge_id)
);


CREATE TABLE IF NOT EXISTS articulation_results (
    run_id BIGINT NOT NULL REFERENCES analysis_runs(run_id)
        ON DELETE CASCADE,

    vertex_id BIGINT NOT NULL REFERENCES vertices(vertex_id)
        ON DELETE CASCADE,

    PRIMARY KEY (run_id, vertex_id)
);


/* ============================================================
   3. PERFORMANCE INDEXES
   ============================================================ */

CREATE INDEX IF NOT EXISTS idx_vertices_graph
    ON vertices(graph_id, vertex_id);

CREATE INDEX IF NOT EXISTS idx_edges_source
    ON edges(graph_id, source_vertex);

CREATE INDEX IF NOT EXISTS idx_edges_target
    ON edges(graph_id, target_vertex);

CREATE INDEX IF NOT EXISTS idx_analysis_graph_date
    ON analysis_runs(graph_id, started_at DESC);

CREATE INDEX IF NOT EXISTS idx_vertex_metrics_articulation
    ON vertex_metrics(run_id, vertex_id)
    WHERE is_articulation = TRUE;


/* ============================================================
   4. GRAPH VALIDATION
   ============================================================ */

CREATE OR REPLACE FUNCTION validate_graph_edge()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.graph_id IS NULL
       OR NEW.source_vertex IS NULL
       OR NEW.target_vertex IS NULL THEN

        RAISE EXCEPTION
            'Graph identifier and both endpoint identifiers are required.';
    END IF;

    IF NEW.edge_weight < 0 THEN
        RAISE EXCEPTION
            'Edge weight cannot be negative.';
    END IF;

    RETURN NEW;
END;
$$;


DROP TRIGGER IF EXISTS trg_validate_graph_edge ON edges;

CREATE TRIGGER trg_validate_graph_edge
BEFORE INSERT OR UPDATE ON edges
FOR EACH ROW
EXECUTE FUNCTION validate_graph_edge();


/* ============================================================
   5. TARJAN ANALYSIS FUNCTION
   ============================================================ */

/*
 * Uses temporary tables for DFS state.
 *
 * The explicit stack and adjacency cursor implement iterative DFS.
 * This avoids recursive PL/pgSQL function calls.
 *
 * A row_number ordering gives every adjacency entry a stable
 * position within the current analysis.
 *
 * The exact parent edge is skipped, not every edge to the parent.
 * This is necessary for multigraph correctness.
 */

CREATE OR REPLACE FUNCTION analyze_graph(
    p_graph_id BIGINT
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_run_id BIGINT;

    v_vertex RECORD;
    v_current RECORD;
    v_neighbor RECORD;

    v_timer INTEGER := 0;
    v_components INTEGER := 0;

    v_stack_depth INTEGER := 0;
    v_current_vertex BIGINT;
    v_parent BIGINT;
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM graphs
        WHERE graph_id = p_graph_id
    ) THEN
        RAISE EXCEPTION
            'Graph % does not exist.', p_graph_id;
    END IF;

    /*
     * A graph-level lock serializes analyses and graph mutations
     * performed by transactions following the same locking protocol.
     */
    PERFORM 1
    FROM graphs
    WHERE graph_id = p_graph_id
    FOR UPDATE;

    INSERT INTO analysis_runs (
        graph_id,
        status
    )
    VALUES (
        p_graph_id,
        'RUNNING'
    )
    RETURNING run_id INTO v_run_id;


    DROP TABLE IF EXISTS pg_temp.tmp_graph_state;
    DROP TABLE IF EXISTS pg_temp.tmp_graph_adjacency;
    DROP TABLE IF EXISTS pg_temp.tmp_graph_stack;


    CREATE TEMP TABLE tmp_graph_state (
        vertex_id BIGINT PRIMARY KEY,

        discovery INTEGER,
        low INTEGER,

        parent_vertex BIGINT,
        parent_edge BIGINT,

        child_count INTEGER NOT NULL DEFAULT 0,
        next_index INTEGER NOT NULL DEFAULT 0,

        is_articulation BOOLEAN NOT NULL DEFAULT FALSE
    ) ON COMMIT DROP;


    CREATE TEMP TABLE tmp_graph_adjacency (
        vertex_id BIGINT NOT NULL,
        neighbor_id BIGINT NOT NULL,
        edge_id BIGINT NOT NULL,
        position INTEGER NOT NULL,

        PRIMARY KEY (vertex_id, position)
    ) ON COMMIT DROP;


    CREATE TEMP TABLE tmp_graph_stack (
        depth INTEGER PRIMARY KEY,
        vertex_id BIGINT NOT NULL
    ) ON COMMIT DROP;


    INSERT INTO tmp_graph_state(vertex_id)
    SELECT vertex_id
    FROM vertices
    WHERE graph_id = p_graph_id;


    /*
     * Each undirected edge produces two adjacency entries.
     * A self-loop consequently produces two entries at one vertex.
     */
    INSERT INTO tmp_graph_adjacency (
        vertex_id,
        neighbor_id,
        edge_id,
        position
    )
    SELECT
        ordered.vertex_id,
        ordered.neighbor_id,
        ordered.edge_id,
        ROW_NUMBER() OVER (
            PARTITION BY ordered.vertex_id
            ORDER BY ordered.edge_id, ordered.neighbor_id
        )::INTEGER
    FROM (
        SELECT
            source_vertex AS vertex_id,
            target_vertex AS neighbor_id,
            edge_id
        FROM edges
        WHERE graph_id = p_graph_id

        UNION ALL

        SELECT
            target_vertex AS vertex_id,
            source_vertex AS neighbor_id,
            edge_id
        FROM edges
        WHERE graph_id = p_graph_id
    ) AS ordered;


    /*
     * Outer loop handles disconnected graphs and isolated vertices.
     */
    FOR v_vertex IN
        SELECT vertex_id
        FROM vertices
        WHERE graph_id = p_graph_id
        ORDER BY vertex_id
    LOOP

        SELECT discovery
        INTO v_current
        FROM tmp_graph_state
        WHERE vertex_id = v_vertex.vertex_id;

        IF v_current.discovery IS NOT NULL THEN
            CONTINUE;
        END IF;

        v_components := v_components + 1;

        v_timer := v_timer + 1;

        UPDATE tmp_graph_state
        SET
            discovery = v_timer,
            low = v_timer,
            parent_vertex = NULL,
            parent_edge = NULL
        WHERE vertex_id = v_vertex.vertex_id;

        v_stack_depth := 1;

        INSERT INTO tmp_graph_stack(depth, vertex_id)
        VALUES (v_stack_depth, v_vertex.vertex_id);


        /*
         * Iterative depth-first traversal.
         */
        WHILE v_stack_depth > 0 LOOP

            SELECT vertex_id
            INTO v_current_vertex
            FROM tmp_graph_stack
            WHERE depth = v_stack_depth;


            SELECT
                neighbor_id,
                edge_id
            INTO v_neighbor
            FROM tmp_graph_adjacency
            WHERE vertex_id = v_current_vertex
              AND position = (
                  SELECT next_index + 1
                  FROM tmp_graph_state
                  WHERE vertex_id = v_current_vertex
              );


            IF FOUND THEN

                UPDATE tmp_graph_state
                SET next_index = next_index + 1
                WHERE vertex_id = v_current_vertex;


                SELECT
                    discovery,
                    parent_edge
                INTO v_current
                FROM tmp_graph_state
                WHERE vertex_id = v_current_vertex;


                IF v_neighbor.edge_id = v_current.parent_edge THEN
                    CONTINUE;
                END IF;


                SELECT discovery
                INTO v_current
                FROM tmp_graph_state
                WHERE vertex_id = v_neighbor.neighbor_id;


                IF v_current.discovery IS NULL THEN

                    /*
                     * Tree edge: discover a new vertex.
                     */
                    UPDATE tmp_graph_state
                    SET
                        parent_vertex = v_current_vertex,
                        parent_edge = v_neighbor.edge_id,
                        child_count = child_count + 1
                    WHERE vertex_id = v_neighbor.neighbor_id;

                    v_timer := v_timer + 1;

                    UPDATE tmp_graph_state
                    SET
                        discovery = v_timer,
                        low = v_timer
                    WHERE vertex_id = v_neighbor.neighbor_id;

                    v_stack_depth := v_stack_depth + 1;

                    INSERT INTO tmp_graph_stack(depth, vertex_id)
                    VALUES (
                        v_stack_depth,
                        v_neighbor.neighbor_id
                    );

                ELSE

                    /*
                     * Back edge: update the current vertex's low-link.
                     */
                    UPDATE tmp_graph_state
                    SET low = LEAST(
                        low,
                        v_current.discovery
                    )
                    WHERE vertex_id = v_current_vertex;

                END IF;

            ELSE

                /*
                 * Post-order processing after all adjacency entries
                 * for the current vertex have been consumed.
                 */
                DELETE FROM tmp_graph_stack
                WHERE depth = v_stack_depth;

                SELECT parent_vertex
                INTO v_parent
                FROM tmp_graph_state
                WHERE vertex_id = v_current_vertex;


                IF v_parent IS NOT NULL THEN

                    UPDATE tmp_graph_state child
                    SET low = LEAST(child.low, child.low)
                    WHERE child.vertex_id = v_current_vertex;


                    UPDATE tmp_graph_state parent
                    SET low = LEAST(
                        parent.low,
                        child.low
                    )
                    FROM tmp_graph_state child
                    WHERE parent.vertex_id = v_parent
                      AND child.vertex_id = v_current_vertex;


                    /*
                     * Bridge condition:
                     * Low[child] > Discovery[parent].
                     */
                    INSERT INTO bridge_results(run_id, edge_id)
                    SELECT
                        v_run_id,
                        child.parent_edge
                    FROM tmp_graph_state child
                    JOIN tmp_graph_state parent
                      ON parent.vertex_id = child.parent_vertex
                    WHERE child.vertex_id = v_current_vertex
                      AND child.low > parent.discovery;


                    /*
                     * Non-root articulation condition:
                     * Low[child] >= Discovery[parent].
                     */
                    UPDATE tmp_graph_state parent
                    SET is_articulation = TRUE
                    FROM tmp_graph_state child
                    WHERE child.vertex_id = v_current_vertex
                      AND parent.vertex_id = child.parent_vertex
                      AND parent.parent_vertex IS NOT NULL
                      AND child.low >= parent.discovery;

                ELSE

                    /*
                     * Root articulation condition:
                     * More than one DFS tree child.
                     */
                    UPDATE tmp_graph_state
                    SET is_articulation = (child_count > 1)
                    WHERE vertex_id = v_current_vertex;

                END IF;

                v_stack_depth := v_stack_depth - 1;

            END IF;

        END LOOP;

    END LOOP;


    /*
     * Persist discovery values, low-link values and DFS relationships.
     */
    INSERT INTO vertex_metrics (
        run_id,
        vertex_id,
        discovery_time,
        low_link,
        parent_vertex,
        parent_edge,
        child_count,
        is_articulation
    )
    SELECT
        v_run_id,
        vertex_id,
        discovery,
        low,
        parent_vertex,
        parent_edge,
        child_count,
        is_articulation
    FROM tmp_graph_state;


    INSERT INTO articulation_results (
        run_id,
        vertex_id
    )
    SELECT
        v_run_id,
        vertex_id
    FROM tmp_graph_state
    WHERE is_articulation = TRUE;


    UPDATE analysis_runs
    SET
        status = 'COMPLETED',
        vertex_count = (
            SELECT COUNT(*)::INTEGER
            FROM vertices
            WHERE graph_id = p_graph_id
        ),
        edge_count = (
            SELECT COUNT(*)::INTEGER
            FROM edges
            WHERE graph_id = p_graph_id
        ),
        component_count = v_components,
        completed_at = CURRENT_TIMESTAMP
    WHERE run_id = v_run_id;

    RETURN v_run_id;

EXCEPTION
    WHEN OTHERS THEN
        /*
         * The caller's transaction controls rollback.
         * A failed analysis must not leave partial results committed.
         */
        RAISE;
END;
$$;


/* ============================================================
   6. REPORTING VIEWS
   ============================================================ */

CREATE OR REPLACE VIEW latest_graph_analysis AS
SELECT DISTINCT ON (graph_id)
    run_id,
    graph_id,
    status,
    vertex_count,
    edge_count,
    component_count,
    started_at,
    completed_at
FROM analysis_runs
WHERE status = 'COMPLETED'
ORDER BY graph_id, started_at DESC, run_id DESC;


CREATE OR REPLACE VIEW bridge_report AS
SELECT
    r.run_id,
    r.graph_id,
    g.graph_name,
    e.edge_id,
    source_vertex.vertex_label AS source_label,
    target_vertex.vertex_label AS target_label
FROM bridge_results r
JOIN analysis_runs a
    ON a.run_id = r.run_id
JOIN graphs g
    ON g.graph_id = a.graph_id
JOIN edges e
    ON e.edge_id = r.edge_id
JOIN vertices source_vertex
    ON source_vertex.vertex_id = e.source_vertex
JOIN vertices target_vertex
    ON target_vertex.vertex_id = e.target_vertex;


CREATE OR REPLACE VIEW articulation_report AS
SELECT
    r.run_id,
    a.graph_id,
    g.graph_name,
    r.vertex_id,
    v.vertex_label
FROM articulation_results r
JOIN analysis_runs a
    ON a.run_id = r.run_id
JOIN graphs g
    ON g.graph_id = a.graph_id
JOIN vertices v
    ON v.vertex_id = r.vertex_id;


/* ============================================================
   7. SAMPLE DATA
   ============================================================ */

INSERT INTO graphs(graph_name, description)
VALUES
(
    'network_topology',
    'Infrastructure network containing a cyclic core and vulnerable links.'
),
(
    'disconnected_network',
    'Graph containing three connected components.'
),
(
    'parallel_edge_network',
    'Graph used to validate parallel-edge handling.'
),
(
    'self_loop_network',
    'Graph containing a self-loop.'
),
(
    'empty_network',
    'Graph with no vertices or edges.'
)
ON CONFLICT (graph_name) DO NOTHING;


/*
 * Sample graph:
 *
 *     A ----- B ----- C
 *             |       |
 *             |       |
 *             D ----- E ----- F
 *
 * Edges among B, C, D and E form a cycle.
 *
 * Expected bridges: A-B and E-F.
 * Expected articulation points: B and E.
 */

INSERT INTO vertices(graph_id, vertex_label)
SELECT g.graph_id, x.vertex_label
FROM graphs g
CROSS JOIN (
    VALUES ('A'), ('B'), ('C'), ('D'), ('E'), ('F')
) AS x(vertex_label)
WHERE g.graph_name = 'network_topology'
ON CONFLICT (graph_id, vertex_label) DO NOTHING;


INSERT INTO edges(graph_id, source_vertex, target_vertex)
SELECT
    g.graph_id,
    source_v.vertex_id,
    target_v.vertex_id
FROM graphs g
JOIN (
    VALUES
        ('A', 'B'),
        ('B', 'C'),
        ('B', 'D'),
        ('C', 'D'),
        ('C', 'E'),
        ('D', 'E'),
        ('E', 'F')
) AS x(source_label, target_label)
    ON TRUE
JOIN vertices source_v
    ON source_v.graph_id = g.graph_id
   AND source_v.vertex_label = x.source_label
JOIN vertices target_v
    ON target_v.graph_id = g.graph_id
   AND target_v.vertex_label = x.target_label
WHERE g.graph_name = 'network_topology'
AND NOT EXISTS (
    SELECT 1
    FROM edges existing
    WHERE existing.graph_id = g.graph_id
      AND existing.source_vertex = source_v.vertex_id
      AND existing.target_vertex = target_v.vertex_id
);


/* Disconnected graph: 0-1-2, 3-4-5-3, and isolated vertex 6. */

INSERT INTO vertices(graph_id, vertex_label)
SELECT g.graph_id, x.vertex_label
FROM graphs g
CROSS JOIN (
    VALUES ('0'), ('1'), ('2'), ('3'), ('4'), ('5'), ('6')
) AS x(vertex_label)
WHERE g.graph_name = 'disconnected_network'
ON CONFLICT (graph_id, vertex_label) DO NOTHING;


INSERT INTO edges(graph_id, source_vertex, target_vertex)
SELECT
    g.graph_id,
    s.vertex_id,
    t.vertex_id
FROM graphs g
CROSS JOIN (
    VALUES
        ('0', '1'),
        ('1', '2'),
        ('3', '4'),
        ('4', '5'),
        ('5', '3')
) AS x(source_label, target_label)
JOIN vertices s
    ON s.graph_id = g.graph_id
   AND s.vertex_label = x.source_label
JOIN vertices t
    ON t.graph_id = g.graph_id
   AND t.vertex_label = x.target_label
WHERE g.graph_name = 'disconnected_network'
AND NOT EXISTS (
    SELECT 1
    FROM edges existing
    WHERE existing.graph_id = g.graph_id
      AND existing.source_vertex = s.vertex_id
      AND existing.target_vertex = t.vertex_id
);


/* Parallel-edge graph: two independent edges between 0 and 1. */

INSERT INTO vertices(graph_id, vertex_label)
SELECT g.graph_id, x.vertex_label
FROM graphs g
CROSS JOIN (
    VALUES ('0'), ('1'), ('2')
) AS x(vertex_label)
WHERE g.graph_name = 'parallel_edge_network'
ON CONFLICT (graph_id, vertex_label) DO NOTHING;


INSERT INTO edges(graph_id, source_vertex, target_vertex)
SELECT
    g.graph_id,
    s.vertex_id,
    t.vertex_id
FROM graphs g
JOIN vertices s
    ON s.graph_id = g.graph_id
   AND s.vertex_label = '0'
JOIN vertices t
    ON t.graph_id = g.graph_id
   AND t.vertex_label = '1'
WHERE g.graph_name = 'parallel_edge_network'
AND NOT EXISTS (
    SELECT 1
    FROM edges e
    WHERE e.graph_id = g.graph_id
);


/* A third vertex and an independent connection. */

INSERT INTO edges(graph_id, source_vertex, target_vertex)
SELECT
    g.graph_id,
    s.vertex_id,
    t.vertex_id
FROM graphs g
JOIN vertices s
    ON s.graph_id = g.graph_id
   AND s.vertex_label = '1'
JOIN vertices t
    ON t.graph_id = g.graph_id
   AND t.vertex_label = '2'
WHERE g.graph_name = 'parallel_edge_network'
AND NOT EXISTS (
    SELECT 1
    FROM edges e
    WHERE e.graph_id = g.graph_id
      AND e.source_vertex = s.vertex_id
      AND e.target_vertex = t.vertex_id
);


/* Self-loop graph. */

INSERT INTO vertices(graph_id, vertex_label)
SELECT graph_id, 'SELF'
FROM graphs
WHERE graph_name = 'self_loop_network'
ON CONFLICT (graph_id, vertex_label) DO NOTHING;


INSERT INTO edges(graph_id, source_vertex, target_vertex)
SELECT g.graph_id, v.vertex_id, v.vertex_id
FROM graphs g
JOIN vertices v
    ON v.graph_id = g.graph_id
   AND v.vertex_label = 'SELF'
WHERE g.graph_name = 'self_loop_network'
AND NOT EXISTS (
    SELECT 1
    FROM edges e
    WHERE e.graph_id = g.graph_id
);


/* ============================================================
   8. EXECUTE ANALYSES
   ============================================================ */

DO $$
DECLARE
    v_graph_id BIGINT;
BEGIN

    FOR v_graph_id IN
        SELECT graph_id
        FROM graphs
        ORDER BY graph_id
    LOOP
        PERFORM analyze_graph(v_graph_id);
    END LOOP;

END;
$$;


/* ============================================================
   9. RETRIEVAL QUERIES
   ============================================================ */


/* Latest analysis of every graph. */

SELECT
    g.graph_name,
    a.run_id,
    a.vertex_count,
    a.edge_count,
    a.component_count,
    a.status
FROM latest_graph_analysis a
JOIN graphs g
    ON g.graph_id = a.graph_id
ORDER BY g.graph_name;


/* All bridge edges. */

SELECT
    graph_name,
    edge_id,
    source_label,
    target_label
FROM bridge_report
ORDER BY graph_name, edge_id;


/* All articulation vertices. */

SELECT
    graph_name,
    vertex_id,
    vertex_label
FROM articulation_report
ORDER BY graph_name, vertex_id;


/* Discovery and low-link values for the primary graph. */

SELECT
    v.vertex_label,
    m.discovery_time,
    m.low_link,
    m.parent_vertex,
    m.child_count,
    m.is_articulation
FROM vertex_metrics m
JOIN analysis_runs a
    ON a.run_id = m.run_id
JOIN graphs g
    ON g.graph_id = a.graph_id
JOIN vertices v
    ON v.vertex_id = m.vertex_id
WHERE g.graph_name = 'network_topology'
ORDER BY m.discovery_time;


/* ============================================================
   10. AGGREGATION AND CONNECTIVITY EVALUATION
   ============================================================ */

SELECT
    g.graph_name,
    a.vertex_count,
    a.edge_count,
    a.component_count,
    COUNT(DISTINCT b.edge_id) AS bridge_count,
    COUNT(DISTINCT ap.vertex_id) AS articulation_count,

    (
        a.component_count = 1
        AND COUNT(DISTINCT b.edge_id) = 0
    ) AS is_two_edge_connected,

    (
        a.vertex_count >= 2
        AND a.component_count = 1
        AND COUNT(DISTINCT ap.vertex_id) = 0
    ) AS is_biconnected

FROM latest_graph_analysis a

JOIN graphs g
    ON g.graph_id = a.graph_id

LEFT JOIN bridge_results b
    ON b.run_id = a.run_id

LEFT JOIN articulation_results ap
    ON ap.run_id = a.run_id

GROUP BY
    g.graph_name,
    a.vertex_count,
    a.edge_count,
    a.component_count

ORDER BY g.graph_name;


/* ============================================================
   11. VALIDATION QUERIES
   ============================================================ */


/* Verify every bridge has a corresponding analysis metric. */

SELECT
    br.run_id,
    br.edge_id,
    e.source_vertex,
    e.target_vertex
FROM bridge_results br
JOIN analysis_runs a
    ON a.run_id = br.run_id
JOIN edges e
    ON e.edge_id = br.edge_id
   AND e.graph_id = a.graph_id
WHERE NOT EXISTS (
    SELECT 1
    FROM vertex_metrics child
    JOIN vertex_metrics parent
        ON parent.run_id = child.run_id
       AND parent.vertex_id = child.parent_vertex
    WHERE child.run_id = br.run_id
      AND child.parent_edge = br.edge_id
      AND child.low_link > parent.discovery_time
);


/* Verify articulation result consistency. */

SELECT
    ar.run_id,
    ar.vertex_id
FROM articulation_results ar
LEFT JOIN vertex_metrics vm
    ON vm.run_id = ar.run_id
   AND vm.vertex_id = ar.vertex_id
WHERE vm.vertex_id IS NULL
   OR vm.is_articulation = FALSE;


/* ============================================================
   12. ANALYSIS HISTORY AND PERFORMANCE INFORMATION
   ============================================================ */

SELECT
    g.graph_name,
    COUNT(a.run_id) AS analysis_runs,
    MAX(a.started_at) AS latest_analysis,
    AVG(a.edge_count)::NUMERIC(12, 2) AS average_edge_count
FROM graphs g
LEFT JOIN analysis_runs a
    ON a.graph_id = g.graph_id
GROUP BY g.graph_id, g.graph_name
ORDER BY g.graph_name;


/* ============================================================
   13. TRANSACTIONAL REANALYSIS EXAMPLE
   ============================================================ */

/*
 * Reanalysis is transactional. Either all result records are
 * committed, or none of the changes from the transaction survive.
 */

DO $$
DECLARE
    v_graph_id BIGINT;
    v_run_id BIGINT;
BEGIN

    SELECT graph_id
    INTO v_graph_id
    FROM graphs
    WHERE graph_name = 'network_topology';

    v_run_id := analyze_graph(v_graph_id);

    RAISE NOTICE
        'Completed graph analysis. Run ID: %',
        v_run_id;

END;
$$;


/* ============================================================
   14. SAMPLE EXPECTED DOMAIN RESULTS
   ============================================================ */

/*
 * network_topology:
 *
 * Bridges:
 *   A -- B
 *   E -- F
 *
 * Articulation points:
 *   B
 *   E
 *
 * disconnected_network:
 *
 * Bridges:
 *   0 -- 1
 *   1 -- 2
 *
 * Articulation point:
 *   1
 *
 * parallel_edge_network:
 *
 * The two edges between 0 and 1 are not bridges.
 * The edge between 1 and 2 is a bridge.
 * Vertex 1 is an articulation point.
 *
 * self_loop_network:
 *
 * No bridges.
 * No articulation points.
 *
 * empty_network:
 *
 * Zero connected components.
 */


/* ============================================================
   15. FINAL REPORT
   ============================================================ */

SELECT
    g.graph_name,
    a.run_id,
    a.vertex_count,
    a.edge_count,
    a.component_count,

    (
        SELECT COUNT(*)
        FROM bridge_results b
        WHERE b.run_id = a.run_id
    ) AS bridges,

    (
        SELECT COUNT(*)
        FROM articulation_results ap
        WHERE ap.run_id = a.run_id
    ) AS articulation_points

FROM latest_graph_analysis a
JOIN graphs g
    ON g.graph_id = a.graph_id
ORDER BY g.graph_name;


COMMIT;
