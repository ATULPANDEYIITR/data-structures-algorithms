/*
 * String Dynamic Programming Toolkit
 * PostgreSQL 14+
 *
 * Algorithms:
 * 1. Palindrome Partitioning II.
 * 2. Levenshtein Edit Distance.
 * 3. Wildcard Matching.
 * 4. Regex-Style Matching.
 *
 * All matching functions perform full-string matching.
 */

-- ============================================================
-- 1. PALINDROME PARTITIONING
-- ============================================================

CREATE OR REPLACE FUNCTION palindrome_min_cuts(p_text TEXT)
RETURNS INTEGER
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    n INTEGER := char_length(p_text);
    palindrome BOOLEAN[][];
    cuts INTEGER[];
    start_pos INTEGER;
    end_pos INTEGER;
BEGIN
    IF n <= 1 THEN
        RETURN 0;
    END IF;

    palindrome := array_fill(
        FALSE,
        ARRAY[n, n],
        ARRAY[1, 1]
    );

    cuts := array_fill(0, ARRAY[n], ARRAY[1]);

    FOR end_pos IN 1..n LOOP
        cuts[end_pos] := end_pos - 1;

        FOR start_pos IN 1..end_pos LOOP

            IF
                substr(p_text, start_pos, 1) =
                substr(p_text, end_pos, 1)
                AND
                (
                    end_pos - start_pos <= 2
                    OR palindrome[start_pos + 1][end_pos - 1]
                )
            THEN
                palindrome[start_pos][end_pos] := TRUE;

                IF start_pos = 1 THEN
                    cuts[end_pos] := 0;
                ELSE
                    cuts[end_pos] := LEAST(
                        cuts[end_pos],
                        cuts[start_pos - 1] + 1
                    );
                END IF;
            END IF;
        END LOOP;
    END LOOP;

    RETURN cuts[n];
END;
$$;


-- ============================================================
-- 2. LEVENSHTEIN EDIT DISTANCE
-- ============================================================

CREATE OR REPLACE FUNCTION string_edit_distance(
    p_source TEXT,
    p_target TEXT
)
RETURNS INTEGER
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    n INTEGER := char_length(p_source);
    m INTEGER := char_length(p_target);

    previous_row INTEGER[];
    current_row INTEGER[];

    i INTEGER;
    j INTEGER;
    substitution_cost INTEGER;
BEGIN
    IF n = 0 THEN
        RETURN m;
    END IF;

    IF m = 0 THEN
        RETURN n;
    END IF;

    previous_row := ARRAY(
        SELECT generate_series(0, m)
    );

    FOR i IN 1..n LOOP

        current_row := array_fill(0, ARRAY[m + 1]);
        current_row[1] := i;

        FOR j IN 1..m LOOP

            IF
                substr(p_source, i, 1) =
                substr(p_target, j, 1)
            THEN
                substitution_cost := 0;
            ELSE
                substitution_cost := 1;
            END IF;

            current_row[j + 1] := LEAST(
                previous_row[j + 1] + 1,
                current_row[j] + 1,
                previous_row[j] + substitution_cost
            );
        END LOOP;

        previous_row := current_row;
    END LOOP;

    RETURN previous_row[m + 1];
END;
$$;


-- ============================================================
-- 3. WILDCARD MATCHING
-- ============================================================

