# KMP Algorithm

## 1. Project overview
The Knuth-Morris-Pratt (KMP) algorithm searches for a pattern without rechecking text characters that are already known to match. It preprocesses the pattern into an LPS array, then uses that information to shift the pattern efficiently after a mismatch.

## 2. LPS / prefix function
For every pattern position i, LPS[i] stores the length of the longest proper prefix of the pattern ending at i that is also a suffix of that prefix. A proper prefix cannot be the complete string itself.

The array is built from left to right. When the next character matches the character after the current prefix, increase the matched length. On mismatch, fall back to the previous border using LPS[matched-1]. This reuses previously computed prefix information.

## 3. Search procedure
Maintain text index i and pattern index j. On a match, advance both. When j reaches pattern length, record the match start at i-j and fall back to LPS[j-1]. That final fallback is important because it preserves overlapping occurrences.

On mismatch, if j is positive, set j to LPS[j-1] and keep i unchanged. If j is zero, advance i because no non-empty prefix can match at that text position.

## 4. Complexity
Building the LPS array takes O(m) time and O(m) space. Searching takes O(n) time because the text index only moves forward and the pattern index falls back using precomputed prefix lengths. Total time is O(n+m).

## 5. Worked example
For text ABABDABACDABABCABAB and pattern ABABCABAB, the pattern occurs at zero-based offset 10. For text aaaaa and pattern aaa, matches occur at offsets 0, 1, and 2.

## 6. Execution
| Language | Command |
|---|---|
| Python | python day_115_kmp_algorithm.py |
| JavaScript | node day_115_kmp_algorithm.js |
| C++17 | g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_115_kmp_algorithm.cpp -o day115 && ./day115 |
| Java 17 | javac day_115_kmp_algorithm.java && java Day115KMPAlgorithm |
| PostgreSQL | psql -d your_database -f day_115_kmp_algorithm.sql |

## 7. KMP versus Rabin-Karp
KMP is deterministic and guarantees linear matching time. Rabin-Karp uses rolling hashes and is useful when comparing many fixed-length candidates or searching multiple patterns with related hashes, but it must verify collisions. KMP is often a strong default for a single exact pattern.

## 8. Validation and edge cases
Test an empty pattern, pattern longer than text, no occurrence, full-text occurrence, repeated characters, prefix/suffix overlaps, and multiple overlapping matches. The empty pattern convention in the examples returns all string boundaries.

## 9. Learning outcomes
You should be able to construct an LPS array, explain prefix fallback, trace KMP on a mismatch, preserve overlapping matches, and prove the O(n+m) time bound.
