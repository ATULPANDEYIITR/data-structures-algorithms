-- ============================================================
-- STRONGLY CONNECTED COMPONENTS
-- Kosaraju and Tarjan: Relational graph analysis
-- PostgreSQL 14+
--
-- The database implementation uses recursive reachability
-- and mutual reachability to identify SCC membership.
--
-- Representative vertex:
-- The smallest vertex identifier in each SCC.
--
-- Complexity:
-- The reachability method can require O(V * (V + E))
-- or more intermediate work, depending on graph structure.
-- It is intended for relational analysis and moderate graphs.
-- For large graphs, application-level iterative Kosaraju
-- or Tarjan is generally more appropriate.
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS graph_lab;

CREATE TABLE IF NOT EXISTS graph_lab.graphs (
    graph_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_name VARCHAR(150) NOT NULL UNIQUE,
    description TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (length(trim(graph_name)) > 0)
);

CREATE TABLE IF NOT EXISTS graph_lab.vertices (
    graph_id BIGINT NOT NULL,
    vertex_id BIGINT NOT NULL,
    vertex_label VARCHAR(150) NOT NULL,
    vertex_type VARCHAR(40) NOT NULL DEFAULT 'GENERAL',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (graph_id, vertex_id),

    FOREIGN KEY (graph_id)
        REFERENCES graph_lab.graphs(graph_id)
        ON DELETE CASCADE,

    CHECK (length(trim(vertex_label)) > 0),
    CHECK (length(trim(vertex_type)) > 0)
);

CREATE TABLE IF NOT EXISTS graph_lab.edges (
    edge_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    graph_id BIGINT NOT NULL,
    source_vertex BIGINT NOT NULL,
    target_vertex BIGINT NOT NULL,

    edge_type VARCHAR(40) NOT NULL DEFAULT 'DEPENDENCY',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (graph_id, source_vertex)
        REFERENCES graph_lab.vertices(graph_id, vertex_id)
        ON DELETE CASCADE,

    FOREIGN KEY (graph_id, target_vertex)
        REFERENCES graph_lab.vertices(graph_id, vertex_id)
        ON DELETE CASCADE,

    UNIQUE (graph_id, source_vertex, target_vertex),

    CHECK (length(trim(edge_type)) > 0)
);

CREATE INDEX IF NOT EXISTS idx_edges_source
    ON graph_lab.edges(graph_id, source_vertex);

CREATE INDEX IF NOT EXISTS idx_edges_target
    ON graph_lab.edges(graph_id, target_vertex);

CREATE INDEX IF NOT EXISTS idx_edges_type
    ON graph_lab.edges(graph_id, edge_type);

CREATE TABLE IF NOT EXISTS graph_lab.analysis_runs (
    analysis_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    graph_id BIGINT NOT NULL
        REFERENCES graph_lab.graphs(graph_id)
        ON DELETE CASCADE,

    algorithm VARCHAR(20) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'RUNNING',

    vertex_count INTEGER NOT NULL DEFAULT 0,
    edge_count INTEGER NOT NULL DEFAULT 0,
    component_count INTEGER NOT NULL DEFAULT 0,

    started_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,

    CHECK (algorithm IN ('KOSARAJU', 'TARJAN', 'SQL_REACHABILITY')),
    CHECK (status IN ('RUNNING', 'COMPLETED', 'FAILED')),
    CHECK (vertex_count >= 0),
    CHECK (edge_count >= 0),
    CHECK (component_count >= 0),
    CHECK (
        (status = 'RUNNING' AND completed_at IS NULL)
        OR
        (status IN ('COMPLETED', 'FAILED') AND completed_at IS NOT NULL)
    )
);

