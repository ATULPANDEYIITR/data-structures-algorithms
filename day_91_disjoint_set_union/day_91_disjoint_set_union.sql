-- ============================================================
-- DISJOINT SET UNION: POSTGRESQL IMPLEMENTATION
-- ============================================================
-- Models an infrastructure network and its connected components.
--
-- Algorithm:
-- 1. Find locates the representative of a set.
-- 2. Path compression shortens parent chains.
-- 3. Union by rank attaches the shorter tree to the taller tree.
-- 4. Each successful union reduces the component count by one.
--
-- The implementation uses integer node identifiers.
-- Operations are intended to run within a transaction.
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS connectivity;

SET search_path TO connectivity, public;


-- ------------------------------------------------------------
-- DOMAIN TABLES
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS network (
    network_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    network_name VARCHAR(150) NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS network_node (
    node_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    network_id INTEGER NOT NULL
        REFERENCES network(network_id) ON DELETE CASCADE,
    node_name VARCHAR(120) NOT NULL,
    node_type VARCHAR(30) NOT NULL
        CHECK (node_type IN ('SERVER', 'ROUTER', 'SWITCH', 'DATABASE')),
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (network_id, node_name),
    UNIQUE (network_id, node_id)
);

CREATE TABLE IF NOT EXISTS network_edge (
    edge_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    network_id INTEGER NOT NULL
        REFERENCES network(network_id) ON DELETE CASCADE,
    source_node INTEGER NOT NULL,
    destination_node INTEGER NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CHECK (source_node <> destination_node),

    FOREIGN KEY (network_id, source_node)
        REFERENCES network_node(network_id, node_id),

    FOREIGN KEY (network_id, destination_node)
        REFERENCES network_node(network_id, node_id),

    CHECK (source_node < destination_node),

    UNIQUE (network_id, source_node, destination_node)
);


-- ------------------------------------------------------------
-- DISJOINT SET UNION STORAGE
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS dsu_state (
    network_id INTEGER PRIMARY KEY
        REFERENCES network(network_id) ON DELETE CASCADE,

    component_count INTEGER NOT NULL
        CHECK (component_count >= 0),

    initialized BOOLEAN NOT NULL DEFAULT FALSE,

    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS dsu_node (
    network_id INTEGER NOT NULL,
    node_id INTEGER NOT NULL,

    parent_node INTEGER NOT NULL,

    tree_rank INTEGER NOT NULL DEFAULT 0
        CHECK (tree_rank >= 0),

    component_size INTEGER NOT NULL DEFAULT 1
        CHECK (component_size >= 1),

    PRIMARY KEY (network_id, node_id),

    FOREIGN KEY (network_id, node_id)
        REFERENCES network_node(network_id, node_id)
        ON DELETE CASCADE,

    FOREIGN KEY (network_id, parent_node)
        REFERENCES network_node(network_id, node_id)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_dsu_parent
    ON dsu_node(network_id, parent_node);

CREATE INDEX IF NOT EXISTS idx_network_edge_source
    ON network_edge(network_id, source_node);

CREATE INDEX IF NOT EXISTS idx_network_edge_destination
    ON network_edge(network_id, destination_node);


-- ------------------------------------------------------------
-- NODE REGISTRATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION register_node_in_dsu()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO dsu_state (
        network_id,
        component_count,
        initialized
    )
    VALUES (
        NEW.network_id,
        0,
        FALSE
    )
    ON CONFLICT (network_id) DO NOTHING;

    INSERT INTO dsu_node (
        network_id,
        node_id,
        parent_node,
        tree_rank,
        component_size
    )
    VALUES (
        NEW.network_id,
        NEW.node_id,
        NEW.node_id,
        0,
        1
    );

    UPDATE dsu_state
    SET component_count = component_count + 1,
        updated_at = CURRENT_TIMESTAMP
    WHERE network_id = NEW.network_id;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_register_node_dsu
    ON network_node;

CREATE TRIGGER trg_register_node_dsu
AFTER INSERT ON network_node
FOR EACH ROW
EXECUTE FUNCTION register_node_in_dsu();


-- ------------------------------------------------------------
-- FIND OPERATION WITH PATH COMPRESSION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION dsu_find(
    p_network_id INTEGER,
    p_node_id INTEGER
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_current INTEGER;
    v_parent INTEGER;
    v_root INTEGER;
BEGIN
    SELECT parent_node
    INTO v_parent
    FROM dsu_node
    WHERE network_id = p_network_id
      AND node_id = p_node_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Unknown DSU node % in network %',
            p_node_id,
            p_network_id;
    END IF;

    v_current := p_node_id;

    -- Locate the representative.
    LOOP
        SELECT parent_node
        INTO v_parent
        FROM dsu_node
        WHERE network_id = p_network_id
          AND node_id = v_current;

        IF v_parent = v_current THEN
            v_root := v_current;
            EXIT;
        END IF;

        v_current := v_parent;
    END LOOP;

    -- Compress the original path.
    v_current := p_node_id;

    LOOP
        EXIT WHEN v_current = v_root;

        SELECT parent_node
        INTO v_parent
        FROM dsu_node
        WHERE network_id = p_network_id
          AND node_id = v_current;

        UPDATE dsu_node
        SET parent_node = v_root
        WHERE network_id = p_network_id
          AND node_id = v_current;

        v_current := v_parent;
    END LOOP;

    RETURN v_root;
END;
$$;


-- ------------------------------------------------------------
-- UNION BY RANK
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION dsu_union(
    p_network_id INTEGER,
    p_first INTEGER,
    p_second INTEGER
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_root_a INTEGER;
    v_root_b INTEGER;
    v_rank_a INTEGER;
    v_rank_b INTEGER;
    v_size_a INTEGER;
    v_size_b INTEGER;
BEGIN
    -- Serialize mutations within a network.
    -- All callers should use transactions.
    PERFORM 1
    FROM dsu_state
    WHERE network_id = p_network_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown network %', p_network_id;
    END IF;

    v_root_a := dsu_find(p_network_id, p_first);
    v_root_b := dsu_find(p_network_id, p_second);

    IF v_root_a = v_root_b THEN
        RETURN FALSE;
    END IF;

    SELECT tree_rank, component_size
    INTO v_rank_a, v_size_a
    FROM dsu_node
    WHERE network_id = p_network_id
      AND node_id = v_root_a;

    SELECT tree_rank, component_size
    INTO v_rank_b, v_size_b
    FROM dsu_node
    WHERE network_id = p_network_id
      AND node_id = v_root_b;

    -- Attach lower-rank tree below higher-rank tree.
    IF v_rank_a < v_rank_b THEN
        UPDATE dsu_node
        SET parent_node = v_root_b,
            component_size = v_size_a + v_size_b
        WHERE network_id = p_network_id
          AND node_id = v_root_b;

    ELSE
        UPDATE dsu_node
        SET parent_node = v_root_a,
            component_size = v_size_a + v_size_b
        WHERE network_id = p_network_id
          AND node_id = v_root_a;

        IF v_rank_a = v_rank_b THEN
            UPDATE dsu_node
            SET tree_rank = tree_rank + 1
            WHERE network_id = p_network_id
              AND node_id = v_root_a;
        END IF;
    END IF;

    UPDATE dsu_state
    SET component_count = component_count - 1,
        updated_at = CURRENT_TIMESTAMP
    WHERE network_id = p_network_id;

    RETURN TRUE;
END;
$$;


-- ------------------------------------------------------------
-- CONNECTIVITY QUERY
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION dsu_connected(
    p_network_id INTEGER,
    p_first INTEGER,
    p_second INTEGER
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN dsu_find(p_network_id, p_first)
        = dsu_find(p_network_id, p_second);
END;
$$;


-- ------------------------------------------------------------
-- COMPONENT SIZE
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION dsu_component_size(
    p_network_id INTEGER,
    p_node_id INTEGER
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_root INTEGER;
    v_size INTEGER;
BEGIN
    v_root := dsu_find(p_network_id, p_node_id);

    SELECT component_size
    INTO v_size
    FROM dsu_node
    WHERE network_id = p_network_id
      AND node_id = v_root;

    RETURN v_size;
END;
$$;


-- ------------------------------------------------------------
-- CONNECTED COMPONENT VIEW
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW connected_component_members AS
SELECT
    n.network_id,
    n.node_id,
    n.node_name,
    d.parent_node AS immediate_parent,
    root.node_id AS representative_node,
    root.node_name AS representative_name,
    root.component_size,
    d.tree_rank
FROM network_node n
JOIN dsu_node d
    ON d.network_id = n.network_id
   AND d.node_id = n.node_id
JOIN network_node root
    ON root.network_id = d.network_id
   AND root.node_id = d.parent_node;


-- ------------------------------------------------------------
-- SAMPLE NETWORKS AND NODES
-- ------------------------------------------------------------

INSERT INTO network (network_name)
VALUES
    ('Enterprise Production Network'),
    ('Research Infrastructure')
ON CONFLICT (network_name) DO NOTHING;


INSERT INTO network_node (
    network_id,
    node_name,
    node_type
)
SELECT n.network_id, v.node_name, v.node_type
FROM network n
CROSS JOIN (
    VALUES
        ('SERVER-01', 'SERVER'),
        ('SERVER-02', 'SERVER'),
        ('ROUTER-01', 'ROUTER'),
        ('SWITCH-01', 'SWITCH'),
        ('DATABASE-01', 'DATABASE'),
        ('SERVER-03', 'SERVER'),
        ('SERVER-04', 'SERVER'),
        ('ROUTER-02', 'ROUTER')
) AS v(node_name, node_type)
WHERE n.network_name = 'Enterprise Production Network'
ON CONFLICT (network_id, node_name) DO NOTHING;


INSERT INTO network_node (
    network_id,
    node_name,
    node_type
)
SELECT n.network_id, v.node_name, v.node_type
FROM network n
CROSS JOIN (
    VALUES
        ('LAB-SERVER-01', 'SERVER'),
        ('LAB-SERVER-02', 'SERVER'),
        ('LAB-SWITCH-01', 'SWITCH')
) AS v(node_name, node_type)
WHERE n.network_name = 'Research Infrastructure'
ON CONFLICT (network_id, node_name) DO NOTHING;


-- ------------------------------------------------------------
-- CONNECTION WORKFLOW
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE connect_network_nodes(
    p_network_id INTEGER,
    p_first_name VARCHAR,
    p_second_name VARCHAR
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_first INTEGER;
    v_second INTEGER;
BEGIN
    SELECT node_id
    INTO v_first
    FROM network_node
    WHERE network_id = p_network_id
      AND node_name = p_first_name;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'First node does not exist: %', p_first_name;
    END IF;

    SELECT node_id
    INTO v_second
    FROM network_node
    WHERE network_id = p_network_id
      AND node_name = p_second_name;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Second node does not exist: %', p_second_name;
    END IF;

    IF v_first = v_second THEN
        RAISE EXCEPTION 'Self-connections are not allowed.';
    END IF;

    IF v_first > v_second THEN
        SELECT v_second, v_first
        INTO v_first, v_second;
    END IF;

    INSERT INTO network_edge (
        network_id,
        source_node,
        destination_node
    )
    VALUES (
        p_network_id,
        v_first,
        v_second
    );

    PERFORM dsu_union(
        p_network_id,
        v_first,
        v_second
    );
END;
$$;


-- ------------------------------------------------------------
-- SAMPLE CONNECTIONS
-- ------------------------------------------------------------

DO $$
DECLARE
    v_network INTEGER;
BEGIN
    SELECT network_id
    INTO v_network
    FROM network
    WHERE network_name = 'Enterprise Production Network';

    CALL connect_network_nodes(v_network, 'SERVER-01', 'SERVER-02');
    CALL connect_network_nodes(v_network, 'SERVER-02', 'ROUTER-01');
    CALL connect_network_nodes(v_network, 'SWITCH-01', 'DATABASE-01');
    CALL connect_network_nodes(v_network, 'SERVER-03', 'SERVER-04');
    CALL connect_network_nodes(v_network, 'SERVER-01', 'SERVER-03');

    -- SERVER-01 and SERVER-03 are now in the same component.
    -- This new edge connects two previously separate components.
    CALL connect_network_nodes(v_network, 'SERVER-04', 'SWITCH-01');
END;
$$;


-- ------------------------------------------------------------
-- RETRIEVAL: NETWORK COMPONENT COUNTS
-- ------------------------------------------------------------

SELECT
    n.network_name,
    s.component_count,
    COUNT(d.node_id) AS registered_nodes
FROM network n
JOIN dsu_state s
    ON s.network_id = n.network_id
LEFT JOIN dsu_node d
    ON d.network_id = n.network_id
GROUP BY n.network_id, n.network_name, s.component_count
ORDER BY n.network_name;


-- ------------------------------------------------------------
-- RETRIEVAL: COMPONENT MEMBERS
-- ------------------------------------------------------------

SELECT
    n.network_name,
    c.representative_name,
    ARRAY_AGG(c.node_name ORDER BY c.node_name) AS members,
    MAX(c.component_size) AS component_size
FROM connected_component_members c
JOIN network n
    ON n.network_id = c.network_id
GROUP BY n.network_name, c.representative_node, c.representative_name
ORDER BY n.network_name, c.representative_name;


-- ------------------------------------------------------------
-- CONNECTIVITY EVALUATION
-- ------------------------------------------------------------

SELECT
    n.network_name,
    dsu_connected(
        n.network_id,
        a.node_id,
        b.node_id
    ) AS are_connected
FROM network n
JOIN network_node a
    ON a.network_id = n.network_id
   AND a.node_name = 'SERVER-01'
JOIN network_node b
    ON b.network_id = n.network_id
   AND b.node_name = 'DATABASE-01'
WHERE n.network_name = 'Enterprise Production Network';


-- ------------------------------------------------------------
-- COMPONENT SIZE REPORT
-- ------------------------------------------------------------

SELECT
    n.network_name,
    node.node_name,
    dsu_component_size(n.network_id, node.node_id)
        AS connected_component_size
FROM network n
JOIN network_node node
    ON node.network_id = n.network_id
WHERE n.network_name = 'Enterprise Production Network'
  AND node.node_name = 'SERVER-01';


-- ------------------------------------------------------------
-- AGGREGATION: NETWORK CONNECTIVITY STATISTICS
-- ------------------------------------------------------------

SELECT
    n.network_name,
    COUNT(node.node_id) AS total_nodes,
    s.component_count,
    GREATEST(s.component_count - 1, 0)
        AS minimum_additional_connections,
    COUNT(node.node_id) - s.component_count
        AS successful_component_merges
FROM network n
JOIN dsu_state s
    ON s.network_id = n.network_id
LEFT JOIN network_node node
    ON node.network_id = n.network_id
GROUP BY n.network_id, n.network_name, s.component_count;


-- ------------------------------------------------------------
-- CTE: COMPONENT REPRESENTATIVE REPORT
-- ------------------------------------------------------------

WITH representatives AS (
    SELECT
        network_id,
        parent_node AS representative,
        COUNT(*) AS member_count,
        ARRAY_AGG(node_id ORDER BY node_id) AS member_ids
    FROM dsu_node
    GROUP BY network_id, parent_node
)
SELECT
    n.network_name,
    r.representative,
    r.member_count,
    r.member_ids
FROM representatives r
JOIN network n
    ON n.network_id = r.network_id
ORDER BY n.network_name, r.representative;


-- ------------------------------------------------------------
-- VALIDATION: COMPONENT COUNT AGAINST ROOT COUNT
-- ------------------------------------------------------------

SELECT
    n.network_name,
    s.component_count AS stored_components,
    COUNT(*) FILTER (
        WHERE d.node_id = d.parent_node
    ) AS actual_roots,
    s.component_count = COUNT(*) FILTER (
        WHERE d.node_id = d.parent_node
    ) AS component_count_valid
FROM network n
JOIN dsu_state s
    ON s.network_id = n.network_id
LEFT JOIN dsu_node d
    ON d.network_id = n.network_id
GROUP BY n.network_name, s.component_count;


-- ------------------------------------------------------------
-- FAILURE CASE: INVALID SELF-CONNECTION
-- Run separately to observe the constraint failure:
--
-- INSERT INTO network_edge(network_id, source_node, destination_node)
-- VALUES (1, 1, 1);
--
-- FAILURE CASE: UNKNOWN NODE
-- SELECT dsu_find(999999, 1);
--
-- These operations are expected to raise exceptions.
-- ------------------------------------------------------------


-- ------------------------------------------------------------
-- TRANSACTIONAL CONNECTION EXAMPLE
-- ------------------------------------------------------------

-- A failed connection operation rolls back its edge insertion,
-- DSU changes, and component-count updates together.

DO $$
DECLARE
    v_network INTEGER;
BEGIN
    SELECT network_id
    INTO v_network
    FROM network
    WHERE network_name = 'Research Infrastructure';

    BEGIN
        CALL connect_network_nodes(
            v_network,
            'LAB-SERVER-01',
            'LAB-SERVER-02'
        );

        CALL connect_network_nodes(
            v_network,
            'LAB-SERVER-02',
            'UNKNOWN-NODE'
        );

    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Connection batch rolled back: %', SQLERRM;
    END;
END;
$$;


-- ------------------------------------------------------------
-- POSTGRESQL CONCURRENCY AND INTEGRITY NOTES
-- ------------------------------------------------------------
-- dsu_union locks the network's state row before modifying its
-- parent relationships and component count.
--
-- Production callers should:
-- 1. Use one transaction for edge insertion and union.
-- 2. Avoid direct writes to dsu_node and dsu_state.
-- 3. Use a consistent locking order for network operations.
-- 4. Restrict function execution and table modification privileges.
-- 5. Validate DSU state after administrative node deletion.
--
-- Deleting a node requires rebuilding its network's DSU state.
-- A standard DSU does not support arbitrary edge deletion.
--
-- PostgreSQL's default transaction isolation and row locks must
-- be considered when designing concurrent network modifications.
-- ------------------------------------------------------------

COMMIT;
