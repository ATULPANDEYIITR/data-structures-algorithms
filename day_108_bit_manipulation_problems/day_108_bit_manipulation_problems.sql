/*
 * Day 108: XOR cancellation, set-bit counting, bit masks, and subset enumeration.
 * PostgreSQL BIGINT bitwise operators are used; XOR is written as #.
 */
BEGIN;
DO $$
DECLARE
    paired BIGINT[]:=ARRAY[4,1,2,1,2];
    unique_values BIGINT[]:=ARRAY[2,4,7,9,2,4];
    input_values INTEGER[]:=ARRAY[1,2,3];
    x BIGINT; answer BIGINT:=0; combined BIGINT:=0; separator BIGINT;
    first_value BIGINT:=0; second_value BIGINT:=0; count_bits INTEGER:=0;
    mask_value INTEGER; position_value INTEGER; subset_label TEXT;
BEGIN
    FOREACH x IN ARRAY paired LOOP answer:=answer # x; END LOOP;
    RAISE NOTICE 'single number: %',answer;
    FOREACH x IN ARRAY unique_values LOOP combined:=combined # x; END LOOP;
    IF combined=0 THEN RAISE EXCEPTION 'two distinct unique values are required'; END IF;
    separator:=combined & -combined;
    FOREACH x IN ARRAY unique_values LOOP
        IF (x & separator)<>0 THEN first_value:=first_value # x;
        ELSE second_value:=second_value # x; END IF;
    END LOOP;
    RAISE NOTICE 'two single numbers: %, %',LEAST(first_value,second_value),GREATEST(first_value,second_value);
    x:=29;
    WHILE x<>0 LOOP x:=x & (x-1); count_bits:=count_bits+1; END LOOP;
    RAISE NOTICE 'set bits in 29: %',count_bits;
    FOR mask_value IN 0..((1 << array_length(input_values,1))-1) LOOP
        subset_label:='{';
        FOR position_value IN 0..array_length(input_values,1)-1 LOOP
            IF (mask_value & (1 << position_value))<>0 THEN
                subset_label:=subset_label || input_values[position_value+1] || ',';
            END IF;
        END LOOP;
        RAISE NOTICE 'mask % -> %}',mask_value,RTRIM(subset_label,',');
    END LOOP;
    RAISE NOTICE 'set bit 3 in 5: %',5 | (1::BIGINT << 3);
    RAISE NOTICE 'toggle bit 0 in 5: %',5 # 1;
END $$;
COMMIT;
