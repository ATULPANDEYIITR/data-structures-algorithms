-- ============================================================
-- KRUSKAL'S ALGORITHM
-- PostgreSQL minimum spanning tree and forest implementation
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS graph_engine;

SET search_path TO graph_engine, public;

-- ------------------------------------------------------------
-- 1. Domain tables
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS graphs (
    graph_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_name VARCHAR(150) NOT NULL UNIQUE,
    vertex_count INTEGER NOT NULL CHECK (vertex_count >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS vertices (
    vertex_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL REFERENCES graphs(graph_id)
        ON DELETE CASCADE,
    label VARCHAR(100) NOT NULL,
    vertex_number INTEGER NOT NULL CHECK (vertex_number >= 0),
    UNIQUE (graph_id, vertex_number),
    UNIQUE (graph_id, label)
);

CREATE TABLE IF NOT EXISTS edges (
    edge_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL REFERENCES graphs(graph_id)
        ON DELETE CASCADE,
    source_vertex BIGINT NOT NULL,
    destination_vertex BIGINT NOT NULL,
    weight NUMERIC(18, 4) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CHECK (source_vertex <> destination_vertex),

    FOREIGN KEY (source_vertex)
        REFERENCES vertices(vertex_id),

    FOREIGN KEY (destination_vertex)
        REFERENCES vertices(vertex_id)
);

CREATE INDEX IF NOT EXISTS idx_edges_graph_weight
    ON edges(graph_id, weight, edge_id);

CREATE INDEX IF NOT EXISTS idx_edges_source
    ON edges(source_vertex);

CREATE INDEX IF NOT EXISTS idx_edges_destination
    ON edges(destination_vertex);

-- ------------------------------------------------------------
-- 2. Graph integrity enforcement
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_edge_graph()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    source_graph BIGINT;
    destination_graph BIGINT;
BEGIN
    SELECT graph_id INTO source_graph
    FROM vertices
    WHERE vertex_id = NEW.source_vertex;

    SELECT graph_id INTO destination_graph
    FROM vertices
    WHERE vertex_id = NEW.destination_vertex;

    IF source_graph IS NULL OR destination_graph IS NULL THEN
        RAISE EXCEPTION 'Both edge endpoints must exist.';
    END IF;

    IF source_graph <> NEW.graph_id
       OR destination_graph <> NEW.graph_id THEN
        RAISE EXCEPTION
            'Both endpoints must belong to the specified graph.';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_edge_graph ON edges;

CREATE TRIGGER trg_validate_edge_graph
BEFORE INSERT OR UPDATE ON edges
FOR EACH ROW
EXECUTE FUNCTION validate_edge_graph();

-- ------------------------------------------------------------
-- 3. Algorithm execution history
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS mst_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL REFERENCES graphs(graph_id),
    total_weight NUMERIC(24, 4) NOT NULL DEFAULT 0,
    selected_edge_count INTEGER NOT NULL DEFAULT 0,
    component_count INTEGER NOT NULL,
    execution_status VARCHAR(20) NOT NULL
        CHECK (execution_status IN ('CONNECTED', 'DISCONNECTED')),
    executed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS mst_results (
    result_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id BIGINT NOT NULL REFERENCES mst_runs(run_id)
        ON DELETE CASCADE,
    edge_id BIGINT NOT NULL REFERENCES edges(edge_id),
    selection_order INTEGER NOT NULL CHECK (selection_order > 0),
    UNIQUE (run_id, edge_id),
    UNIQUE (run_id, selection_order)
);

-- ------------------------------------------------------------
-- 4. Union-Find functions
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION find_root(
    parent_array INTEGER[],
    vertex INTEGER
)
RETURNS INTEGER
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    current_vertex INTEGER := vertex;
    steps INTEGER := 0;
BEGIN
    IF vertex < 1 OR vertex > COALESCE(array_length(parent_array, 1), 0) THEN
        RAISE EXCEPTION 'Invalid vertex index: %', vertex;
    END IF;

    WHILE parent_array[current_vertex] <> current_vertex LOOP
        current_vertex := parent_array[current_vertex];
        steps := steps + 1;

        IF steps > array_length(parent_array, 1) THEN
            RAISE EXCEPTION 'Invalid parent structure or cycle.';
        END IF;
    END LOOP;

    RETURN current_vertex;
END;
$$;

-- ------------------------------------------------------------
-- 5. Kruskal execution procedure
--
-- Vertex numbers are converted to 1-based array indexes.
-- The algorithm processes edges in ascending weight order.
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE execute_kruskal(
    IN p_graph_id BIGINT,
    INOUT p_run_id BIGINT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_vertex_count INTEGER;
    v_edge_count INTEGER;

    v_parent INTEGER[];
    v_rank INTEGER[];

    v_source INTEGER;
    v_destination INTEGER;
    v_root_source INTEGER;
    v_root_destination INTEGER;

    v_edge RECORD;

    v_components INTEGER;
    v_selected INTEGER := 0;
    v_total_weight NUMERIC(24, 4) := 0;
    v_order INTEGER := 0;

    v_status VARCHAR(20);
BEGIN
    -- Prevent simultaneous MST runs from modifying the same graph.
    PERFORM pg_advisory_xact_lock(p_graph_id);

    SELECT vertex_count
    INTO v_vertex_count
    FROM graphs
    WHERE graph_id = p_graph_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Graph % does not exist.', p_graph_id;
    END IF;

    SELECT COUNT(*)
    INTO v_edge_count
    FROM edges
    WHERE graph_id = p_graph_id;

    IF (
        SELECT COUNT(*)
        FROM vertices
        WHERE graph_id = p_graph_id
    ) <> v_vertex_count THEN
        RAISE EXCEPTION
            'Declared vertex count does not match stored vertices.';
    END IF;

    v_components := v_vertex_count;

    IF v_vertex_count > 0 THEN
        v_parent := ARRAY(
            SELECT generate_series(1, v_vertex_count)
        );

        v_rank := array_fill(0, ARRAY[v_vertex_count]);
    ELSE
        v_parent := ARRAY[]::INTEGER[];
        v_rank := ARRAY[]::INTEGER[];
    END IF;

    INSERT INTO mst_runs (
        graph_id,
        total_weight,
        selected_edge_count,
        component_count,
        execution_status
    )
    VALUES (
        p_graph_id,
        0,
        0,
        v_components,
        CASE
            WHEN v_vertex_count <= 1 THEN 'CONNECTED'
            ELSE 'DISCONNECTED'
        END
    )
    RETURNING run_id INTO p_run_id;

    FOR v_edge IN
        SELECT
            e.edge_id,
            sv.vertex_number AS source_number,
            dv.vertex_number AS destination_number,
            e.weight
        FROM edges e
        JOIN vertices sv
            ON sv.vertex_id = e.source_vertex
        JOIN vertices dv
            ON dv.vertex_id = e.destination_vertex
        WHERE e.graph_id = p_graph_id
        ORDER BY
            e.weight ASC,
            LEAST(sv.vertex_number, dv.vertex_number),
            GREATEST(sv.vertex_number, dv.vertex_number),
            e.edge_id
    LOOP
        v_source := v_edge.source_number + 1;
        v_destination := v_edge.destination_number + 1;

        v_root_source := find_root(v_parent, v_source);
        v_root_destination := find_root(v_parent, v_destination);

        -- Same root means that this edge would form a cycle.
        IF v_root_source <> v_root_destination THEN

            -- Union by rank.
            IF v_rank[v_root_source] < v_rank[v_root_destination] THEN
                v_parent[v_root_source] := v_root_destination;

            ELSIF v_rank[v_root_source] > v_rank[v_root_destination] THEN
                v_parent[v_root_destination] := v_root_source;

            ELSE
                v_parent[v_root_destination] := v_root_source;
                v_rank[v_root_source] := v_rank[v_root_source] + 1;
            END IF;

            v_selected := v_selected + 1;
            v_order := v_order + 1;
            v_total_weight := v_total_weight + v_edge.weight;
            v_components := v_components - 1;

            INSERT INTO mst_results (
                run_id,
                edge_id,
                selection_order
            )
            VALUES (
                p_run_id,
                v_edge.edge_id,
                v_order
            );

            -- A connected graph requires exactly V - 1 edges.
            IF v_selected = v_vertex_count - 1 THEN
                EXIT;
            END IF;
        END IF;
    END LOOP;

    v_status :=
        CASE
            WHEN v_vertex_count <= 1 OR v_components = 1
                THEN 'CONNECTED'
            ELSE 'DISCONNECTED'
        END;

    UPDATE mst_runs
    SET total_weight = v_total_weight,
        selected_edge_count = v_selected,
        component_count = v_components,
        execution_status = v_status
    WHERE run_id = p_run_id;

END;
$$;

-- ------------------------------------------------------------
-- 6. Reporting views
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW mst_run_report AS
SELECT
    r.run_id,
    g.graph_name,
    g.vertex_count,
    r.selected_edge_count,
    r.total_weight,
    r.component_count,
    r.execution_status,
    r.executed_at
FROM mst_runs r
JOIN graphs g ON g.graph_id = r.graph_id;

CREATE OR REPLACE VIEW mst_edge_report AS
SELECT
    mr.run_id,
    g.graph_name,
    r.selection_order,
    e.edge_id,
    sv.label AS source_vertex,
    dv.label AS destination_vertex,
    e.weight
FROM mst_results r
JOIN mst_runs mr ON mr.run_id = r.run_id
JOIN graphs g ON g.graph_id = mr.graph_id
JOIN edges e ON e.edge_id = r.edge_id
JOIN vertices sv ON sv.vertex_id = e.source_vertex
JOIN vertices dv ON dv.vertex_id = e.destination_vertex;

COMMIT;

-- ------------------------------------------------------------
-- 7. Sample graph: enterprise network
-- ------------------------------------------------------------

BEGIN;

INSERT INTO graphs (graph_name, vertex_count)
VALUES ('enterprise_network', 6)
ON CONFLICT (graph_name) DO NOTHING;

DO $$
DECLARE
    g BIGINT;
BEGIN
    SELECT graph_id INTO g
    FROM graph_engine.graphs
    WHERE graph_name = 'enterprise_network';

    IF NOT EXISTS (
        SELECT 1 FROM graph_engine.vertices
        WHERE graph_id = g
    ) THEN
        INSERT INTO graph_engine.vertices (
            graph_id, label, vertex_number
        )
        VALUES
            (g, 'Data Center A', 0),
            (g, 'Data Center B', 1),
            (g, 'Regional Hub A', 2),
            (g, 'Regional Hub B', 3),
            (g, 'Operations Center', 4),
            (g, 'Disaster Recovery Center', 5);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM graph_engine.edges
        WHERE graph_id = g
    ) THEN
        INSERT INTO graph_engine.edges (
            graph_id,
            source_vertex,
            destination_vertex,
            weight
        )
        SELECT
            g,
            source.vertex_id,
            destination.vertex_id,
            input.weight
        FROM (
            VALUES
                (0, 1, 4::NUMERIC),
                (0, 2, 4::NUMERIC),
                (1, 2, 2::NUMERIC),
                (1, 3, 5::NUMERIC),
                (2, 3, 8::NUMERIC),
                (2, 4, 10::NUMERIC),
                (3, 4, 2::NUMERIC),
                (3, 5, 6::NUMERIC),
                (4, 5, 3::NUMERIC)
        ) AS input(source_number, destination_number, weight)
        JOIN graph_engine.vertices source
            ON source.graph_id = g
            AND source.vertex_number = input.source_number
        JOIN graph_engine.vertices destination
            ON destination.graph_id = g
            AND destination.vertex_number = input.destination_number;
    END IF;
END;
$$;

COMMIT;

-- ------------------------------------------------------------
-- 8. Execute Kruskal transactionally
-- ------------------------------------------------------------

DO $$
DECLARE
    v_graph_id BIGINT;
    v_run_id BIGINT;
BEGIN
    SELECT graph_id INTO v_graph_id
    FROM graph_engine.graphs
    WHERE graph_name = 'enterprise_network';

    CALL graph_engine.execute_kruskal(v_graph_id, v_run_id);

    RAISE NOTICE 'MST execution completed. Run ID: %', v_run_id;

    IF (
        SELECT total_weight
        FROM graph_engine.mst_runs
        WHERE run_id = v_run_id
    ) <> 15 THEN
        RAISE EXCEPTION 'Unexpected MST weight.';
    END IF;
END;
$$;

-- ------------------------------------------------------------
-- 9. Retrieval queries
-- ------------------------------------------------------------

SELECT *
FROM graph_engine.mst_run_report
ORDER BY run_id DESC;

SELECT *
FROM graph_engine.mst_edge_report
ORDER BY run_id, selection_order;

-- ------------------------------------------------------------
-- 10. Validation and aggregation
-- ------------------------------------------------------------

SELECT
    graph_name,
    COUNT(*) AS execution_count,
    AVG(total_weight) AS average_mst_weight,
    MIN(total_weight) AS minimum_observed_weight,
    MAX(total_weight) AS maximum_observed_weight
FROM graph_engine.mst_run_report
GROUP BY graph_name;

-- Verify the spanning forest edge-count invariant:
-- E_selected = V - components.

SELECT
    run_id,
    graph_name,
    vertex_count,
    selected_edge_count,
    component_count,
    vertex_count - component_count AS expected_edge_count,
    selected_edge_count =
        vertex_count - component_count AS invariant_valid
FROM graph_engine.mst_run_report;

-- ------------------------------------------------------------
-- 11. Eligibility determination
-- ------------------------------------------------------------

SELECT
    run_id,
    graph_name,
    CASE
        WHEN execution_status = 'CONNECTED'
             AND selected_edge_count =
                 GREATEST(vertex_count - 1, 0)
        THEN 'VALID_MST'
        WHEN execution_status = 'DISCONNECTED'
        THEN 'VALID_MINIMUM_SPANNING_FOREST'
        ELSE 'CHECK_REQUIRED'
    END AS eligibility
FROM graph_engine.mst_run_report;

-- ------------------------------------------------------------
-- 12. CTE: rank edges by cost
-- ------------------------------------------------------------

WITH ranked_edges AS (
    SELECT
        g.graph_name,
        e.edge_id,
        sv.label AS source,
        dv.label AS destination,
        e.weight,
        ROW_NUMBER() OVER (
            PARTITION BY e.graph_id
            ORDER BY e.weight, e.edge_id
        ) AS cost_rank
    FROM graph_engine.edges e
    JOIN graph_engine.graphs g
        ON g.graph_id = e.graph_id
    JOIN graph_engine.vertices sv
        ON sv.vertex_id = e.source_vertex
    JOIN graph_engine.vertices dv
        ON dv.vertex_id = e.destination_vertex
)
SELECT *
FROM ranked_edges
ORDER BY graph_name, cost_rank;

-- ------------------------------------------------------------
-- 13. Failure-case validation
-- ------------------------------------------------------------

DO $$
DECLARE
    v_graph_id BIGINT;
    v_vertex_a BIGINT;
    v_vertex_b BIGINT;
BEGIN
    SELECT graph_id INTO v_graph_id
    FROM graph_engine.graphs
    WHERE graph_name = 'enterprise_network';

    SELECT vertex_id INTO v_vertex_a
    FROM graph_engine.vertices
    WHERE graph_id = v_graph_id
    AND vertex_number = 0;

    SELECT vertex_id INTO v_vertex_b
    FROM graph_engine.vertices
    WHERE graph_id = v_graph_id
    AND vertex_number = 1;

    -- Self-loops are rejected by the table constraint.
    BEGIN
        INSERT INTO graph_engine.edges (
            graph_id,
            source_vertex,
            destination_vertex,
            weight
        )
        VALUES (
            v_graph_id,
            v_vertex_a,
            v_vertex_a,
            1
        );
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'Expected failure: self-loop rejected.';
    END;

    -- Cross-graph endpoint combinations are rejected by the trigger.
    BEGIN
        INSERT INTO graph_engine.edges (
            graph_id,
            source_vertex,
            destination_vertex,
            weight
        )
        VALUES (
            v_graph_id,
            v_vertex_a,
            999999999,
            1
        );
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE NOTICE 'Expected failure: nonexistent vertex rejected.';
    END;
END;
$$;

-- Production deployment should restrict direct modification of
-- algorithm history tables and grant procedure execution separately.
