/*
 * Day 113: Extended Euclidean algorithm and Chinese Remainder Theorem.
 * Demonstration solves x=2 (mod 3), x=3 (mod 5), x=2 (mod 7).
 */
BEGIN;
DO $$
DECLARE a BIGINT:=30; b BIGINT:=18; old_r BIGINT; r BIGINT; old_s BIGINT:=1;
        s BIGINT:=0; old_t BIGINT:=0; t BIGINT:=1; q BIGINT; temp BIGINT;
        gcd_value BIGINT; residues INTEGER[]:=ARRAY[2,3,2]; moduli INTEGER[]:=ARRAY[3,5,7];
        value NUMERIC:=0; product_value NUMERIC:=1; m INTEGER; i INTEGER;
        eg_r NUMERIC; eg_s NUMERIC; eg_t NUMERIC; ir NUMERIC; is_value NUMERIC; it NUMERIC;
BEGIN
    old_r:=ABS(a);r:=ABS(b);
    WHILE r<>0 LOOP
        q:=old_r/r;temp:=old_r-q*r;old_r:=r;r:=temp;
        temp:=old_s-q*s;old_s:=s;s:=temp;
        temp:=old_t-q*t;old_t:=t;t:=temp;
    END LOOP;
    gcd_value:=old_r;
    RAISE NOTICE 'gcd(30,18)=%; Bezout coefficients x=%, y=%',gcd_value,old_s,old_t;

    FOR i IN 1..array_length(residues,1) LOOP
        m:=moduli[i];
        -- Extended Euclid for inverse of accumulated product modulo m.
        old_r:=product_value%m;r:=m;old_s:=1;s:=0;
        WHILE r<>0 LOOP
            q:=old_r/r;temp:=old_r-q*r;old_r:=r;r:=temp;
            temp:=old_s-q*s;old_s:=s;s:=temp;
        END LOOP;
        IF old_r<>1 THEN RAISE EXCEPTION 'moduli are not pairwise coprime';END IF;
        ir:=MOD(old_s,m);
        is_value:=MOD((residues[i]-value)*ir,m);
        value:=value+product_value*is_value;
        product_value:=product_value*m;
        value:=MOD(value,product_value);
    END LOOP;
    RAISE NOTICE 'CRT solution x=% modulo %',value,product_value;
END $$;
COMMIT;
