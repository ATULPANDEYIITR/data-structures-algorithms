/*
 * Day 111: sieve of Eratosthenes, segmented prime marking, and factorization.
 * The script uses temporary tables and leaves no permanent schema objects.
 */
BEGIN;
CREATE TEMP TABLE prime_flags(n INTEGER PRIMARY KEY,is_prime BOOLEAN NOT NULL) ON COMMIT DROP;
INSERT INTO prime_flags SELECT n, n>=2 FROM generate_series(0,100) AS g(n);
DO $$
DECLARE p INTEGER; factor_value INTEGER:=756; divisor_value INTEGER:=2; power_value INTEGER;
BEGIN
    FOR p IN 2..10 LOOP
        UPDATE prime_flags SET is_prime=FALSE WHERE n>p AND n%p=0
          AND EXISTS(SELECT 1 FROM prime_flags x WHERE x.n=p AND x.is_prime);
    END LOOP;
    RAISE NOTICE 'primes through 50: %',
      (SELECT array_agg(n ORDER BY n) FROM prime_flags WHERE n<=50 AND is_prime);

    -- Segmented marking on [90,120], using primes through sqrt(120).
    CREATE TEMP TABLE segment_flags(n INTEGER PRIMARY KEY,is_prime BOOLEAN DEFAULT TRUE) ON COMMIT DROP;
    INSERT INTO segment_flags(n) SELECT generate_series(90,120);
    FOR p IN SELECT n FROM prime_flags WHERE n<=FLOOR(SQRT(120)) AND is_prime LOOP
        UPDATE segment_flags SET is_prime=FALSE
        WHERE n>=GREATEST(p*p,CEIL(90.0/p)::INTEGER*p) AND n%p=0;
    END LOOP;
    RAISE NOTICE 'primes 90..120: %',(SELECT array_agg(n ORDER BY n) FROM segment_flags WHERE is_prime);

    RAISE NOTICE 'prime factorization of 756:';
    WHILE divisor_value*divisor_value<=factor_value LOOP
        power_value:=0;
        WHILE factor_value%divisor_value=0 LOOP
            factor_value:=factor_value/divisor_value;power_value:=power_value+1;
        END LOOP;
        IF power_value>0 THEN RAISE NOTICE '% ^ %',divisor_value,power_value;END IF;
        divisor_value:=CASE WHEN divisor_value=2 THEN 3 ELSE divisor_value+2 END;
    END LOOP;
    IF factor_value>1 THEN RAISE NOTICE '% ^ 1',factor_value;END IF;
END $$;
COMMIT;
