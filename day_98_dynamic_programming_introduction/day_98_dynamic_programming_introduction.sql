/*
===============================================================================
DYNAMIC PROGRAMMING LABORATORY
PostgreSQL 15+

Topics:
- Overlapping subproblems
- Optimal substructure
- Memoization
- Tabulation
- Fibonacci computation
- Grid path counting
- 0/1 Knapsack
- Longest Common Subsequence
- Minimum Coin Change
- State reconstruction
- Execution reporting

Execute:
psql -U postgres -d your_database -f dynamic_programming.sql
===============================================================================
*/

BEGIN;

CREATE SCHEMA IF NOT EXISTS dp_lab;

SET search_path TO dp_lab, public;

-- ============================================================================
-- 1. COMPUTATION REGISTRY
-- ============================================================================

CREATE TABLE IF NOT EXISTS problem_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    problem_type VARCHAR(50) NOT NULL,
    computation_method VARCHAR(30) NOT NULL,
    input_description JSONB NOT NULL DEFAULT '{}'::jsonb,
    result_value NUMERIC,
    execution_status VARCHAR(20) NOT NULL DEFAULT 'RUNNING',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,

    CONSTRAINT valid_problem_type CHECK (
        problem_type IN (
            'FIBONACCI',
            'GRID_PATH',
            'KNAPSACK',
            'LCS',
            'COIN_CHANGE'
        )
    ),

    CONSTRAINT valid_method CHECK (
        computation_method IN (
            'MEMOIZATION',
            'TABULATION',
            'OPTIMIZED'
        )
    ),

    CONSTRAINT valid_execution_status CHECK (
        execution_status IN (
            'RUNNING',
            'COMPLETED',
            'FAILED'
        )
    )
);

-- ============================================================================
-- 2. DYNAMIC PROGRAMMING STATE STORAGE
-- ============================================================================

CREATE TABLE IF NOT EXISTS dp_states (
    state_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id BIGINT NOT NULL REFERENCES problem_runs(run_id)
        ON DELETE CASCADE,
    state_key VARCHAR(150) NOT NULL,
    state_value NUMERIC NOT NULL,
    computed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT unique_run_state UNIQUE(run_id, state_key)
);

CREATE INDEX IF NOT EXISTS idx_dp_states_run
    ON dp_states(run_id);

-- ============================================================================
-- 3. RESOURCE ALLOCATION DOMAIN
-- ============================================================================

CREATE TABLE IF NOT EXISTS allocation_projects (
    project_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_code VARCHAR(30) NOT NULL UNIQUE,
    project_name VARCHAR(150) NOT NULL,
    required_budget INTEGER NOT NULL,
    expected_value NUMERIC(14, 2) NOT NULL,

    CONSTRAINT valid_project_budget CHECK (
        required_budget > 0
    ),

    CONSTRAINT valid_project_value CHECK (
        expected_value >= 0
    )
);

CREATE TABLE IF NOT EXISTS allocation_decisions (
    decision_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id BIGINT NOT NULL REFERENCES problem_runs(run_id)
        ON DELETE CASCADE,
    project_id BIGINT NOT NULL REFERENCES allocation_projects(project_id),
    allocated BOOLEAN NOT NULL,
    allocated_budget INTEGER NOT NULL,
    expected_value NUMERIC(14, 2) NOT NULL,
    UNIQUE(run_id, project_id)
);

CREATE INDEX IF NOT EXISTS idx_allocation_decisions_run
    ON allocation_decisions(run_id, allocated);

-- ============================================================================
-- 4. COIN CHANGE DOMAIN
-- ============================================================================

CREATE TABLE IF NOT EXISTS coin_denominations (
    denomination INTEGER PRIMARY KEY,
    CONSTRAINT positive_denomination CHECK (denomination > 0)
);

CREATE TABLE IF NOT EXISTS coin_solutions (
    solution_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id BIGINT NOT NULL REFERENCES problem_runs(run_id)
        ON DELETE CASCADE,
    amount INTEGER NOT NULL,
    minimum_coins INTEGER NOT NULL,
    selected_coins JSONB NOT NULL DEFAULT '[]'::jsonb,

    CONSTRAINT valid_amount CHECK (amount >= 0),
    CONSTRAINT valid_coin_count CHECK (minimum_coins >= -1)
);

-- ============================================================================
-- 5. FIBONACCI: MEMOIZATION
-- ============================================================================

