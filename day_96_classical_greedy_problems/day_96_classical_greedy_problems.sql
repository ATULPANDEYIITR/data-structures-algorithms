-- ============================================================
-- CLASSICAL GREEDY ALGORITHMS
-- PostgreSQL 14+
--
-- Implemented algorithms:
-- 1. Activity Selection
-- 2. Fractional Knapsack
-- 3. Job Sequencing with Deadlines
-- 4. Interval Scheduling
-- 5. Minimum Railway Platforms
--
-- The schema separates input records, algorithm execution,
-- and computed scheduling results.
-- ============================================================

BEGIN;

DROP SCHEMA IF EXISTS greedy_lab CASCADE;
CREATE SCHEMA greedy_lab;

SET search_path TO greedy_lab, public;

-- ============================================================
-- 1. DOMAIN TABLES
-- ============================================================

CREATE TABLE activities (
    activity_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    activity_code VARCHAR(40) NOT NULL UNIQUE,
    start_time NUMERIC(12, 3) NOT NULL,
    finish_time NUMERIC(12, 3) NOT NULL,
    CHECK (start_time >= 0),
    CHECK (finish_time > start_time)
);

CREATE TABLE knapsack_items (
    item_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    item_code VARCHAR(40) NOT NULL UNIQUE,
    weight NUMERIC(14, 4) NOT NULL,
    value NUMERIC(14, 4) NOT NULL,
    CHECK (weight > 0),
    CHECK (value >= 0)
);

CREATE TABLE jobs (
    job_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    job_code VARCHAR(40) NOT NULL UNIQUE,
    deadline INTEGER NOT NULL,
    profit NUMERIC(14, 4) NOT NULL,
    CHECK (deadline >= 1),
    CHECK (profit >= 0)
);

CREATE TABLE train_schedules (
    train_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    train_code VARCHAR(40) NOT NULL UNIQUE,
    arrival_minute INTEGER NOT NULL,
    departure_minute INTEGER NOT NULL,
    CHECK (arrival_minute BETWEEN 0 AND 1439),
    CHECK (departure_minute BETWEEN 0 AND 1439),
    CHECK (arrival_minute <> departure_minute)
);

-- ============================================================
-- 2. EXECUTION AND RESULT TABLES
-- ============================================================

CREATE TYPE execution_status AS ENUM (
    'PENDING',
    'RUNNING',
    'COMPLETED',
    'FAILED'
);

CREATE TABLE algorithm_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    algorithm_name VARCHAR(60) NOT NULL,
    status execution_status NOT NULL DEFAULT 'PENDING',
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    execution_message TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (
        completed_at IS NULL
        OR started_at IS NULL
        OR completed_at >= started_at
    )
);

CREATE TABLE activity_results (
    run_id BIGINT NOT NULL REFERENCES algorithm_runs(run_id)
        ON DELETE CASCADE,
    activity_id BIGINT NOT NULL REFERENCES activities(activity_id),
    selection_order INTEGER NOT NULL,
    PRIMARY KEY (run_id, activity_id),
    UNIQUE (run_id, selection_order),
    CHECK (selection_order > 0)
);

CREATE TABLE knapsack_results (
    run_id BIGINT NOT NULL REFERENCES algorithm_runs(run_id)
        ON DELETE CASCADE,
    item_id BIGINT NOT NULL REFERENCES knapsack_items(item_id),
    fraction NUMERIC(14, 10) NOT NULL,
    allocated_weight NUMERIC(14, 4) NOT NULL,
    allocated_value NUMERIC(14, 4) NOT NULL,
    PRIMARY KEY (run_id, item_id),
    CHECK (fraction > 0 AND fraction <= 1),
    CHECK (allocated_weight > 0),
    CHECK (allocated_value >= 0)
);

CREATE TABLE job_results (
    run_id BIGINT NOT NULL REFERENCES algorithm_runs(run_id)
        ON DELETE CASCADE,
    job_id BIGINT NOT NULL REFERENCES jobs(job_id),
    assigned_slot INTEGER NOT NULL,
    PRIMARY KEY (run_id, job_id),
    UNIQUE (run_id, assigned_slot),
    CHECK (assigned_slot > 0)
);

