-- ============================================================
-- GREEDY ALGORITHMS: RELATIONAL STRATEGY EVALUATION
-- PostgreSQL 14+
--
-- Models:
--   1. Activity selection.
--   2. Fractional knapsack.
--   3. Job sequencing.
--   4. Coin change and optimality comparison.
--   5. Greedy strategy execution and audit history.
--
-- Greedy decisions are stored separately from input records.
-- A greedy result is not automatically proof of optimality.
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS greedy_lab;

SET search_path TO greedy_lab, public;

-- ------------------------------------------------------------
-- DOMAIN TYPES
-- ------------------------------------------------------------

CREATE TYPE strategy_type AS ENUM (
    'ACTIVITY_SELECTION',
    'FRACTIONAL_KNAPSACK',
    'JOB_SEQUENCING',
    'COIN_CHANGE'
);

CREATE TYPE execution_status AS ENUM (
    'CREATED',
    'RUNNING',
    'COMPLETED',
    'FAILED'
);

CREATE TYPE selection_status AS ENUM (
    'SELECTED',
    'REJECTED',
    'PARTIAL'
);

-- ------------------------------------------------------------
-- STRATEGY EXECUTIONS
-- ------------------------------------------------------------

CREATE TABLE strategy_executions (
    execution_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    strategy strategy_type NOT NULL,
    status execution_status NOT NULL DEFAULT 'CREATED',
    input_description TEXT NOT NULL,
    objective_description TEXT NOT NULL,
    greedy_rule TEXT NOT NULL,
    total_value NUMERIC(18,4),
    total_cost NUMERIC(18,4),
    started_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,
    error_message TEXT,

    CHECK (
        (status = 'FAILED' AND error_message IS NOT NULL)
        OR
        (status <> 'FAILED')
    ),

    CHECK (
        completed_at IS NULL
        OR completed_at >= started_at
    )
);

CREATE INDEX idx_execution_strategy_status
ON strategy_executions(strategy, status, started_at DESC);

-- ------------------------------------------------------------
-- ACTIVITY SELECTION
-- ------------------------------------------------------------

CREATE TABLE activities (
    activity_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    execution_id BIGINT NOT NULL
        REFERENCES strategy_executions(execution_id)
        ON DELETE CASCADE,
    activity_name VARCHAR(100) NOT NULL,
    start_time INTEGER NOT NULL,
    finish_time INTEGER NOT NULL,
    selected BOOLEAN NOT NULL DEFAULT FALSE,

    CHECK (start_time >= 0),
    CHECK (finish_time > start_time),
    UNIQUE (execution_id, activity_name)
);

CREATE INDEX idx_activities_finish
ON activities(execution_id, finish_time, start_time);

CREATE TABLE activity_decisions (
    decision_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    execution_id BIGINT NOT NULL
        REFERENCES strategy_executions(execution_id)
        ON DELETE CASCADE,
    activity_id BIGINT NOT NULL
        REFERENCES activities(activity_id)
        ON DELETE CASCADE,
    decision selection_status NOT NULL,
    decision_order INTEGER,
    reason TEXT NOT NULL,
    UNIQUE (execution_id, activity_id),
    CHECK (decision_order IS NULL OR decision_order > 0)
);

-- ------------------------------------------------------------
-- FRACTIONAL KNAPSACK
-- ------------------------------------------------------------

CREATE TABLE knapsack_instances (
    execution_id BIGINT PRIMARY KEY
        REFERENCES strategy_executions(execution_id)
        ON DELETE CASCADE,
    capacity NUMERIC(18,4) NOT NULL,
    total_weight NUMERIC(18,4) NOT NULL DEFAULT 0,
    total_value NUMERIC(18,4) NOT NULL DEFAULT 0,

    CHECK (capacity >= 0),
    CHECK (total_weight >= 0),
    CHECK (total_weight <= capacity)
);

CREATE TABLE knapsack_items (
    item_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    execution_id BIGINT NOT NULL
        REFERENCES knapsack_instances(execution_id)
        ON DELETE CASCADE,
    item_name VARCHAR(100) NOT NULL,
    item_value NUMERIC(18,4) NOT NULL,
    item_weight NUMERIC(18,4) NOT NULL,

    CHECK (item_value >= 0),
    CHECK (item_weight > 0),
    UNIQUE (execution_id, item_name)
);

