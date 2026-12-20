# Advanced Bitmasking

## 1. Project overview
This day uses bit masks as compact representations of selected vertices and applies subset dynamic programming to a small travelling-salesperson problem. The same Held-Karp recurrence is implemented in five languages.

## 2. State representation
For n vertices, a mask has n meaningful bits. Bit v is one when vertex v has been visited. The expression mask OR (1 shifted left by v) adds a vertex; mask AND that bit checks membership. The full set is 2^n - 1.

Vertex 0 is fixed as the start. Every valid DP state therefore contains bit zero, avoiding equivalent tours that differ only by a rotation of their starting point.

## 3. Held-Karp recurrence
Let dp[mask][u] be the minimum cost of a path that starts at vertex 0, visits exactly the vertices in mask, and ends at u.

The base case is dp[1][0] = 0. For each unvisited vertex v, relax the transition:

dp[mask OR (1 shifted left by v)][v] = min(current value, dp[mask][u] + cost[u][v]).

After all vertices have been visited, add the return edge to vertex 0 and choose the cheapest endpoint. Parent pointers reconstruct an optimal route.

## 4. Complexity and state-space limits
There are O(n * 2^n) states. Each state may examine O(n) next vertices, giving O(n^2 * 2^n) time and O(n * 2^n) memory. This is much better than factorial enumeration for small n, but it remains exponential. The implementations cap n at 15 to keep memory usage controlled.

## 5. Submask iteration
The expression sub = (mask - 1) AND mask visits every non-empty proper submask in descending order. Repeating sub = (sub - 1) AND mask ends at zero. This loop appears in partition DP, subset convolution, and algorithms that combine disjoint groups.

## 6. Worked example
For the four-vertex symmetric cost matrix in the source code, the minimum cycle cost is 80. A minimum route is 0 -> 1 -> 3 -> 2 -> 0. Its reverse has the same cost because the matrix is symmetric.

## 7. Execution
| Language | Command |
|---|---|
| Python | python day_109_advanced_bitmasking.py |
| JavaScript | node day_109_advanced_bitmasking.js |
| C++17 | g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_109_advanced_bitmasking.cpp -o day109 && ./day109 |
| Java 17 | javac day_109_advanced_bitmasking.java && java Day109AdvancedBitmasking |
| PostgreSQL | psql -d your_database -f day_109_advanced_bitmasking.sql |

## 8. SQL implementation
The PostgreSQL script uses transaction-scoped temporary tables for directed edges and DP states. An upsert keeps the smaller cost whenever the same visited-mask and final-vertex pair is reached again. The final query returns the state table for inspection. Temporary objects are dropped at commit.

## 9. Validation
The cost matrix must be square and contain between 2 and 15 vertices. Costs must be non-negative for this demonstration. The implementation reports an error when no Hamiltonian cycle can be formed. Production versions should also validate missing edges and guard cost addition against overflow.

## 10. Learning outcomes
You should be able to encode a subset as an integer, design a subset DP recurrence, store predecessor decisions, enumerate submasks, estimate exponential memory requirements, and identify when bitmask DP is an appropriate tool.