CREATE TABLE platform_results (
    run_id BIGINT NOT NULL REFERENCES algorithm_runs(run_id)
        ON DELETE CASCADE,
    required_platforms INTEGER NOT NULL,
    PRIMARY KEY (run_id),
    CHECK (required_platforms >= 0)
);

-- ============================================================
-- 3. PERFORMANCE INDEXES
-- ============================================================

CREATE INDEX idx_activities_finish
    ON activities(finish_time, start_time);

CREATE INDEX idx_items_ratio
    ON knapsack_items((value / weight) DESC);

CREATE INDEX idx_jobs_profit
    ON jobs(profit DESC, deadline);

CREATE INDEX idx_train_arrival
    ON train_schedules(arrival_minute);

CREATE INDEX idx_algorithm_runs_status
    ON algorithm_runs(status, created_at DESC);

-- ============================================================
-- 4. INTEGRITY TRIGGERS
-- ============================================================

CREATE OR REPLACE FUNCTION validate_algorithm_run_transition()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN

        IF OLD.status IN ('COMPLETED', 'FAILED')
           AND NEW.status <> OLD.status THEN
            RAISE EXCEPTION
                'Terminal algorithm execution cannot be reopened.';
        END IF;

        IF OLD.status = 'PENDING'
           AND NEW.status NOT IN ('PENDING', 'RUNNING', 'FAILED') THEN
            RAISE EXCEPTION
                'Invalid transition from PENDING.';
        END IF;

        IF OLD.status = 'RUNNING'
           AND NEW.status NOT IN ('RUNNING', 'COMPLETED', 'FAILED') THEN
            RAISE EXCEPTION
                'Invalid transition from RUNNING.';
        END IF;
    END IF;

    IF NEW.status = 'RUNNING' AND NEW.started_at IS NULL THEN
        NEW.started_at := clock_timestamp();
    END IF;

    IF NEW.status IN ('COMPLETED', 'FAILED') THEN
        NEW.completed_at := clock_timestamp();
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_algorithm_run_transition
BEFORE UPDATE ON algorithm_runs
FOR EACH ROW
EXECUTE FUNCTION validate_algorithm_run_transition();

CREATE OR REPLACE FUNCTION validate_knapsack_result()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    expected_weight NUMERIC(14, 4);
    expected_value NUMERIC(14, 4);
BEGIN
    SELECT weight * NEW.fraction,
           value * NEW.fraction
    INTO expected_weight, expected_value
    FROM knapsack_items
    WHERE item_id = NEW.item_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Knapsack item does not exist.';
    END IF;

    IF ABS(NEW.allocated_weight - expected_weight) > 0.0001
       OR ABS(NEW.allocated_value - expected_value) > 0.0001 THEN
        RAISE EXCEPTION
            'Allocated weight or value does not match the item fraction.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_knapsack_result_validation
BEFORE INSERT OR UPDATE ON knapsack_results
FOR EACH ROW
EXECUTE FUNCTION validate_knapsack_result();

-- ============================================================
-- 5. ACTIVITY SELECTION
-- ============================================================

