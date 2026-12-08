
-- PostgreSQL 15+
-- One-Dimensional Dynamic Programming Laboratory
-- Algorithms: Fibonacci, Climbing Stairs, House Robber,
-- Maximum Non-Adjacent Sum, Minimum Coins and Rod Cutting.

BEGIN;

CREATE SCHEMA IF NOT EXISTS dp_lab;
SET search_path TO dp_lab, public;

-- ============================================================
-- 1. DATABASE TABLES
-- ============================================================

CREATE TABLE IF NOT EXISTS algorithm_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    algorithm_name VARCHAR(40) NOT NULL,
    input_data JSONB NOT NULL,
    result_value NUMERIC(1000, 0),
    execution_status VARCHAR(15) NOT NULL DEFAULT 'PENDING',
    error_message TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,

    CONSTRAINT valid_algorithm CHECK (
        algorithm_name IN (
            'FIBONACCI',
            'STAIRS',
            'HOUSE_ROBBER',
            'NON_ADJACENT_SUM',
            'MINIMUM_COINS',
            'ROD_CUTTING'
        )
    ),

    CONSTRAINT valid_run_status CHECK (
        execution_status IN ('PENDING', 'COMPLETED', 'FAILED')
    ),

    CONSTRAINT valid_completion CHECK (
        (execution_status = 'COMPLETED' AND result_value IS NOT NULL)
        OR execution_status <> 'COMPLETED'
    )
);

