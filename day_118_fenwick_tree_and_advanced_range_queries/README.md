# Fenwick Tree and Advanced Range Queries

## 1. Project overview
A Fenwick tree, also called a Binary Indexed Tree (BIT), stores partial sums in a compact array. It supports point updates and prefix-sum queries in logarithmic time. This day also demonstrates the two-tree technique for range additions and range-sum queries, plus coordinate compression.

## 2. Lowbit structure
For a positive index i, lowbit(i) = i AND -i extracts the least significant set bit. A Fenwick node stores a block whose length equals lowbit(i). Moving to i + lowbit(i) visits the next node affected by a point update. Moving to i - lowbit(i) walks toward the root while calculating a prefix sum.

Fenwick indices are one-based. The examples validate indices rather than silently accepting zero or out-of-range positions.

## 3. Point update and prefix sum
To add delta at position i, repeatedly add delta to the current Fenwick node and advance by lowbit(i). To calculate prefix sum through i, add the current node value and move backward by lowbit(i). A range sum [L,R] is prefix(R) - prefix(L-1).

Both operations take O(log n) time and the structure uses O(n) memory.

## 4. Range addition with two Fenwick trees
A difference array turns a range increment into two point changes: add delta at L and subtract delta at R+1. To recover prefix sums of the updated original array, maintain two Fenwick trees B1 and B2.

The prefix formula is prefixSum(x) = sum(B1,x)*x - sum(B2,x). A range sum is the difference of two prefix results. The code uses one-based inclusive ranges and ignores the R+1 update when R is already n.

## 5. Coordinate compression
Coordinate compression replaces large or sparse values with dense ranks while preserving sorted order. First sort and deduplicate the values, then assign ranks from one through the number of distinct values. This is useful when an algorithm depends on relative order but cannot allocate an array indexed by the original values.

## 6. Worked example
The initial values are [3,2,4,1,5]. The prefix sum through position 3 is 9, and the sum on positions 2 through 5 is 12. Add 10 to positions 2 through 4. The updated data becomes [3,12,14,11,5], so the new sum on positions 2 through 5 is 42.

## 7. Execution
| Language | Command |
|---|---|
| Python | python day_118_fenwick_tree_and_advanced_range_queries.py |
| JavaScript | node day_118_fenwick_tree_and_advanced_range_queries.js |
| C++17 | g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_118_fenwick_tree_and_advanced_range_queries.cpp -o day118 && ./day118 |
| Java 17 | javac day_118_fenwick_tree_and_advanced_range_queries.java && java Day118FenwickTreeAndAdvancedRangeQueries |
| PostgreSQL | psql -d your_database -f day_118_fenwick_tree_and_advanced_range_queries.sql |

## 8. Complexity
| Operation | Time | Extra space |
|---|---:|---:|
| Fenwick construction by n point updates | O(n log n) | O(n) |
| Point update | O(log n) | O(1) |
| Prefix sum | O(log n) | O(1) |
| Range sum | O(log n) | O(1) |
| Range add with two BITs | O(log n) | O(n) for the trees |
| Coordinate compression | O(n log n) | O(n) |

A linear-time Fenwick construction is also possible, but this project uses point updates to make the update invariant explicit.

## 9. Fenwick tree versus segment tree
Fenwick trees are compact and especially effective for prefix sums and additive updates. Segment trees support a broader set of associative operations and more complicated lazy updates. Choose a Fenwick tree when the operation algebra supports its prefix decomposition.

## 10. Validation and learning outcomes
Test one-element arrays, updates at the first and last positions, negative deltas, queries that include one element, and full-range queries. You should be able to derive the lowbit traversal, implement point updates, maintain two BITs for range additions, and compress coordinates safely.
