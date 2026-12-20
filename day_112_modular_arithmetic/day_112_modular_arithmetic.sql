/*
 * Day 112: modular exponentiation, Fermat inverse, Euler phi, and nCr.
 * The Fermat inverse and factorial-free combination calculation require prime modulus p
 * and n < p. NUMERIC arithmetic prevents overflow in intermediate products.
 */
BEGIN;
DO $$
DECLARE p NUMERIC:=1000000007; base_value NUMERIC:=5; exponent_value INTEGER:=117;
        power_result NUMERIC:=1; inverse_three NUMERIC; phi_input INTEGER:=36;
        phi_result INTEGER:=36; remaining INTEGER:=36; factor_value INTEGER:=2;
        n INTEGER:=10; r INTEGER:=3; numerator NUMERIC:=1; denominator NUMERIC:=1;
        i INTEGER;
BEGIN
    WHILE exponent_value>0 LOOP
        IF exponent_value%2=1 THEN power_result:=MOD(power_result*base_value,p);END IF;
        base_value:=MOD(base_value*base_value,p);exponent_value:=exponent_value/2;
    END LOOP;
    inverse_three:=power(3::NUMERIC,p-2)::NUMERIC;
    -- Compute phi(n) by removing each distinct prime factor.
    WHILE factor_value*factor_value<=remaining LOOP
        IF remaining%factor_value=0 THEN
            WHILE remaining%factor_value=0 LOOP remaining:=remaining/factor_value;END LOOP;
            phi_result:=phi_result-phi_result/factor_value;
        END IF;
        factor_value:=CASE WHEN factor_value=2 THEN 3 ELSE factor_value+2 END;
    END LOOP;
    IF remaining>1 THEN phi_result:=phi_result-phi_result/remaining;END IF;
    r:=LEAST(r,n-r);
    FOR i IN 1..r LOOP
        numerator:=MOD(numerator*(n-r+i),p);
        denominator:=MOD(denominator*i,p);
    END LOOP;
    -- Inverse of denominator by Fermat's theorem.
    denominator:=power(denominator,p-2);
    RAISE NOTICE '5^117 mod p: %',power_result;
    RAISE NOTICE 'inverse of 3 mod p: %',MOD(inverse_three,p);
    RAISE NOTICE 'phi(36): %',phi_result;
    RAISE NOTICE 'C(10,3) mod p: %',MOD(numerator*denominator,p);
END $$;
COMMIT;