CREATE INDEX IF NOT EXISTS idx_runs_algorithm_date
ON algorithm_runs (algorithm_name, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_runs_status
ON algorithm_runs (execution_status, created_at DESC);

CREATE TABLE IF NOT EXISTS dp_cache (
    algorithm_name VARCHAR(40) NOT NULL,
    input_key TEXT NOT NULL,
    result_value NUMERIC(1000, 0) NOT NULL,
    computed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (algorithm_name, input_key)
);

CREATE TABLE IF NOT EXISTS coin_denominations (
    denomination INTEGER PRIMARY KEY,
    enabled BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CHECK (denomination > 0)
);

CREATE TABLE IF NOT EXISTS house_scenarios (
    scenario_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    scenario_name VARCHAR(100) NOT NULL UNIQUE,
    house_values BIGINT[] NOT NULL,
    expected_maximum NUMERIC,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CHECK (cardinality(house_values) <= 100000),
    CHECK (
        expected_maximum IS NULL OR expected_maximum >= 0
    )
);

-- ============================================================
-- 2. INPUT VALIDATION
-- ============================================================

CREATE OR REPLACE FUNCTION validate_dp_input(
    p_algorithm VARCHAR,
    p_input JSONB
)
RETURNS BOOLEAN
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v_value NUMERIC;
    v_item JSONB;
BEGIN
    IF p_input IS NULL OR jsonb_typeof(p_input) <> 'object' THEN
        RAISE EXCEPTION 'Input must be a JSON object.';
    END IF;

    CASE p_algorithm

        WHEN 'FIBONACCI', 'STAIRS' THEN
            IF jsonb_typeof(p_input -> 'n') <> 'number' THEN
                RAISE EXCEPTION 'Field n must be numeric.';
            END IF;

            v_value := (p_input ->> 'n')::NUMERIC;

            IF v_value <> trunc(v_value)
               OR v_value < 0
               OR v_value > 10000 THEN
                RAISE EXCEPTION 'n must be an integer between 0 and 10000.';
            END IF;

        WHEN 'HOUSE_ROBBER', 'NON_ADJACENT_SUM' THEN
            IF jsonb_typeof(p_input -> 'values') <> 'array' THEN
                RAISE EXCEPTION 'Field values must be an array.';
            END IF;

            IF jsonb_array_length(p_input -> 'values') > 100000 THEN
                RAISE EXCEPTION 'Array exceeds maximum supported size.';
            END IF;

            FOR v_item IN
                SELECT value
                FROM jsonb_array_elements(p_input -> 'values')
            LOOP
                IF jsonb_typeof(v_item) <> 'number' THEN
                    RAISE EXCEPTION 'Array values must be integers.';
                END IF;

                v_value := (v_item #>> '{}')::NUMERIC;

                IF v_value <> trunc(v_value)
                   OR v_value < -9223372036854775808::NUMERIC
                   OR v_value > 9223372036854775807::NUMERIC THEN
                    RAISE EXCEPTION 'Array contains an invalid integer.';
                END IF;
            END LOOP;

        WHEN 'MINIMUM_COINS' THEN
            IF jsonb_typeof(p_input -> 'amount') <> 'number'
               OR jsonb_typeof(p_input -> 'coins') <> 'array' THEN
                RAISE EXCEPTION 'Amount and coins are required.';
            END IF;

            v_value := (p_input ->> 'amount')::NUMERIC;

            IF v_value <> trunc(v_value)
               OR v_value < 0
               OR v_value > 100000 THEN
                RAISE EXCEPTION 'Amount must be between 0 and 100000.';
            END IF;

            IF jsonb_array_length(p_input -> 'coins') = 0 THEN
                RAISE EXCEPTION 'At least one coin is required.';
            END IF;

            FOR v_item IN
                SELECT value
                FROM jsonb_array_elements(p_input -> 'coins')
            LOOP
                IF jsonb_typeof(v_item) <> 'number' THEN
                    RAISE EXCEPTION 'Coin values must be numeric.';
                END IF;

                v_value := (v_item #>> '{}')::NUMERIC;

                IF v_value <> trunc(v_value)
                   OR v_value <= 0
                   OR v_value > 2147483647 THEN
                    RAISE EXCEPTION 'Coin denominations must be positive integers.';
                END IF;
            END LOOP;

        WHEN 'ROD_CUTTING' THEN
            IF jsonb_typeof(p_input -> 'length') <> 'number'
               OR jsonb_typeof(p_input -> 'prices') <> 'array' THEN
                RAISE EXCEPTION 'Length and prices are required.';
            END IF;

            v_value := (p_input ->> 'length')::NUMERIC;

            IF v_value <> trunc(v_value)
               OR v_value < 0
               OR v_value > 10000 THEN
                RAISE EXCEPTION 'Rod length must be between 0 and 10000.';
            END IF;

            IF jsonb_array_length(p_input -> 'prices') < v_value THEN
                RAISE EXCEPTION 'Insufficient rod prices.';
            END IF;

            IF jsonb_array_length(p_input -> 'prices') > 10000 THEN
                RAISE EXCEPTION 'Too many rod price entries.';
            END IF;

            FOR v_item IN
                SELECT value
                FROM jsonb_array_elements(p_input -> 'prices')
            LOOP
                IF jsonb_typeof(v_item) <> 'number' THEN
                    RAISE EXCEPTION 'Rod prices must be numeric.';
                END IF;

                v_value := (v_item #>> '{}')::NUMERIC;

                IF v_value <> trunc(v_value)
                   OR abs(v_value) > 9223372036854775807::NUMERIC THEN
                    RAISE EXCEPTION 'Rod prices must be signed 64-bit integers.';
                END IF;
            END LOOP;

        ELSE
            RAISE EXCEPTION 'Unsupported algorithm: %', p_algorithm;
    END CASE;

    RETURN TRUE;
END;
$$;

-- ============================================================
-- 3. FIBONACCI
-- Time: O(n), Space: O(1)
-- ============================================================

CREATE OR REPLACE FUNCTION fibonacci_dp(p_n INTEGER)
RETURNS NUMERIC
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    previous_value NUMERIC := 0;
    current_value NUMERIC := 1;
    next_value NUMERIC;
    i INTEGER;
BEGIN
    IF p_n < 0 OR p_n > 10000 THEN
        RAISE EXCEPTION 'n must be between 0 and 10000.';
    END IF;

    IF p_n = 0 THEN
        RETURN 0;
    END IF;

    FOR i IN 1..p_n LOOP
        next_value := previous_value + current_value;
        previous_value := current_value;
        current_value := next_value;
    END LOOP;

    RETURN previous_value;
END;
$$;

-- ============================================================
-- 4. CLIMBING STAIRS
-- Time: O(n), Space: O(1)
-- ============================================================

CREATE OR REPLACE FUNCTION climbing_stairs_dp(p_n INTEGER)
RETURNS NUMERIC
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    previous_value NUMERIC := 1;
    current_value NUMERIC := 1;
    next_value NUMERIC;
    i INTEGER;
BEGIN
    IF p_n < 0 OR p_n > 10000 THEN
        RAISE EXCEPTION 'n must be between 0 and 10000.';
    END IF;

    IF p_n <= 1 THEN
        RETURN 1;
    END IF;

    FOR i IN 2..p_n LOOP
        next_value := previous_value + current_value;
        previous_value := current_value;
        current_value := next_value;
    END LOOP;

    RETURN current_value;
END;
$$;

-- ============================================================
-- 5. MAXIMUM NON-ADJACENT SUM
-- Empty selection is permitted.
-- Time: O(n), Space: O(1)
-- ============================================================

CREATE OR REPLACE FUNCTION maximum_non_adjacent_sum_dp(
    p_values BIGINT[]
)
RETURNS NUMERIC
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    previous_two NUMERIC := 0;
    previous_one NUMERIC := 0;
    current_value NUMERIC;
    item BIGINT;
BEGIN
    IF cardinality(p_values) > 100000 THEN
        RAISE EXCEPTION 'Input exceeds maximum array size.';
    END IF;

    FOREACH item IN ARRAY p_values LOOP
        current_value := GREATEST(
            previous_one,
            previous_two + item
        );

        previous_two := previous_one;
        previous_one := current_value;
    END LOOP;

    RETURN previous_one;
END;
$$;

-- ============================================================
-- 6. HOUSE ROBBER WITH DECISION RECONSTRUCTION
-- Returns zero-based selected indexes.
-- Time: O(n), Space: O(n)
-- ============================================================

CREATE OR REPLACE FUNCTION house_robber_dp(
    p_values BIGINT[]
)
RETURNS TABLE (
    maximum_value NUMERIC,
    selected_indexes INTEGER[]
)
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    n INTEGER;
    dp NUMERIC[];
    i INTEGER;
    take_value NUMERIC;
    selected INTEGER[] := ARRAY[]::INTEGER[];
BEGIN
    n := cardinality(p_values);

    IF n > 100000 THEN
        RAISE EXCEPTION 'Too many houses.';
    END IF;

    dp := array_fill(0::NUMERIC, ARRAY[n + 1]);

    FOR i IN 1..n LOOP
        take_value := p_values[i]::NUMERIC
            + CASE
                WHEN i >= 2 THEN dp[i - 1]
                ELSE 0
              END;

        dp[i + 1] := GREATEST(dp[i], take_value);
    END LOOP;

    i := n;

    WHILE i > 0 LOOP
        take_value := p_values[i]::NUMERIC
            + CASE
                WHEN i >= 2 THEN dp[i - 1]
                ELSE 0
              END;

        IF take_value > dp[i] THEN
            selected := array_append(selected, i - 1);
            i := i - 2;
        ELSE
            i := i - 1;
        END IF;
    END LOOP;

    SELECT COALESCE(
        array_agg(x ORDER BY ord DESC),
        ARRAY[]::INTEGER[]
    )
    INTO selected
    FROM unnest(selected) WITH ORDINALITY AS t(x, ord);

    maximum_value := dp[n + 1];
    selected_indexes := selected;

    RETURN NEXT;
END;
$$;

-- ============================================================
-- 7. MINIMUM COIN CHANGE
-- Unbounded coin selection.
-- Time: O(amount * number_of_coins)
-- Space: O(amount)
-- ============================================================

CREATE OR REPLACE FUNCTION minimum_coins_dp(
    p_amount INTEGER,
    p_coins INTEGER[]
)
RETURNS INTEGER
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    dp INTEGER[];
    coin INTEGER;
    current_amount INTEGER;
    infinity INTEGER;
BEGIN
    IF p_amount < 0 OR p_amount > 100000 THEN
        RAISE EXCEPTION 'Amount must be between 0 and 100000.';
    END IF;

    IF cardinality(p_coins) = 0 THEN
        RAISE EXCEPTION 'At least one coin denomination is required.';
    END IF;

    FOREACH coin IN ARRAY p_coins LOOP
        IF coin <= 0 THEN
            RAISE EXCEPTION 'Coin denominations must be positive.';
        END IF;
    END LOOP;

    IF p_amount = 0 THEN
        RETURN 0;
    END IF;

    infinity := p_amount + 1;
    dp := array_fill(infinity, ARRAY[p_amount + 1]);
    dp[1] := 0;

    FOR current_amount IN 1..p_amount LOOP
        FOREACH coin IN ARRAY p_coins LOOP
            IF coin <= current_amount THEN
                dp[current_amount + 1] := LEAST(
                    dp[current_amount + 1],
                    dp[current_amount - coin + 1] + 1
                );
            END IF;
        END LOOP;
    END LOOP;

    IF dp[p_amount + 1] = infinity THEN
        RETURN -1;
    END IF;

    RETURN dp[p_amount + 1];
END;
$$;

-- ============================================================
-- 8. ROD CUTTING
-- Unbounded optimization.
-- Time: O(n^2), Space: O(n)
-- ============================================================

CREATE OR REPLACE FUNCTION rod_cutting_dp(
    p_prices BIGINT[],
    p_length INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    dp NUMERIC[];
    current_length INTEGER;
    cut_length INTEGER;
    best_value NUMERIC;
BEGIN
    IF p_length < 0 OR p_length > 10000 THEN
        RAISE EXCEPTION 'Rod length must be between 0 and 10000.';
    END IF;

    IF cardinality(p_prices) < p_length THEN
        RAISE EXCEPTION 'Insufficient price entries.';
    END IF;

    IF p_length = 0 THEN
        RETURN 0;
    END IF;

    dp := array_fill(0::NUMERIC, ARRAY[p_length + 1]);

    FOR current_length IN 1..p_length LOOP
        best_value := NULL;

        FOR cut_length IN 1..current_length LOOP
            best_value := GREATEST(
                COALESCE(best_value, p_prices[cut_length]::NUMERIC
                    + dp[current_length - cut_length + 1]),
                p_prices[cut_length]::NUMERIC
                    + dp[current_length - cut_length + 1]
            );
        END LOOP;

        dp[current_length + 1] := best_value;
    END LOOP;

    RETURN dp[p_length + 1];
END;
$$;

-- ============================================================
-- 9. ALGORITHM DISPATCHER
-- ============================================================

CREATE OR REPLACE FUNCTION execute_dp(
    p_algorithm VARCHAR,
    p_input JSONB
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_result NUMERIC;
    v_values BIGINT[];
    v_coins INTEGER[];
    v_prices BIGINT[];
BEGIN
    PERFORM validate_dp_input(p_algorithm, p_input);

    CASE p_algorithm

        WHEN 'FIBONACCI' THEN
            v_result := fibonacci_dp(
                (p_input ->> 'n')::INTEGER
            );

        WHEN 'STAIRS' THEN
            v_result := climbing_stairs_dp(
                (p_input ->> 'n')::INTEGER
            );

        WHEN 'HOUSE_ROBBER' THEN
            SELECT array_agg(value::BIGINT ORDER BY ord)
            INTO v_values
            FROM jsonb_array_elements_text(p_input -> 'values')
                 WITH ORDINALITY AS t(value, ord);

            v_result := (
                SELECT maximum_value
                FROM house_robber_dp(
                    COALESCE(v_values, ARRAY[]::BIGINT[])
                )
            );

        WHEN 'NON_ADJACENT_SUM' THEN
            SELECT array_agg(value::BIGINT ORDER BY ord)
            INTO v_values
            FROM jsonb_array_elements_text(p_input -> 'values')
                 WITH ORDINALITY AS t(value, ord);

            v_result := maximum_non_adjacent_sum_dp(
                COALESCE(v_values, ARRAY[]::BIGINT[])
            );

        WHEN 'MINIMUM_COINS' THEN
            SELECT array_agg(value::INTEGER ORDER BY ord)
            INTO v_coins
            FROM jsonb_array_elements_text(p_input -> 'coins')
                 WITH ORDINALITY AS t(value, ord);

            v_result := minimum_coins_dp(
                (p_input ->> 'amount')::INTEGER,
                v_coins
            );

        WHEN 'ROD_CUTTING' THEN
            SELECT array_agg(value::BIGINT ORDER BY ord)
            INTO v_prices
            FROM jsonb_array_elements_text(p_input -> 'prices')
                 WITH ORDINALITY AS t(value, ord);

            v_result := rod_cutting_dp(
                v_prices,
                (p_input ->> 'length')::INTEGER
            );

    END CASE;

    RETURN v_result;
END;
$$;

-- ============================================================
-- 10. WORKFLOW PROCESSING PROCEDURE
-- Each run is isolated. Failed calculations are recorded.
-- ============================================================

CREATE OR REPLACE PROCEDURE process_dp_run(
    p_algorithm VARCHAR,
    p_input JSONB,
    OUT p_run_id BIGINT,
    OUT p_result NUMERIC,
    OUT p_status VARCHAR
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO algorithm_runs (
        algorithm_name,
        input_data,
        execution_status
    )
    VALUES (
        p_algorithm,
        p_input,
        'PENDING'
    )
    RETURNING run_id INTO p_run_id;

    BEGIN
        PERFORM validate_dp_input(p_algorithm, p_input);

        SELECT result_value
        INTO p_result
        FROM dp_cache
        WHERE algorithm_name = p_algorithm
          AND input_key = p_input::TEXT;

        IF FOUND THEN
            p_status := 'COMPLETED';
        ELSE
            p_result := execute_dp(p_algorithm, p_input);
            p_status := 'COMPLETED';

            INSERT INTO dp_cache (
                algorithm_name,
                input_key,
                result_value
            )
            VALUES (
                p_algorithm,
                p_input::TEXT,
                p_result
            )
            ON CONFLICT (algorithm_name, input_key)
            DO UPDATE SET
                result_value = EXCLUDED.result_value,
                computed_at = CURRENT_TIMESTAMP;
        END IF;

        UPDATE algorithm_runs
        SET result_value = p_result,
            execution_status = p_status,
            completed_at = CURRENT_TIMESTAMP
        WHERE run_id = p_run_id;

    EXCEPTION WHEN OTHERS THEN
        p_status := 'FAILED';
        p_result := NULL;

        UPDATE algorithm_runs
        SET execution_status = 'FAILED',
            error_message = SQLERRM,
            completed_at = CURRENT_TIMESTAMP
        WHERE run_id = p_run_id;
    END;
END;
$$;

-- ============================================================
-- 11. AUDIT TRIGGER
-- ============================================================

CREATE OR REPLACE FUNCTION validate_run_transition()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.execution_status IN ('COMPLETED', 'FAILED')
       AND NEW.execution_status <> OLD.execution_status THEN
        RAISE EXCEPTION
            'A completed or failed run cannot be reopened.';
    END IF;

    IF NEW.execution_status = 'COMPLETED'
       AND NEW.result_value IS NULL THEN
        RAISE EXCEPTION 'Completed runs require a result.';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_run_transition
ON algorithm_runs;

CREATE TRIGGER trg_validate_run_transition
BEFORE UPDATE ON algorithm_runs
FOR EACH ROW
EXECUTE FUNCTION validate_run_transition();

-- ============================================================
-- 12. REPORTING VIEW
-- ============================================================

CREATE OR REPLACE VIEW algorithm_performance_report AS
SELECT
    algorithm_name,
    COUNT(*) AS total_runs,
    COUNT(*) FILTER (
        WHERE execution_status = 'COMPLETED'
    ) AS successful_runs,
    COUNT(*) FILTER (
        WHERE execution_status = 'FAILED'
    ) AS failed_runs,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE execution_status = 'COMPLETED'
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS success_percentage,
    MAX(created_at) AS latest_execution
FROM algorithm_runs
GROUP BY algorithm_name;

-- ============================================================
-- 13. SAMPLE DATA
-- ============================================================

INSERT INTO coin_denominations (denomination)
VALUES (1), (2), (5), (10), (25)
ON CONFLICT (denomination) DO NOTHING;

INSERT INTO house_scenarios (
    scenario_name,
    house_values,
    expected_maximum
)
VALUES
    ('Standard Scenario', ARRAY[2, 7, 9, 3, 1]::BIGINT[], 12),
    ('Two Houses', ARRAY[5, 10]::BIGINT[], 10),
    ('Single House', ARRAY[8]::BIGINT[], 8),
    ('Empty Scenario', ARRAY[]::BIGINT[], 0),
    ('Negative Values', ARRAY[-5, -2, -8]::BIGINT[], 0)
ON CONFLICT (scenario_name) DO NOTHING;

-- ============================================================
-- 14. SAMPLE WORKFLOW EXECUTION
-- ============================================================

CALL process_dp_run(
    'FIBONACCI',
    '{"n": 10}'::JSONB,
    NULL,
    NULL,
    NULL
);

CALL process_dp_run(
    'STAIRS',
    '{"n": 5}'::JSONB,
    NULL,
    NULL,
    NULL
);

CALL process_dp_run(
    'HOUSE_ROBBER',
    '{"values": [2, 7, 9, 3, 1]}'::JSONB,
    NULL,
    NULL,
    NULL
);

CALL process_dp_run(
    'NON_ADJACENT_SUM',
    '{"values": [3, 2, 7, 10]}'::JSONB,
    NULL,
    NULL,
    NULL
);

CALL process_dp_run(
    'MINIMUM_COINS',
    '{"amount": 11, "coins": [1, 2, 5]}'::JSONB,
    NULL,
    NULL,
    NULL
);

CALL process_dp_run(
    'ROD_CUTTING',
    '{"prices": [1, 5, 8, 9], "length": 4}'::JSONB,
    NULL,
    NULL,
    NULL
);

-- Invalid input is captured as a FAILED run.
CALL process_dp_run(
    'MINIMUM_COINS',
    '{"amount": 10, "coins": [0, 2]}'::JSONB,
    NULL,
    NULL,
    NULL
);

-- ============================================================
-- 15. RETRIEVAL AND VALIDATION QUERIES
-- ============================================================

SELECT
    run_id,
    algorithm_name,
    input_data,
    result_value,
    execution_status,
    error_message,
    created_at
FROM algorithm_runs
ORDER BY run_id;

-- Direct algorithm evaluation.
SELECT fibonacci_dp(10) AS fibonacci_result;

SELECT climbing_stairs_dp(5) AS stair_combinations;

SELECT maximum_non_adjacent_sum_dp(
    ARRAY[3, 2, 7, 10]::BIGINT[]
) AS maximum_sum;

SELECT *
FROM house_robber_dp(
    ARRAY[2, 7, 9, 3, 1]::BIGINT[]
);

SELECT minimum_coins_dp(
    11,
    ARRAY[1, 2, 5]
) AS minimum_coin_count;

SELECT rod_cutting_dp(
    ARRAY[1, 5, 8, 9]::BIGINT[],
    4
) AS maximum_rod_revenue;

-- ============================================================
-- 16. AGGREGATION AND CACHE REPORTING
-- ============================================================

SELECT *
FROM algorithm_performance_report
ORDER BY algorithm_name;

SELECT
    algorithm_name,
    COUNT(*) AS cached_computations,
    MAX(computed_at) AS latest_cache_update
FROM dp_cache
GROUP BY algorithm_name
ORDER BY algorithm_name;

-- ============================================================
-- 17. HOUSE SCENARIO EVALUATION
-- ============================================================

SELECT
    scenario_name,
    house_values,
    expected_maximum,
    maximum_non_adjacent_sum_dp(house_values) AS actual_maximum,
    maximum_non_adjacent_sum_dp(house_values)
        = COALESCE(expected_maximum,
                   maximum_non_adjacent_sum_dp(house_values))
        AS validation_passed
FROM house_scenarios
ORDER BY scenario_id;

COMMIT;