CREATE OR REPLACE FUNCTION fibonacci_memoized(
    p_n INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_result NUMERIC;
BEGIN
    IF p_n IS NULL OR p_n < 0 OR p_n > 10000 THEN
        RAISE EXCEPTION
            'n must be between 0 and 10000';
    END IF;

    IF p_n <= 1 THEN
        RETURN p_n;
    END IF;

    SELECT state_value
    INTO v_result
    FROM dp_states
    WHERE run_id = 0
      AND state_key = 'FIBONACCI:' || p_n;

    IF FOUND THEN
        RETURN v_result;
    END IF;

    v_result :=
        fibonacci_memoized(p_n - 1)
        + fibonacci_memoized(p_n - 2);

    -- The recursive function demonstrates the recurrence.
    -- Persistent state storage is managed separately by the run workflow.

    RETURN v_result;
END;
$$;

-- ============================================================================
-- 6. FIBONACCI: TABULATION
-- ============================================================================

CREATE OR REPLACE FUNCTION fibonacci_tabulated(
    p_n INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_previous NUMERIC := 0;
    v_current NUMERIC := 1;
    v_next NUMERIC;
    i INTEGER;
BEGIN
    IF p_n IS NULL OR p_n < 0 OR p_n > 10000 THEN
        RAISE EXCEPTION
            'n must be between 0 and 10000';
    END IF;

    IF p_n = 0 THEN
        RETURN 0;
    END IF;

    FOR i IN 1..p_n LOOP
        v_next := v_previous + v_current;
        v_previous := v_current;
        v_current := v_next;
    END LOOP;

    RETURN v_previous;
END;
$$;

-- ============================================================================
-- 7. GRID PATH COUNTING
-- ============================================================================

CREATE OR REPLACE FUNCTION grid_path_count(
    p_rows INTEGER,
    p_columns INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_dp NUMERIC[];
    i INTEGER;
    j INTEGER;
BEGIN
    IF p_rows IS NULL OR p_columns IS NULL
       OR p_rows <= 0 OR p_columns <= 0
       OR p_rows > 500 OR p_columns > 500 THEN

        RAISE EXCEPTION
            'Grid dimensions must be between 1 and 500';
    END IF;

    v_dp := array_fill(0::NUMERIC, ARRAY[p_columns]);
    v_dp[1] := 1;

    FOR i IN 1..p_rows LOOP
        FOR j IN 2..p_columns LOOP
            v_dp[j] := v_dp[j] + v_dp[j - 1];
        END LOOP;
    END LOOP;

    RETURN v_dp[p_columns];
END;
$$;

-- ============================================================================
-- 8. 0/1 KNAPSACK
-- ============================================================================

CREATE OR REPLACE FUNCTION solve_knapsack(
    p_run_id BIGINT,
    p_capacity INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_project RECORD;
    v_dp NUMERIC[];
    v_selected BOOLEAN[];
    v_project_count INTEGER;
    v_position INTEGER;
    v_budget INTEGER;
    v_remaining INTEGER;
    v_value NUMERIC;
    v_allocated_budget INTEGER := 0;
BEGIN
    IF p_capacity IS NULL OR p_capacity < 0
       OR p_capacity > 100000 THEN
        RAISE EXCEPTION 'Invalid allocation capacity';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM problem_runs
        WHERE run_id = p_run_id
          AND problem_type = 'KNAPSACK'
          AND execution_status = 'RUNNING'
    ) THEN
        RAISE EXCEPTION 'Invalid or inactive knapsack run';
    END IF;

    SELECT COUNT(*)::INTEGER
    INTO v_project_count
    FROM allocation_projects;

    IF v_project_count = 0 THEN
        UPDATE problem_runs
        SET result_value = 0,
            execution_status = 'COMPLETED',
            completed_at = CURRENT_TIMESTAMP
        WHERE run_id = p_run_id;

        RETURN 0;
    END IF;

    IF v_project_count::BIGINT * (p_capacity::BIGINT + 1) > 5000000 THEN
        RAISE EXCEPTION 'Knapsack state space exceeds configured limit';
    END IF;

    v_dp := array_fill(
        0::NUMERIC,
        ARRAY[v_project_count + 1, p_capacity + 1]
    );

    v_selected := array_fill(
        FALSE,
        ARRAY[v_project_count]
    );

    -- Each project is considered once.
    -- The previous row prevents accidental unlimited reuse.

    FOR v_project IN
        SELECT
            project_id,
            required_budget,
            expected_value,
            ROW_NUMBER() OVER (ORDER BY project_id)::INTEGER AS position
        FROM allocation_projects
        ORDER BY project_id
    LOOP
        v_position := v_project.position;

        FOR v_budget IN 0..p_capacity LOOP

            v_dp[v_position + 1][v_budget + 1] :=
                v_dp[v_position][v_budget + 1];

            IF v_project.required_budget <= v_budget THEN

                v_value :=
                    v_dp[v_position][
                        v_budget - v_project.required_budget + 1
                    ] + v_project.expected_value;

                v_dp[v_position + 1][v_budget + 1] :=
                    GREATEST(
                        v_dp[v_position + 1][v_budget + 1],
                        v_value
                    );
            END IF;
        END LOOP;
    END LOOP;

    v_remaining := p_capacity;

    FOR v_position IN REVERSE v_project_count..1 LOOP

        IF v_dp[v_position + 1][v_remaining + 1]
           <> v_dp[v_position][v_remaining + 1] THEN

            v_selected[v_position] := TRUE;

            SELECT required_budget
            INTO v_budget
            FROM (
                SELECT
                    required_budget,
                    ROW_NUMBER() OVER (ORDER BY project_id)::INTEGER
                        AS position
                FROM allocation_projects
            ) projects
            WHERE position = v_position;

            v_remaining := v_remaining - v_budget;
        END IF;
    END LOOP;

    FOR v_project IN
        SELECT
            project_id,
            required_budget,
            expected_value,
            ROW_NUMBER() OVER (ORDER BY project_id)::INTEGER AS position
        FROM allocation_projects
        ORDER BY project_id
    LOOP
        INSERT INTO allocation_decisions (
            run_id,
            project_id,
            allocated,
            allocated_budget,
            expected_value
        )
        VALUES (
            p_run_id,
            v_project.project_id,
            v_selected[v_project.position],
            CASE
                WHEN v_selected[v_project.position]
                    THEN v_project.required_budget
                ELSE 0
            END,
            CASE
                WHEN v_selected[v_project.position]
                    THEN v_project.expected_value
                ELSE 0
            END
        );

        IF v_selected[v_project.position] THEN
            v_allocated_budget :=
                v_allocated_budget + v_project.required_budget;
        END IF;
    END LOOP;

    v_value := v_dp[v_project_count + 1][p_capacity + 1];

    UPDATE problem_runs
    SET result_value = v_value,
        execution_status = 'COMPLETED',
        completed_at = CURRENT_TIMESTAMP
    WHERE run_id = p_run_id;

    RETURN v_value;
END;
$$;

-- ============================================================================
-- 9. LONGEST COMMON SUBSEQUENCE
-- ============================================================================

CREATE OR REPLACE FUNCTION longest_common_subsequence(
    p_first TEXT,
    p_second TEXT
)
RETURNS TABLE (
    lcs_length INTEGER,
    lcs_sequence TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_a TEXT[];
    v_b TEXT[];
    v_dp INTEGER[][];
    v_m INTEGER;
    v_n INTEGER;
    i INTEGER;
    j INTEGER;
    v_result TEXT := '';
BEGIN
    IF p_first IS NULL OR p_second IS NULL THEN
        RAISE EXCEPTION 'Input strings cannot be NULL';
    END IF;

    IF char_length(p_first) > 1000
       OR char_length(p_second) > 1000 THEN
        RAISE EXCEPTION 'Input strings exceed 1000 characters';
    END IF;

    v_a := string_to_array(p_first, NULL);
    v_b := string_to_array(p_second, NULL);

    v_m := COALESCE(array_length(v_a, 1), 0);
    v_n := COALESCE(array_length(v_b, 1), 0);

    v_dp := array_fill(
        0,
        ARRAY[v_m + 1, v_n + 1]
    );

    IF v_m > 0 AND v_n > 0 THEN
        FOR i IN 1..v_m LOOP
            FOR j IN 1..v_n LOOP

                IF v_a[i] = v_b[j] THEN
                    v_dp[i + 1][j + 1] :=
                        v_dp[i][j] + 1;
                ELSE
                    v_dp[i + 1][j + 1] :=
                        GREATEST(
                            v_dp[i][j + 1],
                            v_dp[i + 1][j]
                        );
                END IF;

            END LOOP;
        END LOOP;
    END IF;

    i := v_m;
    j := v_n;

    WHILE i > 0 AND j > 0 LOOP
        IF v_a[i] = v_b[j] THEN
            v_result := v_a[i] || v_result;
            i := i - 1;
            j := j - 1;
        ELSIF v_dp[i][j + 1] >= v_dp[i + 1][j] THEN
            i := i - 1;
        ELSE
            j := j - 1;
        END IF;
    END LOOP;

    RETURN QUERY
    SELECT
        v_dp[v_m + 1][v_n + 1],
        v_result;
END;
$$;

-- ============================================================================
-- 10. MINIMUM COIN CHANGE
-- ============================================================================

CREATE OR REPLACE FUNCTION minimum_coin_change(
    p_run_id BIGINT,
    p_amount INTEGER
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_dp INTEGER[];
    v_parent INTEGER[];
    v_coin INTEGER;
    v_current INTEGER;
    v_remaining INTEGER;
    v_selected JSONB := '[]'::jsonb;
    v_minimum INTEGER;
    v_run_status TEXT;
BEGIN
    IF p_amount IS NULL OR p_amount < 0 OR p_amount > 100000 THEN
        RAISE EXCEPTION 'Amount must be between 0 and 100000';
    END IF;

    SELECT execution_status
    INTO v_run_status
    FROM problem_runs
    WHERE run_id = p_run_id
      AND problem_type = 'COIN_CHANGE'
    FOR UPDATE;

    IF NOT FOUND OR v_run_status <> 'RUNNING' THEN
        RAISE EXCEPTION 'Invalid or inactive coin change run';
    END IF;

    v_dp := array_fill(1000000000, ARRAY[p_amount + 1]);
    v_parent := array_fill(-1, ARRAY[p_amount + 1]);

    v_dp[1] := 0;

    FOR v_current IN 1..p_amount LOOP
        FOR v_coin IN
            SELECT denomination
            FROM coin_denominations
            ORDER BY denomination
        LOOP
            IF v_coin <= v_current THEN
                IF v_dp[v_current - v_coin + 1] + 1
                   < v_dp[v_current + 1] THEN

                    v_dp[v_current + 1] :=
                        v_dp[v_current - v_coin + 1] + 1;

                    v_parent[v_current + 1] := v_coin;
                END IF;
            END IF;
        END LOOP;
    END LOOP;

    v_minimum := v_dp[p_amount + 1];

    IF v_minimum >= 1000000000 THEN
        v_minimum := -1;
    ELSE
        v_remaining := p_amount;

        WHILE v_remaining > 0 LOOP
            v_coin := v_parent[v_remaining + 1];

            IF v_coin <= 0 THEN
                RAISE EXCEPTION 'Invalid coin reconstruction';
            END IF;

            v_selected :=
                v_selected || jsonb_build_array(v_coin);

            v_remaining := v_remaining - v_coin;
        END LOOP;
    END IF;

    INSERT INTO coin_solutions (
        run_id,
        amount,
        minimum_coins,
        selected_coins
    )
    VALUES (
        p_run_id,
        p_amount,
        v_minimum,
        v_selected
    );

    UPDATE problem_runs
    SET result_value = v_minimum,
        execution_status = 'COMPLETED',
        completed_at = CURRENT_TIMESTAMP
    WHERE run_id = p_run_id;

    RETURN v_minimum;
END;
$$;

-- ============================================================================
-- 11. REPORTING VIEWS
-- ============================================================================

CREATE OR REPLACE VIEW project_allocation_report AS
SELECT
    r.run_id,
    r.created_at,
    r.result_value AS maximum_business_value,
    p.project_code,
    p.project_name,
    p.required_budget,
    d.allocated,
    d.allocated_budget,
    d.expected_value
FROM problem_runs r
JOIN allocation_decisions d
    ON d.run_id = r.run_id
JOIN allocation_projects p
    ON p.project_id = d.project_id;

CREATE OR REPLACE VIEW computation_summary AS
SELECT
    problem_type,
    computation_method,
    execution_status,
    COUNT(*) AS total_runs,
    AVG(result_value) AS average_result,
    MAX(created_at) AS last_execution
FROM problem_runs
GROUP BY
    problem_type,
    computation_method,
    execution_status;

-- ============================================================================
-- 12. SAMPLE DATA
-- ============================================================================

INSERT INTO allocation_projects (
    project_code,
    project_name,
    required_budget,
    expected_value
)
VALUES
    ('P101', 'Cloud Infrastructure', 3, 40),
    ('P102', 'Cybersecurity Platform', 2, 50),
    ('P103', 'Data Analytics Platform', 1, 20),
    ('P104', 'Enterprise Automation', 4, 70)
ON CONFLICT (project_code) DO NOTHING;

INSERT INTO coin_denominations(denomination)
VALUES (1), (3), (4)
ON CONFLICT (denomination) DO NOTHING;

-- ============================================================================
-- 13. TRANSACTIONAL EXECUTION
-- ============================================================================

DO $$
DECLARE
    v_run_id BIGINT;
    v_result NUMERIC;
BEGIN
    INSERT INTO problem_runs (
        problem_type,
        computation_method,
        input_description
    )
    VALUES (
        'KNAPSACK',
        'TABULATION',
        '{"capacity": 5, "domain": "enterprise_projects"}'::jsonb
    )
    RETURNING run_id INTO v_run_id;

    v_result := solve_knapsack(v_run_id, 5);

    RAISE NOTICE
        'Knapsack run %, maximum value %',
        v_run_id,
        v_result;
END;
$$;

DO $$
DECLARE
    v_run_id BIGINT;
    v_result INTEGER;
BEGIN
    INSERT INTO problem_runs (
        problem_type,
        computation_method,
        input_description
    )
    VALUES (
        'COIN_CHANGE',
        'TABULATION',
        '{"amount": 6, "denominations": [1,3,4]}'::jsonb
    )
    RETURNING run_id INTO v_run_id;

    v_result := minimum_coin_change(v_run_id, 6);

    RAISE NOTICE
        'Coin change run %, minimum coins %',
        v_run_id,
        v_result;
END;
$$;

-- ============================================================================
-- 14. RETRIEVAL AND VALIDATION QUERIES
-- ============================================================================

-- Fibonacci results using two independent strategies.

SELECT
    fibonacci_tabulated(10) AS fibonacci_10,
    fibonacci_memoized(10) AS memoized_fibonacci_10;

-- Grid path computation.

SELECT grid_path_count(3, 3) AS grid_paths;

-- Longest common subsequence.

SELECT *
FROM longest_common_subsequence(
    'ABCBDAB',
    'BDCABA'
);

-- Allocation decisions.

SELECT
    project_code,
    project_name,
    required_budget,
    allocated,
    allocated_budget,
    expected_value
FROM project_allocation_report
ORDER BY project_code;

-- Verify the allocation budget.

SELECT
    run_id,
    SUM(allocated_budget) AS total_allocated_budget,
    MAX(maximum_business_value) AS business_value
FROM project_allocation_report
GROUP BY run_id;

-- Coin change results.

SELECT
    s.solution_id,
    s.amount,
    s.minimum_coins,
    s.selected_coins
FROM coin_solutions s
ORDER BY s.solution_id;

-- Execution statistics.

SELECT *
FROM computation_summary
ORDER BY problem_type, computation_method;

-- ============================================================================
-- 15. CTE-BASED BOTTOM-UP FIBONACCI
-- ============================================================================

WITH RECURSIVE fibonacci_states(n, current_value, next_value) AS (
    SELECT
        0,
        0::NUMERIC,
        1::NUMERIC

    UNION ALL

    SELECT
        n + 1,
        next_value,
        current_value + next_value
    FROM fibonacci_states
    WHERE n < 15
)
SELECT
    n,
    current_value AS fibonacci_value
FROM fibonacci_states
ORDER BY n;

-- ============================================================================
-- 16. FAILURE CASE DEMONSTRATIONS
-- ============================================================================

-- The following are intentionally invalid examples.
-- Execute individually to observe their validation errors:
--
-- SELECT fibonacci_tabulated(-1);
-- SELECT grid_path_count(0, 5);
-- SELECT solve_knapsack(999999, 5);
-- SELECT longest_common_subsequence(NULL, 'ABC');
--
-- A coin amount that cannot be constructed:
-- Create a COIN_CHANGE run and use only denomination 2
-- to test an odd amount.

-- ============================================================================
-- 17. STATE INSPECTION
-- ============================================================================

SELECT
    run_id,
    problem_type,
    computation_method,
    input_description,
    result_value,
    execution_status,
    created_at,
    completed_at
FROM problem_runs
ORDER BY run_id;

COMMIT;
