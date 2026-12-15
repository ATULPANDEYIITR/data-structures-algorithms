/*
===============================================================================
TREE DYNAMIC PROGRAMMING - POSTGRESQL 18 COMPATIBLE
===============================================================================

Calculates:
1. Subtree sums rooted at node 1.
2. Maximum-weight independent set.
3. Tree diameter in edges.
4. Sum of distances from each node to all other nodes.

The script is self-contained and runnable in PostgreSQL.

INPUT CONFIGURATION:
Modify the INSERT statements in tree_node and tree_edge to use another tree.

Node identifiers must be integers from 1 to N.
Exactly N-1 valid edges must connect all nodes.
===============================================================================
*/

DROP TABLE IF EXISTS tree_result;
DROP TABLE IF EXISTS tree_distance_result;
DROP TABLE IF EXISTS tree_dp;
DROP TABLE IF EXISTS tree_traversal;
DROP TABLE IF EXISTS tree_edge;
DROP TABLE IF EXISTS tree_node;

-- ============================================================================
-- 1. Input tables
-- ============================================================================

CREATE TEMP TABLE tree_node (
    node_id INTEGER PRIMARY KEY,
    node_weight BIGINT NOT NULL
);

CREATE TEMP TABLE tree_edge (
    u INTEGER NOT NULL,
    v INTEGER NOT NULL,
    PRIMARY KEY (u, v),
    CHECK (u <> v)
);

-- Sample tree:
--
--              1
--            /   \
--           2     3
--          / \   / \
--         4   5 6   7
--
-- Weights: 3, 2, 1, 10, 1, 3, 2

INSERT INTO tree_node (node_id, node_weight) VALUES
(1, 3),
(2, 2),
(3, 1),
(4, 10),
(5, 1),
(6, 3),
(7, 2);

INSERT INTO tree_edge (u, v) VALUES
(1, 2),
(1, 3),
(2, 4),
(2, 5),
(3, 6),
(3, 7);

-- ============================================================================
-- 2. Validate input
-- ============================================================================

DO $$
DECLARE
    node_count BIGINT;
    edge_count BIGINT;
    min_id INTEGER;
    max_id INTEGER;
BEGIN
    SELECT COUNT(*), MIN(node_id), MAX(node_id)
    INTO node_count, min_id, max_id
    FROM tree_node;

    SELECT COUNT(*) INTO edge_count
    FROM tree_edge;

    IF node_count < 1 THEN
        RAISE EXCEPTION 'Tree must contain at least one node.';
    END IF;

    IF min_id <> 1 OR max_id <> node_count THEN
        RAISE EXCEPTION 'Node identifiers must be consecutive from 1 to N.';
    END IF;

    IF edge_count <> node_count - 1 THEN
        RAISE EXCEPTION
            'A tree must contain exactly N-1 edges. Found % edges.',
            edge_count;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM tree_edge e
        LEFT JOIN tree_node a ON a.node_id = e.u
        LEFT JOIN tree_node b ON b.node_id = e.v
        WHERE a.node_id IS NULL OR b.node_id IS NULL
    ) THEN
        RAISE EXCEPTION 'An edge references a nonexistent node.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM tree_edge
        GROUP BY LEAST(u, v), GREATEST(u, v)
        HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION 'Duplicate undirected edges are not allowed.';
    END IF;
END;
$$;

-- ============================================================================
-- 3. Build rooted traversal using a recursive CTE
-- ============================================================================

CREATE TEMP TABLE tree_traversal AS
WITH RECURSIVE walk AS (
    SELECT
        1::INTEGER AS node_id,
        NULL::INTEGER AS parent_id,
        0::INTEGER AS depth,
        ARRAY[1]::INTEGER[] AS visited

    UNION ALL

    SELECT
        a.neighbor,
        w.node_id,
        w.depth + 1,
        w.visited || a.neighbor
    FROM walk w
    CROSS JOIN LATERAL (
        SELECT e.v AS neighbor
        FROM tree_edge e
        WHERE e.u = w.node_id

        UNION ALL

        SELECT e.u AS neighbor
        FROM tree_edge e
        WHERE e.v = w.node_id
    ) a
    WHERE NOT (a.neighbor = ANY(w.visited))
)
SELECT
    node_id,
    parent_id,
    depth
