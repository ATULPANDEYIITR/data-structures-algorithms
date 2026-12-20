/*
 * Day 120: SQL revision lab for lower-bound search, Dijkstra, 0/1 knapsack,
 * and longest increasing subsequence. Temporary objects are transaction-scoped.
 */
BEGIN;
-- 1. Binary-search lower bound over a sorted array.
DO $$
DECLARE a INTEGER[]:=ARRAY[1,3,3,5,8];target INTEGER:=3;lo INTEGER:=1;hi INTEGER:=5;mid INTEGER;
BEGIN
    WHILE lo<hi LOOP
        mid:=(lo+hi)/2;
        IF a[mid]<target THEN lo:=mid+1;ELSE hi:=mid;END IF;
    END LOOP;
    RAISE NOTICE 'lower-bound zero-based offset for 3: %',lo-1;
END $$;

-- 2. Dijkstra using small adjacency table and arrays (non-negative weights only).
CREATE TEMP TABLE revision_edges(src INTEGER,dst INTEGER,weight INTEGER) ON COMMIT DROP;
INSERT INTO revision_edges VALUES(0,1,4),(0,2,1),(1,3,1),(1,4,7),(2,1,2),(2,3,5),(3,4,3);
DO $$
DECLARE dist BIGINT[]:=ARRAY[0,999999,999999,999999,999999];
        visited BOOLEAN[]:=ARRAY[FALSE,FALSE,FALSE,FALSE,FALSE];
        u INTEGER;v INTEGER;best BIGINT;candidate BIGINT;iteration INTEGER;
BEGIN
    FOR iteration IN 1..5 LOOP
        u:=-1;best:=999999;
        FOR v IN 0..4 LOOP
            IF NOT visited[v+1] AND dist[v+1]<best THEN best:=dist[v+1];u:=v;END IF;
        END LOOP;
        IF u=-1 THEN EXIT;END IF;
        visited[u+1]:=TRUE;
        FOR v IN SELECT dst FROM revision_edges WHERE src=u LOOP
            SELECT dist[u+1]+weight INTO candidate FROM revision_edges WHERE src=u AND dst=v;
            IF candidate<dist[v+1] THEN dist[v+1]:=candidate;END IF;
        END LOOP;
    END LOOP;
    RAISE NOTICE 'Dijkstra distances from 0: %',dist;
END $$;

-- 3. 0/1 knapsack: descending capacity prevents using an item more than once.
DO $$
DECLARE weights INTEGER[]:=ARRAY[2,3,4,5];values_in INTEGER[]:=ARRAY[3,4,5,6];
        capacity INTEGER:=5;dp BIGINT[]:=array_fill(0::BIGINT,ARRAY[6]);
        item INTEGER;room INTEGER;
BEGIN
    FOR item IN 1..array_length(weights,1) LOOP
        FOR room IN REVERSE capacity..weights[item] LOOP
            dp[room+1]:=GREATEST(dp[room+1],dp[room-weights[item]+1]+values_in[item]);
        END LOOP;
    END LOOP;
    RAISE NOTICE '0/1 knapsack optimum: %',dp[capacity+1];
END $$;

-- 4. LIS length via patience-sorting tails and binary search.
DO $$
DECLARE values_in INTEGER[]:=ARRAY[10,9,2,5,3,7,101,18];
        tails INTEGER[]:='{}';length_value INTEGER:=0;value INTEGER;lo INTEGER;hi INTEGER;mid INTEGER;
BEGIN
    FOREACH value IN ARRAY values_in LOOP
        lo:=1;hi:=length_value+1;
        WHILE lo<hi LOOP
            mid:=(lo+hi)/2;
            IF tails[mid]<value THEN lo:=mid+1;ELSE hi:=mid;END IF;
        END LOOP;
        IF lo>length_value THEN tails:=array_append(tails,value);length_value:=length_value+1;
        ELSE tails[lo]:=value;END IF;
    END LOOP;
    RAISE NOTICE 'LIS length: %; tails: %',length_value,tails;
END $$;
COMMIT;
