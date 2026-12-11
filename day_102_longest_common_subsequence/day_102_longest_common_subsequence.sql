-- ============================================================
-- SEQUENCE COMPARISON DATABASE
-- PostgreSQL 15+
--
-- Implements:
--   1. Sequence storage and versioning
--   2. Comparison requests
--   3. LCS results
--   4. Longest common substring results
--   5. Levenshtein edit distance results
--   6. Edit operation history
--   7. Algorithm execution tracking
--   8. Comparison policies
--   9. Pairwise comparison reporting
--  10. Transactional result processing
--
-- LCS and edit-distance algorithms are calculated by the
-- application layer. PostgreSQL stores, validates, audits,
-- aggregates and reports their results.
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS sequence_lab;

SET search_path TO sequence_lab, public;

-- ------------------------------------------------------------
-- ENUM TYPES
-- ------------------------------------------------------------

CREATE TYPE sequence_status AS ENUM (
    'ACTIVE',
    'ARCHIVED',
    'DELETED'
);

CREATE TYPE comparison_status AS ENUM (
    'PENDING',
    'PROCESSING',
    'COMPLETED',
    'FAILED',
    'CANCELLED'
);

CREATE TYPE algorithm_type AS ENUM (
    'LCS',
    'LONGEST_COMMON_SUBSTRING',
    'LEVENSHTEIN',
    'HIRSCHBERG',
    'SEQUENCE_SIMILARITY'
);

CREATE TYPE edit_operation_type AS ENUM (
    'MATCH',
    'INSERT',
    'DELETE',
    'REPLACE'
);

CREATE TYPE sequence_category AS ENUM (
    'TEXT',
    'SOURCE_CODE',
    'DNA',
    'LOG',
    'DOCUMENT',
    'CUSTOM'
);

-- ------------------------------------------------------------
-- SEQUENCE REGISTRY
-- ------------------------------------------------------------

CREATE TABLE sequences (
    sequence_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    external_key VARCHAR(100) NOT NULL UNIQUE,

    sequence_name VARCHAR(200) NOT NULL,

    category sequence_category NOT NULL DEFAULT 'TEXT',

    sequence_content TEXT NOT NULL,

    sequence_length INTEGER GENERATED ALWAYS AS (
        char_length(sequence_content)
    ) STORED,

    content_hash VARCHAR(64) NOT NULL,

    version_number INTEGER NOT NULL DEFAULT 1,

    status sequence_status NOT NULL DEFAULT 'ACTIVE',

    metadata JSONB NOT NULL DEFAULT '{}'::JSONB,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT sequence_name_valid
        CHECK (length(trim(sequence_name)) > 0),

    CONSTRAINT sequence_length_valid
        CHECK (sequence_length <= 10000),

    CONSTRAINT sequence_version_valid
        CHECK (version_number > 0),

    CONSTRAINT sequence_hash_valid
        CHECK (content_hash ~ '^[0-9a-f]{64}$'),

    CONSTRAINT sequence_metadata_object
        CHECK (jsonb_typeof(metadata) = 'object')
);

CREATE INDEX idx_sequences_category_status
    ON sequences(category, status);

CREATE INDEX idx_sequences_created
    ON sequences(created_at DESC);

CREATE INDEX idx_sequences_metadata
    ON sequences USING GIN(metadata);

-- ------------------------------------------------------------
-- SEQUENCE VERSIONS
-- ------------------------------------------------------------

CREATE TABLE sequence_versions (
    version_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    sequence_id BIGINT NOT NULL REFERENCES sequences(sequence_id),

    version_number INTEGER NOT NULL,

    sequence_content TEXT NOT NULL,

    content_hash VARCHAR(64) NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE(sequence_id, version_number),

    CHECK (version_number > 0),

    CHECK (char_length(sequence_content) <= 10000),

    CHECK (content_hash ~ '^[0-9a-f]{64}$')
);

CREATE INDEX idx_sequence_versions_lookup
    ON sequence_versions(sequence_id, version_number DESC);

-- ------------------------------------------------------------
-- COMPARISON POLICIES
-- ------------------------------------------------------------