FROM walk;

ALTER TABLE tree_traversal
ADD PRIMARY KEY (node_id);

CREATE INDEX idx_tree_traversal_parent
ON tree_traversal(parent_id);

DO $$
DECLARE
    total_nodes BIGINT;
    visited_nodes BIGINT;
BEGIN
    SELECT COUNT(*) INTO total_nodes
    FROM tree_node;

    SELECT COUNT(*) INTO visited_nodes
    FROM tree_traversal;

    IF visited_nodes <> total_nodes THEN
        RAISE EXCEPTION 'Input graph is disconnected.';
    END IF;
END;
$$;

-- ============================================================================
-- 4. Initialize DP storage
-- ============================================================================

CREATE TEMP TABLE tree_dp (
    node_id INTEGER PRIMARY KEY,
    subtree_sum BIGINT NOT NULL,
    subtree_size BIGINT NOT NULL,
    dp_take NUMERIC NOT NULL,
    dp_skip NUMERIC NOT NULL
);

INSERT INTO tree_dp (
    node_id,
    subtree_sum,
    subtree_size,
    dp_take,
    dp_skip
)
SELECT
    node_id,
    node_weight,
    1,
    node_weight::NUMERIC,
    0::NUMERIC
FROM tree_node;

-- ============================================================================
-- 5. Bottom-up tree DP
--
-- dp_take[u] = weight[u] + SUM(dp_skip[child])
-- dp_skip[u] = SUM(GREATEST(dp_take[child], dp_skip[child]))
--
-- subtree_sum[u] = weight[u] + SUM(subtree_sum[child])
-- ============================================================================

DO $$
DECLARE
    current_node RECORD;
BEGIN
    FOR current_node IN
        SELECT node_id
        FROM tree_traversal
        ORDER BY depth DESC, node_id DESC
    LOOP

        UPDATE tree_dp d
        SET
            subtree_sum = d.subtree_sum + COALESCE((
                SELECT SUM(child.subtree_sum)
                FROM tree_traversal t
                JOIN tree_dp child
                    ON child.node_id = t.node_id
                WHERE t.parent_id = current_node.node_id
            ), 0),

            subtree_size = d.subtree_size + COALESCE((
                SELECT SUM(child.subtree_size)
                FROM tree_traversal t
                JOIN tree_dp child
                    ON child.node_id = t.node_id
                WHERE t.parent_id = current_node.node_id
            ), 0),

            dp_take = d.dp_take + COALESCE((
                SELECT SUM(child.dp_skip)
                FROM tree_traversal t
                JOIN tree_dp child
                    ON child.node_id = t.node_id
                WHERE t.parent_id = current_node.node_id
            ), 0),

            dp_skip = d.dp_skip + COALESCE((
                SELECT SUM(
                    GREATEST(child.dp_take, child.dp_skip)
                )
                FROM tree_traversal t
                JOIN tree_dp child
                    ON child.node_id = t.node_id
                WHERE t.parent_id = current_node.node_id
            ), 0)

        WHERE d.node_id = current_node.node_id;

    END LOOP;
END;
$$;

-- ============================================================================
-- 6. Rerooting DP
--
-- distance_sum[1] = SUM(depth[u])
--
-- distance_sum[child] =
--     distance_sum[parent] + N - 2 * subtree_size[child]
-- ============================================================================

CREATE TEMP TABLE tree_distance_result (
    node_id INTEGER PRIMARY KEY,
    distance_sum BIGINT NOT NULL
);

INSERT INTO tree_distance_result (node_id, distance_sum)
SELECT
    node_id,
    0
FROM tree_node;

UPDATE tree_distance_result
SET distance_sum = (
    SELECT SUM(depth)::BIGINT
    FROM tree_traversal
)
WHERE node_id = 1;

