/*
 * Day 115: Knuth-Morris-Pratt string matching in PL/pgSQL.
 * Character positions are converted to zero-based offsets in the result.
 */
BEGIN;
DO $$
DECLARE source_text TEXT:='ABABDABACDABABCABAB';pattern_text TEXT:='ABABCABAB';
        n INTEGER:=LENGTH(source_text);m INTEGER:=LENGTH(pattern_text);
        lps INTEGER[];matched INTEGER:=0;i INTEGER;j INTEGER:=0;
        matches INTEGER[]:='{}';current_char TEXT;
BEGIN
    IF m=0 THEN
        RAISE NOTICE 'empty pattern matches every boundary';
    ELSE
        lps:=array_fill(0,ARRAY[m]);
        FOR i IN 2..m LOOP
            WHILE matched>0 AND SUBSTRING(pattern_text FROM i FOR 1)<>SUBSTRING(pattern_text FROM matched+1 FOR 1) LOOP
                matched:=lps[matched];
            END LOOP;
            IF SUBSTRING(pattern_text FROM i FOR 1)=SUBSTRING(pattern_text FROM matched+1 FOR 1) THEN matched:=matched+1;END IF;
            lps[i]:=matched;
        END LOOP;
        i:=1;matched:=0;
        WHILE i<=n LOOP
            IF SUBSTRING(source_text FROM i FOR 1)=SUBSTRING(pattern_text FROM matched+1 FOR 1) THEN i:=i+1;matched:=matched+1;END IF;
            IF matched=m THEN matches:=array_append(matches,i-m-1);matched:=lps[matched]; 
            ELSIF i<=n AND SUBSTRING(source_text FROM i FOR 1)<>SUBSTRING(pattern_text FROM matched+1 FOR 1) THEN
                IF matched>0 THEN matched:=lps[matched];ELSE i:=i+1;END IF;
            END IF;
        END LOOP;
        RAISE NOTICE 'LPS array: %',lps;
    END IF;
    RAISE NOTICE 'KMP match offsets: %',matches;
END $$;
COMMIT;
