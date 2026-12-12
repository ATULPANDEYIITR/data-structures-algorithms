/*
===============================================================================
LONGEST INCREASING SUBSEQUENCE (LIS)
PostgreSQL Implementation
===============================================================================

Algorithm:
    Dynamic Programming
    Binary Search
    Sequence Reconstruction

Time Complexity: O(n log n)
Space Complexity: O(n)

Input:
    PostgreSQL INTEGER[] array.

Output:
    LIS length.
    Reconstructed strictly increasing subsequence.

Example:
    SELECT * FROM longest_increasing_subsequence(
        ARRAY[10, 9, 2, 5, 3, 7, 101, 18]
    );

===============================================================================
*/

CREATE OR REPLACE FUNCTION longest_increasing_subsequence(
    p_values INTEGER[]
)
RETURNS TABLE (
    lis_length INTEGER,
    lis_sequence INTEGER[]
)
LANGUAGE plpgsql
IMMUTABLE
PARALLEL SAFE
AS $function$
DECLARE
    n INTEGER;
    i INTEGER;

    left_position INTEGER;
    right_position INTEGER;
    mid_position INTEGER;
    position INTEGER;

    current_index INTEGER;

    tails INTEGER[] := ARRAY[]::INTEGER[];
    tail_indices INTEGER[] := ARRAY[]::INTEGER[];
    previous INTEGER[];

    reconstructed INTEGER[] := ARRAY[]::INTEGER[];
BEGIN

    ---------------------------------------------------------------------------
    -- Input validation
    ---------------------------------------------------------------------------

    IF p_values IS NULL THEN
        RAISE EXCEPTION 'Input array cannot be NULL.';
    END IF;

    IF array_ndims(p_values) > 1 THEN
        RAISE EXCEPTION 'Input must be a one-dimensional array.';
    END IF;

    -- Empty input.
    IF cardinality(p_values) = 0 THEN
        lis_length := 0;
        lis_sequence := ARRAY[]::INTEGER[];
        RETURN NEXT;
        RETURN;
    END IF;

    n := cardinality(p_values);

    -- PostgreSQL arrays can have non-standard lower bounds.
    -- Normalize them to a conventional 1-based array.
    p_values := ARRAY(
        SELECT element
        FROM unnest(p_values) WITH ORDINALITY AS input(element, position)
        ORDER BY position
    );

    -- Validate NULL elements.
    IF array_position(p_values, NULL) IS NOT NULL THEN
        RAISE EXCEPTION 'Input array cannot contain NULL elements.';
    END IF;

    ---------------------------------------------------------------------------
    -- Initialize predecessor tracking.
    ---------------------------------------------------------------------------

    previous := array_fill(-1, ARRAY[n]);

    ---------------------------------------------------------------------------
    -- Optimized LIS computation using binary search.
    ---------------------------------------------------------------------------

    FOR i IN 1..n LOOP

        left_position := 1;
        right_position := cardinality(tails) + 1;

        -- Lower-bound binary search:
        -- Find the first position where tails[position] >= current value.
        WHILE left_position < right_position LOOP

            mid_position :=
                left_position + (right_position - left_position) / 2;

            IF tails[mid_position] < p_values[i] THEN
                left_position := mid_position + 1;
            ELSE
                right_position := mid_position;
            END IF;

        END LOOP;

        position := left_position;

        -----------------------------------------------------------------------
        -- Record predecessor for reconstruction.
        -----------------------------------------------------------------------

        IF position > 1 THEN
            previous[i] := tail_indices[position - 1];
        END IF;

        -----------------------------------------------------------------------
        -- Extend the LIS or replace an existing tail.
        -----------------------------------------------------------------------

        IF position > cardinality(tails) THEN

            tails := array_append(tails, p_values[i]);

            tail_indices := array_append(tail_indices, i);

        ELSE

            tails[position] := p_values[i];

            tail_indices[position] := i;

        END IF;

    END LOOP;

    ---------------------------------------------------------------------------
    -- Reconstruct the actual subsequence.
    ---------------------------------------------------------------------------

    lis_length := cardinality(tails);

    current_index := tail_indices[lis_length];

    WHILE current_index <> -1 LOOP

        reconstructed := array_append(
            reconstructed,
            p_values[current_index]
        );

        current_index := previous[current_index];

    END LOOP;

    -- Reverse the reconstructed sequence.
    SELECT COALESCE(
        array_agg(element ORDER BY position DESC),
        ARRAY[]::INTEGER[]
    )
    INTO lis_sequence
    FROM unnest(reconstructed) WITH ORDINALITY
         AS reconstructed_elements(element, position);

    RETURN NEXT;

END;
$function$;


-------------------------------------------------------------------------------
-- TEST CASE 1: Standard example
-------------------------------------------------------------------------------

SELECT *
FROM longest_increasing_subsequence(
    ARRAY[10, 9, 2, 5, 3, 7, 101, 18]
);


-------------------------------------------------------------------------------
-- TEST CASE 2: Already increasing
-------------------------------------------------------------------------------

SELECT *
FROM longest_increasing_subsequence(
    ARRAY[1, 2, 3, 4, 5]
);


-------------------------------------------------------------------------------
-- TEST CASE 3: Strictly decreasing
-------------------------------------------------------------------------------

SELECT *
FROM longest_increasing_subsequence(
    ARRAY[9, 7, 5, 3, 1]
);


-------------------------------------------------------------------------------
-- TEST CASE 4: Duplicate elements
-------------------------------------------------------------------------------

SELECT *
FROM longest_increasing_subsequence(
    ARRAY[2, 2, 2, 2, 2]
);


-------------------------------------------------------------------------------
-- TEST CASE 5: Negative numbers
-------------------------------------------------------------------------------

SELECT *
FROM longest_increasing_subsequence(
    ARRAY[-8, -3, -5, -1, 0, -2, 4]
);


-------------------------------------------------------------------------------
-- TEST CASE 6: Empty array
-------------------------------------------------------------------------------

SELECT *
FROM longest_increasing_subsequence(
    ARRAY[]::INTEGER[]
);


-------------------------------------------------------------------------------
-- TEST CASE 7: Single element
-------------------------------------------------------------------------------

SELECT *
FROM longest_increasing_subsequence(
    ARRAY[42]
);


-------------------------------------------------------------------------------
-- TEST CASE 8: Integer boundary values
-------------------------------------------------------------------------------

SELECT *
FROM longest_increasing_subsequence(
    ARRAY[-2147483648, 0, 2147483647]
);


-------------------------------------------------------------------------------
-- TEST CASE 9: Array with a non-standard lower bound
-------------------------------------------------------------------------------

SELECT *
FROM longest_increasing_subsequence(
    '[0:4]={5,1,3,2,4}'::INTEGER[]
);

-------------------------------------------------------------------------------
-- End of PostgreSQL implementation.
-------------------------------------------------------------------------------