CREATE TABLE comparison_policies (
    policy_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    policy_name VARCHAR(150) NOT NULL UNIQUE,

    maximum_sequence_length INTEGER NOT NULL DEFAULT 10000,

    maximum_edit_distance INTEGER,

    insertion_cost INTEGER NOT NULL DEFAULT 1,

    deletion_cost INTEGER NOT NULL DEFAULT 1,

    replacement_cost INTEGER NOT NULL DEFAULT 1,

    minimum_similarity NUMERIC(5,4) NOT NULL DEFAULT 0,

    enable_lcs BOOLEAN NOT NULL DEFAULT TRUE,

    enable_substring BOOLEAN NOT NULL DEFAULT TRUE,

    enable_edit_distance BOOLEAN NOT NULL DEFAULT TRUE,

    enable_edit_script BOOLEAN NOT NULL DEFAULT TRUE,

    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CHECK (maximum_sequence_length BETWEEN 0 AND 10000),

    CHECK (
        maximum_edit_distance IS NULL
        OR maximum_edit_distance >= 0
    ),

    CHECK (
        insertion_cost >= 0
        AND deletion_cost >= 0
        AND replacement_cost >= 0
    ),

    CHECK (minimum_similarity BETWEEN 0 AND 1),

    CHECK (
        enable_lcs
        OR enable_substring
        OR enable_edit_distance
    )
);

INSERT INTO comparison_policies (
    policy_name,
    maximum_sequence_length,
    maximum_edit_distance,
    minimum_similarity
)
VALUES
    ('STANDARD_TEXT', 10000, NULL, 0.0000),
    ('SOURCE_CODE_REVIEW', 5000, 1000, 0.5000),
    ('DNA_SEQUENCE', 10000, NULL, 0.8000);

-- ------------------------------------------------------------
-- COMPARISON REQUESTS
-- ------------------------------------------------------------

CREATE TABLE comparison_requests (
    request_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    request_key UUID NOT NULL UNIQUE DEFAULT gen_random_uuid(),

    source_sequence_id BIGINT NOT NULL
        REFERENCES sequences(sequence_id),

    target_sequence_id BIGINT NOT NULL
        REFERENCES sequences(sequence_id),

    policy_id BIGINT NOT NULL
        REFERENCES comparison_policies(policy_id),

    status comparison_status NOT NULL DEFAULT 'PENDING',

    requested_by VARCHAR(150) NOT NULL,

    priority SMALLINT NOT NULL DEFAULT 5,

    requested_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    started_at TIMESTAMPTZ,

    completed_at TIMESTAMPTZ,

    failure_reason TEXT,

    CHECK (source_sequence_id <> target_sequence_id),

    CHECK (priority BETWEEN 1 AND 10),

    CHECK (
        completed_at IS NULL
        OR started_at IS NOT NULL
    ),

    CHECK (
        status <> 'FAILED'
        OR failure_reason IS NOT NULL
    )
);

CREATE INDEX idx_requests_queue
    ON comparison_requests(priority DESC, requested_at)
    WHERE status = 'PENDING';

CREATE INDEX idx_requests_status
    ON comparison_requests(status, requested_at DESC);

CREATE INDEX idx_requests_source
    ON comparison_requests(source_sequence_id);

CREATE INDEX idx_requests_target
    ON comparison_requests(target_sequence_id);

-- ------------------------------------------------------------
-- ALGORITHM EXECUTIONS
-- ------------------------------------------------------------

CREATE TABLE algorithm_executions (
    execution_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    request_id BIGINT NOT NULL
        REFERENCES comparison_requests(request_id)
        ON DELETE CASCADE,

    algorithm algorithm_type NOT NULL,

    execution_status comparison_status NOT NULL DEFAULT 'PENDING',

    execution_time_ms NUMERIC(14,4),

    memory_usage_bytes BIGINT,

    algorithm_version VARCHAR(50) NOT NULL DEFAULT '1.0',

    execution_metadata JSONB NOT NULL DEFAULT '{}'::JSONB,

    executed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    error_message TEXT,

    UNIQUE(request_id, algorithm),

    CHECK (
        execution_time_ms IS NULL
        OR execution_time_ms >= 0
    ),

    CHECK (
        memory_usage_bytes IS NULL
        OR memory_usage_bytes >= 0
    ),

    CHECK (
        execution_status <> 'FAILED'
        OR error_message IS NOT NULL
    )
);

