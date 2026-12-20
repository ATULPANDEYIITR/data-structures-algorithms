/*
 * Day 117: PostgreSQL segment tree with lazy range additions and range sums.
 * Tree nodes are stored in a temporary table; helper functions live in pg_temp.
 */
BEGIN;
CREATE TEMP TABLE segment_nodes(node_id INTEGER PRIMARY KEY,total BIGINT NOT NULL DEFAULT 0,lazy BIGINT NOT NULL DEFAULT 0) ON COMMIT DROP;
INSERT INTO segment_nodes(node_id) SELECT generate_series(1,24);

CREATE OR REPLACE FUNCTION pg_temp.seg_build(node INTEGER,lo INTEGER,hi INTEGER,values_in INTEGER[])
RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE mid INTEGER;
BEGIN
  IF lo=hi THEN UPDATE segment_nodes SET total=values_in[lo] WHERE node_id=node; RETURN; END IF;
  mid:=(lo+hi)/2;
  PERFORM pg_temp.seg_build(node*2,lo,mid,values_in);
  PERFORM pg_temp.seg_build(node*2+1,mid+1,hi,values_in);
  UPDATE segment_nodes SET total=(SELECT total FROM segment_nodes WHERE node_id=node*2)
                              +(SELECT total FROM segment_nodes WHERE node_id=node*2+1)
  WHERE node_id=node;
END $$;

CREATE OR REPLACE FUNCTION pg_temp.seg_add(node INTEGER,lo INTEGER,hi INTEGER,ql INTEGER,qr INTEGER,delta BIGINT)
RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE mid INTEGER; pending BIGINT;
BEGIN
  IF ql<=lo AND hi<=qr THEN
    UPDATE segment_nodes SET total=total+delta*(hi-lo+1),lazy=lazy+delta WHERE node_id=node; RETURN;
  END IF;
  SELECT lazy INTO pending FROM segment_nodes WHERE node_id=node;
  IF pending<>0 AND lo<>hi THEN
    mid:=(lo+hi)/2;
    UPDATE segment_nodes SET total=total+pending*(mid-lo+1),lazy=lazy+pending WHERE node_id=node*2;
    UPDATE segment_nodes SET total=total+pending*(hi-mid),lazy=lazy+pending WHERE node_id=node*2+1;
    UPDATE segment_nodes SET lazy=0 WHERE node_id=node;
  END IF;
  mid:=(lo+hi)/2;
  IF ql<=mid THEN PERFORM pg_temp.seg_add(node*2,lo,mid,ql,qr,delta); END IF;
  IF qr>mid THEN PERFORM pg_temp.seg_add(node*2+1,mid+1,hi,ql,qr,delta); END IF;
  UPDATE segment_nodes SET total=(SELECT total FROM segment_nodes WHERE node_id=node*2)
                              +(SELECT total FROM segment_nodes WHERE node_id=node*2+1)
  WHERE node_id=node;
END $$;

CREATE OR REPLACE FUNCTION pg_temp.seg_query(node INTEGER,lo INTEGER,hi INTEGER,ql INTEGER,qr INTEGER)
RETURNS BIGINT LANGUAGE plpgsql AS $$
DECLARE mid INTEGER; pending BIGINT; answer BIGINT:=0;
BEGIN
  IF ql<=lo AND hi<=qr THEN RETURN (SELECT total FROM segment_nodes WHERE node_id=node); END IF;
  SELECT lazy INTO pending FROM segment_nodes WHERE node_id=node;
  IF pending<>0 AND lo<>hi THEN
    mid:=(lo+hi)/2;
    UPDATE segment_nodes SET total=total+pending*(mid-lo+1),lazy=lazy+pending WHERE node_id=node*2;
    UPDATE segment_nodes SET total=total+pending*(hi-mid),lazy=lazy+pending WHERE node_id=node*2+1;
    UPDATE segment_nodes SET lazy=0 WHERE node_id=node;
  END IF;
  mid:=(lo+hi)/2;
  IF ql<=mid THEN answer:=answer+pg_temp.seg_query(node*2,lo,mid,ql,qr); END IF;
  IF qr>mid THEN answer:=answer+pg_temp.seg_query(node*2+1,mid+1,hi,ql,qr); END IF;
  RETURN answer;
END $$;

SELECT pg_temp.seg_build(1,1,6,ARRAY[2,1,5,3,4,7]);
SELECT pg_temp.seg_query(1,1,6,2,5) AS sum_before_update;
SELECT pg_temp.seg_add(1,1,6,2,4,10);
SELECT pg_temp.seg_query(1,1,6,2,5) AS sum_after_update;
SELECT node_id,total,lazy FROM segment_nodes ORDER BY node_id;
COMMIT;
