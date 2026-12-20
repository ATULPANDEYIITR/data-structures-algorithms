/*
 * Day 116: Z-array and suffix-array/LCP demonstration in PostgreSQL.
 * The suffix ordering uses native text ordering; this is a clear baseline for short strings.
 */
BEGIN;
DO $$
DECLARE source_text TEXT:='banana'; n INTEGER:=LENGTH(source_text);
        z INTEGER[]:=array_fill(0,ARRAY[LENGTH('abacaba')]);
        sample TEXT:='abacaba'; left_value INTEGER:=0; right_value INTEGER:=-1;
        i INTEGER; k INTEGER; suffix_text TEXT; previous_suffix TEXT;
        common_length INTEGER; best_length INTEGER:=0; best_suffix TEXT:='';
BEGIN
    FOR i IN 2..LENGTH(sample) LOOP
        IF i-1<=right_value THEN z[i]:=LEAST(right_value-(i-1)+1,z[(i-1)-left_value+1]);END IF;
        WHILE i+z[i]-1<=LENGTH(sample)
          AND SUBSTRING(sample FROM z[i]+1 FOR 1)=SUBSTRING(sample FROM i+z[i] FOR 1) LOOP z[i]:=z[i]+1;END LOOP;
        IF i+z[i]-2>right_value THEN left_value:=i-1;right_value:=i+z[i]-2;END IF;
    END LOOP;
    z[1]:=LENGTH(sample);
    RAISE NOTICE 'Z array for abacaba: %',z;

    CREATE TEMP TABLE suffix_order(position INTEGER,suffix TEXT) ON COMMIT DROP;
    INSERT INTO suffix_order
      SELECT pos,SUBSTRING(source_text FROM pos) FROM generate_series(1,n) AS g(pos);
    RAISE NOTICE 'suffix array positions (zero-based): %',
      (SELECT array_agg(position-1 ORDER BY suffix) FROM suffix_order);
    previous_suffix:=NULL;
    FOR suffix_text IN SELECT suffix FROM suffix_order ORDER BY suffix LOOP
        IF previous_suffix IS NOT NULL THEN
            common_length:=0;
            WHILE common_length<LEAST(LENGTH(previous_suffix),LENGTH(suffix_text))
              AND SUBSTRING(previous_suffix FROM common_length+1 FOR 1)=SUBSTRING(suffix_text FROM common_length+1 FOR 1)
            LOOP common_length:=common_length+1;END LOOP;
            IF common_length>best_length THEN best_length:=common_length;best_suffix:=suffix_text;END IF;
        END IF;
        previous_suffix:=suffix_text;
    END LOOP;
    RAISE NOTICE 'longest repeated substring: %',SUBSTRING(best_suffix FROM 1 FOR best_length);
END $$;
COMMIT;
