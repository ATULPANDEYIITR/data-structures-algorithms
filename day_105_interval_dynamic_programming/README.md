# String Dynamic Programming Toolkit

## 1. Overview

This project implements four fundamental string dynamic programming algorithms in five programming environments:

- Python 3
- JavaScript (Node.js)
- C++17
- Java 17
- PostgreSQL

The objective is to solve common string-processing problems efficiently using dynamic programming, optimized memory management, and explicit input validation.

## 2. Problems Covered

### 2.1 Palindrome Partitioning II

Given a string, divide it into substrings such that every substring is a palindrome.

Return the minimum number of cuts required.

Example:

Input: `aab`

Output: `1`

Explanation:

The optimal partition is `aa | b`.

Approach:

1. Construct a palindrome lookup table.
2. Use two indices to examine substrings.
3. Mark a substring as a palindrome when its boundary characters match and its inner substring is already a palindrome.
4. Maintain a minimum-cut array.
5. Update the minimum cuts whenever a valid palindrome is found.

Recurrence:

`isPalindrome[i][j] = (s[i] == s[j]) AND isPalindrome[i+1][j-1]`

For valid palindromes:

`cuts[j] = min(cuts[j], cuts[i-1] + 1)`

A substring starting at index zero requires zero cuts.

Complexity:

- Time: O(n²)
- Space: O(n²)

### 2.2 Edit Distance

Calculate the minimum number of operations required to transform one string into another.

Supported operations:

- Insertion
- Deletion
- Substitution

Example:

Input: `horse`, `ros`

Output: `3`

Approach:

Use the Levenshtein distance recurrence.

If the current characters match:

`dp[i][j] = dp[i-1][j-1]`

Otherwise:

`dp[i][j] = 1 + min(deletion, insertion, substitution)`

The implementations use rolling arrays to reduce memory consumption.

Complexity:

- Time: O(m × n)
- Space: O(min(m, n))

Where m and n are the lengths of the two strings.

### 2.3 Wildcard Matching

Determine whether an entire input string matches a wildcard pattern.

Supported operators:

| Operator | Meaning |
|---|---|
| `?` | Matches exactly one character |
| `*` | Matches zero or more characters |

Example:

Input: `adceb`, `*a*b`

Output: `true`

Approach:

Use a two-dimensional conceptual DP table, implemented with two rolling rows.

For `*`:

`dp[i][j] = dp[i][j-1] OR dp[i-1][j]`

For `?` or a matching literal character:

`dp[i][j] = dp[i-1][j-1]`

Consecutive wildcard stars are collapsed before processing.

Complexity:

- Time: O(m × n)
- Space: O(m)

Where m is the pattern length and n is the input length.

### 2.4 Regex-Style Dynamic Programming

Implement simplified regular-expression matching.

Supported operators:

| Operator | Meaning |
|---|---|
| `.` | Matches any single character |
| `*` | Matches zero or more occurrences of the preceding token |

Examples:

| Input | Pattern | Result |
|---|---|---|
| `aa` | `a` | false |
| `aa` | `a*` | true |
| `ab` | `.*` | true |
| `aab` | `c*a*b` | true |
| `mississippi` | `mis*is*p*.` | false |

Approach:

1. Validate the regex pattern.
2. Initialize the empty-string matching state.
3. Process characters using rolling DP rows.
4. For ordinary characters and `.`, use diagonal transitions.
5. For `*`, consider zero occurrences or another matching occurrence.

Recurrence for `*`:

`dp[i][j] = dp[i][j-2] OR (matches AND dp[i-1][j])`

For ordinary matching tokens:

`dp[i][j] = matches AND dp[i-1][j-1]`

The implementation performs full-string matching.

Unsupported features include:

- Character classes.
- Capturing groups.
- Alternation.
- Escaped regex operators.
- Quantifiers such as `+` and `{m,n}`.

Consecutive stars and leading stars are rejected.

Complexity:

- Time: O(m × n)
- Space: O(m)

## 3. Project Structure

Recommended directory structure:

    string-dynamic-programming/
    |
    |-- string_dp.py
    |-- string_dp.js
    |-- string_dp.cpp
    |-- StringDynamicProgramming.java
    |-- string_dp.sql
    |
    |-- README.md

Each implementation is independent and includes its own test cases.

## 4. Execution Instructions

### Python 3

Requirements:

- Python 3.9 or later.
- No external dependencies.

Execution:

    python string_dp.py

### JavaScript

Requirements:

- Node.js 18 or later.

Execution:

    node string_dp.js

### C++17

Requirements:

- GCC or Clang supporting C++17.

Compile:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic string_dp.cpp -o string_dp

Run:

    ./string_dp

On Windows:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic string_dp.cpp -o string_dp.exe

    .\string_dp.exe

### Java 17

Requirements:

