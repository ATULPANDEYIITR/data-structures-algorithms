-- ============================================================
-- TWO-DIMENSIONAL DYNAMIC PROGRAMMING
-- PostgreSQL 15+
--
-- Models:
-- 1. Grid problem definitions.
-- 2. Individual cell costs and obstacles.
-- 3. Dynamic programming execution.
-- 4. Unique path counting.
-- 5. Minimum path cost.
-- 6. Maximal square calculation.
-- 7. Execution history and reporting.
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS grid_dp;

SET search_path TO grid_dp, public;

-- ------------------------------------------------------------
-- 1. Domain tables
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS grid_problem (
    problem_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    problem_name VARCHAR(150) NOT NULL,

    problem_type VARCHAR(30) NOT NULL
        CHECK (
            problem_type IN (
                'UNIQUE_PATHS',
                'OBSTACLE_PATHS',
                'MINIMUM_PATH',
                'MAXIMAL_SQUARE'
            )
        ),

    row_count INTEGER NOT NULL
        CHECK (row_count > 0),

    column_count INTEGER NOT NULL
        CHECK (column_count > 0),

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (problem_name),

    CHECK (
        row_count::BIGINT * column_count::BIGINT <= 1000000
    )
);

CREATE TABLE IF NOT EXISTS grid_cell (
    problem_id BIGINT NOT NULL,

    row_index INTEGER NOT NULL
        CHECK (row_index >= 0),

    column_index INTEGER NOT NULL
        CHECK (column_index >= 0),

    cell_cost BIGINT NOT NULL DEFAULT 0,

    is_obstacle BOOLEAN NOT NULL DEFAULT FALSE,

    PRIMARY KEY (
        problem_id,
        row_index,
        column_index
    ),

    FOREIGN KEY (problem_id)
        REFERENCES grid_problem(problem_id)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_grid_cell_obstacles
    ON grid_cell(problem_id, is_obstacle);

CREATE TABLE IF NOT EXISTS grid_execution (
    execution_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    problem_id BIGINT NOT NULL
        REFERENCES grid_problem(problem_id)
        ON DELETE CASCADE,

    execution_status VARCHAR(20) NOT NULL
        CHECK (
            execution_status IN (
                'COMPLETED',
                'FAILED',
                'UNREACHABLE'
            )
        ),

    path_count NUMERIC(1000, 0),

    minimum_path_cost NUMERIC(1000, 0),

    maximal_square_area BIGINT,

    error_message TEXT,

    execution_time INTERVAL,

    executed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CHECK (
        path_count IS NULL OR path_count >= 0
    ),

    CHECK (
        maximal_square_area IS NULL OR maximal_square_area >= 0
    ),

    CHECK (
        execution_status <> 'FAILED'
        OR error_message IS NOT NULL
    )
);

CREATE INDEX IF NOT EXISTS idx_grid_execution_problem_date
    ON grid_execution(problem_id, executed_at DESC);

-- ------------------------------------------------------------
-- 2. Cell integrity enforcement
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_grid_cell()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    expected_rows INTEGER;
    expected_columns INTEGER;
BEGIN
    SELECT row_count, column_count
    INTO expected_rows, expected_columns
    FROM grid_problem
    WHERE problem_id = NEW.problem_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Grid problem % does not exist.',
            NEW.problem_id;
    END IF;

    IF NEW.row_index >= expected_rows
       OR NEW.column_index >= expected_columns THEN

        RAISE EXCEPTION
            'Cell coordinates (%, %) exceed grid dimensions (%, %).',
            NEW.row_index,
            NEW.column_index,
            expected_rows,
            expected_columns;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_grid_cell
ON grid_cell;

CREATE TRIGGER trg_validate_grid_cell
BEFORE INSERT OR UPDATE ON grid_cell
FOR EACH ROW
EXECUTE FUNCTION validate_grid_cell();

-- ------------------------------------------------------------
-- 3. Unique paths without obstacles
--
-- State:
-- dp[j] = number of ways to reach the current row,
--         column j.
--
-- Recurrence:
-- dp[i][j] = dp[i-1][j] + dp[i][j-1]
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_unique_paths(
    p_rows INTEGER,
    p_columns INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    dp NUMERIC[];
    i INTEGER;
    j INTEGER;
BEGIN
    IF p_rows <= 0 OR p_columns <= 0 THEN
        RAISE EXCEPTION 'Grid dimensions must be positive.';
    END IF;

    IF p_rows::BIGINT * p_columns::BIGINT > 1000000 THEN
        RAISE EXCEPTION 'Grid exceeds configured cell limit.';
    END IF;

    dp := array_fill(1::NUMERIC, ARRAY[p_columns]);

    FOR i IN 2..p_rows LOOP
        FOR j IN 2..p_columns LOOP
            dp[j] := dp[j] + dp[j - 1];
        END LOOP;
    END LOOP;

    RETURN dp[p_columns];
END;
$$;

-- ------------------------------------------------------------
-- 4. Obstacle-aware path counting
--
-- Zero = available cell.
-- One = blocked cell.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_obstacle_paths(
    p_problem_id BIGINT
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows INTEGER;
    v_columns INTEGER;
    v_expected BIGINT;
    v_actual BIGINT;

    dp NUMERIC[];
    v_blocked BOOLEAN;

    i INTEGER;
    j INTEGER;
BEGIN
    SELECT row_count, column_count
    INTO v_rows, v_columns
    FROM grid_problem
    WHERE problem_id = p_problem_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Grid problem % does not exist.',
            p_problem_id;
    END IF;

    SELECT COUNT(*)
    INTO v_actual
    FROM grid_cell
    WHERE problem_id = p_problem_id;

    v_expected := v_rows::BIGINT * v_columns::BIGINT;

    IF v_actual <> v_expected THEN
        RAISE EXCEPTION
            'Incomplete grid: expected % cells, found %.',
            v_expected,
            v_actual;
    END IF;

    dp := array_fill(0::NUMERIC, ARRAY[v_columns]);

    FOR i IN 0..v_rows - 1 LOOP
        FOR j IN 0..v_columns - 1 LOOP

            SELECT is_obstacle
            INTO v_blocked
            FROM grid_cell
            WHERE problem_id = p_problem_id
              AND row_index = i
              AND column_index = j;

            IF v_blocked THEN
                dp[j + 1] := 0;

            ELSIF i = 0 AND j = 0 THEN
                dp[1] := 1;

            ELSIF j > 0 THEN
                dp[j + 1] := dp[j + 1] + dp[j];

            END IF;

        END LOOP;
    END LOOP;

    RETURN dp[v_columns];
END;
$$;

-- ------------------------------------------------------------
-- 5. Minimum path sum
--
-- Supports negative cell costs.
-- Movement is restricted to right and down.
--
-- NULL represents an unreachable state.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_minimum_path(
    p_problem_id BIGINT
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows INTEGER;
    v_columns INTEGER;

    v_expected BIGINT;
    v_actual BIGINT;

    v_cost BIGINT;
    v_blocked BOOLEAN;

    dp NUMERIC[][];

    v_top NUMERIC;
    v_left NUMERIC;

    i INTEGER;
    j INTEGER;
BEGIN
    SELECT row_count, column_count
    INTO v_rows, v_columns
    FROM grid_problem
    WHERE problem_id = p_problem_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Grid problem % does not exist.',
            p_problem_id;
    END IF;

    SELECT COUNT(*)
    INTO v_actual
    FROM grid_cell
    WHERE problem_id = p_problem_id;

    v_expected := v_rows::BIGINT * v_columns::BIGINT;

    IF v_actual <> v_expected THEN
        RAISE EXCEPTION
            'Incomplete grid: expected % cells, found %.',
            v_expected,
            v_actual;
    END IF;

    dp := array_fill(
        NULL::NUMERIC,
        ARRAY[v_rows, v_columns]
    );

    FOR i IN 0..v_rows - 1 LOOP
        FOR j IN 0..v_columns - 1 LOOP

            SELECT cell_cost, is_obstacle
            INTO v_cost, v_blocked
            FROM grid_cell
            WHERE problem_id = p_problem_id
              AND row_index = i
              AND column_index = j;

            IF v_blocked THEN
                CONTINUE;
            END IF;

            IF i = 0 AND j = 0 THEN
                dp[1][1] := v_cost;
                CONTINUE;
            END IF;

            v_top := NULL;
            v_left := NULL;

            IF i > 0 THEN
                v_top := dp[i][j + 1];
            END IF;

            IF j > 0 THEN
                v_left := dp[i + 1][j];
            END IF;

            IF v_top IS NOT NULL AND v_left IS NOT NULL THEN
                dp[i + 1][j + 1] :=
                    LEAST(v_top, v_left) + v_cost;

            ELSIF v_top IS NOT NULL THEN
                dp[i + 1][j + 1] := v_top + v_cost;

            ELSIF v_left IS NOT NULL THEN
                dp[i + 1][j + 1] := v_left + v_cost;
            END IF;

        END LOOP;
    END LOOP;

    RETURN dp[v_rows][v_columns];
END;
$$;

-- ------------------------------------------------------------
-- 6. Maximal square
--
-- Binary matrix:
-- One = valid cell.
-- Zero = invalid cell.
--
-- Recurrence:
-- dp[i][j] = 1 + min(top, left, diagonal)
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_maximal_square(
    p_problem_id BIGINT
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows INTEGER;
    v_columns INTEGER;

    v_expected BIGINT;
    v_actual BIGINT;

    v_cost BIGINT;
    v_blocked BOOLEAN;

    dp INTEGER[];
    v_diagonal INTEGER;
    v_previous_top INTEGER;

    v_maximum INTEGER := 0;

    i INTEGER;
    j INTEGER;
BEGIN
    SELECT row_count, column_count
    INTO v_rows, v_columns
    FROM grid_problem
    WHERE problem_id = p_problem_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Grid problem % does not exist.',
            p_problem_id;
    END IF;

    SELECT COUNT(*)
    INTO v_actual
    FROM grid_cell
    WHERE problem_id = p_problem_id;

    v_expected := v_rows::BIGINT * v_columns::BIGINT;

    IF v_actual <> v_expected THEN
        RAISE EXCEPTION 'Grid is incomplete.';
    END IF;

    dp := array_fill(0, ARRAY[v_columns + 1]);

    FOR i IN 1..v_rows LOOP

        v_diagonal := 0;

        FOR j IN 1..v_columns LOOP

            SELECT cell_cost, is_obstacle
            INTO v_cost, v_blocked
            FROM grid_cell
            WHERE problem_id = p_problem_id
              AND row_index = i - 1
              AND column_index = j - 1;

            IF v_cost NOT IN (0, 1) OR v_blocked THEN
                RAISE EXCEPTION
                    'Maximal square requires an unblocked binary matrix.';
            END IF;

            v_previous_top := dp[j];

            IF v_cost = 1 THEN
                dp[j] := 1 + LEAST(
                    dp[j],
                    dp[j - 1],
                    v_diagonal
                );

                v_maximum := GREATEST(v_maximum, dp[j]);
            ELSE
                dp[j] := 0;
            END IF;

            v_diagonal := v_previous_top;

        END LOOP;
    END LOOP;

    RETURN v_maximum::BIGINT * v_maximum::BIGINT;
END;
$$;

-- ------------------------------------------------------------
-- 7. Unified execution procedure
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE execute_grid_problem(
    p_problem_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_type VARCHAR(30);

    v_paths NUMERIC;
    v_minimum NUMERIC;
    v_square BIGINT;

    v_started TIMESTAMPTZ := clock_timestamp();
    v_status VARCHAR(20);
BEGIN
    SELECT problem_type
    INTO v_type
    FROM grid_problem
    WHERE problem_id = p_problem_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Grid problem % does not exist.',
            p_problem_id;
    END IF;

    CASE v_type

        WHEN 'UNIQUE_PATHS' THEN
            SELECT calculate_unique_paths(
                row_count,
                column_count
            )
            INTO v_paths
            FROM grid_problem
            WHERE problem_id = p_problem_id;

            v_status := 'COMPLETED';

        WHEN 'OBSTACLE_PATHS' THEN
            v_paths := calculate_obstacle_paths(p_problem_id);
            v_status := 'COMPLETED';

        WHEN 'MINIMUM_PATH' THEN
            v_minimum := calculate_minimum_path(p_problem_id);

            IF v_minimum IS NULL THEN
                v_status := 'UNREACHABLE';
            ELSE
                v_status := 'COMPLETED';
            END IF;

        WHEN 'MAXIMAL_SQUARE' THEN
            v_square := calculate_maximal_square(p_problem_id);
            v_status := 'COMPLETED';

        ELSE
            RAISE EXCEPTION 'Unsupported problem type: %', v_type;

    END CASE;

    INSERT INTO grid_execution (
        problem_id,
        execution_status,
        path_count,
        minimum_path_cost,
        maximal_square_area,
        execution_time
    )
    VALUES (
        p_problem_id,
        v_status,
        v_paths,
        v_minimum,
        v_square,
        clock_timestamp() - v_started
    );

EXCEPTION
    WHEN OTHERS THEN
        INSERT INTO grid_execution (
            problem_id,
            execution_status,
            error_message,
            execution_time
        )
        VALUES (
            p_problem_id,
            'FAILED',
            SQLERRM,
            clock_timestamp() - v_started
        );

        RAISE;
END;
$$;

-- ------------------------------------------------------------
-- 8. Sample problem definitions
-- ------------------------------------------------------------

INSERT INTO grid_problem (
    problem_name,
    problem_type,
    row_count,
    column_count
)
VALUES
    ('standard_unique_paths', 'UNIQUE_PATHS', 3, 7),
    ('obstacle_path_example', 'OBSTACLE_PATHS', 3, 3),
    ('minimum_cost_example', 'MINIMUM_PATH', 3, 3),
    ('unreachable_example', 'MINIMUM_PATH', 2, 2),
    ('maximal_square_example', 'MAXIMAL_SQUARE', 4, 5)
ON CONFLICT (problem_name) DO NOTHING;

-- ------------------------------------------------------------
-- 9. Sample cell data
-- ------------------------------------------------------------

INSERT INTO grid_cell (
    problem_id,
    row_index,
    column_index,
    cell_cost,
    is_obstacle
)
SELECT
    p.problem_id,
    r.row_index,
    c.column_index,
    CASE
        WHEN p.problem_name = 'minimum_cost_example'
             AND r.row_index = 0 AND c.column_index = 0 THEN 1
        WHEN p.problem_name = 'minimum_cost_example'
             AND r.row_index = 0 AND c.column_index = 1 THEN 3
        WHEN p.problem_name = 'minimum_cost_example'
             AND r.row_index = 0 AND c.column_index = 2 THEN 1
        WHEN p.problem_name = 'minimum_cost_example'
             AND r.row_index = 1 AND c.column_index = 0 THEN 1
        WHEN p.problem_name = 'minimum_cost_example'
             AND r.row_index = 1 AND c.column_index = 1 THEN 5
        WHEN p.problem_name = 'minimum_cost_example'
             AND r.row_index = 1 AND c.column_index = 2 THEN 1
        WHEN p.problem_name = 'minimum_cost_example'
             AND r.row_index = 2 AND c.column_index = 0 THEN 4
        WHEN p.problem_name = 'minimum_cost_example'
             AND r.row_index = 2 AND c.column_index = 1 THEN 2
        WHEN p.problem_name = 'minimum_cost_example'
             AND r.row_index = 2 AND c.column_index = 2 THEN 1

        WHEN p.problem_name = 'maximal_square_example' THEN
            CASE
                WHEN (r.row_index, c.column_index) IN (
                    (0, 0), (0, 2),
                    (1, 0), (1, 2), (1, 3), (1, 4),
                    (2, 0), (2, 1), (2, 2), (2, 3), (2, 4),
                    (3, 0), (3, 3)
                ) THEN 1
                ELSE 0
            END

        ELSE 0
    END,

    CASE
        WHEN p.problem_name = 'obstacle_path_example'
             AND r.row_index = 1
             AND c.column_index = 1 THEN TRUE

        WHEN p.problem_name = 'minimum_cost_example'
             AND r.row_index = 1
             AND c.column_index = 1 THEN TRUE

        WHEN p.problem_name = 'unreachable_example'
             AND (
                 (r.row_index = 0 AND c.column_index = 1)
                 OR
                 (r.row_index = 1 AND c.column_index = 0)
             ) THEN TRUE

        ELSE FALSE
    END

FROM grid_problem p
CROSS JOIN LATERAL generate_series(
    0,
    p.row_count - 1
) AS r(row_index)
CROSS JOIN LATERAL generate_series(
    0,
    p.column_count - 1
) AS c(column_index)

WHERE p.problem_name IN (
    'obstacle_path_example',
    'minimum_cost_example',
    'unreachable_example',
    'maximal_square_example'
)

ON CONFLICT (
    problem_id,
    row_index,
    column_index
) DO NOTHING;

-- ------------------------------------------------------------
-- 10. Execute sample problems
-- ------------------------------------------------------------

CALL execute_grid_problem(
    (SELECT problem_id
     FROM grid_problem
     WHERE problem_name = 'standard_unique_paths')
);

CALL execute_grid_problem(
    (SELECT problem_id
     FROM grid_problem
     WHERE problem_name = 'obstacle_path_example')
);

CALL execute_grid_problem(
    (SELECT problem_id
     FROM grid_problem
     WHERE problem_name = 'minimum_cost_example')
);

CALL execute_grid_problem(
    (SELECT problem_id
     FROM grid_problem
     WHERE problem_name = 'unreachable_example')
);

CALL execute_grid_problem(
    (SELECT problem_id
     FROM grid_problem
     WHERE problem_name = 'maximal_square_example')
);

-- ------------------------------------------------------------
-- 11. Retrieval queries
-- ------------------------------------------------------------

SELECT
    p.problem_name,
    p.problem_type,
    p.row_count,
    p.column_count,
    c.row_index,
    c.column_index,
    c.cell_cost,
    c.is_obstacle
FROM grid_problem p
JOIN grid_cell c
    ON c.problem_id = p.problem_id
ORDER BY
    p.problem_id,
    c.row_index,
    c.column_index;

-- ------------------------------------------------------------
-- 12. Execution reporting
-- ------------------------------------------------------------

SELECT
    p.problem_name,
    p.problem_type,
    e.execution_status,
    e.path_count,
    e.minimum_path_cost,
    e.maximal_square_area,
    e.execution_time,
    e.error_message,
    e.executed_at
FROM grid_execution e
JOIN grid_problem p
    ON p.problem_id = e.problem_id
ORDER BY e.execution_id;

-- ------------------------------------------------------------
-- 13. Aggregation and performance reporting
-- ------------------------------------------------------------

SELECT
    execution_status,
    COUNT(*) AS execution_count,
    AVG(
        EXTRACT(EPOCH FROM execution_time)
    ) AS average_execution_seconds,
    MAX(
        EXTRACT(EPOCH FROM execution_time)
    ) AS maximum_execution_seconds
FROM grid_execution
GROUP BY execution_status
ORDER BY execution_status;

-- ------------------------------------------------------------
-- 14. Independent algorithm evaluation
-- ------------------------------------------------------------

SELECT
    calculate_unique_paths(3, 7) AS expected_unique_paths,
    calculate_obstacle_paths(
        (
            SELECT problem_id
            FROM grid_problem
            WHERE problem_name = 'obstacle_path_example'
        )
    ) AS obstacle_paths,
    calculate_minimum_path(
        (
            SELECT problem_id
            FROM grid_problem
            WHERE problem_name = 'minimum_cost_example'
        )
    ) AS minimum_path_cost,
    calculate_maximal_square(
        (
            SELECT problem_id
            FROM grid_problem
            WHERE problem_name = 'maximal_square_example'
        )
    ) AS maximal_square_area;

-- ------------------------------------------------------------
-- 15. Eligibility and reachability reporting
-- ------------------------------------------------------------

SELECT
    p.problem_name,
    CASE
        WHEN e.execution_status = 'COMPLETED'
            THEN 'RESULT_AVAILABLE'
        WHEN e.execution_status = 'UNREACHABLE'
            THEN 'NO_VALID_PATH'
        WHEN e.execution_status = 'FAILED'
            THEN 'EXECUTION_ERROR'
        ELSE 'NOT_EXECUTED'
    END AS evaluation_state
FROM grid_problem p
LEFT JOIN LATERAL (
    SELECT execution_status
    FROM grid_execution
    WHERE problem_id = p.problem_id
    ORDER BY execution_id DESC
    LIMIT 1
) e ON TRUE
ORDER BY p.problem_id;

COMMIT;
