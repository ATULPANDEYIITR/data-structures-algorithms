/*
 * Day 110: GCD, LCM, divisibility, and binary modular exponentiation.
 * NUMERIC intermediates avoid overflow while multiplying modular residues.
 */
BEGIN;
DO $$
DECLARE a BIGINT:=84; b BIGINT:=30; x BIGINT; y BIGINT; r BIGINT;
        gcd_result BIGINT; lcm_example NUMERIC; lcm_a BIGINT:=21; lcm_b BIGINT:=6; lcm_x BIGINT; lcm_y BIGINT; lcm_r BIGINT; lcm_gcd BIGINT;
        check_value BIGINT:=144; divisor BIGINT:=12;
        base_value NUMERIC:=7; exponent_value BIGINT:=128;
        modulus_value NUMERIC:=1000000007; power_result NUMERIC:=1;
BEGIN
    x:=ABS(a);y:=ABS(b);
    WHILE y<>0 LOOP r:=x%y;x:=y;y:=r;END LOOP;
    gcd_result:=x;
    lcm_x:=ABS(lcm_a);lcm_y:=ABS(lcm_b);
    WHILE lcm_y<>0 LOOP lcm_r:=lcm_x%lcm_y;lcm_x:=lcm_y;lcm_y:=lcm_r;END LOOP;
    lcm_gcd:=lcm_x;lcm_example:=ABS((lcm_a::NUMERIC/lcm_gcd)*lcm_b);
    IF divisor=0 THEN RAISE EXCEPTION 'divisor cannot be zero';END IF;
    RAISE NOTICE 'gcd(84,30): %',gcd_result;
    RAISE NOTICE 'lcm(21,6): %',lcm_example;
    RAISE NOTICE '144 divisible by 12: %',check_value%divisor=0;
    base_value:=MOD(base_value,modulus_value);
    WHILE exponent_value>0 LOOP
        IF exponent_value%2=1 THEN power_result:=MOD(power_result*base_value,modulus_value);END IF;
        base_value:=MOD(base_value*base_value,modulus_value);
        exponent_value:=exponent_value/2;
    END LOOP;
    RAISE NOTICE '7^128 mod 1000000007: %',power_result;
END $$;
COMMIT;