- JDK 17.

Compile:

    javac StringDynamicProgramming.java

Run:

    java -ea StringDynamicProgramming

The `-ea` flag enables Java assertions.

### PostgreSQL

Requirements:

- PostgreSQL 14 or later.
- Permission to create functions in the selected database.

Execute:

    psql -U postgres -d your_database -f string_dp.sql

The SQL script:

1. Creates four functions.
2. Runs assertion-based validation.
3. Executes example queries.

All functions are implemented using PL/pgSQL.

## 5. Input Validation and Error Handling

The implementations provide the following protections:

| Validation | Behavior |
|---|---|
| Invalid Python input type | Raises TypeError |
| Invalid JavaScript input type | Raises TypeError |
| Null Java input | Throws IllegalArgumentException |
| Invalid C++ regex syntax | Throws invalid_argument |
| Invalid Java regex syntax | Throws IllegalArgumentException |
| Invalid PostgreSQL regex syntax | Raises an exception |
| Empty strings | Handled explicitly |
| Empty patterns | Handled correctly |
| Consecutive wildcard stars | Normalized |
| Leading regex star | Rejected |
| Consecutive regex stars | Rejected |

The matching operations are full-string comparisons rather than substring searches.

## 6. Complexity Analysis

Let:

- n = input string length.
- m = pattern or second string length.

| Algorithm | Time Complexity | Auxiliary Space |
|---|---|---|
| Palindrome Partitioning | O(n²) | O(n²) |
| Edit Distance | O(m × n) | O(min(m,n)) |
| Wildcard Matching | O(m × n) | O(m) |
| Regex Matching | O(m × n) | O(m) |

Palindrome partitioning requires a two-dimensional palindrome lookup table.

The other three algorithms use rolling arrays to reduce memory requirements.

## 7. Testing Strategy

The included test cases cover:

### Palindrome Partitioning

- Empty string.
- Single character.
- Entire string is a palindrome.
- Multiple palindrome partitions.
- String containing no multi-character palindrome.

### Edit Distance

- Identical strings.
- Empty source.
- Empty target.
- Multiple substitutions.
- Insertions and deletions.

### Wildcard Matching

- Empty pattern.
- Empty input.
- Multiple consecutive stars.
- Single-character wildcard.
- Matching and non-matching patterns.

### Regex Matching

- Literal character matching.
- Dot wildcard.
- Zero repetitions.
- Multiple repetitions.
- Empty-string matching.
- Invalid leading star.
- Invalid consecutive stars.

## 8. Technical Considerations

### Character Encoding

Python strings use Unicode code points. JavaScript string indexing and Java string indexing operate on UTF-16 code units. C++ `std::string` and the PostgreSQL implementations operate on encoded string representations and database characters respectively.

The implementations are intended primarily for ordinary text and ASCII-oriented algorithm exercises. Their character-unit behavior can differ for supplementary Unicode characters and complex grapheme clusters.

For consistent Unicode grapheme-level processing, normalize input and use a grapheme-aware segmentation library before applying the algorithms.

### Memory Optimization

Rolling arrays reduce the memory requirements of edit distance and matching algorithms.

Palindrome partitioning retains its two-dimensional lookup table because each substring's palindrome status is reused by later states.

### Performance

The implementations avoid recursive backtracking and repeated substring construction.

Dynamic programming provides predictable polynomial-time execution for all four problems.

For very large inputs, memory consumption should be considered before allocating palindrome tables or processing large DP matrices.

### Security

- No external code execution.
- No dynamic SQL construction.
- No shell execution from application code.
- Explicit regex grammar validation.
- No dependency on third-party packages.
- No recursive regex backtracking.

The simplified regex matcher is intentionally independent of the host language's regular-expression engine.

## 9. Expected Sample Output

    All tests passed.

    String Dynamic Programming Results
    ----------------------------------
    Palindrome minimum cuts: 1
    Edit distance: 3
    Wildcard matching: True
    Regex matching: True

Boolean formatting may differ between programming languages.

## 10. Learning Outcomes

After implementing this project, developers should understand:

1. How to identify overlapping subproblems.
2. How to construct DP state-transition equations.
3. How to initialize boundary conditions.
4. How to optimize two-dimensional DP using rolling arrays.
5. How to solve palindrome partitioning efficiently.
6. How insertion, deletion, and substitution affect edit distance.
7. How wildcard operators differ from regex quantifiers.
8. How to validate pattern syntax.
9. How to implement equivalent algorithms across programming languages.
10. How to analyze time and auxiliary-space complexity.

## 11. Conclusion

This toolkit provides four independent string dynamic programming solutions implemented in Python, JavaScript, C++17, Java 17, and PostgreSQL.

All implementations solve the same underlying problems while using native language features, appropriate memory optimizations, validation, and executable test cases.
