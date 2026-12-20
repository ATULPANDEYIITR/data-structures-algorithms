/*
 * Day 112: modular exponentiation, Fermat inverse, Euler phi, and nCr.
 * Fermat inverses require a prime modulus and a value not divisible by it.
 * NUMERIC intermediates keep products exact in PostgreSQL.
 */
BEGIN;
CREATE TEMP TABLE modular_session_marker(id INTEGER) ON COMMIT DROP;
CREATE OR REPLACE FUNCTION pg_temp.mod_power(base_value NUMERIC,exponent_value BIGINT,modulus_value NUMERIC)
RETURNS NUMERIC LANGUAGE plpgsql AS $$
DECLARE result_value NUMERIC:=1;
BEGIN
  IF exponent_value<0 OR modulus_value<=0 THEN RAISE EXCEPTION 'invalid exponent or modulus'; END IF;
  result_value:=MOD(result_value,modulus_value);
  base_value:=MOD(base_value,modulus_value);
  WHILE exponent_value>0 LOOP
    IF exponent_value%2=1 THEN result_value:=MOD(result_value*base_value,modulus_value); END IF;
    base_value:=MOD(base_value*base_value,modulus_value);
    exponent_value:=exponent_value/2;
  END LOOP;
  RETURN result_value;
END $$;
DO $$
DECLARE p NUMERIC:=1000000007; power_result NUMERIC;
        inverse_three NUMERIC; phi_result INTEGER:=36; remaining INTEGER:=36;
        factor_value INTEGER:=2; n INTEGER:=10; r INTEGER:=3;
        numerator NUMERIC:=1; denominator NUMERIC:=1; i INTEGER;
BEGIN
    power_result:=pg_temp.mod_power(5,117,p);
    inverse_three:=pg_temp.mod_power(3,(p-2)::BIGINT,p);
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
    denominator:=pg_temp.mod_power(denominator,(p-2)::BIGINT,p);
    RAISE NOTICE '5^117 mod p: %',power_result;
    RAISE NOTICE 'inverse of 3 mod p: %',inverse_three;
    RAISE NOTICE 'phi(36): %',phi_result;
    RAISE NOTICE 'C(10,3) mod p: %',MOD(numerator*denominator,p);
END $$;
COMMIT;
