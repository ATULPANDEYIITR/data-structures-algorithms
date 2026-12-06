-- ============================================================
-- ADVANCED GREEDY ALGORITHMS
-- PostgreSQL 15+
--
-- Domains:
-- 1. Huffman frequency analysis
-- 2. Interval merging
-- 3. Activity selection
-- 4. Resource allocation
-- 5. Deadline-based job scheduling
-- 6. Optimization reporting
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS greedy_lab;

SET search_path TO greedy_lab, public;

-- ------------------------------------------------------------
-- DOMAIN TABLES
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS optimization_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_name VARCHAR(120) NOT NULL,
    algorithm VARCHAR(40) NOT NULL,
    execution_status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,
    input_count INTEGER NOT NULL DEFAULT 0,
    output_count INTEGER NOT NULL DEFAULT 0,
    objective_value NUMERIC(18,4) NOT NULL DEFAULT 0,

    CONSTRAINT valid_algorithm CHECK (
        algorithm IN (
            'HUFFMAN',
            'INTERVAL_MERGING',
            'ACTIVITY_SELECTION',
            'RESOURCE_ALLOCATION',
            'JOB_SCHEDULING'
        )
    ),

    CONSTRAINT valid_run_status CHECK (
        execution_status IN (
            'PENDING',
            'RUNNING',
            'COMPLETED',
            'FAILED'
        )
    ),

    CONSTRAINT valid_run_counts CHECK (
        input_count >= 0 AND output_count >= 0
    )
);

CREATE TABLE IF NOT EXISTS huffman_symbols (
    symbol_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id BIGINT NOT NULL REFERENCES optimization_runs(run_id)
        ON DELETE CASCADE,
    symbol TEXT NOT NULL,
    frequency BIGINT NOT NULL,
    code TEXT,

    CONSTRAINT valid_symbol CHECK (length(symbol) = 1),
    CONSTRAINT valid_frequency CHECK (frequency > 0),
    CONSTRAINT valid_code CHECK (
        code IS NULL OR code ~ '^[01]+$'
    ),
    UNIQUE (run_id, symbol)
);

CREATE TABLE IF NOT EXISTS intervals (
    interval_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id BIGINT NOT NULL REFERENCES optimization_runs(run_id)
        ON DELETE CASCADE,
    start_time INTEGER NOT NULL,
    end_time INTEGER NOT NULL,
    interval_type VARCHAR(20) NOT NULL DEFAULT 'GENERAL',

    CONSTRAINT valid_interval CHECK (start_time <= end_time),
    CONSTRAINT valid_interval_type CHECK (
        interval_type IN ('GENERAL', 'ACTIVITY', 'RESERVATION')
    )
);

CREATE TABLE IF NOT EXISTS merged_intervals (
    merged_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id BIGINT NOT NULL REFERENCES optimization_runs(run_id)
        ON DELETE CASCADE,
    start_time INTEGER NOT NULL,
    end_time INTEGER NOT NULL,

    CONSTRAINT valid_merged_interval CHECK (
        start_time <= end_time
    )
);

CREATE TABLE IF NOT EXISTS resources (
    resource_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    resource_code VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(200) NOT NULL,
    capacity NUMERIC(18,4) NOT NULL,
    total_value NUMERIC(18,4) NOT NULL,
    department VARCHAR(100) NOT NULL,

    CONSTRAINT positive_capacity CHECK (capacity > 0),
    CONSTRAINT nonnegative_value CHECK (total_value >= 0)
);

CREATE TABLE IF NOT EXISTS resource_allocations (
    allocation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id BIGINT NOT NULL REFERENCES optimization_runs(run_id)
        ON DELETE CASCADE,
    resource_id BIGINT NOT NULL REFERENCES resources(resource_id),
    allocated_capacity NUMERIC(18,4) NOT NULL,
    allocated_value NUMERIC(18,4) NOT NULL,
    allocation_status VARCHAR(20) NOT NULL,

    CONSTRAINT valid_allocated_capacity CHECK (
        allocated_capacity >= 0
    ),
    CONSTRAINT valid_allocated_value CHECK (
        allocated_value >= 0
    ),
    CONSTRAINT valid_allocation_status CHECK (
        allocation_status IN (
            'ACCEPTED',
            'PARTIAL',
            'REJECTED'
        )
    ),
    UNIQUE (run_id, resource_id)
);