DO $$
DECLARE
    current_node RECORD;
    total_nodes BIGINT;
    parent_distance BIGINT;
    child_size BIGINT;
    calculated_distance BIGINT;
BEGIN
    SELECT COUNT(*) INTO total_nodes
    FROM tree_node;

    FOR current_node IN
        SELECT node_id, parent_id
        FROM tree_traversal
        WHERE parent_id IS NOT NULL
        ORDER BY depth ASC, node_id ASC
    LOOP

        SELECT distance_sum
        INTO parent_distance
        FROM tree_distance_result
        WHERE node_id = current_node.parent_id;

        SELECT subtree_size
        INTO child_size
        FROM tree_dp
        WHERE node_id = current_node.node_id;

        calculated_distance :=
            parent_distance + total_nodes - 2 * child_size;

        UPDATE tree_distance_result
        SET distance_sum = calculated_distance
        WHERE node_id = current_node.node_id;

    END LOOP;
END;
$$;

-- ============================================================================
-- 7. Calculate tree diameter using two recursive traversals
-- ============================================================================

DO $$
DECLARE
    first_endpoint INTEGER;
    second_endpoint INTEGER;
    diameter_edges INTEGER;
BEGIN

    WITH RECURSIVE walk AS (
        SELECT
            1::INTEGER AS node_id,
            0::INTEGER AS depth,
            ARRAY[1]::INTEGER[] AS visited

        UNION ALL

        SELECT
            a.neighbor,
            w.depth + 1,
            w.visited || a.neighbor
        FROM walk w
        CROSS JOIN LATERAL (
            SELECT e.v AS neighbor
            FROM tree_edge e
            WHERE e.u = w.node_id

            UNION ALL

            SELECT e.u AS neighbor
            FROM tree_edge e
            WHERE e.v = w.node_id
        ) a
        WHERE NOT (a.neighbor = ANY(w.visited))
    )
    SELECT node_id
    INTO first_endpoint
    FROM walk
    ORDER BY depth DESC, node_id ASC
    LIMIT 1;

    WITH RECURSIVE walk AS (
        SELECT
            first_endpoint AS node_id,
            0::INTEGER AS depth,
            ARRAY[first_endpoint]::INTEGER[] AS visited

        UNION ALL

        SELECT
            a.neighbor,
            w.depth + 1,
            w.visited || a.neighbor
        FROM walk w
        CROSS JOIN LATERAL (
            SELECT e.v AS neighbor
            FROM tree_edge e
            WHERE e.u = w.node_id

            UNION ALL

            SELECT e.u AS neighbor
            FROM tree_edge e
            WHERE e.v = w.node_id
        ) a
        WHERE NOT (a.neighbor = ANY(w.visited))
    )
    SELECT
        node_id,
        depth
    INTO second_endpoint, diameter_edges
    FROM walk
    ORDER BY depth DESC, node_id ASC
    LIMIT 1;

    CREATE TEMP TABLE tree_result (
        metric TEXT PRIMARY KEY,
        result_value NUMERIC NOT NULL
    );

    INSERT INTO tree_result VALUES (
        'maximum_weight_independent_set',
        (
            SELECT GREATEST(dp_take, dp_skip)
            FROM tree_dp
            WHERE node_id = 1
        )
    );

    INSERT INTO tree_result VALUES (
        'tree_diameter_edges',
        diameter_edges
    );

END;
$$;

-- ============================================================================
-- 8. Final results
-- ============================================================================

SELECT
    t.node_id,
    n.node_weight,
    t.parent_id,
    t.depth,
    d.subtree_size,
    d.subtree_sum,
    d.dp_take,
    d.dp_skip,
    r.distance_sum
FROM tree_traversal t
JOIN tree_node n USING (node_id)
JOIN tree_dp d USING (node_id)
JOIN tree_distance_result r USING (node_id)
ORDER BY t.node_id;

SELECT
    metric,
    result_value
FROM tree_result
ORDER BY metric;
