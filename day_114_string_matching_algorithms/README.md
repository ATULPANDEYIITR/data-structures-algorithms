# String Matching Algorithms

## 1. Project overview
String matching finds every occurrence of a pattern inside a larger text. This day compares a direct brute-force approach with Rabin-Karp rolling-hash matching. Both report zero-based character offsets in the programming-language implementations.

## 2. Naive matching
For every possible starting position, compare the next pattern-length characters with the pattern. It is simple, deterministic, and easy to verify. Its worst-case time is O((n-m+1)*m), where n is text length and m is pattern length. It uses O(1) extra space apart from the result list.

## 3. Polynomial rolling hash
Rabin-Karp maps a sequence of character values to a number using a polynomial hash. For base B and modulus P, each next character c updates hash = (hash*B + c) modulo P.

For a fixed-length window, precompute B^(m-1) modulo P. To slide one position, remove the outgoing character contribution, multiply by B, and add the incoming character. This updates the hash in constant time per position.

## 4. Collision handling
Different strings can have the same hash. A hash match is only a candidate, never proof of equality. Every candidate in these implementations is checked against the actual substring. This preserves correctness even if a collision occurs.

A randomized base or two independent moduli can reduce accidental collisions in performance-sensitive workloads, but exact verification remains an important correctness safeguard.

## 5. Empty patterns and repeated matches
An empty pattern is defined here to match at every boundary, from offset zero through text length. Overlapping matches are retained because the scan advances one character at a time. A pattern longer than the text has no matches.

## 6. Expected example
For text abracadabra and pattern abra, both algorithms return offsets 0 and 7.

## 7. Execution
| Language | Command |
|---|---|
| Python | python day_114_string_matching_algorithms.py |
| JavaScript | node day_114_string_matching_algorithms.js |
| C++17 | g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_114_string_matching_algorithms.cpp -o day114 && ./day114 |
| Java 17 | javac day_114_string_matching_algorithms.java && java Day114StringMatchingAlgorithms |
| PostgreSQL | psql -d your_database -f day_114_string_matching_algorithms.sql |

## 8. Complexity
| Algorithm | Average / expected time | Worst-case time | Extra space |
|---|---:|---:|---:|
| Naive | O(n*m) | O(n*m) | O(1), excluding results |
| Rabin-Karp | O(n+m) expected | O(n*m) with many collisions and verification | O(1), excluding results |

## 9. Language and encoding notes
The examples use ASCII text for comparable character values. Python iterates Unicode code points; JavaScript indexes UTF-16 code units; Java char values are UTF-16 code units; and C++ uses byte-oriented strings. For full Unicode code-point matching, normalize and convert the text into a common code-point representation before hashing.

## 10. Validation and security
Test no match, match at the start and end, overlapping matches, repeated characters, empty pattern, pattern longer than text, and deliberate hash collisions. Input size should be bounded when processing untrusted text to prevent excessive CPU use.

## 11. Learning outcomes
You should be able to explain brute-force substring search, derive a rolling-hash update, choose a modulus and base, verify candidate matches, and compare deterministic matching with hash-based filtering.
