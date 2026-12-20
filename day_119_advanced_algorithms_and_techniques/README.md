# Advanced Algorithms and Techniques

## 1. Project overview
This day combines techniques that solve problems too expensive for straightforward brute force. The implementations include meet-in-the-middle subset sum, Mo's offline range-query ordering, square-root decomposition, randomized quicksort, and a greedy 2-approximation for vertex cover.

## 2. Meet-in-the-middle
Split n values into two halves. Generate every subset sum in each half, then search for a pair whose sum equals the target. Each half contains about 2^(n/2) sums. Sorting one side and using binary search gives roughly O(2^(n/2) * n) generation plus O(2^(n/2) log 2^(n/2)) matching time, rather than checking all 2^n subsets.

This technique is effective when n is around 35 to 40 and individual values are large enough that a pseudo-polynomial dynamic program is unattractive.

## 3. Mo's algorithm
Mo's algorithm answers offline range queries by sorting query intervals into a block order. Instead of recomputing each range from scratch, it moves the current left and right endpoints and incrementally adds or removes values from a frequency table.

For distinct-count queries, the algorithm increments the distinct counter when a frequency changes from zero to one and decrements it when the frequency changes from one to zero. A common complexity estimate is O((n+q)*sqrt(n)) endpoint movement, with O(n) auxiliary frequency storage. The alternating right-end ordering reduces unnecessary movement.

Queries must be known before processing. It is not designed for arbitrary online queries mixed with updates without further techniques.

## 4. Square-root decomposition
Split an array into blocks of roughly sqrt(n) elements. A range query scans partial boundary blocks and sums complete blocks. A point update changes one array value and adjusts its block total.

Both operations take O(sqrt(n)) time in the standard implementation and the block structure uses O(n) memory. It is often simpler than a segment tree when the operation is a basic sum.

## 5. Randomized quicksort
Quicksort partitions around a pivot and recursively sorts the two partitions. Random pivot selection makes repeatedly unbalanced partitions unlikely for input patterns chosen independently of the random seed. Expected time is O(n log n); worst-case time remains O(n^2). The demo uses a fixed seed so the result is reproducible.

## 6. Approximation: vertex cover
A vertex cover contains at least one endpoint of every edge. The greedy 2-approximation repeatedly chooses an uncovered edge and adds both endpoints. The selected edges are vertex-disjoint, so any valid cover must select at least one endpoint from each selected edge. The algorithm selects two endpoints per such edge, proving its cover size is at most twice optimum.

This is an approximation guarantee, not an exact minimum-vertex-cover solver.

## 7. Execution
| Language | Command |
|---|---|
| Python | python day_119_advanced_algorithms_and_techniques.py |
| JavaScript | node day_119_advanced_algorithms_and_techniques.js |
| C++17 | g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_119_advanced_algorithms_and_techniques.cpp -o day119 && ./day119 |
| Java 17 | javac day_119_advanced_algorithms_and_techniques.java && java Day119AdvancedAlgorithmsAndTechniques |
| PostgreSQL | psql -d your_database -f day_119_advanced_algorithms_and_techniques.sql |

## 8. SQL implementation notes
SQL is naturally set-oriented. The script enumerates two small sets of subset sums and joins complementary sums for a target. It also reports direct range-distinct counts and block aggregates. It does not pretend to execute the Mo pointer-reordering algorithm, which is most useful in an in-memory implementation where query order can be changed.

## 9. Complexity summary
| Technique | Typical time | Extra space |
|---|---:|---:|
| Meet-in-the-middle subset sum | O(2^(n/2) * n) generation plus sorting/search | O(2^(n/2)) |
| Mo's algorithm | O((n+q)*sqrt(n)) endpoint movement | O(n) |
| Sqrt decomposition | O(sqrt(n)) per query/update | O(n) |
| Randomized quicksort | O(n log n) expected, O(n^2) worst | O(log n) expected stack |
| Greedy vertex cover | O(V+E) with suitable adjacency bookkeeping | O(V) |

## 10. Validation and learning outcomes
Test negative and positive subset-sum values, an unreachable target, empty query lists, singleton ranges, repeated values, block-boundary ranges, sorted and reverse-sorted quicksort input, and disconnected graph edges. You should be able to explain when to use each technique and distinguish exact algorithms from approximation guarantees.