CREATE INDEX idx_executions_algorithm
    ON algorithm_executions(algorithm, execution_status);

CREATE INDEX idx_executions_performance
    ON algorithm_executions(execution_time_ms DESC)
    WHERE execution_time_ms IS NOT NULL;

-- ------------------------------------------------------------
-- COMPARISON RESULTS
-- ------------------------------------------------------------

CREATE TABLE comparison_results (
    result_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    request_id BIGINT NOT NULL UNIQUE
        REFERENCES comparison_requests(request_id)
        ON DELETE CASCADE,

    lcs_content TEXT,

    lcs_length INTEGER,

    common_substring TEXT,

    common_substring_length INTEGER,

    edit_distance INTEGER,

    similarity_ratio NUMERIC(7,6),

    is_within_policy BOOLEAN NOT NULL DEFAULT FALSE,

    computed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CHECK (lcs_length IS NULL OR lcs_length >= 0),

    CHECK (
        common_substring_length IS NULL
        OR common_substring_length >= 0
    ),

    CHECK (edit_distance IS NULL OR edit_distance >= 0),

    CHECK (
        similarity_ratio IS NULL
        OR similarity_ratio BETWEEN 0 AND 1
    )
);

CREATE INDEX idx_results_similarity
    ON comparison_results(similarity_ratio DESC);

CREATE INDEX idx_results_distance
    ON comparison_results(edit_distance);

-- ------------------------------------------------------------
-- EDIT OPERATION HISTORY
-- ------------------------------------------------------------

CREATE TABLE edit_operations (
    operation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    result_id BIGINT NOT NULL
        REFERENCES comparison_results(result_id)
        ON DELETE CASCADE,

    operation_number INTEGER NOT NULL,

    operation_type edit_operation_type NOT NULL,

    source_index INTEGER NOT NULL,

    target_index INTEGER NOT NULL,

    source_value TEXT,

    target_value TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE(result_id, operation_number),

    CHECK (operation_number >= 1),

    CHECK (source_index >= 0),

    CHECK (target_index >= 0),

    CHECK (
        (operation_type = 'MATCH'
            AND source_value IS NOT NULL
            AND target_value IS NOT NULL
            AND source_value = target_value)
        OR
        (operation_type = 'INSERT'
            AND source_value IS NULL
            AND target_value IS NOT NULL)
        OR
        (operation_type = 'DELETE'
            AND source_value IS NOT NULL
            AND target_value IS NULL)
        OR
        (operation_type = 'REPLACE'
            AND source_value IS NOT NULL
            AND target_value IS NOT NULL
            AND source_value <> target_value)
    )
);

CREATE INDEX idx_edit_operations_result
    ON edit_operations(result_id, operation_number);

-- ------------------------------------------------------------
-- AUDIT HISTORY
-- ------------------------------------------------------------

CREATE TABLE comparison_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    request_id BIGINT REFERENCES comparison_requests(request_id),

    previous_status comparison_status,

    new_status comparison_status NOT NULL,

    changed_by TEXT NOT NULL DEFAULT CURRENT_USER,

    changed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    details JSONB NOT NULL DEFAULT '{}'::JSONB
);

CREATE INDEX idx_audit_request
    ON comparison_audit(request_id, changed_at DESC);

-- ------------------------------------------------------------
-- UPDATED AT TRIGGER
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION update_modified_timestamp()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_sequences_updated
BEFORE UPDATE ON sequences
FOR EACH ROW
EXECUTE FUNCTION update_modified_timestamp();

-- ------------------------------------------------------------
-- REQUEST STATUS VALIDATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_request_transition()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF OLD.status = 'COMPLETED'
           AND NEW.status <> 'COMPLETED' THEN
            RAISE EXCEPTION
                'Completed requests cannot be reopened through direct update';
        END IF;

        IF OLD.status = 'CANCELLED'
           AND NEW.status <> 'CANCELLED' THEN
            RAISE EXCEPTION
                'Cancelled requests cannot be reactivated';
        END IF;

        IF OLD.status = 'FAILED'
           AND NEW.status = 'PROCESSING' THEN
            RAISE EXCEPTION
                'Failed requests must be resubmitted as new requests';
        END IF;

        IF NEW.status = 'PROCESSING'
           AND NEW.started_at IS NULL THEN
            NEW.started_at = CURRENT_TIMESTAMP;
        END IF;

        IF NEW.status IN ('COMPLETED', 'FAILED', 'CANCELLED')
           AND NEW.completed_at IS NULL THEN
            NEW.completed_at = CURRENT_TIMESTAMP;
        END IF;

        IF NEW.status <> 'FAILED' THEN
            NEW.failure_reason = NULL;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_request_transition
