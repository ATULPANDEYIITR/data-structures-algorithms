/*
 * Day 114: brute-force substring matching and a polynomial rolling hash.
 * Hash matches are verified with substring equality to avoid collision errors.
 */
BEGIN;
DO $$
DECLARE source_text TEXT:='abracadabra'; pattern_text TEXT:='abra';
        n INTEGER; m INTEGER; i INTEGER; j INTEGER; base_value BIGINT:=256;
        modulus_value BIGINT:=1000000007; high_value BIGINT:=1;
        pattern_hash BIGINT:=0; window_hash BIGINT:=0; match_positions INTEGER[]:='{}';
        naive_positions INTEGER[]:='{}'; outgoing BIGINT;
BEGIN
    n:=LENGTH(source_text);m:=LENGTH(pattern_text);
    IF m=0 THEN
        RAISE NOTICE 'empty pattern matches boundaries 0..%',n;
    ELSE
        FOR i IN 1..n-m+1 LOOP
            IF SUBSTRING(source_text FROM i FOR m)=pattern_text THEN
                naive_positions:=array_append(naive_positions,i-1);
            END IF;
        END LOOP;
        FOR i IN 1..m-1 LOOP high_value:=high_value*base_value%modulus_value;END LOOP;
        FOR i IN 1..m LOOP
            pattern_hash:=(pattern_hash*base_value+ASCII(SUBSTRING(pattern_text FROM i FOR 1)))%modulus_value;
            window_hash:=(window_hash*base_value+ASCII(SUBSTRING(source_text FROM i FOR 1)))%modulus_value;
        END LOOP;
        FOR i IN 1..n-m+1 LOOP
            IF pattern_hash=window_hash AND SUBSTRING(source_text FROM i FOR m)=pattern_text THEN
                match_positions:=array_append(match_positions,i-1);
            END IF;
            IF i<n-m+1 THEN
                outgoing:=ASCII(SUBSTRING(source_text FROM i FOR 1))*high_value%modulus_value;
                window_hash:=(base_value*(window_hash-outgoing)+ASCII(SUBSTRING(source_text FROM i+m FOR 1)))%modulus_value;
                IF window_hash<0 THEN window_hash:=window_hash+modulus_value;END IF;
            END IF;
        END LOOP;
    END IF;
    RAISE NOTICE 'naive match offsets: %',naive_positions;
    RAISE NOTICE 'Rabin-Karp offsets: %',match_positions;
END $$;
COMMIT;