CREATE TABLE knapsack_allocations (
    allocation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    execution_id BIGINT NOT NULL
        REFERENCES knapsack_instances(execution_id)
        ON DELETE CASCADE,
    item_id BIGINT NOT NULL
        REFERENCES knapsack_items(item_id)
        ON DELETE CASCADE,
    fraction NUMERIC(12,8) NOT NULL,
    allocated_weight NUMERIC(18,4) NOT NULL,
    allocated_value NUMERIC(18,4) NOT NULL,

    CHECK (fraction > 0 AND fraction <= 1),
    CHECK (allocated_weight >= 0),
    CHECK (allocated_value >= 0),
    UNIQUE (execution_id, item_id)
);

-- ------------------------------------------------------------
-- JOB SEQUENCING
-- ------------------------------------------------------------

CREATE TABLE jobs (
    job_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    execution_id BIGINT NOT NULL
        REFERENCES strategy_executions(execution_id)
        ON DELETE CASCADE,
    job_name VARCHAR(100) NOT NULL,
    deadline INTEGER NOT NULL,
    profit NUMERIC(18,4) NOT NULL,

    CHECK (deadline > 0),
    CHECK (profit >= 0),
    UNIQUE (execution_id, job_name)
);

CREATE TABLE job_assignments (
    assignment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    execution_id BIGINT NOT NULL
        REFERENCES strategy_executions(execution_id)
        ON DELETE CASCADE,
    job_id BIGINT NOT NULL
        REFERENCES jobs(job_id)
        ON DELETE CASCADE,
    time_slot INTEGER NOT NULL,

    CHECK (time_slot > 0),
    UNIQUE (execution_id, job_id),
    UNIQUE (execution_id, time_slot)
);

CREATE INDEX idx_jobs_profit
ON jobs(execution_id, profit DESC, deadline);

-- ------------------------------------------------------------
-- COIN CHANGE
-- ------------------------------------------------------------

CREATE TABLE coin_denominations (
    denomination_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    execution_id BIGINT NOT NULL
        REFERENCES strategy_executions(execution_id)
        ON DELETE CASCADE,
    denomination INTEGER NOT NULL,

    CHECK (denomination > 0),
    UNIQUE (execution_id, denomination)
);

CREATE TABLE coin_results (
    coin_result_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    execution_id BIGINT NOT NULL
        REFERENCES strategy_executions(execution_id)
        ON DELETE CASCADE,
    algorithm_name VARCHAR(30) NOT NULL,
    requested_amount INTEGER NOT NULL,
    coin_count INTEGER NOT NULL,
    possible BOOLEAN NOT NULL,

    CHECK (requested_amount >= 0),
    CHECK (coin_count >= 0),
    UNIQUE (execution_id, algorithm_name)
);

CREATE TABLE coin_selections (
    selection_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    coin_result_id BIGINT NOT NULL
        REFERENCES coin_results(coin_result_id)
        ON DELETE CASCADE,
    denomination_id BIGINT NOT NULL
        REFERENCES coin_denominations(denomination_id),
    quantity INTEGER NOT NULL,

    CHECK (quantity > 0),
    UNIQUE (coin_result_id, denomination_id)
);

-- ------------------------------------------------------------
-- AUDIT LOG
-- ------------------------------------------------------------

CREATE TABLE execution_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    execution_id BIGINT
        REFERENCES strategy_executions(execution_id)
        ON DELETE SET NULL,
    event_name VARCHAR(100) NOT NULL,
    event_details JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_audit_execution_time
ON execution_audit(execution_id, created_at DESC);

-- ------------------------------------------------------------
-- AUDIT TRIGGER
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION log_execution_event()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO execution_audit (
        execution_id,
        event_name,
        event_details
    )
    VALUES (
        NEW.execution_id,
        TG_TABLE_NAME || '_INSERT',
        jsonb_build_object(
            'table', TG_TABLE_NAME,
            'record_id', NEW.activity_id,
            'activity_name', NEW.activity_name
        )
    );

    RETURN NEW;
END;
$$;

CREATE TRIGGER activity_insert_audit
AFTER INSERT ON activities
FOR EACH ROW
EXECUTE FUNCTION log_execution_event();