BEFORE UPDATE ON comparison_requests
FOR EACH ROW
EXECUTE FUNCTION validate_request_transition();

-- ------------------------------------------------------------
-- REQUEST AUDIT TRIGGER
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION audit_request_status()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO comparison_audit (
            request_id,
            previous_status,
            new_status,
            details
        )
        VALUES (
            NEW.request_id,
            NULL,
            NEW.status,
            jsonb_build_object('event', 'REQUEST_CREATED')
        );

    ELSIF OLD.status IS DISTINCT FROM NEW.status THEN
        INSERT INTO comparison_audit (
            request_id,
            previous_status,
            new_status,
            details
        )
        VALUES (
            NEW.request_id,
            OLD.status,
            NEW.status,
            jsonb_build_object('event', 'STATUS_CHANGED')
        );
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_request_audit
AFTER INSERT OR UPDATE ON comparison_requests
FOR EACH ROW
EXECUTE FUNCTION audit_request_status();

-- ------------------------------------------------------------
-- ELIGIBILITY FUNCTION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION check_comparison_eligibility(
    p_request_id BIGINT
)
RETURNS TABLE (
    eligible BOOLEAN,
    reason TEXT
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    request_row comparison_requests%ROWTYPE;
    policy_row comparison_policies%ROWTYPE;
    source_row sequences%ROWTYPE;
    target_row sequences%ROWTYPE;
BEGIN
    SELECT *
    INTO request_row
    FROM comparison_requests
    WHERE request_id = p_request_id;

    IF NOT FOUND THEN
        RETURN QUERY
        SELECT FALSE, 'REQUEST_NOT_FOUND';
        RETURN;
    END IF;

    SELECT *
    INTO policy_row
    FROM comparison_policies
    WHERE policy_id = request_row.policy_id;

    IF NOT policy_row.is_active THEN
        RETURN QUERY
        SELECT FALSE, 'POLICY_INACTIVE';
        RETURN;
    END IF;

    SELECT *
    INTO source_row
    FROM sequences
    WHERE sequence_id = request_row.source_sequence_id;

    SELECT *
    INTO target_row
    FROM sequences
    WHERE sequence_id = request_row.target_sequence_id;

    IF source_row.status <> 'ACTIVE'
       OR target_row.status <> 'ACTIVE' THEN
        RETURN QUERY
        SELECT FALSE, 'SEQUENCE_NOT_ACTIVE';
        RETURN;
    END IF;

    IF source_row.sequence_length >
       policy_row.maximum_sequence_length
       OR target_row.sequence_length >
       policy_row.maximum_sequence_length THEN
        RETURN QUERY
        SELECT FALSE, 'SEQUENCE_LENGTH_EXCEEDED';
        RETURN;
    END IF;

    RETURN QUERY
    SELECT TRUE, 'ELIGIBLE';
END;
$$;

-- ------------------------------------------------------------
-- ATOMIC REQUEST PROCESSING PROCEDURE
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE process_comparison_request(
    p_request_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    eligibility RECORD;
    current_status comparison_status;
BEGIN
    SELECT status
    INTO current_status
    FROM comparison_requests
    WHERE request_id = p_request_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Request % does not exist', p_request_id;
    END IF;

    IF current_status <> 'PENDING' THEN
        RAISE EXCEPTION
            'Only pending requests can be processed';
    END IF;

    SELECT *
    INTO eligibility
    FROM check_comparison_eligibility(p_request_id);

    IF NOT eligibility.eligible THEN
        RAISE EXCEPTION
            'Request is ineligible: %',
            eligibility.reason;
    END IF;

    UPDATE comparison_requests
    SET status = 'PROCESSING'
    WHERE request_id = p_request_id;

    INSERT INTO algorithm_executions (
        request_id,
        algorithm,
        execution_status
    )
    SELECT
        p_request_id,
        algorithm_value,
        'PROCESSING'
    FROM (
        SELECT 'LCS'::algorithm_type AS algorithm_value
        UNION ALL
        SELECT 'LONGEST_COMMON_SUBSTRING'::algorithm_type
        UNION ALL
        SELECT 'LEVENSHTEIN'::algorithm_type
    ) AS required_algorithms
    ON CONFLICT (request_id, algorithm)
    DO NOTHING;
END;
$$;

-- ------------------------------------------------------------
-- RESULT VALIDATION TRIGGER
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_comparison_result()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    source_length INTEGER;
    target_length INTEGER;
BEGIN
    SELECT
        s.sequence_length,
        t.sequence_length
    INTO
        source_length,
        target_length
    FROM comparison_requests r
    JOIN sequences s
        ON s.sequence_id = r.source_sequence_id
    JOIN sequences t
        ON t.sequence_id = r.target_sequence_id
    WHERE r.request_id = NEW.request_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Comparison request not found';
    END IF;

    IF NEW.lcs_length IS NOT NULL
       AND NEW.lcs_length > LEAST(source_length, target_length) THEN
        RAISE EXCEPTION 'Invalid LCS length';
    END IF;

    IF NEW.common_substring_length IS NOT NULL
       AND NEW.common_substring_length >
           LEAST(source_length, target_length) THEN
        RAISE EXCEPTION 'Invalid substring length';
    END IF;

    IF NEW.edit_distance IS NOT NULL
       AND NEW.edit_distance >
           GREATEST(source_length, target_length) THEN
        RAISE EXCEPTION 'Invalid unit-cost edit distance';
    END IF;

    IF NEW.lcs_content IS NOT NULL
       AND NEW.lcs_length IS DISTINCT FROM char_length(NEW.lcs_content) THEN
        RAISE EXCEPTION 'LCS content and length disagree';
    END IF;

    IF NEW.common_substring IS NOT NULL
       AND NEW.common_substring_length IS DISTINCT FROM
           char_length(NEW.common_substring) THEN
        RAISE EXCEPTION 'Substring content and length disagree';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_result_validation
BEFORE INSERT OR UPDATE ON comparison_results
FOR EACH ROW
EXECUTE FUNCTION validate_comparison_result();

-- ------------------------------------------------------------
-- COMPLETION FUNCTION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION complete_comparison(
    p_request_id BIGINT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    required_count INTEGER;
    completed_count INTEGER;
    current_status comparison_status;
BEGIN
    SELECT status
    INTO current_status
    FROM comparison_requests
    WHERE request_id = p_request_id
    FOR UPDATE;

    IF NOT FOUND OR current_status <> 'PROCESSING' THEN
        RAISE EXCEPTION
            'Request must exist and be processing';
    END IF;

    SELECT COUNT(*)
    INTO required_count
    FROM algorithm_executions
    WHERE request_id = p_request_id;

    SELECT COUNT(*)
    INTO completed_count
    FROM algorithm_executions
    WHERE request_id = p_request_id
      AND execution_status = 'COMPLETED';

    IF required_count = 0 OR completed_count <> required_count THEN
        RAISE EXCEPTION
            'All algorithm executions must complete before finalization';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM comparison_results
        WHERE request_id = p_request_id
    ) THEN
        RAISE EXCEPTION 'Comparison result is missing';
    END IF;

    UPDATE comparison_requests
    SET status = 'COMPLETED'
    WHERE request_id = p_request_id;
END;
$$;

-- ------------------------------------------------------------
-- REPORTING VIEW
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW comparison_report AS
SELECT
    r.request_id,
    r.request_key,
    r.requested_by,
    r.status,
    r.priority,

    source.sequence_name AS source_name,
    source.sequence_length AS source_length,

    target.sequence_name AS target_name,
    target.sequence_length AS target_length,

    policy.policy_name,

    result.lcs_content,
    result.lcs_length,

    result.common_substring,
    result.common_substring_length,

    result.edit_distance,
    result.similarity_ratio,

    result.is_within_policy,

    r.requested_at,
    r.completed_at

FROM comparison_requests r

JOIN sequences source
    ON source.sequence_id = r.source_sequence_id

JOIN sequences target
    ON target.sequence_id = r.target_sequence_id

JOIN comparison_policies policy
    ON policy.policy_id = r.policy_id

LEFT JOIN comparison_results result
    ON result.request_id = r.request_id;

-- ------------------------------------------------------------
-- PERFORMANCE VIEW
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW algorithm_performance AS
SELECT
    algorithm,
    COUNT(*) AS total_executions,

    COUNT(*) FILTER (
        WHERE execution_status = 'COMPLETED'
    ) AS successful_executions,

    COUNT(*) FILTER (
        WHERE execution_status = 'FAILED'
    ) AS failed_executions,

    ROUND(
        AVG(execution_time_ms),
        4
    ) AS average_execution_ms,

    MAX(execution_time_ms) AS maximum_execution_ms,

    ROUND(
        percentile_cont(0.95)
        WITHIN GROUP (
            ORDER BY execution_time_ms
        )::NUMERIC,
        4
    ) AS p95_execution_ms

FROM algorithm_executions

GROUP BY algorithm;

-- ------------------------------------------------------------
-- SAMPLE SEQUENCES
-- ------------------------------------------------------------

INSERT INTO sequences (
    external_key,
    sequence_name,
    category,
    sequence_content,
    content_hash
)
VALUES
(
    'SEQ-001',
    'Version Alpha',
    'SOURCE_CODE',
    'ABCBDAB',
    encode(sha256(convert_to('ABCBDAB', 'UTF8')), 'hex')
),
(
    'SEQ-002',
    'Version Beta',
    'SOURCE_CODE',
    'BDCABA',
    encode(sha256(convert_to('BDCABA', 'UTF8')), 'hex')
),
(
    'SEQ-003',
    'Original Word',
    'TEXT',
    'kitten',
    encode(sha256(convert_to('kitten', 'UTF8')), 'hex')
),
(
    'SEQ-004',
    'Modified Word',
    'TEXT',
    'sitting',
    encode(sha256(convert_to('sitting', 'UTF8')), 'hex')
),
(
    'SEQ-005',
    'Document Version A',
    'DOCUMENT',
    'PROGRAMMING',
    encode(sha256(convert_to('PROGRAMMING', 'UTF8')), 'hex')
),
(
    'SEQ-006',
    'Document Version B',
    'DOCUMENT',
    'ALGORITHM',
    encode(sha256(convert_to('ALGORITHM', 'UTF8')), 'hex')
);

-- ------------------------------------------------------------
-- SAMPLE VERSIONS
-- ------------------------------------------------------------

INSERT INTO sequence_versions (
    sequence_id,
    version_number,
    sequence_content,
    content_hash
)
SELECT
    sequence_id,
    version_number,
    sequence_content,
    content_hash
FROM sequences;

-- ------------------------------------------------------------
-- SAMPLE REQUESTS
-- ------------------------------------------------------------

INSERT INTO comparison_requests (
    source_sequence_id,
    target_sequence_id,
    policy_id,
    requested_by,
    priority
)
SELECT
    source.sequence_id,
    target.sequence_id,
    policy.policy_id,
    'research_user',
    8
FROM sequences source
JOIN sequences target
    ON (
        (source.external_key = 'SEQ-001'
         AND target.external_key = 'SEQ-002')
        OR
        (source.external_key = 'SEQ-003'
         AND target.external_key = 'SEQ-004')
    )
CROSS JOIN comparison_policies policy
WHERE policy.policy_name = 'STANDARD_TEXT';

-- ------------------------------------------------------------
-- ELIGIBILITY REPORT
-- ------------------------------------------------------------

SELECT
    request_id,
    eligible,
    reason
FROM comparison_requests request
CROSS JOIN LATERAL check_comparison_eligibility(
    request.request_id
)
ORDER BY request_id;

-- ------------------------------------------------------------
-- PROCESS REQUESTS
-- ------------------------------------------------------------

DO $$
DECLARE
    current_request RECORD;
BEGIN
    FOR current_request IN
        SELECT request_id
        FROM comparison_requests
        WHERE status = 'PENDING'
        ORDER BY priority DESC, requested_at
    LOOP
        CALL process_comparison_request(
            current_request.request_id
        );
    END LOOP;
END;
$$;

-- ------------------------------------------------------------
-- APPLICATION RESULT INGESTION EXAMPLE
--
-- These values represent calculated outputs for:
-- ABCBDAB compared with BDCABA.
--
-- The database validates result consistency but does not
-- pretend that a SQL trigger calculated the LCS.
-- ------------------------------------------------------------

INSERT INTO comparison_results (
    request_id,
    lcs_content,
    lcs_length,
    common_substring,
    common_substring_length,
    edit_distance,
    similarity_ratio,
    is_within_policy
)
SELECT
    request_id,
    'BCBA',
    4,
    'B',
    1,
    5,
    0.285714,
    FALSE
FROM comparison_requests
WHERE source_sequence_id = (
    SELECT sequence_id
    FROM sequences
    WHERE external_key = 'SEQ-001'
)
AND target_sequence_id = (
    SELECT sequence_id
    FROM sequences
    WHERE external_key = 'SEQ-002'
);

-- The unit-cost edit distance for the second sample pair
-- is 3. Its results are inserted separately.

INSERT INTO comparison_results (
    request_id,
    lcs_content,
    lcs_length,
    common_substring,
    common_substring_length,
    edit_distance,
    similarity_ratio,
    is_within_policy
)
SELECT
    request_id,
    'itt',
    3,
    'itt',
    3,
    3,
    0.571429,
    TRUE
FROM comparison_requests
WHERE source_sequence_id = (
    SELECT sequence_id
    FROM sequences
    WHERE external_key = 'SEQ-003'
)
AND target_sequence_id = (
    SELECT sequence_id
    FROM sequences
    WHERE external_key = 'SEQ-004'
);

-- ------------------------------------------------------------
-- ALGORITHM EXECUTION RESULTS
-- ------------------------------------------------------------

UPDATE algorithm_executions execution
SET
    execution_status = 'COMPLETED',
    execution_time_ms = CASE algorithm
        WHEN 'LCS' THEN 0.2500
        WHEN 'LONGEST_COMMON_SUBSTRING' THEN 0.1800
        WHEN 'LEVENSHTEIN' THEN 0.2100
        ELSE 0.3000
    END,
    memory_usage_bytes = 4096
FROM comparison_requests request
WHERE execution.request_id = request.request_id
  AND request.status = 'PROCESSING';

-- ------------------------------------------------------------
-- SAMPLE EDIT OPERATIONS
-- ------------------------------------------------------------

INSERT INTO edit_operations (
    result_id,
    operation_number,
    operation_type,
    source_index,
    target_index,
    source_value,
    target_value
)
SELECT
    result.result_id,
    operation.operation_number,
    operation.operation_type::edit_operation_type,
    operation.source_index,
    operation.target_index,
    operation.source_value,
    operation.target_value
FROM comparison_results result
JOIN comparison_requests request
    ON request.request_id = result.request_id
CROSS JOIN (
    VALUES
        (1, 'REPLACE', 0, 0, 'k', 's'),
        (2, 'MATCH',   1, 1, 'i', 'i'),
        (3, 'MATCH',   2, 2, 't', 't'),
        (4, 'MATCH',   3, 3, 't', 't'),
        (5, 'REPLACE', 4, 4, 'e', 'i'),
        (6, 'MATCH',   5, 5, 'n', 'n'),
        (7, 'INSERT',  6, 6, NULL, 'g')
) AS operation(
    operation_number,
    operation_type,
    source_index,
    target_index,
    source_value,
    target_value
)
WHERE request.source_sequence_id = (
    SELECT sequence_id
    FROM sequences
    WHERE external_key = 'SEQ-003'
)
AND request.target_sequence_id = (
    SELECT sequence_id
    FROM sequences
    WHERE external_key = 'SEQ-004'
);

-- ------------------------------------------------------------
-- FINALIZE COMPLETED REQUESTS
-- ------------------------------------------------------------

DO $$
DECLARE
    current_request RECORD;
BEGIN
    FOR current_request IN
        SELECT request_id
        FROM comparison_requests
        WHERE status = 'PROCESSING'
        ORDER BY request_id
    LOOP
        PERFORM complete_comparison(
            current_request.request_id
        );
    END LOOP;
END;
$$;

COMMIT;

-- ============================================================
-- RETRIEVAL QUERIES
-- ============================================================

SELECT *
FROM comparison_report
ORDER BY requested_at DESC;

-- Individual sequence retrieval.

SELECT
    external_key,
    sequence_name,
    sequence_content,
    sequence_length,
    category,
    version_number
FROM sequences
WHERE status = 'ACTIVE'
ORDER BY sequence_id;

-- ============================================================
-- VALIDATION QUERIES
-- ============================================================

-- Detect requests without result records.

SELECT request_id, status
FROM comparison_requests request
WHERE status = 'COMPLETED'
AND NOT EXISTS (
    SELECT 1
    FROM comparison_results result
    WHERE result.request_id = request.request_id
);

-- Detect inconsistent LCS lengths.

SELECT result_id, lcs_content, lcs_length
FROM comparison_results
WHERE lcs_content IS NOT NULL
AND lcs_length <> char_length(lcs_content);

-- Detect unfinished algorithm executions.

SELECT
    request_id,
    algorithm,
    execution_status
FROM algorithm_executions
WHERE execution_status IN ('PENDING', 'PROCESSING');

-- ============================================================
-- AGGREGATION QUERIES
-- ============================================================

SELECT
    status,
    COUNT(*) AS request_count
FROM comparison_requests
GROUP BY status
ORDER BY status;

SELECT
    policy.policy_name,
    COUNT(request.request_id) AS total_requests,
    ROUND(AVG(result.similarity_ratio), 4)
        AS average_similarity,
    ROUND(AVG(result.edit_distance), 2)
        AS average_edit_distance
FROM comparison_policies policy
LEFT JOIN comparison_requests request
    ON request.policy_id = policy.policy_id
LEFT JOIN comparison_results result
    ON result.request_id = request.request_id
GROUP BY policy.policy_id, policy.policy_name
ORDER BY policy.policy_name;

-- ============================================================
-- EVALUATION QUERIES
-- ============================================================

-- Find high-similarity sequence pairs.

SELECT
    source_name,
    target_name,
    lcs_length,
    edit_distance,
    similarity_ratio
FROM comparison_report
WHERE similarity_ratio >= 0.50
ORDER BY similarity_ratio DESC;

-- Identify substantial changes.

SELECT
    source_name,
    target_name,
    edit_distance,
    similarity_ratio
FROM comparison_report
WHERE edit_distance > 2
ORDER BY edit_distance DESC;

-- ============================================================
-- PERFORMANCE REPORTING
-- ============================================================

SELECT *
FROM algorithm_performance
ORDER BY average_execution_ms;

-- ============================================================
-- CTE: PAIRWISE COMPARISON RANKING
-- ============================================================

WITH ranked_comparisons AS (
    SELECT
        request_id,
        source_name,
        target_name,
        similarity_ratio,
        edit_distance,
        RANK() OVER (
            ORDER BY similarity_ratio DESC NULLS LAST
        ) AS similarity_rank
    FROM comparison_report
)
SELECT *
FROM ranked_comparisons
ORDER BY similarity_rank, request_id;

-- ============================================================
-- FAILURE MONITORING
-- ============================================================

SELECT
    request_id,
    requested_by,
    failure_reason,
    requested_at
FROM comparison_requests
WHERE status = 'FAILED'
ORDER BY requested_at DESC;

-- ============================================================
-- AUDIT REPORT
-- ============================================================

SELECT
    audit_id,
    request_id,
    previous_status,
    new_status,
    changed_by,
    changed_at,
    details
FROM comparison_audit
ORDER BY changed_at DESC;

-- ============================================================
-- TRANSACTIONAL EXAMPLE: CANCEL A PENDING REQUEST
-- ============================================================

BEGIN;

UPDATE comparison_requests
SET status = 'CANCELLED'
WHERE request_id = (
    SELECT request_id
    FROM comparison_requests
    WHERE status = 'PENDING'
    ORDER BY priority ASC, requested_at
    LIMIT 1
    FOR UPDATE SKIP LOCKED
);

COMMIT;

-- ============================================================
-- POLICY RETRIEVAL
-- ============================================================

SELECT
    policy_name,
    maximum_sequence_length,
    maximum_edit_distance,
    insertion_cost,
    deletion_cost,
    replacement_cost,
    minimum_similarity,
    is_active
FROM comparison_policies
ORDER BY policy_name;

-- ============================================================
-- END OF SEQUENCE COMPARISON DATABASE
-- ============================================================