CREATE TABLE IF NOT EXISTS jobs (
    job_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    job_code VARCHAR(50) NOT NULL UNIQUE,
    department VARCHAR(100) NOT NULL,
    deadline INTEGER NOT NULL,
    execution_duration INTEGER NOT NULL DEFAULT 1,
    profit NUMERIC(18,4) NOT NULL,
    priority INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT valid_deadline CHECK (deadline >= 1),
    CONSTRAINT valid_duration CHECK (execution_duration = 1),
    CONSTRAINT valid_profit CHECK (profit >= 0),
    CONSTRAINT valid_priority CHECK (priority >= 0)
);

CREATE TABLE IF NOT EXISTS job_schedule (
    schedule_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id BIGINT NOT NULL REFERENCES optimization_runs(run_id)
        ON DELETE CASCADE,
    job_id BIGINT NOT NULL REFERENCES jobs(job_id),
    time_slot INTEGER,
    scheduling_status VARCHAR(20) NOT NULL,

    CONSTRAINT valid_slot CHECK (
        time_slot IS NULL OR time_slot >= 1
    ),
    CONSTRAINT valid_schedule_status CHECK (
        scheduling_status IN ('SCHEDULED', 'UNSCHEDULED')
    ),
    UNIQUE (run_id, job_id),
    UNIQUE (run_id, time_slot)
);

-- ------------------------------------------------------------
-- INDEXES
-- ------------------------------------------------------------

CREATE INDEX IF NOT EXISTS idx_intervals_run_start
ON intervals(run_id, start_time, end_time);

CREATE INDEX IF NOT EXISTS idx_resources_density
ON resources(
    ((total_value / NULLIF(capacity, 0)) DESC)
);

CREATE INDEX IF NOT EXISTS idx_jobs_deadline_profit
ON jobs(deadline, profit DESC);

