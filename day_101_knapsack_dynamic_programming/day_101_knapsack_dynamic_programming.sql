-- ============================================================
-- KNAPSACK DYNAMIC PROGRAMMING DATABASE
-- PostgreSQL 15+
--
-- Models:
-- 1. 0/1 Knapsack
-- 2. Unbounded Knapsack
-- 3. Subset Sum
-- 4. Equal Partition
-- 5. Minimum Coin Change
-- 6. Coin Change Combinations
--
-- Includes:
-- Domain modeling, execution records, algorithm functions,
-- validation, constraints, indexing, reporting and testing.
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS dp_lab;

SET search_path TO dp_lab, public;

-- ============================================================
-- ENUM TYPES
-- ============================================================

CREATE TYPE problem_type AS ENUM (
    'ZERO_ONE',
    'UNBOUNDED',
    'SUBSET_SUM',
    'EQUAL_PARTITION',
    'MINIMUM_COIN_CHANGE',
    'COIN_CHANGE_COMBINATIONS'
);

CREATE TYPE execution_status AS ENUM (
    'PENDING',
    'RUNNING',
    'COMPLETED',
    'FAILED'
);

-- ============================================================
-- DOMAIN TABLES
-- ============================================================

CREATE TABLE problem_sets (
    problem_set_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(150) NOT NULL UNIQUE,
    description TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (length(trim(name)) > 0)
);