CREATE OR REPLACE FUNCTION select_activities()
RETURNS TABLE (
    selection_order BIGINT,
    activity_code VARCHAR,
    start_time NUMERIC,
    finish_time NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    record_item RECORD;
    last_finish NUMERIC := '-Infinity'::NUMERIC;
    position BIGINT := 0;
BEGIN
    FOR record_item IN
        SELECT a.activity_code, a.start_time, a.finish_time
        FROM activities a
        ORDER BY a.finish_time, a.start_time, a.activity_code
    LOOP
        IF record_item.start_time >= last_finish THEN
            position := position + 1;
            last_finish := record_item.finish_time;

            selection_order := position;
            activity_code := record_item.activity_code;
            start_time := record_item.start_time;
            finish_time := record_item.finish_time;

            RETURN NEXT;
        END IF;
    END LOOP;
END;
$$;

-- ============================================================
-- 6. FRACTIONAL KNAPSACK
-- ============================================================

CREATE OR REPLACE FUNCTION solve_fractional_knapsack(
    p_capacity NUMERIC
)
RETURNS TABLE (
    item_code VARCHAR,
    fraction_taken NUMERIC,
    allocated_weight NUMERIC,
    allocated_value NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    record_item RECORD;
    remaining NUMERIC := p_capacity;
    quantity NUMERIC;
BEGIN
    IF p_capacity IS NULL OR p_capacity < 0 THEN
        RAISE EXCEPTION 'Capacity must be non-negative.';
    END IF;

    FOR record_item IN
        SELECT k.item_code, k.weight, k.value,
               k.value / k.weight AS value_ratio
        FROM knapsack_items k
        ORDER BY value_ratio DESC, k.item_code
    LOOP
        EXIT WHEN remaining <= 0;

        quantity := LEAST(
            1::NUMERIC,
            remaining / record_item.weight
        );

        item_code := record_item.item_code;
        fraction_taken := quantity;
        allocated_weight := record_item.weight * quantity;
        allocated_value := record_item.value * quantity;

        remaining := remaining - allocated_weight;

        RETURN NEXT;
    END LOOP;
END;
$$;

-- ============================================================
-- 7. JOB SEQUENCING WITH DEADLINES
-- ============================================================

CREATE OR REPLACE FUNCTION sequence_jobs()
RETURNS TABLE (
    job_code VARCHAR,
    assigned_slot INTEGER,
    scheduled_profit NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    record_job RECORD;
    maximum_deadline INTEGER;
    slot INTEGER;
    total_jobs INTEGER;
    parent_slots INTEGER[];
BEGIN
    SELECT COUNT(*)::INTEGER,
           COALESCE(
               LEAST(COUNT(*)::INTEGER, MAX(deadline)),
               0
           )
    INTO total_jobs, maximum_deadline
    FROM jobs;

    IF total_jobs = 0 OR maximum_deadline = 0 THEN
        RETURN;
    END IF;

    parent_slots := ARRAY(
        SELECT generate_series(0, maximum_deadline)
    );

    FOR record_job IN
        SELECT j.job_code,
               j.deadline,
               j.profit
        FROM jobs j
        ORDER BY j.profit DESC,
                 j.deadline ASC,
                 j.job_code
    LOOP
        slot := LEAST(record_job.deadline, maximum_deadline);

        -- Find the latest unoccupied slot.
        WHILE slot > 0 AND parent_slots[slot + 1] <> slot LOOP
            slot := parent_slots[slot + 1];
        END LOOP;

        IF slot > 0 THEN
            job_code := record_job.job_code;
            assigned_slot := slot;
            scheduled_profit := record_job.profit;

            -- Occupy the slot and connect it to its predecessor.
            parent_slots[slot + 1] := slot - 1;

            -- Compress the path of any previously occupied slots.
            FOR slot IN REVERSE maximum_deadline..1 LOOP
                IF parent_slots[slot + 1] <> slot THEN
                    parent_slots[slot + 1] :=
                        parent_slots[parent_slots[slot + 1] + 1];
                END IF;
            END LOOP;

            RETURN NEXT;
        END IF;
    END LOOP;
END;
$$;

-- ============================================================
-- 8. INTERVAL SCHEDULING
-- ============================================================

CREATE OR REPLACE FUNCTION schedule_intervals()
RETURNS TABLE (
    selection_order BIGINT,
    activity_code VARCHAR,
    start_time NUMERIC,
    finish_time NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    record_item RECORD;
    last_finish NUMERIC := '-Infinity'::NUMERIC;
    position BIGINT := 0;
BEGIN
    FOR record_item IN
        SELECT a.activity_code, a.start_time, a.finish_time
        FROM activities a
        ORDER BY a.finish_time, a.start_time, a.activity_code
    LOOP
        IF record_item.start_time >= last_finish THEN
            position := position + 1;
            last_finish := record_item.finish_time;

            selection_order := position;
            activity_code := record_item.activity_code;
            start_time := record_item.start_time;
            finish_time := record_item.finish_time;

            RETURN NEXT;
        END IF;
    END LOOP;
END;
$$;

-- ============================================================
-- 9. MINIMUM RAILWAY PLATFORMS
-- ============================================================

CREATE OR REPLACE FUNCTION calculate_minimum_platforms()
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    event_record RECORD;
    occupied INTEGER := 0;
    maximum_occupied INTEGER := 0;
    normalized_departure INTEGER;
BEGIN
    FOR event_record IN
        SELECT t.train_code,
               t.arrival_minute AS event_time,
               1 AS event_change
        FROM train_schedules t

        UNION ALL

        SELECT t.train_code,
               CASE
                   WHEN t.departure_minute < t.arrival_minute
                   THEN t.departure_minute + 1440
                   ELSE t.departure_minute
               END AS event_time,
               -1 AS event_change
        FROM train_schedules t

        ORDER BY event_time, event_change DESC, train_code
    LOOP
        occupied := occupied + event_record.event_change;

        IF occupied < 0 THEN
            RAISE EXCEPTION 'Invalid train occupancy state.';
        END IF;

        maximum_occupied := GREATEST(
            maximum_occupied,
            occupied
        );
    END LOOP;

    RETURN maximum_occupied;
END;
$$;

-- ============================================================
-- 10. RESULT VIEWS
-- ============================================================

CREATE OR REPLACE VIEW activity_schedule_report AS
SELECT
    ar.run_id,
    ar.selection_order,
    a.activity_code,
    a.start_time,
    a.finish_time
FROM activity_results ar
JOIN activities a USING (activity_id);

CREATE OR REPLACE VIEW job_schedule_report AS
SELECT
    jr.run_id,
    jr.assigned_slot,
    j.job_code,
    j.deadline,
    j.profit
FROM job_results jr
JOIN jobs j USING (job_id);

CREATE OR REPLACE VIEW knapsack_report AS
SELECT
    kr.run_id,
    k.item_code,
    kr.fraction,
    kr.allocated_weight,
    kr.allocated_value
FROM knapsack_results kr
JOIN knapsack_items k USING (item_id);

-- ============================================================
-- 11. SAMPLE INPUT DATA
-- ============================================================

INSERT INTO activities (
    activity_code, start_time, finish_time
)
VALUES
    ('A1', 1, 3),
    ('A2', 2, 5),
    ('A3', 4, 7),
    ('A4', 1, 8),
    ('A5', 8, 10),
    ('A6', 9, 11);

INSERT INTO knapsack_items (
    item_code, weight, value
)
VALUES
    ('I1', 10, 60),
    ('I2', 20, 100),
    ('I3', 30, 120);

INSERT INTO jobs (
    job_code, deadline, profit
)
VALUES
    ('J1', 2, 100),
    ('J2', 1, 19),
    ('J3', 2, 27),
    ('J4', 1, 25),
    ('J5', 3, 15);

INSERT INTO train_schedules (
    train_code, arrival_minute, departure_minute
)
VALUES
    ('T1', 900, 940),
    ('T2', 910, 1200),
    ('T3', 950, 1120),
    ('T4', 1100, 1130),
    ('T5', 1500 % 1440, 1800 % 1440);

-- ============================================================
-- 12. EXECUTION EXAMPLES
-- ============================================================

-- Activity selection.
SELECT * FROM select_activities();

-- Fractional knapsack with capacity 50.
SELECT * FROM solve_fractional_knapsack(50);

-- Job sequencing.
SELECT * FROM sequence_jobs();

-- Interval scheduling.
SELECT * FROM schedule_intervals();

-- Minimum railway platforms.
SELECT calculate_minimum_platforms();

-- ============================================================
-- 13. AGGREGATION AND VALIDATION REPORTS
-- ============================================================

-- Total value and weight available.
SELECT
    SUM(weight) AS available_weight,
    SUM(value) AS available_value,
    COUNT(*) AS item_count
FROM knapsack_items;

-- Item value density.
SELECT
    item_code,
    weight,
    value,
    ROUND(value / weight, 4) AS value_density
FROM knapsack_items
ORDER BY value_density DESC;

-- Job profitability.
SELECT
    COUNT(*) AS total_jobs,
    MAX(deadline) AS maximum_deadline,
    SUM(profit) AS total_available_profit,
    AVG(profit) AS average_profit
FROM jobs;

-- Interval duration report.
SELECT
    activity_code,
    start_time,
    finish_time,
    finish_time - start_time AS duration
FROM activities
ORDER BY finish_time;

-- Check overlapping train occupancy using event aggregation.
WITH events AS (
    SELECT arrival_minute AS event_time, 1 AS change
    FROM train_schedules

    UNION ALL

    SELECT
        CASE
            WHEN departure_minute < arrival_minute
            THEN departure_minute + 1440
            ELSE departure_minute
        END,
        -1
    FROM train_schedules
),
occupancy AS (
    SELECT
        event_time,
        SUM(change) OVER (
            ORDER BY event_time, change DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS occupied
    FROM events
)
SELECT MAX(occupied) AS minimum_platforms
FROM occupancy;

-- ============================================================
-- 14. TRANSACTIONAL RESULT PERSISTENCE
-- ============================================================

DO $$
DECLARE
    new_run_id BIGINT;
    record_item RECORD;
    result_order INTEGER := 0;
BEGIN
    INSERT INTO algorithm_runs (
        algorithm_name,
        status,
        execution_message
    )
    VALUES (
        'ACTIVITY_SELECTION',
        'PENDING',
        'Activity selection demonstration.'
    )
    RETURNING run_id INTO new_run_id;

    UPDATE algorithm_runs
    SET status = 'RUNNING'
    WHERE run_id = new_run_id;

    FOR record_item IN
        SELECT *
        FROM select_activities()
    LOOP
        result_order := result_order + 1;

        INSERT INTO activity_results (
            run_id,
            activity_id,
            selection_order
        )
        SELECT
            new_run_id,
            activity_id,
            result_order
        FROM activities
        WHERE activity_code = record_item.activity_code;
    END LOOP;

    UPDATE algorithm_runs
    SET
        status = 'COMPLETED',
        execution_message = 'Activity schedule persisted.'
    WHERE run_id = new_run_id;

EXCEPTION
    WHEN OTHERS THEN
        RAISE;
END;
$$;

-- ============================================================
-- 15. RETRIEVAL AND REPORTING
-- ============================================================

SELECT
    r.run_id,
    r.algorithm_name,
    r.status,
    r.started_at,
    r.completed_at,
    r.execution_message
FROM algorithm_runs r
ORDER BY r.run_id;

SELECT *
FROM activity_schedule_report
ORDER BY run_id, selection_order;

SELECT
    COUNT(*) AS selected_activities
FROM activity_results;

SELECT
    run_id,
    SUM(allocated_weight) AS used_capacity,
    SUM(allocated_value) AS total_value
FROM knapsack_results
GROUP BY run_id;

SELECT
    run_id,
    SUM(j.profit) AS total_scheduled_profit,
    COUNT(*) AS scheduled_jobs
FROM job_results jr
JOIN jobs j USING (job_id)
GROUP BY run_id;

-- ============================================================
-- 16. EDGE CASE VALIDATION
-- ============================================================

-- Empty input behavior is represented by the algorithms'
-- empty result sets and zero platform count.

SELECT calculate_minimum_platforms()
WHERE NOT EXISTS (
    SELECT 1 FROM train_schedules
);

-- Check invalid negative capacity.
DO $$
BEGIN
    BEGIN
        PERFORM * FROM solve_fractional_knapsack(-10);
        RAISE EXCEPTION
            'Negative capacity should have been rejected.';
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLERRM NOT LIKE 'Capacity must be non-negative.%' THEN
                RAISE;
            END IF;
            RAISE NOTICE 'Negative capacity correctly rejected.';
    END;
END;
$$;

-- Inspect execution states.
SELECT status, COUNT(*) AS execution_count
FROM algorithm_runs
GROUP BY status
ORDER BY status;

COMMIT;
