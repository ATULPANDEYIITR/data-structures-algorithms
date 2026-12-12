# Longest Increasing Subsequence (LIS)

## 1. Problem Statement

The Longest Increasing Subsequence problem involves finding the longest subsequence of an array whose elements appear in strictly increasing order.

A subsequence is obtained by removing zero or more elements without changing the relative order of the remaining elements.

The selected elements do not need to be contiguous.

### Example

Input:

8
10 9 2 5 3 7 101 18

Output:

LIS Length: 4
LIS Sequence: 2 3 7 18

The sequence [2, 3, 7, 18] is strictly increasing and has four elements.

Another valid LIS is [2, 5, 7, 18].

Both have the maximum possible length.

## 2. Learning Objectives

This project demonstrates:

1. Understanding subsequences.
2. Dynamic programming fundamentals.
3. Binary search optimization.
4. Lower-bound binary search.
5. Predecessor tracking.
6. Sequence reconstruction.
7. Time and space complexity analysis.
8. Implementation across multiple programming languages.
9. PostgreSQL array processing and PL/pgSQL functions.

## 3. Mathematical Definition

Given an array:

A = [a1, a2, ..., an]

Find a subsequence:

S = [s1, s2, ..., sk]

Such that:

- Every element of S belongs to A.
- The original relative ordering is preserved.
- s1 < s2 < ... < sk.
- k is maximized.

The objective is:

LIS(A) = maximum possible value of k.

This implementation calculates a strictly increasing subsequence. Duplicate values cannot extend its length.

## 4. Algorithms Implemented

### 4.1 Basic Dynamic Programming

The classical dynamic programming approach defines:

dp[i] = Length of the longest increasing subsequence ending at index i.

Initialization:

dp[i] = 1

Transition:

dp[i] = 1 + max(dp[j])

For all indices satisfying:

j < i and A[j] < A[i]

If no previous element satisfies the condition, dp[i] remains 1.

Final answer:

LIS Length = max(dp[i])

Time Complexity: O(n²)

Space Complexity: O(n)

This approach is useful for understanding the optimal substructure of LIS.

### 4.2 Optimized Dynamic Programming with Binary Search

The main implementations use an optimized algorithm.

Three arrays maintain the information required for efficient computation.

**tails**

Stores the smallest possible ending value for an increasing subsequence of each length.

**tail_indices**

Stores the original array index corresponding to each tail.

**previous**

Stores the predecessor index of every processed element.

For each element:

1. Perform binary search on tails.
2. Find the first position containing a value greater than or equal to the current element.
3. Record the predecessor index.
4. Replace the existing tail or append a new tail.
5. Continue until all elements have been processed.

The binary search uses lower-bound logic.

For an array:

[2, 3, 7, 18]

And a new value:

5

The first element greater than or equal to 5 is 7.

Therefore, 7 is replaced by 5.

The updated tails become:

[2, 3, 5, 18]

This maintains the smallest possible ending values for subsequences of different lengths.

Important: The tails array is not necessarily the actual LIS. It is an optimization structure used to calculate the LIS length.

### 4.3 Sequence Reconstruction

Calculating the LIS length is not sufficient when the actual subsequence is required.

The previous array stores predecessor indices.

For every element:

previous[i] = Index of the preceding element in the selected subsequence.

After processing the complete array:

1. Start at the index of the final tail.
2. Retrieve its predecessor.
3. Continue following predecessor indices.
4. Stop when the predecessor is -1.
5. Reverse the collected elements.

This produces the actual increasing subsequence.

## 5. Implementation Details

| Language | Implementation | Standard |
|---|---|---|
| Python | bisect_left and lists | Python 3 |
| JavaScript | Manual binary search and arrays | Node.js |
| C++ | std::lower_bound and vectors | C++17 |
| Java | Manual binary search and ArrayList | Java 17 |
| PostgreSQL | PL/pgSQL arrays and binary search | PostgreSQL |

All implementations solve the same problem and use the same reconstruction principle.

### Input Format

The first integer represents the number of elements.

The remaining integers represent the array.

Example:

8
10 9 2 5 3 7 101 18

### Output Format

LIS Length: 4
LIS Sequence: 2 3 7 18

The particular valid LIS can differ when multiple optimal subsequences exist.

## 6. Execution Instructions

### Python

Requirements:

- Python 3
- No external packages required.

Save the implementation as:

lis.py

Run:

    python lis.py

Enter:

    8
    10 9 2 5 3 7 101 18

### JavaScript

Requirements:

- Node.js
- No external packages required.

Save the implementation as:

lis.js

Run:

    node lis.js

Enter the array using the documented input format.

### C++17

Requirements:

- C++17-compatible compiler.

Save the implementation as:

lis.cpp

Compile:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic lis.cpp -o lis

Run:

    ./lis

On Windows:

    .\lis.exe

### Java 17

Requirements:

- JDK 17.