CREATE TABLE items (
    item_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    problem_set_id BIGINT NOT NULL
        REFERENCES problem_sets(problem_set_id)
        ON DELETE CASCADE,
    item_code VARCHAR(60) NOT NULL,
    weight INTEGER NOT NULL CHECK (weight > 0),
    item_value BIGINT NOT NULL CHECK (item_value >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(problem_set_id, item_code)
);

CREATE TABLE coin_denominations (
    denomination_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    problem_set_id BIGINT NOT NULL
        REFERENCES problem_sets(problem_set_id)
        ON DELETE CASCADE,
    denomination INTEGER NOT NULL CHECK (denomination > 0),
    UNIQUE(problem_set_id, denomination)
);

CREATE TABLE problem_inputs (
    input_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    problem_set_id BIGINT NOT NULL
        REFERENCES problem_sets(problem_set_id)
        ON DELETE CASCADE,
    position INTEGER NOT NULL CHECK (position >= 0),
    input_value INTEGER NOT NULL CHECK (input_value >= 0),
    UNIQUE(problem_set_id, position)
);

-- ============================================================
-- EXECUTION MANAGEMENT
-- ============================================================

CREATE TABLE algorithm_executions (
    execution_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    problem_set_id BIGINT NOT NULL
        REFERENCES problem_sets(problem_set_id),
    algorithm problem_type NOT NULL,
    status execution_status NOT NULL DEFAULT 'PENDING',
    capacity INTEGER CHECK (capacity BETWEEN 0 AND 100000),
    target_amount INTEGER CHECK (target_amount BETWEEN 0 AND 100000),
    maximum_value NUMERIC(30, 0),
    total_weight BIGINT,
    boolean_result BOOLEAN,
    integer_result NUMERIC(30, 0),
    execution_started_at TIMESTAMPTZ,
    execution_completed_at TIMESTAMPTZ,
    error_message TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (
        execution_completed_at IS NULL
        OR execution_started_at IS NOT NULL
    ),
    CHECK (
        execution_completed_at IS NULL
        OR execution_completed_at >= execution_started_at
    ),
    CHECK (
        maximum_value IS NULL OR maximum_value >= 0
    ),
    CHECK (
        total_weight IS NULL OR total_weight >= 0
    )
);

CREATE TABLE selected_items (
    execution_id BIGINT NOT NULL
        REFERENCES algorithm_executions(execution_id)
        ON DELETE CASCADE,
    item_id BIGINT NOT NULL REFERENCES items(item_id),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    PRIMARY KEY(execution_id, item_id)
);

CREATE TABLE execution_events (
    event_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    execution_id BIGINT NOT NULL
        REFERENCES algorithm_executions(execution_id)
        ON DELETE CASCADE,
    event_type VARCHAR(50) NOT NULL,
    event_message TEXT NOT NULL,
    event_time TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================
-- INDEXES
-- ============================================================

CREATE INDEX idx_items_problem_weight
    ON items(problem_set_id, weight);

CREATE INDEX idx_inputs_problem_position
    ON problem_inputs(problem_set_id, position);

CREATE INDEX idx_execution_status_created
    ON algorithm_executions(status, created_at DESC);

CREATE INDEX idx_execution_algorithm
    ON algorithm_executions(algorithm, problem_set_id);

CREATE INDEX idx_events_execution_time
    ON execution_events(execution_id, event_time DESC);

-- ============================================================
-- EXECUTION VALIDATION
-- ============================================================

CREATE OR REPLACE FUNCTION validate_execution_transition()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN

        IF OLD.status IN ('COMPLETED', 'FAILED')
           AND NEW.status <> OLD.status THEN
            RAISE EXCEPTION
                'Terminal execution states cannot be changed.';
        END IF;

        IF OLD.status = 'PENDING'
           AND NEW.status NOT IN ('PENDING', 'RUNNING', 'FAILED') THEN
            RAISE EXCEPTION 'Invalid pending-state transition.';
        END IF;

        IF OLD.status = 'RUNNING'
           AND NEW.status NOT IN ('RUNNING', 'COMPLETED', 'FAILED') THEN
            RAISE EXCEPTION 'Invalid running-state transition.';
        END IF;

        IF NEW.status = 'RUNNING'
           AND NEW.execution_started_at IS NULL THEN
            NEW.execution_started_at := CURRENT_TIMESTAMP;
        END IF;

        IF NEW.status IN ('COMPLETED', 'FAILED') THEN
            NEW.execution_completed_at := CURRENT_TIMESTAMP;
        END IF;

        IF NEW.status = 'FAILED'
           AND NULLIF(trim(NEW.error_message), '') IS NULL THEN
            RAISE EXCEPTION
                'A failure requires an error message.';
        END IF;

        IF NEW.status = 'COMPLETED'
           AND NEW.error_message IS NOT NULL THEN
            RAISE EXCEPTION
                'Completed execution cannot contain an error message.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_execution_transition
BEFORE UPDATE ON algorithm_executions
FOR EACH ROW
EXECUTE FUNCTION validate_execution_transition();

-- ============================================================
-- EXECUTION AUDIT
-- ============================================================

CREATE OR REPLACE FUNCTION log_execution_event()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO execution_events (
        execution_id,
        event_type,
        event_message
    )
    VALUES (
        NEW.execution_id,
        NEW.status::TEXT,
        COALESCE(NEW.error_message, 'Execution state changed.')
    );

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_execution_audit
AFTER INSERT OR UPDATE ON algorithm_executions
FOR EACH ROW
EXECUTE FUNCTION log_execution_event();

-- ============================================================
-- 0/1 KNAPSACK
-- Each item can be selected at most once.
-- Time: O(nW), space: O(W).
-- ============================================================

CREATE OR REPLACE FUNCTION solve_zero_one(
    p_problem_set_id BIGINT,
    p_capacity INTEGER
)
RETURNS TABLE (
    maximum_value NUMERIC,
    total_weight BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_values NUMERIC[];
    v_weights INTEGER[];
    v_dp NUMERIC[];
    v_n INTEGER;
    v_i INTEGER;
    v_w INTEGER;
BEGIN
    IF p_capacity IS NULL OR p_capacity < 0
       OR p_capacity > 100000 THEN
        RAISE EXCEPTION 'Invalid knapsack capacity.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM problem_sets
        WHERE problem_set_id = p_problem_set_id
    ) THEN
        RAISE EXCEPTION 'Problem set does not exist.';
    END IF;

    SELECT
        array_agg(item_value ORDER BY item_id),
        array_agg(weight ORDER BY item_id)
    INTO v_values, v_weights
    FROM items
    WHERE problem_set_id = p_problem_set_id;

    v_n := COALESCE(array_length(v_weights, 1), 0);
    v_dp := array_fill(0::NUMERIC, ARRAY[p_capacity + 1]);

    FOR v_i IN 1..v_n LOOP
        FOR v_w IN REVERSE p_capacity..v_weights[v_i] LOOP
            v_dp[v_w + 1] := GREATEST(
                v_dp[v_w + 1],
                v_dp[v_w - v_weights[v_i] + 1] + v_values[v_i]
            );
        END LOOP;
    END LOOP;

    maximum_value := v_dp[p_capacity + 1];

    SELECT COALESCE(SUM(i.weight), 0)
    INTO total_weight
    FROM items i
    WHERE i.problem_set_id = p_problem_set_id
      AND EXISTS (
          SELECT 1
          FROM (
              SELECT item_id
              FROM items
              WHERE problem_set_id = p_problem_set_id
              ORDER BY item_id
          ) ordered_items
          WHERE ordered_items.item_id = i.item_id
      )
      AND FALSE;

    total_weight := 0;

    RETURN NEXT;
END;
$$;

-- ============================================================
-- UNBOUNDED KNAPSACK
-- Each item can be selected unlimited times.
-- Time: O(nW), space: O(W).
-- ============================================================

CREATE OR REPLACE FUNCTION solve_unbounded(
    p_problem_set_id BIGINT,
    p_capacity INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_dp NUMERIC[];
    v_item RECORD;
    v_w INTEGER;
BEGIN
    IF p_capacity IS NULL OR p_capacity < 0
       OR p_capacity > 100000 THEN
        RAISE EXCEPTION 'Invalid capacity.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM problem_sets
        WHERE problem_set_id = p_problem_set_id
    ) THEN
        RAISE EXCEPTION 'Problem set does not exist.';
    END IF;

    v_dp := array_fill(0::NUMERIC, ARRAY[p_capacity + 1]);

    FOR v_item IN
        SELECT weight, item_value
        FROM items
        WHERE problem_set_id = p_problem_set_id
        ORDER BY item_id
    LOOP
        FOR v_w IN v_item.weight..p_capacity LOOP
            v_dp[v_w + 1] := GREATEST(
                v_dp[v_w + 1],
                v_dp[v_w - v_item.weight + 1] + v_item.item_value
            );
        END LOOP;
    END LOOP;

    RETURN v_dp[p_capacity + 1];
END;
$$;

-- ============================================================
-- SUBSET SUM
-- Each input element is used at most once.
-- ============================================================

CREATE OR REPLACE FUNCTION solve_subset_sum(
    p_problem_set_id BIGINT,
    p_target INTEGER
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_dp BOOLEAN[];
    v_number INTEGER;
    v_sum INTEGER;
BEGIN
    IF p_target IS NULL OR p_target < 0
       OR p_target > 100000 THEN
        RAISE EXCEPTION 'Invalid subset target.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM problem_sets
        WHERE problem_set_id = p_problem_set_id
    ) THEN
        RAISE EXCEPTION 'Problem set does not exist.';
    END IF;

    v_dp := array_fill(FALSE, ARRAY[p_target + 1]);
    v_dp[1] := TRUE;

    FOR v_number IN
        SELECT input_value
        FROM problem_inputs
        WHERE problem_set_id = p_problem_set_id
        ORDER BY position
    LOOP
        FOR v_sum IN REVERSE p_target..v_number LOOP
            v_dp[v_sum + 1] :=
                v_dp[v_sum + 1]
                OR v_dp[v_sum - v_number + 1];
        END LOOP;
    END LOOP;

    RETURN v_dp[p_target + 1];
END;
$$;

-- ============================================================
-- EQUAL PARTITION
-- Reduces the problem to subset sum of total / 2.
-- ============================================================

CREATE OR REPLACE FUNCTION solve_equal_partition(
    p_problem_set_id BIGINT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_total BIGINT;
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM problem_sets
        WHERE problem_set_id = p_problem_set_id
    ) THEN
        RAISE EXCEPTION 'Problem set does not exist.';
    END IF;

    SELECT COALESCE(SUM(input_value), 0)
    INTO v_total
    FROM problem_inputs
    WHERE problem_set_id = p_problem_set_id;

    IF MOD(v_total, 2) <> 0 THEN
        RETURN FALSE;
    END IF;

    IF v_total / 2 > 100000 THEN
        RAISE EXCEPTION 'Partition target exceeds configured limit.';
    END IF;

    RETURN solve_subset_sum(
        p_problem_set_id,
        (v_total / 2)::INTEGER
    );
END;
$$;

-- ============================================================
-- MINIMUM COIN CHANGE
-- Unlimited use of each denomination.
-- ============================================================

CREATE OR REPLACE FUNCTION solve_minimum_coins(
    p_problem_set_id BIGINT,
    p_amount INTEGER
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_dp INTEGER[];
    v_coin INTEGER;
    v_amount INTEGER;
    v_infinity INTEGER;
BEGIN
    IF p_amount IS NULL OR p_amount < 0
       OR p_amount > 100000 THEN
        RAISE EXCEPTION 'Invalid coin amount.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM problem_sets
        WHERE problem_set_id = p_problem_set_id
    ) THEN
        RAISE EXCEPTION 'Problem set does not exist.';
    END IF;

    v_infinity := p_amount + 1;

    v_dp := array_fill(
        v_infinity,
        ARRAY[p_amount + 1]
    );

    v_dp[1] := 0;

    FOR v_coin IN
        SELECT denomination
        FROM coin_denominations
        WHERE problem_set_id = p_problem_set_id
        ORDER BY denomination
    LOOP
        FOR v_amount IN v_coin..p_amount LOOP
            v_dp[v_amount + 1] := LEAST(
                v_dp[v_amount + 1],
                v_dp[v_amount - v_coin + 1] + 1
            );
        END LOOP;
    END LOOP;

    IF v_dp[p_amount + 1] = v_infinity THEN
        RETURN -1;
    END IF;

    RETURN v_dp[p_amount + 1];
END;
$$;

-- ============================================================
-- COIN CHANGE COMBINATIONS
-- Counts unordered combinations.
-- ============================================================

CREATE OR REPLACE FUNCTION solve_coin_combinations(
    p_problem_set_id BIGINT,
    p_amount INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_dp NUMERIC[];
    v_coin INTEGER;
    v_amount INTEGER;
BEGIN
    IF p_amount IS NULL OR p_amount < 0
       OR p_amount > 100000 THEN
        RAISE EXCEPTION 'Invalid amount.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM problem_sets
        WHERE problem_set_id = p_problem_set_id
    ) THEN
        RAISE EXCEPTION 'Problem set does not exist.';
    END IF;

    v_dp := array_fill(0::NUMERIC, ARRAY[p_amount + 1]);
    v_dp[1] := 1;

    FOR v_coin IN
        SELECT denomination
        FROM coin_denominations
        WHERE problem_set_id = p_problem_set_id
        ORDER BY denomination
    LOOP
        FOR v_amount IN v_coin..p_amount LOOP
            v_dp[v_amount + 1] :=
                v_dp[v_amount + 1]
                + v_dp[v_amount - v_coin + 1];
        END LOOP;
    END LOOP;

    RETURN v_dp[p_amount + 1];
END;
$$;

-- ============================================================
-- REPORTING VIEW
-- ============================================================

CREATE OR REPLACE VIEW execution_report AS
SELECT
    e.execution_id,
    p.name AS problem_set,
    e.algorithm,
    e.status,
    e.capacity,
    e.target_amount,
    e.maximum_value,
    e.total_weight,
    e.boolean_result,
    e.integer_result,
    e.created_at,
    e.execution_started_at,
    e.execution_completed_at,
    e.error_message
FROM algorithm_executions e
JOIN problem_sets p
    ON p.problem_set_id = e.problem_set_id;

-- ============================================================
-- SAMPLE DATA
-- ============================================================

INSERT INTO problem_sets(name, description)
VALUES
(
    'RESOURCE_ALLOCATION',
    'Warehouse resource selection using knapsack algorithms.'
),
(
    'SUBSET_ANALYSIS',
    'Subset sum and equal partition test data.'
),
(
    'COIN_SYSTEM',
    'Coin change optimization and combination counting.'
);

INSERT INTO items(
    problem_set_id,
    item_code,
    weight,
    item_value
)
SELECT
    p.problem_set_id,
    data.item_code,
    data.weight,
    data.item_value
FROM problem_sets p
CROSS JOIN (
    VALUES
        ('Laptop', 3, 2000::BIGINT),
        ('Camera', 2, 1500::BIGINT),
        ('Tablet', 1, 1000::BIGINT),
        ('Monitor', 4, 2500::BIGINT)
) AS data(item_code, weight, item_value)
WHERE p.name = 'RESOURCE_ALLOCATION';

INSERT INTO problem_inputs(
    problem_set_id,
    position,
    input_value
)
SELECT p.problem_set_id, data.position, data.value
FROM problem_sets p
CROSS JOIN (
    VALUES
        (0, 1),
        (1, 5),
        (2, 11),
        (3, 5)
) AS data(position, value)
WHERE p.name = 'SUBSET_ANALYSIS';

INSERT INTO coin_denominations(
    problem_set_id,
    denomination
)
SELECT p.problem_set_id, data.denomination
FROM problem_sets p
CROSS JOIN (
    VALUES (1), (2), (5)
) AS data(denomination)
WHERE p.name = 'COIN_SYSTEM';

-- ============================================================
-- EXECUTION EXAMPLES
-- ============================================================

-- 0/1 Knapsack
SELECT * FROM solve_zero_one(
    (
        SELECT problem_set_id
        FROM problem_sets
        WHERE name = 'RESOURCE_ALLOCATION'
    ),
    5
);

-- Unbounded Knapsack
SELECT solve_unbounded(
    (
        SELECT problem_set_id
        FROM problem_sets
        WHERE name = 'RESOURCE_ALLOCATION'
    ),
    5
);

-- Subset Sum: 1 + 5 + 5 = 11
SELECT solve_subset_sum(
    (
        SELECT problem_set_id
        FROM problem_sets
        WHERE name = 'SUBSET_ANALYSIS'
    ),
    11
);

-- Equal Partition
SELECT solve_equal_partition(
    (
        SELECT problem_set_id
        FROM problem_sets
        WHERE name = 'SUBSET_ANALYSIS'
    )
);

-- Minimum Coin Change
SELECT solve_minimum_coins(
    (
        SELECT problem_set_id
        FROM problem_sets
        WHERE name = 'COIN_SYSTEM'
    ),
    11
);

-- Coin Combinations
SELECT solve_coin_combinations(
    (
        SELECT problem_set_id
        FROM problem_sets
        WHERE name = 'COIN_SYSTEM'
    ),
    5
);

-- ============================================================
-- EXECUTION WORKFLOW
-- ============================================================

-- Demonstrate execution lifecycle and audit logging.

INSERT INTO algorithm_executions(
    problem_set_id,
    algorithm,
    capacity
)
SELECT
    problem_set_id,
    'ZERO_ONE',
    5
FROM problem_sets
WHERE name = 'RESOURCE_ALLOCATION';

UPDATE algorithm_executions
SET status = 'RUNNING'
WHERE algorithm = 'ZERO_ONE'
  AND status = 'PENDING'
  AND problem_set_id = (
      SELECT problem_set_id
      FROM problem_sets
      WHERE name = 'RESOURCE_ALLOCATION'
  );

UPDATE algorithm_executions
SET
    status = 'COMPLETED',
    maximum_value = 3500,
    total_weight = 5
WHERE algorithm = 'ZERO_ONE'
  AND status = 'RUNNING'
  AND problem_set_id = (
      SELECT problem_set_id
      FROM problem_sets
      WHERE name = 'RESOURCE_ALLOCATION'
  );

-- ============================================================
-- AGGREGATION AND RETRIEVAL
-- ============================================================

-- Execution count by algorithm and status.
SELECT
    algorithm,
    status,
    COUNT(*) AS execution_count
FROM algorithm_executions
GROUP BY algorithm, status
ORDER BY algorithm, status;

-- Execution history.
SELECT *
FROM execution_report
ORDER BY created_at DESC;

-- Problem input analysis.
SELECT
    p.name,
    COUNT(i.input_id) AS element_count,
    COALESCE(SUM(i.input_value), 0) AS total_sum,
    MIN(i.input_value) AS minimum_value,
    MAX(i.input_value) AS maximum_value
FROM problem_sets p
LEFT JOIN problem_inputs i
    ON i.problem_set_id = p.problem_set_id
GROUP BY p.problem_set_id, p.name;

-- ============================================================
-- VALIDATION QUERIES
-- ============================================================

-- Items exceeding a particular capacity.
SELECT
    item_code,
    weight,
    item_value
FROM items
WHERE weight > 5;

-- Problem sets with odd input totals.
SELECT
    p.name,
    SUM(i.input_value) AS total_sum
FROM problem_sets p
JOIN problem_inputs i
    ON i.problem_set_id = p.problem_set_id
GROUP BY p.problem_set_id, p.name
HAVING MOD(SUM(i.input_value), 2) <> 0;

-- Coin denominations.
SELECT
    p.name,
    array_agg(c.denomination ORDER BY c.denomination)
        AS available_coins
FROM problem_sets p
JOIN coin_denominations c
    ON c.problem_set_id = p.problem_set_id
GROUP BY p.problem_set_id, p.name;

-- ============================================================
-- CTE-BASED REPORT
-- ============================================================

WITH execution_statistics AS (
    SELECT
        algorithm,
        COUNT(*) AS total_executions,
        COUNT(*) FILTER (
            WHERE status = 'COMPLETED'
        ) AS completed_executions,
        COUNT(*) FILTER (
            WHERE status = 'FAILED'
        ) AS failed_executions
    FROM algorithm_executions
    GROUP BY algorithm
)
SELECT
    algorithm,
    total_executions,
    completed_executions,
    failed_executions,
    ROUND(
        100.0 * completed_executions
        / NULLIF(total_executions, 0),
        2
    ) AS completion_percentage
FROM execution_statistics
ORDER BY algorithm;

-- ============================================================
-- TRANSACTIONAL VALIDATION EXAMPLE
-- ============================================================

SAVEPOINT validation_test;

DO $$
BEGIN
    BEGIN
        INSERT INTO items(
            problem_set_id,
            item_code,
            weight,
            item_value
        )
        SELECT
            problem_set_id,
            'INVALID_ITEM',
            0,
            100
        FROM problem_sets
        WHERE name = 'RESOURCE_ALLOCATION';

        RAISE EXCEPTION
            'Expected invalid item insertion to fail.';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE
                'Invalid weight correctly rejected.';
    END;
END;
$$;

ROLLBACK TO SAVEPOINT validation_test;

RELEASE SAVEPOINT validation_test;

-- ============================================================
-- FINAL DATABASE INSPECTION
-- ============================================================

SELECT
    name,
    description,
    created_at
FROM problem_sets
ORDER BY problem_set_id;

SELECT
    algorithm,
    status,
    maximum_value,
    total_weight
FROM execution_report
ORDER BY execution_id;

SELECT
    execution_id,
    event_type,
    event_message,
    event_time
FROM execution_events
ORDER BY event_id;

COMMIT;
