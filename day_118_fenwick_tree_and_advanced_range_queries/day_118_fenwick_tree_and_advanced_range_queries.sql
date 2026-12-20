/*
 * Day 118: Fenwick tree operations in PostgreSQL using BIGINT arrays.
 * The two-array formula supports range addition and range-sum queries.
 */
BEGIN;
CREATE TEMP TABLE fenwick_session_marker(id INTEGER) ON COMMIT DROP;
CREATE OR REPLACE FUNCTION pg_temp.fenwick_add(tree BIGINT[],idx INTEGER,delta BIGINT,n INTEGER)
RETURNS BIGINT[] LANGUAGE plpgsql AS $$
DECLARE i INTEGER:=idx; result BIGINT[]:=tree;
BEGIN
  WHILE i<=n LOOP result[i]:=result[i]+delta;i:=i+(i & -i);END LOOP;
  RETURN result;
END $$;
CREATE OR REPLACE FUNCTION pg_temp.fenwick_sum(tree BIGINT[],idx INTEGER)
RETURNS BIGINT LANGUAGE plpgsql AS $$
DECLARE i INTEGER:=idx;answer BIGINT:=0;
BEGIN
  WHILE i>0 LOOP answer:=answer+tree[i];i:=i-(i & -i);END LOOP;
  RETURN answer;
END $$;
DO $$
DECLARE n INTEGER:=5; bit BIGINT[]:=array_fill(0::BIGINT,ARRAY[6]);
        first_tree BIGINT[]:=array_fill(0::BIGINT,ARRAY[6]);
        second_tree BIGINT[]:=array_fill(0::BIGINT,ARRAY[6]);
        values_in INTEGER[]:=ARRAY[3,2,4,1,5];i INTEGER;left_pos INTEGER:=2;
        right_pos INTEGER:=4;delta BIGINT:=10;prefix_value BIGINT;
BEGIN
    FOR i IN 1..n LOOP bit:=pg_temp.fenwick_add(bit,i,values_in[i],n);END LOOP;
    RAISE NOTICE 'prefix sum through 3: %',pg_temp.fenwick_sum(bit,3);
    RAISE NOTICE 'point-update range sum [2,5]: %',pg_temp.fenwick_sum(bit,5)-pg_temp.fenwick_sum(bit,1);

    -- Load the starting array into the two-BIT range-update representation.
    FOR i IN 1..n LOOP
        first_tree:=pg_temp.fenwick_add(first_tree,i,values_in[i],n);
        second_tree:=pg_temp.fenwick_add(second_tree,i,values_in[i]*(i-1),n);
        IF i+1<=n THEN
            first_tree:=pg_temp.fenwick_add(first_tree,i+1,-values_in[i],n);
            second_tree:=pg_temp.fenwick_add(second_tree,i+1,-values_in[i]*i,n);
        END IF;
    END LOOP;
    -- Add delta to [left_pos,right_pos] with difference BITs B1 and B2.
    first_tree:=pg_temp.fenwick_add(first_tree,left_pos,delta,n);
    second_tree:=pg_temp.fenwick_add(second_tree,left_pos,delta*(left_pos-1),n);
    IF right_pos+1<=n THEN
        first_tree:=pg_temp.fenwick_add(first_tree,right_pos+1,-delta,n);
        second_tree:=pg_temp.fenwick_add(second_tree,right_pos+1,-delta*right_pos,n);
    END IF;
    prefix_value:=pg_temp.fenwick_sum(first_tree,5)*5-pg_temp.fenwick_sum(second_tree,5);
    RAISE NOTICE 'range-add total sum: %',prefix_value;
    RAISE NOTICE 'range-add sum [2,5]: %',
      (pg_temp.fenwick_sum(first_tree,5)*5-pg_temp.fenwick_sum(second_tree,5))
      -(pg_temp.fenwick_sum(first_tree,1)*1-pg_temp.fenwick_sum(second_tree,1));
END $$;
-- Coordinate compression maps distinct values to dense ranks.
SELECT value,DENSE_RANK() OVER(ORDER BY value) AS compressed_rank
FROM (VALUES (50),(10),(50),(30),(10)) AS input(value)
GROUP BY value ORDER BY value;
COMMIT;
