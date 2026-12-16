/*
 * BIT MANIPULATION FUNDAMENTALS
 * PostgreSQL implementation.
 *
 * Demonstrates:
 * 1. Binary representation
 * 2. AND, OR, XOR, NOT
 * 3. Left and right shifts
 * 4. Bit masks
 * 5. Set-bit counting
 * 6. Power-of-two detection
 * 7. Lowest set bit
 * 8. Bitwise identities
 *
 * Requires PostgreSQL 14 or later.
 */

BEGIN;

DO $$
DECLARE
    -- Input configuration.
    operand_a BIGINT := 13;
    operand_b BIGINT := 7;
    bit_width INTEGER := 8;
    shift_amount INTEGER := 2;

    -- Derived values.
    bit_mask BIGINT;
    result_value BIGINT;
    set_bits_a INTEGER := 0;
    set_bits_b INTEGER := 0;
    temporary_value BIGINT;

    identity_passed BOOLEAN;
    all_passed BOOLEAN := TRUE;

    identity_name TEXT;
    identity_result BOOLEAN;

    identity_results JSONB := '{}'::JSONB;
BEGIN
    /*
     * INPUT VALIDATION
     */

    IF operand_a < 0 OR operand_b < 0 THEN
        RAISE EXCEPTION
            'Operands must be non-negative.';
    END IF;

    IF operand_a > 9007199254740991
       OR operand_b > 9007199254740991 THEN
        RAISE EXCEPTION
            'Operands exceed the supported safe integer range.';
    END IF;

    IF bit_width < 1 OR bit_width > 53 THEN
        RAISE EXCEPTION
            'Bit width must be between 1 and 53.';
    END IF;

    IF shift_amount < 0 OR shift_amount >= bit_width THEN
        RAISE EXCEPTION
            'Shift must be between 0 and width - 1.';
    END IF;

    bit_mask := (1::BIGINT << bit_width) - 1;

    IF operand_a > bit_mask OR operand_b > bit_mask THEN
        RAISE EXCEPTION
            'Operands must fit within the selected bit width.';
    END IF;

    /*
     * BINARY REPRESENTATION
     */

    RAISE NOTICE 'BIT MANIPULATION FUNDAMENTALS';
    RAISE NOTICE '============================================';

    RAISE NOTICE 'Operand A: % (%)',
        operand_a,
        RIGHT(operand_a::BIT(64)::TEXT, bit_width);

    RAISE NOTICE 'Operand B: % (%)',
        operand_b,
        RIGHT(operand_b::BIT(64)::TEXT, bit_width);

    RAISE NOTICE 'Bit width: %', bit_width;
    RAISE NOTICE 'Shift: %', shift_amount;

    /*
     * AND
     */

    result_value := operand_a & operand_b;

    RAISE NOTICE 'AND: % (%)',
        result_value,
        RIGHT(result_value::BIT(64)::TEXT, bit_width);

    /*
     * OR
     */

    result_value := operand_a | operand_b;

    RAISE NOTICE 'OR: % (%)',
        result_value,
        RIGHT(result_value::BIT(64)::TEXT, bit_width);

    /*
     * XOR
     */

    result_value := operand_a # operand_b;

    RAISE NOTICE 'XOR: % (%)',
        result_value,
        RIGHT(result_value::BIT(64)::TEXT, bit_width);

    /*
     * WIDTH-LIMITED NOT
     *
     * PostgreSQL ~ performs a 64-bit complement.
     * AND with the mask restricts the result to bit_width.
     */

    result_value := (~operand_a) & bit_mask;

    RAISE NOTICE 'NOT A: % (%)',
        result_value,
        RIGHT(result_value::BIT(64)::TEXT, bit_width);

    result_value := (~operand_b) & bit_mask;

    RAISE NOTICE 'NOT B: % (%)',
        result_value,
        RIGHT(result_value::BIT(64)::TEXT, bit_width);

    /*
     * LEFT SHIFT
     */

    result_value :=
        (operand_a << shift_amount) & bit_mask;

    RAISE NOTICE 'LEFT SHIFT A: % (%)',
        result_value,
        RIGHT(result_value::BIT(64)::TEXT, bit_width);

    /*
     * RIGHT SHIFT
     */

    result_value := operand_a >> shift_amount;

    RAISE NOTICE 'RIGHT SHIFT A: % (%)',
        result_value,
        RIGHT(result_value::BIT(64)::TEXT, bit_width);

    /*
     * MASK
     */

    RAISE NOTICE 'MASK: % (%)',
        bit_mask,
        RIGHT(bit_mask::BIT(64)::TEXT, bit_width);

    /*
     * COUNT SET BITS USING n AND (n - 1).
     */

    temporary_value := operand_a;

    WHILE temporary_value > 0 LOOP
        temporary_value := temporary_value & (temporary_value - 1);
        set_bits_a := set_bits_a + 1;
    END LOOP;

    temporary_value := operand_b;

    WHILE temporary_value > 0 LOOP
        temporary_value := temporary_value & (temporary_value - 1);
        set_bits_b := set_bits_b + 1;
    END LOOP;

    RAISE NOTICE 'SET BITS A: %', set_bits_a;
    RAISE NOTICE 'SET BITS B: %', set_bits_b;

    /*
     * POWER-OF-TWO DETECTION
     */

    RAISE NOTICE 'A IS POWER OF TWO: %',
        operand_a > 0
        AND (operand_a & (operand_a - 1)) = 0;

    RAISE NOTICE 'B IS POWER OF TWO: %',
        operand_b > 0
        AND (operand_b & (operand_b - 1)) = 0;

    /*
     * LOWEST SET BIT
     *
     * x AND -x isolates the rightmost set bit.
     */

    RAISE NOTICE 'LOWEST SET BIT A: %',
        operand_a & -operand_a;

    /*
     * BITWISE IDENTITY VALIDATION
     */

    FOR identity_name, identity_result IN
        SELECT *
        FROM (
            VALUES
                ('a AND a = a',
                    (operand_a & operand_a) = operand_a),

                ('a OR a = a',
                    (operand_a | operand_a) = operand_a),

                ('a XOR a = 0',
                    (operand_a # operand_a) = 0),

                ('a XOR 0 = a',
                    (operand_a # 0) = operand_a),

                ('a AND 0 = 0',
                    (operand_a & 0) = 0),

                ('a OR 0 = a',
                    (operand_a | 0) = operand_a),

                ('a AND NOT a = 0',
                    (operand_a & ((~operand_a) & bit_mask)) = 0),

                ('a OR NOT a = mask',
                    (operand_a | ((~operand_a) & bit_mask)) = bit_mask),

                ('XOR is commutative',
                    (operand_a # operand_b) =
                    (operand_b # operand_a)),

                ('XOR is associative',
                    ((operand_a # operand_b) # 1) =
                    (operand_a # (operand_b # 1)))
        ) AS identities(identity_name, identity_result)
    LOOP
        identity_results :=
            identity_results ||
            JSONB_BUILD_OBJECT(identity_name, identity_result);

        IF NOT identity_result THEN
            all_passed := FALSE;
        END IF;

        RAISE NOTICE '%: %',
            identity_name,
            CASE
                WHEN identity_result THEN 'PASS'
                ELSE 'FAIL'
            END;
    END LOOP;

    RAISE NOTICE 'ALL IDENTITIES: %',
        CASE
            WHEN all_passed THEN 'PASS'
            ELSE 'FAIL'
        END;

    RAISE NOTICE 'IDENTITY RESULTS: %', identity_results;

END;
$$;

COMMIT;