Save the implementation as:

Main.java

Compile:

    javac Main.java

Run:

    java Main

### PostgreSQL

Requirements:

- PostgreSQL 12 or later.
- psql or a PostgreSQL-compatible SQL client.

Save the implementation as:

lis.sql

Execute:

    psql -U postgres -d postgres -f lis.sql

The script creates the function:

    longest_increasing_subsequence(INTEGER[])

Call it independently:

    SELECT *
    FROM longest_increasing_subsequence(
        ARRAY[10, 9, 2, 5, 3, 7, 101, 18]
    );

The SQL script includes additional test queries.

## 7. Validation and Edge Cases

The implementations handle the following cases:

| Test Case | Input | Expected LIS Length |
|---|---|---:|
| Standard example | [10,9,2,5,3,7,101,18] | 4 |
| Increasing sequence | [1,2,3,4,5] | 5 |
| Decreasing sequence | [9,7,5,3,1] | 1 |
| Duplicate values | [2,2,2,2] | 1 |
| Single element | [42] | 1 |
| Empty array | [] | 0 |
| Negative numbers | [-8,-3,-5,-1,0,-2,4] | 5 |
| Mixed values | [4,10,4,3,8,9] | 3 |
| Integer boundaries | [-2147483648,0,2147483647] | 3 |

### Additional Validation

Input validation covers:

- Missing input.
- Negative array size.
- Invalid integer values.
- Insufficient elements.
- Unexpected additional elements.
- Values outside the signed 32-bit integer range.
- NULL arrays and NULL elements in PostgreSQL.
- Empty and single-element arrays.

## 8. Complexity Analysis

Let n represent the number of array elements.

| Operation | Time Complexity |
|---|---|
| Initialize predecessor array | O(n) |
| Process each element | O(n log n) |
| Binary search per element | O(log n) |
| Update tails | O(1) |
| Reconstruct subsequence | O(n) |
| Total | O(n log n) |

Space complexity:

| Data Structure | Space |
|---|---|
| tails | O(n) |
| tail_indices | O(n) |
| previous | O(n) |
| Reconstructed sequence | O(n) |
| Total | O(n) |

Overall:

Time Complexity: O(n log n)

Space Complexity: O(n)

The optimized algorithm performs significantly better than the basic O(n²) dynamic programming solution for large arrays.

## 9. Technical Considerations

### Strictly Increasing vs. Non-Decreasing

This implementation calculates a strictly increasing subsequence.

For example:

Input:

[1, 2, 2, 3]

Strictly increasing LIS:

[1, 2, 3]

Length:

3

To calculate a longest non-decreasing subsequence, the binary search condition must change from finding the first element greater than or equal to the current value to finding the first element strictly greater than the current value.

In Python, this means using bisect_right instead of bisect_left.

### Why Binary Search?

A linear search for the appropriate tail position requires O(n) time per element.

Binary search reduces this operation to O(log n).

Processing all n elements therefore requires O(n log n) time.

### Why Track Indices?

The tails array maintains optimal ending values, but replacing a tail can change which original element represents a subsequence.

Tracking original indices and predecessor relationships makes reconstruction possible without storing every intermediate subsequence.

### Integer Safety

The C++, Java, and JavaScript implementations validate the signed 32-bit integer range.

Python integers have arbitrary precision, but the implementation applies the same input restrictions.

PostgreSQL uses INTEGER for consistent signed 32-bit values.

## 10. Further Learning Exercises

1. Implement the basic O(n²) dynamic programming solution.
2. Compare its execution time with the O(n log n) implementation.
3. Modify the solution to calculate the longest non-decreasing subsequence.
4. Count the number of longest increasing subsequences.
5. Return all LIS sequences for small input arrays.
6. Calculate the minimum number of deletions required to make an array strictly increasing.
7. Apply LIS to scheduling and sequence-analysis problems.
8. Study LIS applications in sorting, permutation analysis, and algorithm design.

## 11. Expected Learning Outcome

After completing this project, the learner should be able to:

- Explain the optimal substructure of LIS.
- Implement dynamic programming.
- Apply binary search to optimize a dynamic programming problem.
- Understand lower-bound binary search.
- Reconstruct an optimal sequence using predecessor indices.
- Analyze time and space complexity.
- Implement the same algorithm independently in Python, JavaScript, C++17, Java 17, and PostgreSQL.
- Recognize when an optimization structure differs from the final reconstructed solution.

## 12. Project Summary

**Problem:** Longest Increasing Subsequence

**Category:** Dynamic Programming and Binary Search

**Difficulty:** Medium

**Primary Algorithm:** Optimized Dynamic Programming

**Optimization:** Binary Search

**Reconstruction:** Predecessor Tracking

**Time Complexity:** O(n log n)

**Space Complexity:** O(n)

**Implementation Languages:** Python 3, JavaScript, C++17, Java 17, PostgreSQL
