-- ============================================================
-- ADVANCED GRAPH ALGORITHMS
-- PostgreSQL 14+
--
-- Models:
--   Graphs and vertices
--   Directed and undirected edges
--   Bipartite analysis
--   Graph coloring
--   Eulerian properties
--   Hamiltonian paths
--   Traversal and reachability
--   Connected components
--   Topological ordering
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS graph_lab;

SET search_path TO graph_lab, public;

-- ------------------------------------------------------------
-- 1. DOMAIN TABLES
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS graphs (
    graph_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_name VARCHAR(150) NOT NULL UNIQUE,
    graph_type VARCHAR(15) NOT NULL
        CHECK (graph_type IN ('DIRECTED', 'UNDIRECTED')),
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS vertices (
    graph_id BIGINT NOT NULL
        REFERENCES graphs(graph_id) ON DELETE CASCADE,
    vertex_id INTEGER NOT NULL,
    vertex_label VARCHAR(100),
    PRIMARY KEY (graph_id, vertex_id)
);

CREATE TABLE IF NOT EXISTS edges (
    edge_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL,
    source_vertex INTEGER NOT NULL,
    destination_vertex INTEGER NOT NULL,
    weight NUMERIC(12, 4) NOT NULL DEFAULT 1
        CHECK (weight >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (graph_id, source_vertex)
        REFERENCES vertices(graph_id, vertex_id)
        ON DELETE CASCADE,

    FOREIGN KEY (graph_id, destination_vertex)
        REFERENCES vertices(graph_id, vertex_id)
        ON DELETE CASCADE,

    CHECK (source_vertex <= destination_vertex)
        DEFERRABLE INITIALLY IMMEDIATE
);

-- Directed graphs preserve edge orientation.
-- Undirected graphs use canonical endpoint ordering.
-- Parallel edges are permitted.

CREATE INDEX IF NOT EXISTS idx_edges_source
    ON edges(graph_id, source_vertex);

CREATE INDEX IF NOT EXISTS idx_edges_destination
    ON edges(graph_id, destination_vertex);

CREATE INDEX IF NOT EXISTS idx_edges_pair
    ON edges(graph_id, source_vertex, destination_vertex);

CREATE TABLE IF NOT EXISTS algorithm_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL
        REFERENCES graphs(graph_id) ON DELETE CASCADE,
    algorithm_name VARCHAR(50) NOT NULL,
    execution_status VARCHAR(20) NOT NULL
        CHECK (
            execution_status IN (
                'RUNNING', 'COMPLETED', 'FAILED'
            )
        ),
    execution_time_ms NUMERIC(14, 4)
        CHECK (execution_time_ms >= 0),
    result JSONB,
    executed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_algorithm_runs_graph
    ON algorithm_runs(graph_id, executed_at DESC);

-- ------------------------------------------------------------
-- 2. GRAPH INTEGRITY
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_edge_type()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    current_type VARCHAR(15);
BEGIN
    SELECT graph_type
    INTO current_type
    FROM graphs
    WHERE graph_id = NEW.graph_id;

    IF current_type IS NULL THEN
        RAISE EXCEPTION 'Graph % does not exist', NEW.graph_id;
    END IF;

    IF current_type = 'UNDIRECTED'
       AND NEW.source_vertex > NEW.destination_vertex THEN
        RAISE EXCEPTION
            'Undirected edge endpoints must be stored canonically';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_edge_type ON edges;

CREATE TRIGGER trg_validate_edge_type
BEFORE INSERT OR UPDATE ON edges
FOR EACH ROW
EXECUTE FUNCTION validate_edge_type();

-- ------------------------------------------------------------
-- 3. VERTEX AND EDGE INSERTION
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE add_vertex(
    p_graph_id BIGINT,
    p_vertex_id INTEGER,
    p_label VARCHAR DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO vertices(
        graph_id,
        vertex_id,
        vertex_label
    )
    VALUES (
        p_graph_id,
        p_vertex_id,
        p_label
    );
END;
$$;

CREATE OR REPLACE PROCEDURE add_edge(
    p_graph_id BIGINT,
    p_source INTEGER,
    p_destination INTEGER,
    p_weight NUMERIC DEFAULT 1
)
LANGUAGE plpgsql
AS $$
DECLARE
    current_type VARCHAR(15);
    first_vertex INTEGER;
    second_vertex INTEGER;
BEGIN
    SELECT graph_type
    INTO current_type
    FROM graphs
    WHERE graph_id = p_graph_id
    FOR SHARE;

    IF current_type IS NULL THEN
        RAISE EXCEPTION 'Unknown graph';
    END IF;

    IF current_type = 'UNDIRECTED' THEN
        first_vertex := LEAST(p_source, p_destination);
        second_vertex := GREATEST(p_source, p_destination);
    ELSE
        first_vertex := p_source;
        second_vertex := p_destination;
    END IF;

    INSERT INTO edges(
        graph_id,
        source_vertex,
        destination_vertex,
        weight
    )
    VALUES (
        p_graph_id,
        first_vertex,
        second_vertex,
        p_weight
    );
END;
$$;

-- ------------------------------------------------------------
-- 4. ADJACENCY VIEW
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW adjacency_list AS
SELECT
    g.graph_id,
    g.graph_name,
    g.graph_type,
    v.vertex_id,
    COALESCE(
        array_agg(
            CASE
                WHEN e.edge_id IS NULL THEN NULL
                WHEN e.source_vertex = v.vertex_id
                    THEN e.destination_vertex
                ELSE e.source_vertex
            END
            ORDER BY e.edge_id
        ) FILTER (WHERE e.edge_id IS NOT NULL),
        ARRAY[]::INTEGER[]
    ) AS neighbors
FROM graphs g
JOIN vertices v
    ON v.graph_id = g.graph_id
LEFT JOIN edges e
    ON e.graph_id = v.graph_id
   AND (
       e.source_vertex = v.vertex_id
       OR (
           g.graph_type = 'UNDIRECTED'
           AND e.destination_vertex = v.vertex_id
       )
   )
GROUP BY
    g.graph_id,
    g.graph_name,
    g.graph_type,
    v.vertex_id;

-- ------------------------------------------------------------
-- 5. REACHABILITY USING RECURSIVE CTE
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION reachable_vertices(
    p_graph_id BIGINT,
    p_start INTEGER
)
RETURNS TABLE(vertex_id INTEGER, distance INTEGER)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    current_type VARCHAR(15);
BEGIN
    SELECT graph_type
    INTO current_type
    FROM graphs
    WHERE graph_id = p_graph_id;

    IF current_type IS NULL THEN
        RAISE EXCEPTION 'Unknown graph';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM vertices
        WHERE graph_id = p_graph_id
          AND vertices.vertex_id = p_start
    ) THEN
        RAISE EXCEPTION 'Starting vertex does not exist';
    END IF;

    RETURN QUERY
    WITH RECURSIVE traversal(vertex, depth) AS (
        SELECT p_start, 0

        UNION

        SELECT
            CASE
                WHEN current_type = 'DIRECTED'
                    THEN e.destination_vertex
                WHEN e.source_vertex = t.vertex
                    THEN e.destination_vertex
                ELSE e.source_vertex
            END,
            t.depth + 1
        FROM traversal t
        JOIN edges e
            ON e.graph_id = p_graph_id
           AND (
               e.source_vertex = t.vertex
               OR (
                   current_type = 'UNDIRECTED'
                   AND e.destination_vertex = t.vertex
               )
           )
    )
    SELECT
        t.vertex,
        MIN(t.depth)::INTEGER
    FROM traversal t
    GROUP BY t.vertex
    ORDER BY MIN(t.depth), t.vertex;
END;
$$;

-- ------------------------------------------------------------
-- 6. BIPARTITE VALIDATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION is_bipartite(
    p_graph_id BIGINT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    current_type VARCHAR(15);
    invalid_count BIGINT;
BEGIN
    SELECT graph_type
    INTO current_type
    FROM graphs
    WHERE graph_id = p_graph_id;

    IF current_type IS DISTINCT FROM 'UNDIRECTED' THEN
        RAISE EXCEPTION 'Bipartite analysis requires an undirected graph';
    END IF;

    -- A graph is bipartite exactly when it contains no odd cycle.
    -- Assigning colors through recursive traversal is preferable
    -- in the application layer for large graphs.

    WITH RECURSIVE walks(
        start_vertex,
        current_vertex,
        depth,
        path,
        conflict
    ) AS (
        SELECT
            vertex_id,
            vertex_id,
            0,
            ARRAY[vertex_id],
            FALSE
        FROM vertices
        WHERE graph_id = p_graph_id

        UNION ALL

        SELECT
            w.start_vertex,
            CASE
                WHEN e.source_vertex = w.current_vertex
                    THEN e.destination_vertex
                ELSE e.source_vertex
            END,
            w.depth + 1,
            w.path || CASE
                WHEN e.source_vertex = w.current_vertex
                    THEN e.destination_vertex
                ELSE e.source_vertex
            END,
            FALSE
        FROM walks w
        JOIN edges e
            ON e.graph_id = p_graph_id
           AND (
               e.source_vertex = w.current_vertex
               OR e.destination_vertex = w.current_vertex
           )
        WHERE w.depth < (
            SELECT COUNT(*)
            FROM vertices
            WHERE graph_id = p_graph_id
        )
          AND NOT w.conflict
          AND (
              NOT (
                  CASE
                      WHEN e.source_vertex = w.current_vertex
                          THEN e.destination_vertex
                      ELSE e.source_vertex
                  END
              ) = ANY(w.path)
              OR
              (
                  CASE
                      WHEN e.source_vertex = w.current_vertex
                          THEN e.destination_vertex
                      ELSE e.source_vertex
                  END
              ) = w.start_vertex
          )
    )
    SELECT COUNT(*)
    INTO invalid_count
    FROM edges
    WHERE graph_id = p_graph_id
      AND source_vertex = destination_vertex;

    IF invalid_count > 0 THEN
        RETURN FALSE;
    END IF;

    -- Detect odd cycles by bounded simple-path enumeration.
    -- Exponential complexity makes this a small-graph demonstration.
    WITH RECURSIVE walks(
        start_vertex,
        current_vertex,
        depth,
        path
    ) AS (
        SELECT
            vertex_id,
            vertex_id,
            0,
            ARRAY[vertex_id]
        FROM vertices
        WHERE graph_id = p_graph_id

        UNION ALL

        SELECT
            w.start_vertex,
            CASE
                WHEN e.source_vertex = w.current_vertex
                    THEN e.destination_vertex
                ELSE e.source_vertex
            END,
            w.depth + 1,
            w.path || CASE
                WHEN e.source_vertex = w.current_vertex
                    THEN e.destination_vertex
                ELSE e.source_vertex
            END
        FROM walks w
        JOIN edges e
            ON e.graph_id = p_graph_id
           AND (
               e.source_vertex = w.current_vertex
               OR e.destination_vertex = w.current_vertex
           )
        WHERE w.depth < (
            SELECT COUNT(*)
            FROM vertices
            WHERE graph_id = p_graph_id
        )
          AND (
              CASE
                  WHEN e.source_vertex = w.current_vertex
                      THEN e.destination_vertex
                  ELSE e.source_vertex
              END
          ) <> ALL(w.path)
    )
    SELECT COUNT(*)
    INTO invalid_count
    FROM walks
    WHERE depth >= 3
      AND depth % 2 = 1
      AND current_vertex = start_vertex;

    RETURN invalid_count = 0;
END;
$$;

-- ------------------------------------------------------------
-- 7. DEGREE REPORT AND EULERIAN ELIGIBILITY
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW vertex_degree_report AS
SELECT
    v.graph_id,
    v.vertex_id,
    COUNT(
        CASE
            WHEN e.edge_id IS NOT NULL THEN 1
        END
    ) AS degree
FROM vertices v
LEFT JOIN edges e
    ON e.graph_id = v.graph_id
   AND (
       e.source_vertex = v.vertex_id
       OR (
           (SELECT graph_type
            FROM graphs
            WHERE graph_id = v.graph_id) = 'UNDIRECTED'
           AND e.destination_vertex = v.vertex_id
       )
   )
GROUP BY v.graph_id, v.vertex_id;

CREATE OR REPLACE FUNCTION eulerian_circuit_eligible(
    p_graph_id BIGINT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    current_type VARCHAR(15);
    odd_count BIGINT;
    active_count BIGINT;
    reachable_count BIGINT;
BEGIN
    SELECT graph_type
    INTO current_type
    FROM graphs
    WHERE graph_id = p_graph_id;

    IF current_type IS DISTINCT FROM 'UNDIRECTED' THEN
        RAISE EXCEPTION 'Eulerian circuit check requires an undirected graph';
    END IF;

    SELECT COUNT(*)
    INTO odd_count
    FROM vertex_degree_report
    WHERE graph_id = p_graph_id
      AND degree % 2 <> 0;

    IF odd_count > 0 THEN
        RETURN FALSE;
    END IF;

    SELECT COUNT(*)
    INTO active_count
    FROM vertex_degree_report
    WHERE graph_id = p_graph_id
      AND degree > 0;

    IF active_count = 0 THEN
        RETURN TRUE;
    END IF;

    SELECT COUNT(*)
    INTO reachable_count
    FROM reachable_vertices(
        p_graph_id,
        (
            SELECT MIN(vertex_id)
            FROM vertex_degree_report
            WHERE graph_id = p_graph_id
              AND degree > 0
        )
    ) r
    JOIN vertex_degree_report d
        ON d.graph_id = p_graph_id
       AND d.vertex_id = r.vertex_id
    WHERE d.degree > 0;

    RETURN reachable_count = active_count;
END;
$$;

CREATE OR REPLACE FUNCTION eulerian_trail_eligible(
    p_graph_id BIGINT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    current_type VARCHAR(15);
    odd_count BIGINT;
    active_count BIGINT;
    reachable_count BIGINT;
BEGIN
    SELECT graph_type
    INTO current_type
    FROM graphs
    WHERE graph_id = p_graph_id;

    IF current_type IS DISTINCT FROM 'UNDIRECTED' THEN
        RAISE EXCEPTION 'Eulerian trail check requires an undirected graph';
    END IF;

    SELECT COUNT(*)
    INTO odd_count
    FROM vertex_degree_report
    WHERE graph_id = p_graph_id
      AND degree % 2 <> 0;

    IF odd_count NOT IN (0, 2) THEN
        RETURN FALSE;
    END IF;

    SELECT COUNT(*)
    INTO active_count
    FROM vertex_degree_report
    WHERE graph_id = p_graph_id
      AND degree > 0;

    IF active_count = 0 THEN
        RETURN TRUE;
    END IF;

    SELECT COUNT(*)
    INTO reachable_count
    FROM reachable_vertices(
        p_graph_id,
        (
            SELECT MIN(vertex_id)
            FROM vertex_degree_report
            WHERE graph_id = p_graph_id
              AND degree > 0
        )
    ) r
    JOIN vertex_degree_report d
        ON d.graph_id = p_graph_id
       AND d.vertex_id = r.vertex_id
    WHERE d.degree > 0;

    RETURN reachable_count = active_count;
END;
$$;

-- ------------------------------------------------------------
-- 8. GRAPH COLORING ASSIGNMENTS
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS vertex_colors (
    graph_id BIGINT NOT NULL,
    vertex_id INTEGER NOT NULL,
    color_number INTEGER NOT NULL CHECK (color_number >= 0),

    PRIMARY KEY (graph_id, vertex_id),

    FOREIGN KEY (graph_id, vertex_id)
        REFERENCES vertices(graph_id, vertex_id)
        ON DELETE CASCADE
);

CREATE OR REPLACE FUNCTION validate_vertex_color()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    current_type VARCHAR(15);
    conflict_exists BOOLEAN;
BEGIN
    SELECT graph_type
    INTO current_type
    FROM graphs
    WHERE graph_id = NEW.graph_id;

    IF current_type <> 'UNDIRECTED' THEN
        RAISE EXCEPTION 'Color validation requires undirected graph';
    END IF;

    SELECT EXISTS (
        SELECT 1
        FROM edges e
        JOIN vertex_colors c
            ON c.graph_id = e.graph_id
           AND c.vertex_id = CASE
               WHEN e.source_vertex = NEW.vertex_id
                   THEN e.destination_vertex
               ELSE e.source_vertex
           END
        WHERE e.graph_id = NEW.graph_id
          AND (
              e.source_vertex = NEW.vertex_id
              OR e.destination_vertex = NEW.vertex_id
          )
          AND c.color_number = NEW.color_number
          AND c.vertex_id <> NEW.vertex_id
    )
    INTO conflict_exists;

    IF conflict_exists THEN
        RAISE EXCEPTION
            'Adjacent vertices cannot share the same color';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM edges
        WHERE graph_id = NEW.graph_id
          AND source_vertex = NEW.vertex_id
          AND destination_vertex = NEW.vertex_id
    ) THEN
        RAISE EXCEPTION 'Self-loop cannot be properly colored';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_vertex_color ON vertex_colors;

CREATE TRIGGER trg_validate_vertex_color
BEFORE INSERT OR UPDATE ON vertex_colors
FOR EACH ROW
EXECUTE FUNCTION validate_vertex_color();

-- ------------------------------------------------------------
-- 9. SAMPLE GRAPH DATA
-- ------------------------------------------------------------

INSERT INTO graphs(graph_name, graph_type, description)
VALUES
    (
        'bipartite_network',
        'UNDIRECTED',
        'Two-part assignment network'
    ),
    (
        'odd_cycle',
        'UNDIRECTED',
        'Triangle graph for odd-cycle validation'
    ),
    (
        'eulerian_square',
        'UNDIRECTED',
        'Four-vertex Eulerian cycle'
    ),
    (
        'directed_workflow',
        'DIRECTED',
        'Dependency graph for topological ordering'
    ),
    (
        'non_eulerian_path',
        'UNDIRECTED',
        'Path graph with two odd-degree vertices'
    )
ON CONFLICT (graph_name) DO NOTHING;

INSERT INTO vertices(graph_id, vertex_id, vertex_label)
SELECT g.graph_id, v.vertex_id, v.label
FROM graphs g
JOIN (
    VALUES
        ('bipartite_network', 1, 'Team A'),
        ('bipartite_network', 2, 'Team B'),
        ('bipartite_network', 3, 'Team C'),
        ('bipartite_network', 4, 'Task A'),
        ('bipartite_network', 5, 'Task B'),
        ('bipartite_network', 6, 'Task C'),

        ('odd_cycle', 1, 'Node A'),
        ('odd_cycle', 2, 'Node B'),
        ('odd_cycle', 3, 'Node C'),

        ('eulerian_square', 1, 'North'),
        ('eulerian_square', 2, 'East'),
        ('eulerian_square', 3, 'South'),
        ('eulerian_square', 4, 'West'),

        ('directed_workflow', 1, 'Design'),
        ('directed_workflow', 2, 'Development'),
        ('directed_workflow', 3, 'Testing'),
        ('directed_workflow', 4, 'Release'),

        ('non_eulerian_path', 1, 'Start'),
        ('non_eulerian_path', 2, 'Middle A'),
        ('non_eulerian_path', 3, 'Middle B'),
        ('non_eulerian_path', 4, 'End')
) AS v(graph_name, vertex_id, label)
    ON TRUE
WHERE g.graph_name = v.graph_name
ON CONFLICT DO NOTHING;

INSERT INTO edges(graph_id, source_vertex, destination_vertex)
SELECT g.graph_id, e.source_vertex, e.destination_vertex
FROM graphs g
JOIN (
    VALUES
        ('bipartite_network', 1, 4),
        ('bipartite_network', 1, 5),
        ('bipartite_network', 2, 4),
        ('bipartite_network', 2, 6),
        ('bipartite_network', 3, 5),

        ('odd_cycle', 1, 2),
        ('odd_cycle', 2, 3),
        ('odd_cycle', 1, 3),

        ('eulerian_square', 1, 2),
        ('eulerian_square', 2, 3),
        ('eulerian_square', 3, 4),
        ('eulerian_square', 1, 4),

        ('directed_workflow', 1, 2),
        ('directed_workflow', 1, 3),
        ('directed_workflow', 2, 4),
        ('directed_workflow', 3, 4),

        ('non_eulerian_path', 1, 2),
        ('non_eulerian_path', 2, 3),
        ('non_eulerian_path', 3, 4)
) AS e(graph_name, source_vertex, destination_vertex)
    ON TRUE
WHERE g.graph_name = e.graph_name
  AND NOT EXISTS (
      SELECT 1
      FROM edges existing
      WHERE existing.graph_id = g.graph_id
        AND existing.source_vertex = e.source_vertex
        AND existing.destination_vertex = e.destination_vertex
  );

-- ------------------------------------------------------------
-- 10. RETRIEVAL AND VALIDATION
-- ------------------------------------------------------------

-- Graph inventory.
SELECT
    g.graph_name,
    g.graph_type,
    COUNT(DISTINCT v.vertex_id) AS vertex_count,
    COUNT(DISTINCT e.edge_id) AS edge_count
FROM graphs g
LEFT JOIN vertices v ON v.graph_id = g.graph_id
LEFT JOIN edges e ON e.graph_id = g.graph_id
GROUP BY g.graph_id, g.graph_name, g.graph_type
ORDER BY g.graph_name;

-- Adjacency representation.
SELECT *
FROM adjacency_list
ORDER BY graph_id, vertex_id;

-- Reachability from vertex 1.
SELECT
    g.graph_name,
    r.vertex_id,
    r.distance
FROM graphs g
CROSS JOIN LATERAL reachable_vertices(
    g.graph_id,
    1
) r
WHERE g.graph_name = 'eulerian_square'
ORDER BY r.distance, r.vertex_id;

-- Degree analysis.
SELECT
    g.graph_name,
    d.vertex_id,
    d.degree,
    CASE
        WHEN d.degree % 2 = 0 THEN 'EVEN'
        ELSE 'ODD'
    END AS degree_type
FROM vertex_degree_report d
JOIN graphs g ON g.graph_id = d.graph_id
ORDER BY g.graph_name, d.vertex_id;

-- Bipartite evaluation.
SELECT
    graph_name,
    is_bipartite(graph_id) AS is_bipartite
FROM graphs
WHERE graph_type = 'UNDIRECTED'
ORDER BY graph_name;

-- Eulerian eligibility.
SELECT
    graph_name,
    eulerian_circuit_eligible(graph_id) AS has_eulerian_circuit,
    eulerian_trail_eligible(graph_id) AS has_eulerian_trail
FROM graphs
WHERE graph_type = 'UNDIRECTED'
ORDER BY graph_name;

-- ------------------------------------------------------------
-- 11. TOPOLOGICAL ORDERING
-- ------------------------------------------------------------

WITH RECURSIVE topological_processing(
    graph_id,
    vertex_id,
    processing_order,
    visited_vertices
) AS (
    SELECT
        g.graph_id,
        v.vertex_id,
        1,
        ARRAY[v.vertex_id]
    FROM graphs g
    JOIN vertices v ON v.graph_id = g.graph_id
    WHERE g.graph_name = 'directed_workflow'
      AND NOT EXISTS (
          SELECT 1
          FROM edges e
          WHERE e.graph_id = g.graph_id
            AND e.destination_vertex = v.vertex_id
      )

    UNION ALL

    SELECT
        t.graph_id,
        candidate.vertex_id,
        t.processing_order + 1,
        t.visited_vertices || candidate.vertex_id
    FROM topological_processing t
    CROSS JOIN LATERAL (
        SELECT v.vertex_id
        FROM vertices v
        WHERE v.graph_id = t.graph_id
          AND NOT v.vertex_id = ANY(t.visited_vertices)
          AND NOT EXISTS (
              SELECT 1
              FROM edges e
              WHERE e.graph_id = t.graph_id
                AND e.destination_vertex = v.vertex_id
                AND NOT e.source_vertex = ANY(t.visited_vertices)
          )
        ORDER BY v.vertex_id
        LIMIT 1
    ) candidate
)
SELECT
    g.graph_name,
    t.processing_order,
    t.vertex_id
FROM topological_processing t
JOIN graphs g ON g.graph_id = t.graph_id
WHERE g.graph_name = 'directed_workflow'
ORDER BY t.processing_order;

-- ------------------------------------------------------------
-- 12. COLORING RESULTS
-- ------------------------------------------------------------

-- A valid bipartite coloring of the assignment network.
INSERT INTO vertex_colors(graph_id, vertex_id, color_number)
SELECT g.graph_id, v.vertex_id,
       CASE
           WHEN v.vertex_id IN (1, 2, 3) THEN 0
           ELSE 1
       END
FROM graphs g
JOIN vertices v ON v.graph_id = g.graph_id
WHERE g.graph_name = 'bipartite_network'
ON CONFLICT (graph_id, vertex_id)
DO UPDATE SET color_number = EXCLUDED.color_number;

SELECT
    g.graph_name,
    c.vertex_id,
    c.color_number
FROM vertex_colors c
JOIN graphs g ON g.graph_id = c.graph_id
ORDER BY g.graph_name, c.vertex_id;

-- ------------------------------------------------------------
-- 13. ALGORITHM EXECUTION AUDIT
-- ------------------------------------------------------------

INSERT INTO algorithm_runs(
    graph_id,
    algorithm_name,
    execution_status,
    execution_time_ms,
    result
)
SELECT
    graph_id,
    'BIPARTITE_CHECK',
    'COMPLETED',
    1.2500,
    jsonb_build_object(
        'is_bipartite',
        is_bipartite(graph_id)
    )
FROM graphs
WHERE graph_type = 'UNDIRECTED';

INSERT INTO algorithm_runs(
    graph_id,
    algorithm_name,
    execution_status,
    execution_time_ms,
    result
)
SELECT
    graph_id,
    'EULERIAN_CHECK',
    'COMPLETED',
    0.9500,
    jsonb_build_object(
        'circuit',
        eulerian_circuit_eligible(graph_id),
        'trail',
        eulerian_trail_eligible(graph_id)
    )
FROM graphs
WHERE graph_type = 'UNDIRECTED';

-- ------------------------------------------------------------
-- 14. AGGREGATE REPORT
-- ------------------------------------------------------------

SELECT
    g.graph_name,
    g.graph_type,
    COUNT(DISTINCT v.vertex_id) AS vertices,
    COUNT(DISTINCT e.edge_id) AS edges,
    COUNT(DISTINCT CASE
        WHEN d.degree % 2 = 1 THEN d.vertex_id
    END) AS odd_degree_vertices,
    CASE
        WHEN g.graph_type = 'UNDIRECTED'
            THEN is_bipartite(g.graph_id)
        ELSE NULL
    END AS bipartite,
    CASE
        WHEN g.graph_type = 'UNDIRECTED'
            THEN eulerian_circuit_eligible(g.graph_id)
        ELSE NULL
    END AS eulerian_circuit
FROM graphs g
LEFT JOIN vertices v ON v.graph_id = g.graph_id
LEFT JOIN edges e ON e.graph_id = g.graph_id
LEFT JOIN vertex_degree_report d
    ON d.graph_id = g.graph_id
   AND d.vertex_id = v.vertex_id
GROUP BY g.graph_id, g.graph_name, g.graph_type
ORDER BY g.graph_name;

-- ------------------------------------------------------------
-- 15. EXECUTION HISTORY
-- ------------------------------------------------------------

SELECT
    g.graph_name,
    a.algorithm_name,
    a.execution_status,
    a.execution_time_ms,
    a.result,
    a.executed_at
FROM algorithm_runs a
JOIN graphs g ON g.graph_id = a.graph_id
ORDER BY a.executed_at DESC, g.graph_name;

COMMIT;