CREATE INDEX IF NOT EXISTS idx_runs_status_date
ON optimization_runs(execution_status, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_allocations_run
ON resource_allocations(run_id, allocation_status);

CREATE INDEX IF NOT EXISTS idx_schedules_run_status
ON job_schedule(run_id, scheduling_status);

-- ------------------------------------------------------------
-- RUN STATE VALIDATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_run_transition()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.execution_status = 'COMPLETED'
       AND NEW.execution_status <> 'COMPLETED' THEN
        RAISE EXCEPTION
            'Completed optimization runs are immutable';
    END IF;

    IF OLD.execution_status = 'FAILED'
       AND NEW.execution_status NOT IN ('FAILED', 'RUNNING') THEN
        RAISE EXCEPTION
            'Invalid transition from FAILED';
    END IF;

    IF NEW.execution_status = 'COMPLETED'
       AND NEW.completed_at IS NULL THEN
        NEW.completed_at := CURRENT_TIMESTAMP;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_run_transition ON optimization_runs;

CREATE TRIGGER trg_run_transition
BEFORE UPDATE ON optimization_runs
FOR EACH ROW
EXECUTE FUNCTION validate_run_transition();

-- ------------------------------------------------------------
-- HUFFMAN FREQUENCY COLLECTION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION collect_huffman_frequencies(
    p_run_id BIGINT,
    p_text TEXT
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    inserted_count INTEGER;
BEGIN
    IF p_text IS NULL OR p_text = '' THEN
        RAISE EXCEPTION 'Huffman input cannot be empty';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM optimization_runs
        WHERE run_id = p_run_id
          AND algorithm = 'HUFFMAN'
          AND execution_status IN ('PENDING', 'RUNNING')
    ) THEN
        RAISE EXCEPTION 'Invalid Huffman optimization run';
    END IF;

    DELETE FROM huffman_symbols
    WHERE run_id = p_run_id;

    INSERT INTO huffman_symbols (
        run_id,
        symbol,
        frequency
    )
    SELECT
        p_run_id,
        character,
        COUNT(*)
    FROM regexp_split_to_table(p_text, '') AS character
    WHERE character <> ''
    GROUP BY character
    ORDER BY character;

    GET DIAGNOSTICS inserted_count = ROW_COUNT;

    UPDATE optimization_runs
    SET input_count = char_length(p_text),
        output_count = inserted_count
    WHERE run_id = p_run_id;

    RETURN inserted_count;
END;
$$;

-- ------------------------------------------------------------
-- INTERVAL MERGING
-- Window-function approach.
-- A running maximum is required because intervals may be nested.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION merge_run_intervals(
    p_run_id BIGINT
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    merged_count INTEGER;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM optimization_runs
        WHERE run_id = p_run_id
          AND algorithm = 'INTERVAL_MERGING'
          AND execution_status IN ('PENDING', 'RUNNING')
    ) THEN
        RAISE EXCEPTION 'Invalid interval optimization run';
    END IF;

    DELETE FROM merged_intervals
    WHERE run_id = p_run_id;

    INSERT INTO merged_intervals (
        run_id,
        start_time,
        end_time
    )
    WITH ordered AS (
        SELECT
            interval_id,
            start_time,
            end_time,
            MAX(end_time) OVER (
                ORDER BY start_time, end_time, interval_id
                ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
            ) AS previous_max_end
        FROM intervals
        WHERE run_id = p_run_id
    ),
    boundaries AS (
        SELECT
            *,
            CASE
                WHEN previous_max_end IS NULL
                     OR start_time > previous_max_end
                THEN 1
                ELSE 0
            END AS new_group
        FROM ordered
    ),
    groups AS (
        SELECT
            *,
            SUM(new_group) OVER (
                ORDER BY start_time, end_time, interval_id
            ) AS group_id
        FROM boundaries
    )
    SELECT
        p_run_id,
        MIN(start_time),
        MAX(end_time)
    FROM groups
    GROUP BY group_id
    ORDER BY MIN(start_time);

    GET DIAGNOSTICS merged_count = ROW_COUNT;

    UPDATE optimization_runs
    SET input_count = (
        SELECT COUNT(*)
        FROM intervals
        WHERE run_id = p_run_id
    ),
    output_count = merged_count
    WHERE run_id = p_run_id;

    RETURN merged_count;
END;
$$;

-- ------------------------------------------------------------
-- ACTIVITY SELECTION
-- Greedy strategy: earliest finishing activity.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION select_run_activities(
    p_run_id BIGINT
)
RETURNS TABLE (
    selected_interval_id BIGINT,
    selected_start INTEGER,
    selected_end INTEGER
)
LANGUAGE sql
AS $$
    WITH ordered AS (
        SELECT
            interval_id,
            start_time,
            end_time,
            ROW_NUMBER() OVER (
                ORDER BY end_time, start_time, interval_id
            ) AS position
        FROM intervals
        WHERE run_id = p_run_id
          AND interval_type = 'ACTIVITY'
    ),
    RECURSIVE_SELECTION AS (
        SELECT
            position,
            interval_id,
            start_time,
            end_time
        FROM ordered
        WHERE position = 1

        UNION ALL

        SELECT
            current.position,
            current.interval_id,
            current.start_time,
            current.end_time
        FROM ordered current
        JOIN RECURSIVE_SELECTION previous
          ON current.position > previous.position
         AND current.start_time >= previous.end_time
        WHERE NOT EXISTS (
            SELECT 1
            FROM ordered earlier
            WHERE earlier.position > previous.position
              AND earlier.position < current.position
              AND earlier.start_time >= previous.end_time
        )
    )
    SELECT
        interval_id,
        start_time,
        end_time
    FROM RECURSIVE_SELECTION
    ORDER BY position;
$$;

-- ------------------------------------------------------------
-- RESOURCE ALLOCATION
-- Fractional knapsack using value density.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION allocate_resources(
    p_run_id BIGINT,
    p_capacity NUMERIC
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    remaining NUMERIC;
    used NUMERIC := 0;
    resource_row RECORD;
    allocated NUMERIC;
    allocated_value NUMERIC;
BEGIN
    IF p_capacity IS NULL OR p_capacity < 0 THEN
        RAISE EXCEPTION 'Capacity must be nonnegative';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM optimization_runs
        WHERE run_id = p_run_id
          AND algorithm = 'RESOURCE_ALLOCATION'
          AND execution_status IN ('PENDING', 'RUNNING')
    ) THEN
        RAISE EXCEPTION 'Invalid resource allocation run';
    END IF;

    remaining := p_capacity;

    DELETE FROM resource_allocations
    WHERE run_id = p_run_id;

    FOR resource_row IN
        SELECT
            resource_id,
            resource_code,
            capacity,
            total_value,
            total_value / capacity AS density
        FROM resources
        ORDER BY density DESC, resource_code
    LOOP
        allocated := LEAST(
            remaining,
            resource_row.capacity
        );

        IF allocated > 0 THEN
            allocated_value :=
                allocated * resource_row.density;

            INSERT INTO resource_allocations (
                run_id,
                resource_id,
                allocated_capacity,
                allocated_value,
                allocation_status
            )
            VALUES (
                p_run_id,
                resource_row.resource_id,
                allocated,
                allocated_value,
                CASE
                    WHEN allocated = resource_row.capacity
                    THEN 'ACCEPTED'
                    ELSE 'PARTIAL'
                END
            );

            remaining := remaining - allocated;
            used := used + allocated;
        ELSE
            INSERT INTO resource_allocations (
                run_id,
                resource_id,
                allocated_capacity,
                allocated_value,
                allocation_status
            )
            VALUES (
                p_run_id,
                resource_row.resource_id,
                0,
                0,
                'REJECTED'
            );
        END IF;
    END LOOP;

    UPDATE optimization_runs
    SET input_count = (
        SELECT COUNT(*) FROM resources
    ),
    output_count = (
        SELECT COUNT(*)
        FROM resource_allocations
        WHERE run_id = p_run_id
          AND allocated_capacity > 0
    ),
    objective_value = (
        SELECT COALESCE(SUM(allocated_value), 0)
        FROM resource_allocations
        WHERE run_id = p_run_id
    )
    WHERE run_id = p_run_id;

    RETURN used;
END;
$$;

-- ------------------------------------------------------------
-- DEADLINE JOB SCHEDULING
-- Unit-duration jobs.
-- Highest profit first, latest available slot before deadline.
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE schedule_jobs(
    p_run_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    job_row RECORD;
    selected_slot INTEGER;
    max_slot INTEGER;
    total_profit NUMERIC := 0;
    slot_taken BOOLEAN;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM optimization_runs
        WHERE run_id = p_run_id
          AND algorithm = 'JOB_SCHEDULING'
          AND execution_status IN ('PENDING', 'RUNNING')
    ) THEN
        RAISE EXCEPTION 'Invalid job scheduling run';
    END IF;

    DELETE FROM job_schedule
    WHERE run_id = p_run_id;

    SELECT COALESCE(
        LEAST(COUNT(*), MAX(deadline)),
        0
    )::INTEGER
    INTO max_slot
    FROM jobs;

    CREATE TEMP TABLE IF NOT EXISTS greedy_used_slots (
        slot INTEGER PRIMARY KEY
    ) ON COMMIT DROP;

    TRUNCATE greedy_used_slots;

    FOR job_row IN
        SELECT *
        FROM jobs
        ORDER BY profit DESC, deadline, job_code
    LOOP
        selected_slot := LEAST(job_row.deadline, max_slot);

        WHILE selected_slot > 0 LOOP
            SELECT EXISTS (
                SELECT 1
                FROM greedy_used_slots
                WHERE slot = selected_slot
            )
            INTO slot_taken;

            EXIT WHEN NOT slot_taken;

            selected_slot := selected_slot - 1;
        END LOOP;

        IF selected_slot > 0 THEN
            INSERT INTO greedy_used_slots(slot)
            VALUES (selected_slot);

            INSERT INTO job_schedule (
                run_id,
                job_id,
                time_slot,
                scheduling_status
            )
            VALUES (
                p_run_id,
                job_row.job_id,
                selected_slot,
                'SCHEDULED'
            );

            total_profit := total_profit + job_row.profit;
        ELSE
            INSERT INTO job_schedule (
                run_id,
                job_id,
                time_slot,
                scheduling_status
            )
            VALUES (
                p_run_id,
                job_row.job_id,
                NULL,
                'UNSCHEDULED'
            );
        END IF;
    END LOOP;

    UPDATE optimization_runs
    SET input_count = (
        SELECT COUNT(*) FROM jobs
    ),
    output_count = (
        SELECT COUNT(*)
        FROM job_schedule
        WHERE run_id = p_run_id
          AND scheduling_status = 'SCHEDULED'
    ),
    objective_value = total_profit
    WHERE run_id = p_run_id;
END;
$$;

-- ------------------------------------------------------------
-- REPORTING VIEWS
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW resource_allocation_report AS
SELECT
    r.run_id,
    r.run_name,
    res.resource_code,
    res.department,
    res.capacity AS available_capacity,
    a.allocated_capacity,
    a.allocated_value,
    a.allocation_status,
    ROUND(
        a.allocated_capacity / res.capacity * 100,
        2
    ) AS utilization_percentage
FROM optimization_runs r
JOIN resource_allocations a
    ON a.run_id = r.run_id
JOIN resources res
    ON res.resource_id = a.resource_id;

CREATE OR REPLACE VIEW job_scheduling_report AS
SELECT
    r.run_id,
    r.run_name,
    j.job_code,
    j.department,
    j.deadline,
    j.profit,
    s.time_slot,
    s.scheduling_status
FROM optimization_runs r
JOIN job_schedule s
    ON s.run_id = r.run_id
JOIN jobs j
    ON j.job_id = s.job_id;

CREATE OR REPLACE VIEW optimization_summary AS
SELECT
    algorithm,
    execution_status,
    COUNT(*) AS total_runs,
    SUM(input_count) AS total_inputs,
    SUM(output_count) AS total_outputs,
    SUM(objective_value) AS combined_objective_value
FROM optimization_runs
GROUP BY algorithm, execution_status;

-- ------------------------------------------------------------
-- SAMPLE DATA
-- ------------------------------------------------------------

INSERT INTO optimization_runs (
    run_name,
    algorithm,
    execution_status
)
VALUES
    ('Text compression analysis', 'HUFFMAN', 'RUNNING'),
    ('Reservation consolidation', 'INTERVAL_MERGING', 'RUNNING'),
    ('Compute capacity planning', 'RESOURCE_ALLOCATION', 'RUNNING'),
    ('Operations job planning', 'JOB_SCHEDULING', 'RUNNING'),
    ('Activity selection analysis', 'ACTIVITY_SELECTION', 'RUNNING');

INSERT INTO resources (
    resource_code,
    description,
    capacity,
    total_value,
    department
)
VALUES
    ('CPU', 'Compute processing capacity', 10, 60, 'INFRASTRUCTURE'),
    ('RAM', 'Memory capacity', 20, 100, 'INFRASTRUCTURE'),
    ('DISK', 'Storage capacity', 30, 120, 'INFRASTRUCTURE'),
    ('NETWORK', 'Network capacity', 10, 100, 'OPERATIONS'),
    ('GPU', 'Accelerated compute capacity', 15, 150, 'RESEARCH');

INSERT INTO jobs (
    job_code,
    department,
    deadline,
    profit,
    priority
)
VALUES
    ('DATABASE', 'PLATFORM', 2, 100, 1),
    ('SECURITY', 'SECURITY', 1, 80, 2),
    ('BACKUP', 'INFRASTRUCTURE', 3, 60, 1),
    ('MONITORING', 'OPERATIONS', 2, 50, 1),
    ('AUDIT', 'COMPLIANCE', 4, 90, 3);

-- Huffman sample.
SELECT collect_huffman_frequencies(
    1,
    'AAAAABBBBCCCDDE'
);

-- Interval sample.
INSERT INTO intervals (
    run_id,
    start_time,
    end_time,
    interval_type
)
VALUES
    (2, 1, 4, 'GENERAL'),
    (2, 2, 6, 'GENERAL'),
    (2, 8, 10, 'GENERAL'),
    (2, 10, 12, 'GENERAL');

SELECT merge_run_intervals(2);

-- Activity selection sample.
INSERT INTO intervals (
    run_id,
    start_time,
    end_time,
    interval_type
)
VALUES
    (5, 1, 3, 'ACTIVITY'),
    (5, 2, 5, 'ACTIVITY'),
    (5, 4, 7, 'ACTIVITY'),
    (5, 6, 9, 'ACTIVITY');

-- Resource allocation sample.
SELECT allocate_resources(3, 35);

-- Job scheduling sample.
CALL schedule_jobs(4);

-- ------------------------------------------------------------
-- RETRIEVAL AND EVALUATION QUERIES
-- ------------------------------------------------------------

-- 1. Huffman frequency retrieval.
SELECT
    symbol,
    frequency,
    ROUND(
        frequency::NUMERIC /
        SUM(frequency) OVER () * 100,
        2
    ) AS frequency_percentage
FROM huffman_symbols
WHERE run_id = 1
ORDER BY frequency DESC, symbol;

-- 2. Merged intervals.
SELECT start_time, end_time
FROM merged_intervals
WHERE run_id = 2
ORDER BY start_time;

-- 3. Activity selection.
SELECT *
FROM select_run_activities(5);

-- 4. Resource allocation evaluation.
SELECT *
FROM resource_allocation_report
WHERE run_id = 3
ORDER BY allocated_value DESC;

-- 5. Scheduling report.
SELECT *
FROM job_scheduling_report
WHERE run_id = 4
ORDER BY time_slot NULLS LAST;

-- 6. Aggregated resource utilization.
SELECT
    run_id,
    SUM(allocated_capacity) AS total_allocated,
    SUM(allocated_value) AS total_value,
    COUNT(*) FILTER (
        WHERE allocation_status = 'REJECTED'
    ) AS rejected_resources
FROM resource_allocations
GROUP BY run_id;

-- 7. Optimization performance overview.
SELECT *
FROM optimization_summary
ORDER BY algorithm, execution_status;

-- 8. Detect jobs that cannot be scheduled.
SELECT
    j.job_code,
    j.deadline,
    j.profit,
    s.scheduling_status
FROM jobs j
JOIN job_schedule s ON s.job_id = j.job_id
WHERE s.run_id = 4
  AND s.scheduling_status = 'UNSCHEDULED';

-- 9. Resource density ranking.
SELECT
    resource_code,
    capacity,
    total_value,
    ROUND(total_value / capacity, 4) AS value_density
FROM resources
ORDER BY value_density DESC, resource_code;

-- ------------------------------------------------------------
-- VALIDATION QUERIES
-- ------------------------------------------------------------

-- Allocation must not exceed available resource capacity.
SELECT
    res.resource_code,
    SUM(a.allocated_capacity) AS allocated,
    res.capacity AS available
FROM resource_allocations a
JOIN resources res
    ON res.resource_id = a.resource_id
GROUP BY res.resource_code, res.capacity
HAVING SUM(a.allocated_capacity) > res.capacity;

-- No duplicate job time slots within one scheduling run.
SELECT
    run_id,
    time_slot,
    COUNT(*) AS assignments
FROM job_schedule
WHERE time_slot IS NOT NULL
GROUP BY run_id, time_slot
HAVING COUNT(*) > 1;

-- Check for invalid merged interval boundaries.
SELECT *
FROM merged_intervals
WHERE start_time > end_time;

-- ------------------------------------------------------------
-- TRANSACTIONAL COMPLETION
-- ------------------------------------------------------------

UPDATE optimization_runs
SET execution_status = 'COMPLETED',
    completed_at = CURRENT_TIMESTAMP
WHERE run_id IN (1, 2, 3, 4, 5)
  AND execution_status = 'RUNNING';

COMMIT;

-- ------------------------------------------------------------
-- OPERATIONAL NOTES
--
-- Huffman frequency collection stores character frequencies.
-- The Huffman tree and actual bitstream construction are performed
-- by the application layer.
--
-- Interval merging uses a running maximum to handle nested ranges.
--
-- Activity selection uses earliest-finish-time ordering.
--
-- Resource allocation assumes divisible resources.
--
-- Job scheduling assumes independent, unit-duration jobs and
-- a single available execution slot per time unit.
--
-- These greedy models do not solve arbitrary weighted interval
-- scheduling, multidimensional knapsack, or general precedence-
-- constrained scheduling problems.
-- ------------------------------------------------------------