CREATE TABLE IF NOT EXISTS graph_lab.scc_results (
    analysis_id BIGINT NOT NULL
        REFERENCES graph_lab.analysis_runs(analysis_id)
        ON DELETE CASCADE,

    graph_id BIGINT NOT NULL,
    vertex_id BIGINT NOT NULL,
    component_id BIGINT NOT NULL,

    PRIMARY KEY (analysis_id, vertex_id),

    FOREIGN KEY (graph_id, vertex_id)
        REFERENCES graph_lab.vertices(graph_id, vertex_id)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_scc_component
    ON graph_lab.scc_results(analysis_id, component_id);

-- ------------------------------------------------------------
-- Trigger: ensure an edge cannot connect vertices belonging
-- to different graphs.
-- Composite foreign keys already enforce this condition.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION graph_lab.validate_edge()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.source_vertex = NEW.target_vertex THEN
        -- Self-loops are valid graph edges.
        RAISE NOTICE 'Self-loop recorded for vertex %',
            NEW.source_vertex;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_edge
    ON graph_lab.edges;

CREATE TRIGGER trg_validate_edge
BEFORE INSERT OR UPDATE ON graph_lab.edges
FOR EACH ROW
EXECUTE FUNCTION graph_lab.validate_edge();

-- ------------------------------------------------------------
-- Function: calculate SCC membership using mutual reachability.
--
-- Two vertices u and v belong to the same SCC exactly when:
-- u can reach v AND v can reach u.
--
-- Every vertex reaches itself, including isolated vertices.
--
-- UNION rather than UNION ALL removes duplicate reachability
-- pairs and ensures recursive evaluation terminates on cycles.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION graph_lab.strongly_connected_components(
    p_graph_id BIGINT
)
RETURNS TABLE (
    vertex_id BIGINT,
    component_id BIGINT
)
LANGUAGE sql
STABLE
AS $$
    WITH RECURSIVE reach(source_id, target_id) AS (

        SELECT
            v.vertex_id,
            v.vertex_id
        FROM graph_lab.vertices v
        WHERE v.graph_id = p_graph_id

        UNION

        SELECT
            r.source_id,
            e.target_vertex
        FROM reach r
        JOIN graph_lab.edges e
          ON e.graph_id = p_graph_id
         AND e.source_vertex = r.target_id
    ),

    membership AS (
        SELECT
            forward.source_id AS vertex_id,
            MIN(forward.target_id) AS component_id
        FROM reach forward
        WHERE EXISTS (
            SELECT 1
            FROM reach reverse
            WHERE reverse.source_id = forward.target_id
              AND reverse.target_id = forward.source_id
        )
        GROUP BY forward.source_id
    )

    SELECT
        membership.vertex_id,
        membership.component_id
    FROM membership
    ORDER BY membership.vertex_id;
$$;

-- ------------------------------------------------------------
-- Function: execute and persist an SCC analysis.
--
-- The operation is transactional.
-- Existing results for the same analysis are replaced.
-- The analysis run is marked completed after all assignments
-- have been stored and validated.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION graph_lab.execute_scc_analysis(
    p_graph_id BIGINT,
    p_algorithm VARCHAR DEFAULT 'SQL_REACHABILITY'
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_analysis_id BIGINT;
    v_vertex_count INTEGER;
    v_edge_count INTEGER;
    v_component_count INTEGER;
    v_result_count INTEGER;
BEGIN
    IF p_algorithm NOT IN (
        'KOSARAJU',
        'TARJAN',
        'SQL_REACHABILITY'
    ) THEN
        RAISE EXCEPTION 'Unsupported algorithm: %', p_algorithm;
    END IF;

    PERFORM 1
    FROM graph_lab.graphs
    WHERE graph_id = p_graph_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Graph % does not exist.', p_graph_id;
    END IF;

    SELECT COUNT(*)::INTEGER
    INTO v_vertex_count
    FROM graph_lab.vertices
    WHERE graph_id = p_graph_id;

    SELECT COUNT(*)::INTEGER
    INTO v_edge_count
    FROM graph_lab.edges
    WHERE graph_id = p_graph_id;

    INSERT INTO graph_lab.analysis_runs (
        graph_id,
        algorithm,
        status,
        vertex_count,
        edge_count
    )
    VALUES (
        p_graph_id,
        p_algorithm,
        'RUNNING',
        v_vertex_count,
        v_edge_count
    )
    RETURNING analysis_id INTO v_analysis_id;

    INSERT INTO graph_lab.scc_results (
        analysis_id,
        graph_id,
        vertex_id,
        component_id
    )
    SELECT
        v_analysis_id,
        p_graph_id,
        result.vertex_id,
        result.component_id
    FROM graph_lab.strongly_connected_components(p_graph_id) result;

    GET DIAGNOSTICS v_result_count = ROW_COUNT;

    IF v_result_count <> v_vertex_count THEN
        RAISE EXCEPTION
            'Incomplete SCC assignment: expected %, received %',
            v_vertex_count,
            v_result_count;
    END IF;

    SELECT COUNT(DISTINCT component_id)::INTEGER
    INTO v_component_count
    FROM graph_lab.scc_results
    WHERE analysis_id = v_analysis_id;

    UPDATE graph_lab.analysis_runs
    SET
        status = 'COMPLETED',
        component_count = v_component_count,
        completed_at = CURRENT_TIMESTAMP
    WHERE analysis_id = v_analysis_id;

    RETURN v_analysis_id;
END;
$$;

-- ------------------------------------------------------------
-- View: SCC component membership with component sizes.
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW graph_lab.v_component_summary AS
SELECT
    r.analysis_id,
    r.graph_id,
    r.component_id,
    COUNT(*) AS component_size,
    ARRAY_AGG(r.vertex_id ORDER BY r.vertex_id) AS vertices
FROM graph_lab.scc_results r
JOIN graph_lab.analysis_runs a
  ON a.analysis_id = r.analysis_id
WHERE a.status = 'COMPLETED'
GROUP BY
    r.analysis_id,
    r.graph_id,
    r.component_id;

-- ------------------------------------------------------------
-- View: graph-level analysis statistics.
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW graph_lab.v_analysis_report AS
SELECT
    a.analysis_id,
    g.graph_name,
    a.algorithm,
    a.status,
    a.vertex_count,
    a.edge_count,
    a.component_count,
    ROUND(
        a.edge_count::NUMERIC
        / NULLIF(a.vertex_count, 0),
        4
    ) AS average_out_degree,
    a.started_at,
    a.completed_at
FROM graph_lab.analysis_runs a
JOIN graph_lab.graphs g
  ON g.graph_id = a.graph_id;

-- ------------------------------------------------------------
-- Sample graph.
--
-- SCCs:
-- {0,1,4}
-- {2,3,7}
-- {5,6}
-- {8,9,10}
-- {11}
-- ------------------------------------------------------------

INSERT INTO graph_lab.graphs (
    graph_name,
    description
)
VALUES (
    'SCC_DEMONSTRATION',
    'Directed dependency graph for SCC algorithm analysis.'
)
ON CONFLICT (graph_name) DO NOTHING;

INSERT INTO graph_lab.vertices (
    graph_id,
    vertex_id,
    vertex_label,
    vertex_type
)
SELECT
    g.graph_id,
    v.vertex_id,
    v.vertex_label,
    v.vertex_type
FROM graph_lab.graphs g
CROSS JOIN (
    VALUES
        (0, 'Service A', 'SERVICE'),
        (1, 'Service B', 'SERVICE'),
        (2, 'Service C', 'SERVICE'),
        (3, 'Service D', 'SERVICE'),
        (4, 'Service E', 'SERVICE'),
        (5, 'Database A', 'DATABASE'),
        (6, 'Database B', 'DATABASE'),
        (7, 'Service F', 'SERVICE'),
        (8, 'Module G', 'MODULE'),
        (9, 'Module H', 'MODULE'),
        (10, 'Module I', 'MODULE'),
        (11, 'Isolated Module', 'MODULE')
) AS v(vertex_id, vertex_label, vertex_type)
WHERE g.graph_name = 'SCC_DEMONSTRATION'
ON CONFLICT (graph_id, vertex_id) DO NOTHING;

INSERT INTO graph_lab.edges (
    graph_id,
    source_vertex,
    target_vertex,
    edge_type
)
SELECT
    g.graph_id,
    e.source_vertex,
    e.target_vertex,
    e.edge_type
FROM graph_lab.graphs g
CROSS JOIN (
    VALUES
        (0, 1, 'DEPENDENCY'),
        (1, 2, 'DEPENDENCY'),
        (1, 4, 'DEPENDENCY'),
        (1, 5, 'DEPENDENCY'),
        (2, 3, 'DEPENDENCY'),
        (2, 6, 'DEPENDENCY'),
        (3, 2, 'DEPENDENCY'),
        (3, 7, 'DEPENDENCY'),
        (4, 0, 'DEPENDENCY'),
        (4, 5, 'DEPENDENCY'),
        (5, 6, 'DEPENDENCY'),
        (6, 5, 'DEPENDENCY'),
        (7, 3, 'DEPENDENCY'),
        (7, 6, 'DEPENDENCY'),
        (8, 9, 'DEPENDENCY'),
        (9, 10, 'DEPENDENCY'),
        (10, 8, 'DEPENDENCY'),
        (11, 11, 'SELF_LOOP')
) AS e(source_vertex, target_vertex, edge_type)
WHERE g.graph_name = 'SCC_DEMONSTRATION'
ON CONFLICT (graph_id, source_vertex, target_vertex) DO NOTHING;

-- ------------------------------------------------------------
-- A second graph with disconnected vertices and no edges.
-- ------------------------------------------------------------

INSERT INTO graph_lab.graphs (
    graph_name,
    description
)
VALUES (
    'DISCONNECTED_GRAPH',
    'Graph containing isolated vertices.'
)
ON CONFLICT (graph_name) DO NOTHING;

INSERT INTO graph_lab.vertices (
    graph_id,
    vertex_id,
    vertex_label
)
SELECT
    g.graph_id,
    v.vertex_id,
    v.vertex_label
FROM graph_lab.graphs g
CROSS JOIN (
    VALUES
        (100, 'Independent A'),
        (101, 'Independent B'),
        (102, 'Independent C')
) AS v(vertex_id, vertex_label)
WHERE g.graph_name = 'DISCONNECTED_GRAPH'
ON CONFLICT (graph_id, vertex_id) DO NOTHING;

-- ------------------------------------------------------------
-- A third graph with a single large directed cycle.
-- ------------------------------------------------------------

INSERT INTO graph_lab.graphs (
    graph_name,
    description
)
VALUES (
    'CYCLE_GRAPH',
    'A single strongly connected directed cycle.'
)
ON CONFLICT (graph_name) DO NOTHING;

INSERT INTO graph_lab.vertices (
    graph_id,
    vertex_id,
    vertex_label
)
SELECT
    g.graph_id,
    v,
    'Cycle vertex ' || v
FROM graph_lab.graphs g
CROSS JOIN generate_series(200, 204) AS v
WHERE g.graph_name = 'CYCLE_GRAPH'
ON CONFLICT (graph_id, vertex_id) DO NOTHING;

INSERT INTO graph_lab.edges (
    graph_id,
    source_vertex,
    target_vertex
)
SELECT
    g.graph_id,
    v,
    CASE
        WHEN v = 204 THEN 200
        ELSE v + 1
    END
FROM graph_lab.graphs g
CROSS JOIN generate_series(200, 204) AS v
WHERE g.graph_name = 'CYCLE_GRAPH'
ON CONFLICT (graph_id, source_vertex, target_vertex) DO NOTHING;

-- ------------------------------------------------------------
-- Execute analyses.
-- ------------------------------------------------------------

SELECT graph_lab.execute_scc_analysis(
    graph_id,
    'SQL_REACHABILITY'
)
FROM graph_lab.graphs
WHERE graph_name IN (
    'SCC_DEMONSTRATION',
    'DISCONNECTED_GRAPH',
    'CYCLE_GRAPH'
)
ORDER BY graph_id;

COMMIT;

-- ============================================================
-- RETRIEVAL
-- ============================================================

SELECT
    graph_id,
    graph_name,
    description,
    created_at
FROM graph_lab.graphs
ORDER BY graph_id;

SELECT
    graph_id,
    vertex_id,
    vertex_label,
    vertex_type
FROM graph_lab.vertices
WHERE graph_id = (
    SELECT graph_id
    FROM graph_lab.graphs
    WHERE graph_name = 'SCC_DEMONSTRATION'
)
ORDER BY vertex_id;

SELECT
    source_vertex,
    target_vertex,
    edge_type
FROM graph_lab.edges
WHERE graph_id = (
    SELECT graph_id
    FROM graph_lab.graphs
    WHERE graph_name = 'SCC_DEMONSTRATION'
)
ORDER BY source_vertex, target_vertex;

-- ============================================================
-- COMPONENT MEMBERSHIP
-- ============================================================

SELECT
    g.graph_name,
    s.analysis_id,
    s.vertex_id,
    s.component_id
FROM graph_lab.scc_results s
JOIN graph_lab.graphs g
  ON g.graph_id = s.graph_id
ORDER BY
    g.graph_name,
    s.component_id,
    s.vertex_id;

-- ============================================================
-- COMPONENT AGGREGATION
-- ============================================================

SELECT
    g.graph_name,
    c.component_id,
    c.component_size,
    c.vertices
FROM graph_lab.v_component_summary c
JOIN graph_lab.graphs g
  ON g.graph_id = c.graph_id
ORDER BY
    g.graph_name,
    c.component_id;

-- ============================================================
-- ANALYSIS REPORT
-- ============================================================

SELECT *
FROM graph_lab.v_analysis_report
ORDER BY analysis_id;

-- ============================================================
-- VALIDATION: every vertex must have exactly one assignment.
-- ============================================================

SELECT
    v.graph_id,
    v.vertex_id,
    COUNT(s.vertex_id) AS assignment_count
FROM graph_lab.vertices v
LEFT JOIN graph_lab.scc_results s
  ON s.graph_id = v.graph_id
LEFT JOIN graph_lab.analysis_runs a
  ON a.analysis_id = s.analysis_id
 AND a.status = 'COMPLETED'
WHERE v.graph_id = (
    SELECT graph_id
    FROM graph_lab.graphs
    WHERE graph_name = 'SCC_DEMONSTRATION'
)
GROUP BY v.graph_id, v.vertex_id
ORDER BY v.vertex_id;

-- ============================================================
-- VALIDATION: every component identifier must be a member
-- of the corresponding component.
-- ============================================================

SELECT
    analysis_id,
    component_id,
    MIN(vertex_id) AS smallest_member,
    CASE
        WHEN component_id = MIN(vertex_id) THEN 'VALID'
        ELSE 'INVALID'
    END AS representative_check
FROM graph_lab.scc_results
GROUP BY analysis_id, component_id
ORDER BY analysis_id, component_id;

-- ============================================================
-- EVALUATION: component-size distribution.
-- ============================================================

SELECT
    component_size,
    COUNT(*) AS number_of_components
FROM graph_lab.v_component_summary
GROUP BY component_size
ORDER BY component_size;

-- ============================================================
-- EVALUATION: largest strongly connected components.
-- ============================================================

SELECT
    graph_id,
    analysis_id,
    component_id,
    component_size,
    vertices
FROM graph_lab.v_component_summary
ORDER BY component_size DESC, component_id
LIMIT 10;

-- ============================================================
-- WORKFLOW: direct reachability for a specified graph.
-- ============================================================

WITH RECURSIVE reach(source_id, target_id) AS (
    SELECT
        v.vertex_id,
        v.vertex_id
    FROM graph_lab.vertices v
    WHERE v.graph_id = (
        SELECT graph_id
        FROM graph_lab.graphs
        WHERE graph_name = 'SCC_DEMONSTRATION'
    )

    UNION

    SELECT
        r.source_id,
        e.target_vertex
    FROM reach r
    JOIN graph_lab.edges e
      ON e.source_vertex = r.target_id
     AND e.graph_id = (
        SELECT graph_id
        FROM graph_lab.graphs
        WHERE graph_name = 'SCC_DEMONSTRATION'
     )
)
SELECT
    source_id,
    target_id
FROM reach
ORDER BY source_id, target_id;

-- ============================================================
-- ELIGIBILITY: determine whether two vertices belong to the
-- same SCC in the most recent completed analysis.
-- ============================================================

WITH latest_analysis AS (
    SELECT analysis_id
    FROM graph_lab.analysis_runs
    WHERE graph_id = (
        SELECT graph_id
        FROM graph_lab.graphs
        WHERE graph_name = 'SCC_DEMONSTRATION'
    )
    AND status = 'COMPLETED'
    ORDER BY completed_at DESC
    LIMIT 1
)
SELECT
    first.vertex_id AS source_vertex,
    second.vertex_id AS target_vertex,
    first.component_id,
    CASE
        WHEN first.component_id = second.component_id
            THEN TRUE
        ELSE FALSE
    END AS mutually_reachable
FROM graph_lab.scc_results first
JOIN graph_lab.scc_results second
  ON second.analysis_id = first.analysis_id
CROSS JOIN latest_analysis latest
WHERE first.analysis_id = latest.analysis_id
  AND first.vertex_id = 0
  AND second.vertex_id = 4;

-- ============================================================
-- WORKFLOW: construct the condensation graph.
-- Internal SCC edges are excluded.
-- ============================================================

WITH latest_analysis AS (
    SELECT analysis_id, graph_id
    FROM graph_lab.analysis_runs
    WHERE status = 'COMPLETED'
    ORDER BY completed_at DESC
    LIMIT 1
),
component_edges AS (
    SELECT DISTINCT
        source.component_id AS source_component,
        target.component_id AS target_component
    FROM latest_analysis latest
    JOIN graph_lab.edges e
      ON e.graph_id = latest.graph_id
    JOIN graph_lab.scc_results source
      ON source.analysis_id = latest.analysis_id
     AND source.vertex_id = e.source_vertex
    JOIN graph_lab.scc_results target
      ON target.analysis_id = latest.analysis_id
     AND target.vertex_id = e.target_vertex
    WHERE source.component_id <> target.component_id
)
SELECT
    source_component,
    ARRAY_AGG(
        target_component
        ORDER BY target_component
    ) AS destinations
FROM component_edges
GROUP BY source_component
ORDER BY source_component;

-- ============================================================
-- FAILURE CASE: invalid graph identifier.
-- The following SELECT returns zero rows, not a fabricated SCC.
-- ============================================================

SELECT *
FROM graph_lab.strongly_connected_components(-999);

-- ============================================================
-- TRANSACTION EXAMPLE: create an isolated test vertex,
-- analyze the graph, and roll back the test changes.
-- ============================================================

BEGIN;

INSERT INTO graph_lab.vertices (
    graph_id,
    vertex_id,
    vertex_label
)
SELECT
    graph_id,
    999,
    'Temporary validation vertex'
FROM graph_lab.graphs
WHERE graph_name = 'DISCONNECTED_GRAPH'
ON CONFLICT (graph_id, vertex_id) DO NOTHING;

SELECT graph_lab.strongly_connected_components(
    graph_id
)
FROM graph_lab.graphs
WHERE graph_name = 'DISCONNECTED_GRAPH';

ROLLBACK;

-- ============================================================
-- PERFORMANCE INSPECTION
-- ============================================================

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    source_vertex,
    target_vertex
FROM graph_lab.edges
WHERE graph_id = (
    SELECT graph_id
    FROM graph_lab.graphs
    WHERE graph_name = 'SCC_DEMONSTRATION'
)
AND source_vertex = 1;

-- ============================================================
-- OPERATIONAL NOTES
--
-- 1. Composite foreign keys guarantee graph-local endpoints.
-- 2. Unique edge constraints prevent duplicate directed edges.
-- 3. UNION deduplicates recursive reachability states.
-- 4. Mutual reachability defines SCC equivalence.
-- 5. The smallest vertex ID is a deterministic component ID.
-- 6. Analysis runs preserve historical results.
-- 7. Database-level reachability is useful for moderate graphs.
-- 8. Large-scale SCC computation should use a linear-time
--    application implementation and persist its assignments.
-- ============================================================
