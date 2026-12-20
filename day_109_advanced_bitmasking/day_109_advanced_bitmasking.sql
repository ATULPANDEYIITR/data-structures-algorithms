/*
 * Day 109: Held-Karp TSP using a visited-vertex bit mask.
 * Temporary tables keep this demonstration isolated to the current session.
 */
BEGIN;
CREATE TEMP TABLE tsp_edges(src INTEGER,dst INTEGER,weight BIGINT,PRIMARY KEY(src,dst)) ON COMMIT DROP;
INSERT INTO tsp_edges VALUES
(0,1,10),(0,2,15),(0,3,20),(1,0,10),(1,2,35),(1,3,25),
(2,0,15),(2,1,35),(2,3,30),(3,0,20),(3,1,25),(3,2,30);
CREATE TEMP TABLE tsp_dp(mask INTEGER,last_vertex INTEGER,cost BIGINT,PRIMARY KEY(mask,last_vertex)) ON COMMIT DROP;
DO $$
DECLARE n INTEGER:=4; state_count INTEGER:=16; mask_value INTEGER; last_value INTEGER;
        next_value INTEGER; old_cost BIGINT; edge_cost BIGINT; candidate BIGINT;
        best BIGINT; best_last INTEGER;
BEGIN
    INSERT INTO tsp_dp VALUES(1,0,0);
    FOR mask_value IN 1..state_count-1 LOOP
        IF (mask_value & 1)=0 THEN CONTINUE; END IF;
        FOR last_value IN 0..n-1 LOOP
            SELECT cost INTO old_cost FROM tsp_dp WHERE mask=mask_value AND last_vertex=last_value;
            IF NOT FOUND THEN CONTINUE; END IF;
            FOR next_value IN 1..n-1 LOOP
                IF (mask_value & (1<<next_value))<>0 THEN CONTINUE; END IF;
                SELECT weight INTO edge_cost FROM tsp_edges WHERE src=last_value AND dst=next_value;
                candidate:=old_cost+edge_cost;
                INSERT INTO tsp_dp VALUES(mask_value | (1<<next_value),next_value,candidate)
                ON CONFLICT(mask,last_vertex) DO UPDATE SET cost=LEAST(tsp_dp.cost,EXCLUDED.cost);
            END LOOP;
        END LOOP;
    END LOOP;
    SELECT d.cost+e.weight,d.last_vertex INTO best,best_last
    FROM tsp_dp d JOIN tsp_edges e ON e.src=d.last_vertex AND e.dst=0
    WHERE d.mask=state_count-1 ORDER BY d.cost+e.weight LIMIT 1;
    RAISE NOTICE 'minimum Hamiltonian cycle cost: %, last vertex: %',best,best_last;
    RAISE NOTICE 'proper non-empty submasks of 14: %',
      (SELECT COUNT(*) FROM generate_series(1,15) s WHERE (s & 14)=s AND s<>14);
END $$;
SELECT mask,last_vertex,cost FROM tsp_dp ORDER BY mask,last_vertex;
COMMIT;
