# Advanced String Algorithms

## 1. Project overview
This day covers three building blocks for advanced string processing: the Z algorithm, suffix arrays, and the LCP array. Together they support pattern matching, repeated-substring detection, and efficient substring queries.

## 2. Z algorithm
For a string s, Z[i] is the length of the longest substring starting at i that matches a prefix of s. The value at position zero is defined as the full string length in these implementations.

The algorithm maintains a window [left,right] whose contents match a prefix. If the current position lies inside the window, reuse a previously computed Z value as a starting lower bound. Extend only when needed, then move the window when a longer match is found. The total time is O(n).

## 3. Suffix array
A suffix array stores starting positions of all suffixes in lexicographic order. For banana, the suffix beginning at the last character sorts before the suffix beginning at position zero because the suffixes are ordered by their complete remaining text.

The programming-language implementations use prefix doubling. Initially, suffixes are ranked by their first character. At each round, sort by the pair of ranks for the first 2k characters, assign new ranks, and double k. With comparison sorting this is O(n log^2 n) time and O(n) auxiliary memory. More advanced counting/radix sorting can reduce construction to O(n log n), and specialized algorithms can achieve linear time.

## 4. LCP array and repeated substrings
LCP[i] is the common-prefix length of suffixes at suffix-array positions i-1 and i. Kasai's algorithm builds the LCP array in O(n) time by reusing the previous match length and reducing it by at most one when moving to the next text position.

The longest repeated substring is the longest common prefix of two adjacent suffixes in sorted order. Therefore, its length is the maximum LCP value. The source returns one such substring.

## 5. SQL implementation note
The PostgreSQL example uses built-in text ordering to form a suffix ordering and directly compares adjacent suffixes. It is intentionally a short-input reference implementation, not a scalable replacement for the prefix-doubling code. The SQL Z loop also illustrates the Z-window invariant.

## 6. Worked example
For banana, the longest repeated substring is ana. The two occurrences overlap, which is valid for this problem. The Z values for abacaba describe matches against its prefix at each offset.

## 7. Execution
| Language | Command |
|---|---|
| Python | python day_116_advanced_string_algorithms.py |
| JavaScript | node day_116_advanced_string_algorithms.js |
| C++17 | g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_116_advanced_string_algorithms.cpp -o day116 && ./day116 |
| Java 17 | javac day_116_advanced_string_algorithms.java && java Day116AdvancedStringAlgorithms |
| PostgreSQL | psql -d your_database -f day_116_advanced_string_algorithms.sql |

## 8. Complexity
| Operation | Time | Extra space |
|---|---:|---:|
| Z algorithm | O(n) | O(n) |
| Prefix-doubling suffix array | O(n log^2 n) in these comparison-sort versions | O(n) |
| Kasai LCP | O(n) | O(n) |
| Longest repeated substring after suffix array | O(n) | O(n) |

## 9. Validation and edge cases
Test an empty string, a one-character string, all-identical characters, all-distinct characters, repeated prefixes, and overlapping repetitions. String sorting and indexing conventions differ by language; the examples use simple ASCII text to keep offsets comparable.

## 10. Learning outcomes
You should be able to compute Z values, construct a suffix array by rank doubling, derive an LCP array, and locate a longest repeated substring from adjacent suffixes.
