/*
 * Day 119: SQL demonstrations for subset sum, offline range distinct counts,
 * block aggregates, and a small approximation-oriented graph dataset.
 * SQL is set-oriented, so range distinct answers are expressed directly rather
 * than reproducing Mo's in-memory query-reordering engine.
 */
BEGIN;
CREATE TEMP TABLE sample_values(position INTEGER PRIMARY KEY,value INTEGER NOT NULL) ON COMMIT DROP;
INSERT INTO sample_values VALUES(1,3),(2,34),(3,4),(4,12),(5,5),(6,2);

-- Meet in the middle: enumerate subset sums of each half, then join complements.
CREATE TEMP TABLE left_sums AS
SELECT mask,COALESCE((SELECT SUM(value) FROM unnest(ARRAY[3,34,4]) WITH ORDINALITY t(value,pos)
                      WHERE (mask & (1 << (pos-1)))<>0),0) AS total
FROM generate_series(0,7) AS masks(mask);
CREATE TEMP TABLE right_sums AS
SELECT mask,COALESCE((SELECT SUM(value) FROM unnest(ARRAY[12,5,2]) WITH ORDINALITY t(value,pos)
                      WHERE (mask & (1 << (pos-1)))<>0),0) AS total
FROM generate_series(0,7) AS masks(mask);
SELECT EXISTS(SELECT 1 FROM left_sums l JOIN right_sums r ON l.total+r.total=9) AS target_9_exists;

-- Direct SQL reference answers for range-distinct queries.
SELECT q.query_id,COUNT(DISTINCT v.value) AS distinct_values
FROM (VALUES (1,1,4),(2,2,6),(3,3,7)) AS q(query_id,left_pos,right_pos)
JOIN sample_values v ON v.position BETWEEN q.left_pos AND q.right_pos
GROUP BY q.query_id ORDER BY q.query_id;

-- Square-root decomposition can group positions into fixed-size blocks.
SELECT ((position-1)/2) AS block_id,SUM(value) AS block_sum
FROM sample_values GROUP BY block_id ORDER BY block_id;

-- A small undirected edge list for greedy 2-approximate vertex-cover reasoning.
CREATE TEMP TABLE graph_edges(u INTEGER,v INTEGER) ON COMMIT DROP;
INSERT INTO graph_edges VALUES(1,2),(2,3),(3,4),(4,1);
SELECT COUNT(*) AS uncovered_edges FROM graph_edges;
COMMIT;