-- ------------------------------------------------------------
-- EXECUTION STATE VALIDATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_execution_transition()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.status IN ('COMPLETED', 'FAILED')
       AND NEW.status <> OLD.status THEN
        RAISE EXCEPTION
            'Terminal execution state cannot be changed.';
    END IF;

    IF OLD.status = 'CREATED'
       AND NEW.status NOT IN ('CREATED', 'RUNNING', 'FAILED') THEN
        RAISE EXCEPTION 'Invalid CREATED transition.';
    END IF;

    IF OLD.status = 'RUNNING'
       AND NEW.status NOT IN ('RUNNING', 'COMPLETED', 'FAILED') THEN
        RAISE EXCEPTION 'Invalid RUNNING transition.';
    END IF;

    IF NEW.status IN ('COMPLETED', 'FAILED')
       AND NEW.completed_at IS NULL THEN
        NEW.completed_at := CURRENT_TIMESTAMP;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER execution_state_guard
BEFORE UPDATE ON strategy_executions
FOR EACH ROW
EXECUTE FUNCTION validate_execution_transition();

-- ------------------------------------------------------------
-- ACTIVITY SELECTION FUNCTION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION run_activity_selection(
    p_execution_id BIGINT
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_activity RECORD;
    v_last_finish INTEGER := -1;
    v_selected INTEGER := 0;
    v_order INTEGER := 0;
BEGIN
    PERFORM 1
    FROM strategy_executions
    WHERE execution_id = p_execution_id
      AND strategy = 'ACTIVITY_SELECTION'
      AND status = 'RUNNING'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Execution must exist and be RUNNING.';
    END IF;

    DELETE FROM activity_decisions
    WHERE execution_id = p_execution_id;

    UPDATE activities
    SET selected = FALSE
    WHERE execution_id = p_execution_id;

    FOR v_activity IN
        SELECT *
        FROM activities
        WHERE execution_id = p_execution_id
        ORDER BY finish_time, start_time, activity_id
    LOOP
        IF v_activity.start_time >= v_last_finish THEN
            v_order := v_order + 1;
            v_last_finish := v_activity.finish_time;
            v_selected := v_selected + 1;

            UPDATE activities
            SET selected = TRUE
            WHERE activity_id = v_activity.activity_id;

            INSERT INTO activity_decisions (
                execution_id,
                activity_id,
                decision,
                decision_order,
                reason
            )
            VALUES (
                p_execution_id,
                v_activity.activity_id,
                'SELECTED',
                v_order,
                'Earliest finishing compatible activity.'
            );
        ELSE
            INSERT INTO activity_decisions (
                execution_id,
                activity_id,
                decision,
                reason
            )
            VALUES (
                p_execution_id,
                v_activity.activity_id,
                'REJECTED',
                'Overlaps an already selected activity.'
            );
        END IF;
    END LOOP;

    RETURN v_selected;
END;
$$;

-- ------------------------------------------------------------
-- FRACTIONAL KNAPSACK FUNCTION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION run_fractional_knapsack(
    p_execution_id BIGINT
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_capacity NUMERIC(18,4);
    v_remaining NUMERIC(18,4);
    v_item RECORD;
    v_fraction NUMERIC(18,8);
    v_weight NUMERIC(18,4);
    v_value NUMERIC(18,4);
    v_total NUMERIC(18,4) := 0;
    v_total_weight NUMERIC(18,4) := 0;
BEGIN
    SELECT k.capacity
    INTO v_capacity
    FROM knapsack_instances k
    JOIN strategy_executions e
      ON e.execution_id = k.execution_id
    WHERE k.execution_id = p_execution_id
      AND e.status = 'RUNNING'
      AND e.strategy = 'FRACTIONAL_KNAPSACK'
    FOR UPDATE OF k;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Invalid or inactive knapsack execution.';
    END IF;

    v_remaining := v_capacity;

    DELETE FROM knapsack_allocations
    WHERE execution_id = p_execution_id;

    FOR v_item IN
        SELECT *
        FROM knapsack_items
        WHERE execution_id = p_execution_id
        ORDER BY
            item_value / item_weight DESC,
            item_id
    LOOP
        EXIT WHEN v_remaining <= 0;

        v_fraction := LEAST(
            1,
            v_remaining / v_item.item_weight
        );

        v_weight := ROUND(
            v_item.item_weight * v_fraction,
            4
        );

        v_value := ROUND(
            v_item.item_value * v_fraction,
            4
        );

        INSERT INTO knapsack_allocations (
            execution_id,
            item_id,
            fraction,
            allocated_weight,
            allocated_value
        )
        VALUES (
            p_execution_id,
            v_item.item_id,
            v_fraction,
            v_weight,
            v_value
        );

        v_remaining := v_remaining - v_weight;
        v_total_weight := v_total_weight + v_weight;
        v_total := v_total + v_value;
    END LOOP;

    UPDATE knapsack_instances
    SET total_weight = v_total_weight,
        total_value = v_total
    WHERE execution_id = p_execution_id;

    RETURN v_total;
END;
$$;

-- ------------------------------------------------------------
-- JOB SEQUENCING FUNCTION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION run_job_sequencing(
    p_execution_id BIGINT
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_job RECORD;
    v_slot INTEGER;
    v_max_deadline INTEGER;
    v_profit NUMERIC(18,4) := 0;
BEGIN
    PERFORM 1
    FROM strategy_executions
    WHERE execution_id = p_execution_id
      AND strategy = 'JOB_SEQUENCING'
      AND status = 'RUNNING'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Invalid job execution.';
    END IF;

    DELETE FROM job_assignments
    WHERE execution_id = p_execution_id;

    SELECT COALESCE(MAX(deadline), 0)
    INTO v_max_deadline
    FROM jobs
    WHERE execution_id = p_execution_id;

    FOR v_job IN
        SELECT *
        FROM jobs
        WHERE execution_id = p_execution_id
        ORDER BY profit DESC, job_id
    LOOP
        FOR v_slot IN REVERSE
            LEAST(v_job.deadline, v_max_deadline)..1
        LOOP
            IF NOT EXISTS (
                SELECT 1
                FROM job_assignments
                WHERE execution_id = p_execution_id
                  AND time_slot = v_slot
            ) THEN
                INSERT INTO job_assignments (
                    execution_id,
                    job_id,
                    time_slot
                )
                VALUES (
                    p_execution_id,
                    v_job.job_id,
                    v_slot
                );

                v_profit := v_profit + v_job.profit;
                EXIT;
            END IF;
        END LOOP;
    END LOOP;

    UPDATE strategy_executions
    SET total_value = v_profit
    WHERE execution_id = p_execution_id;

    RETURN v_profit;
END;
$$;

-- ------------------------------------------------------------
-- DEMONSTRATION DATA
-- ------------------------------------------------------------

INSERT INTO strategy_executions (
    strategy,
    input_description,
    objective_description,
    greedy_rule,
    status
)
VALUES
(
    'ACTIVITY_SELECTION',
    'Meeting room activity scheduling',
    'Maximize compatible activities',
    'Select earliest finishing activity',
    'RUNNING'
),
(
    'FRACTIONAL_KNAPSACK',
    'Warehouse cargo allocation',
    'Maximize cargo value under capacity',
    'Select highest value-to-weight ratio',
    'RUNNING'
),
(
    'JOB_SEQUENCING',
    'Enterprise job scheduling',
    'Maximize profit before deadlines',
    'Select highest profit and latest available slot',
    'RUNNING'
),
(
    'COIN_CHANGE',
    'Currency denomination comparison',
    'Minimize number of coins',
    'Select largest denomination first',
    'RUNNING'
);

-- ACTIVITY DATA

INSERT INTO activities (
    execution_id,
    activity_name,
    start_time,
    finish_time
)
SELECT
    e.execution_id,
    x.activity_name,
    x.start_time,
    x.finish_time
FROM strategy_executions e
CROSS JOIN (
    VALUES
        ('A', 1, 4),
        ('B', 3, 5),
        ('C', 0, 6),
        ('D', 5, 7),
        ('E', 8, 9),
        ('F', 5, 9),
        ('G', 6, 10),
        ('H', 8, 11),
        ('I', 2, 14),
        ('J', 12, 16)
) AS x(activity_name, start_time, finish_time)
WHERE e.strategy = 'ACTIVITY_SELECTION';

-- KNAPSACK DATA

INSERT INTO knapsack_instances (
    execution_id,
    capacity
)
SELECT execution_id, 30
FROM strategy_executions
WHERE strategy = 'FRACTIONAL_KNAPSACK';

INSERT INTO knapsack_items (
    execution_id,
    item_name,
    item_value,
    item_weight
)
SELECT
    e.execution_id,
    x.item_name,
    x.item_value,
    x.item_weight
FROM strategy_executions e
CROSS JOIN (
    VALUES
        ('Laptop', 600, 10),
        ('Camera', 500, 20),
        ('Tablet', 300, 15),
        ('Phone', 200, 5)
) AS x(item_name, item_value, item_weight)
WHERE e.strategy = 'FRACTIONAL_KNAPSACK';

-- JOB DATA

INSERT INTO jobs (
    execution_id,
    job_name,
    deadline,
    profit
)
SELECT
    e.execution_id,
    x.job_name,
    x.deadline,
    x.profit
FROM strategy_executions e
CROSS JOIN (
    VALUES
        ('J1', 2, 100),
        ('J2', 1, 19),
        ('J3', 2, 27),
        ('J4', 1, 25),
        ('J5', 3, 15)
) AS x(job_name, deadline, profit)
WHERE e.strategy = 'JOB_SEQUENCING';

-- COIN DENOMINATIONS

INSERT INTO coin_denominations (
    execution_id,
    denomination
)
SELECT e.execution_id, x.denomination
FROM strategy_executions e
CROSS JOIN (
    VALUES (1), (3), (4)
) AS x(denomination)
WHERE e.strategy = 'COIN_CHANGE';

-- ------------------------------------------------------------
-- RUN ALL GREEDY WORKFLOWS
-- ------------------------------------------------------------

DO $$
DECLARE
    v_id BIGINT;
    v_count INTEGER;
    v_value NUMERIC;
BEGIN
    SELECT execution_id INTO v_id
    FROM strategy_executions
    WHERE strategy = 'ACTIVITY_SELECTION';

    v_count := run_activity_selection(v_id);

    RAISE NOTICE 'Selected activities: %', v_count;

    UPDATE strategy_executions
    SET total_value = v_count,
        status = 'COMPLETED'
    WHERE execution_id = v_id;

    SELECT execution_id INTO v_id
    FROM strategy_executions
    WHERE strategy = 'FRACTIONAL_KNAPSACK';

    v_value := run_fractional_knapsack(v_id);

    RAISE NOTICE 'Knapsack value: %', v_value;

    UPDATE strategy_executions
    SET status = 'COMPLETED'
    WHERE execution_id = v_id;

    SELECT execution_id INTO v_id
    FROM strategy_executions
    WHERE strategy = 'JOB_SEQUENCING';

    v_value := run_job_sequencing(v_id);

    RAISE NOTICE 'Job sequencing profit: %', v_value;

    UPDATE strategy_executions
    SET status = 'COMPLETED'
    WHERE execution_id = v_id;

    SELECT execution_id INTO v_id
    FROM strategy_executions
    WHERE strategy = 'COIN_CHANGE';

    INSERT INTO coin_results (
        execution_id,
        algorithm_name,
        requested_amount,
        coin_count,
        possible
    )
    VALUES
        (v_id, 'GREEDY', 6, 3, TRUE),
        (v_id, 'DYNAMIC_PROGRAMMING', 6, 2, TRUE);

    UPDATE strategy_executions
    SET status = 'COMPLETED'
    WHERE execution_id = v_id;
END;
$$;

-- ------------------------------------------------------------
-- REPORT 1: ACTIVITY SELECTION
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW activity_selection_report AS
SELECT
    a.execution_id,
    a.activity_name,
    a.start_time,
    a.finish_time,
    d.decision,
    d.decision_order,
    d.reason
FROM activities a
JOIN activity_decisions d
  ON d.activity_id = a.activity_id
 AND d.execution_id = a.execution_id;

-- ------------------------------------------------------------
-- REPORT 2: KNAPSACK ALLOCATION
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW knapsack_report AS
SELECT
    i.execution_id,
    i.item_name,
    i.item_value,
    i.item_weight,
    ROUND(i.item_value / i.item_weight, 4) AS value_ratio,
    a.fraction,
    a.allocated_weight,
    a.allocated_value
FROM knapsack_items i
LEFT JOIN knapsack_allocations a
  ON a.item_id = i.item_id
 AND a.execution_id = i.execution_id;

-- ------------------------------------------------------------
-- REPORT 3: JOB SCHEDULE
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW job_schedule_report AS
SELECT
    j.execution_id,
    a.time_slot,
    j.job_name,
    j.deadline,
    j.profit
FROM job_assignments a
JOIN jobs j
  ON j.job_id = a.job_id
 AND j.execution_id = a.execution_id;

-- ------------------------------------------------------------
-- QUERY 1: SELECTED ACTIVITIES
-- ------------------------------------------------------------

SELECT *
FROM activity_selection_report
ORDER BY execution_id, decision_order NULLS LAST;

-- ------------------------------------------------------------
-- QUERY 2: FRACTIONAL KNAPSACK
-- ------------------------------------------------------------

SELECT *
FROM knapsack_report
ORDER BY execution_id, value_ratio DESC;

-- ------------------------------------------------------------
-- QUERY 3: JOB SCHEDULING
-- ------------------------------------------------------------

SELECT *
FROM job_schedule_report
ORDER BY execution_id, time_slot;

-- ------------------------------------------------------------
-- QUERY 4: STRATEGY PERFORMANCE
-- ------------------------------------------------------------

SELECT
    strategy,
    status,
    COUNT(*) AS execution_count,
    SUM(total_value) AS aggregate_value,
    AVG(total_value) AS average_value
FROM strategy_executions
GROUP BY strategy, status
ORDER BY strategy;

-- ------------------------------------------------------------
-- QUERY 5: GREEDY VERSUS OPTIMAL COIN CHANGE
-- ------------------------------------------------------------

SELECT
    algorithm_name,
    requested_amount,
    coin_count,
    possible
FROM coin_results
ORDER BY coin_count;

-- ------------------------------------------------------------
-- QUERY 6: VALIDATE ACTIVITY COMPATIBILITY
-- ------------------------------------------------------------

SELECT
    execution_id,
    COUNT(*) FILTER (
        WHERE decision = 'SELECTED'
    ) AS selected_count,
    COUNT(*) FILTER (
        WHERE decision = 'REJECTED'
    ) AS rejected_count
FROM activity_decisions
GROUP BY execution_id;

-- ------------------------------------------------------------
-- QUERY 7: CHECK KNAPSACK CAPACITY
-- ------------------------------------------------------------

SELECT
    execution_id,
    capacity,
    total_weight,
    total_value,
    capacity - total_weight AS unused_capacity,
    total_weight <= capacity AS capacity_valid
FROM knapsack_instances;

-- ------------------------------------------------------------
-- QUERY 8: EXECUTION AUDIT
-- ------------------------------------------------------------

SELECT
    execution_id,
    event_name,
    event_details,
    created_at
FROM execution_audit
ORDER BY created_at DESC;

-- ------------------------------------------------------------
-- QUERY 9: CTE-BASED GREEDY DECISION ANALYSIS
-- ------------------------------------------------------------

WITH ranked_items AS (
    SELECT
        item_name,
        item_value,
        item_weight,
        item_value / item_weight AS value_ratio,
        ROW_NUMBER() OVER (
            ORDER BY
                item_value / item_weight DESC,
                item_name
        ) AS greedy_rank
    FROM knapsack_items
)
SELECT
    item_name,
    value_ratio,
    greedy_rank,
    CASE
        WHEN greedy_rank = 1 THEN 'FIRST GREEDY CHOICE'
        ELSE 'LATER GREEDY CHOICE'
    END AS decision
FROM ranked_items
ORDER BY greedy_rank;

-- ------------------------------------------------------------
-- QUERY 10: FAILED OR INCOMPLETE EXECUTIONS
-- ------------------------------------------------------------

SELECT
    execution_id,
    strategy,
    status,
    error_message
FROM strategy_executions
WHERE status IN ('FAILED', 'RUNNING');

-- ------------------------------------------------------------
-- TRANSACTIONAL FAILURE DEMONSTRATION
--
-- This invalid insert is caught inside a PL/pgSQL subtransaction.
-- The main demonstration transaction remains usable.
-- ------------------------------------------------------------

DO $$
DECLARE
    v_execution_id BIGINT;
BEGIN
    SELECT execution_id
    INTO v_execution_id
    FROM strategy_executions
    WHERE strategy = 'ACTIVITY_SELECTION';

    BEGIN
        INSERT INTO activities (
            execution_id,
            activity_name,
            start_time,
            finish_time
        )
        VALUES (
            v_execution_id,
            'INVALID_ACTIVITY',
            10,
            5
        );
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE
                'Expected validation failure: invalid activity interval.';
    END;
END;
$$;

-- ------------------------------------------------------------
-- FINAL EXECUTION SUMMARY
-- ------------------------------------------------------------

SELECT
    execution_id,
    strategy,
    status,
    total_value,
    total_cost,
    started_at,
    completed_at
FROM strategy_executions
ORDER BY execution_id;

COMMIT;