CREATE OR REPLACE FUNCTION string_wildcard_match(
    p_text TEXT,
    p_pattern TEXT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    n INTEGER := char_length(p_text);
    m INTEGER := char_length(p_pattern);

    previous_row BOOLEAN[];
    current_row BOOLEAN[];

    i INTEGER;
    j INTEGER;
    token TEXT;
BEGIN
    previous_row := array_fill(FALSE, ARRAY[m + 1]);
    previous_row[1] := TRUE;

    FOR j IN 1..m LOOP
        token := substr(p_pattern, j, 1);

        IF token = '*' THEN
            previous_row[j + 1] := previous_row[j];
        ELSE
            EXIT;
        END IF;
    END LOOP;

    IF n > 0 THEN
        FOR i IN 1..n LOOP

            current_row := array_fill(FALSE, ARRAY[m + 1]);

            FOR j IN 1..m LOOP
                token := substr(p_pattern, j, 1);

                IF token = '*' THEN

                    -- '*' matches zero or more characters.
                    current_row[j + 1] :=
                        current_row[j] OR previous_row[j + 1];

                ELSIF
                    token = '?' OR
                    token = substr(p_text, i, 1)
                THEN
                    current_row[j + 1] := previous_row[j];
                END IF;
            END LOOP;

            previous_row := current_row;
        END LOOP;
    END IF;

    RETURN previous_row[m + 1];
END;
$$;


-- ============================================================
-- 4. REGEX-STYLE MATCHING
-- ============================================================

CREATE OR REPLACE FUNCTION string_regex_match(
    p_text TEXT,
    p_pattern TEXT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    n INTEGER := char_length(p_text);
    m INTEGER := char_length(p_pattern);

    previous_row BOOLEAN[];
    current_row BOOLEAN[];

    i INTEGER;
    j INTEGER;

    token TEXT;
    preceding TEXT;
    matches BOOLEAN;
BEGIN
    -- Validate the supported regex grammar.
    FOR i IN 1..m LOOP

        IF substr(p_pattern, i, 1) = '*' THEN

            IF
                i = 1 OR
                substr(p_pattern, i - 1, 1) = '*'
            THEN
                RAISE EXCEPTION
                    'Invalid regex: * requires a preceding token';
            END IF;
        END IF;
    END LOOP;

    previous_row := array_fill(FALSE, ARRAY[m + 1]);
    previous_row[1] := TRUE;

    -- Initialize empty-text matching.
    IF m >= 2 THEN
        FOR j IN 2..m LOOP
            IF substr(p_pattern, j, 1) = '*' THEN
                previous_row[j + 1] := previous_row[j - 1];
            END IF;
        END LOOP;
    END IF;

    IF n > 0 THEN
        FOR i IN 1..n LOOP

            current_row := array_fill(FALSE, ARRAY[m + 1]);

            FOR j IN 1..m LOOP
                token := substr(p_pattern, j, 1);

                IF token = '*' THEN

                    preceding := substr(p_pattern, j - 1, 1);

                    matches :=
                        preceding = '.' OR
                        preceding = substr(p_text, i, 1);

                    -- Zero occurrences or one/more occurrences.
                    current_row[j + 1] :=
                        current_row[j - 1]
                        OR
                        (
                            previous_row[j + 1]
                            AND matches
                        );

                ELSIF
                    token = '.' OR
                    token = substr(p_text, i, 1)
                THEN
                    current_row[j + 1] := previous_row[j];
                END IF;
            END LOOP;

            previous_row := current_row;
        END LOOP;
    END IF;

    RETURN previous_row[m + 1];
END;
$$;


-- ============================================================
-- 5. VALIDATION AND TEST CASES
-- ============================================================

DO $$
BEGIN

    -- Palindrome partitioning.
    ASSERT palindrome_min_cuts('') = 0;
    ASSERT palindrome_min_cuts('a') = 0;
    ASSERT palindrome_min_cuts('aab') = 1;
    ASSERT palindrome_min_cuts('racecar') = 0;
    ASSERT palindrome_min_cuts('abc') = 2;

    -- Edit distance.
    ASSERT string_edit_distance('', '') = 0;
    ASSERT string_edit_distance('horse', 'ros') = 3;
    ASSERT string_edit_distance('intention', 'execution') = 5;
    ASSERT string_edit_distance('abc', 'abc') = 0;

    -- Wildcard matching.
    ASSERT string_wildcard_match('adceb', '*a*b') = TRUE;
    ASSERT string_wildcard_match('acdcb', 'a*c?b') = FALSE;
    ASSERT string_wildcard_match('', '*') = TRUE;
    ASSERT string_wildcard_match('abc', 'a?c') = TRUE;

    -- Regex matching.
    ASSERT string_regex_match('aa', 'a') = FALSE;
    ASSERT string_regex_match('aa', 'a*') = TRUE;
    ASSERT string_regex_match('ab', '.*') = TRUE;
    ASSERT string_regex_match('aab', 'c*a*b') = TRUE;
    ASSERT string_regex_match('', 'a*b*') = TRUE;

    RAISE NOTICE 'All string dynamic programming tests passed.';

END;
$$;


-- ============================================================
-- 6. EXAMPLE EXECUTION
-- ============================================================

SELECT
    palindrome_min_cuts('aab') AS palindrome_minimum_cuts,
    string_edit_distance('horse', 'ros') AS edit_distance,
    string_wildcard_match('adceb', '*a*b') AS wildcard_result,
    string_regex_match('aab', 'c*a*b') AS regex_result;
