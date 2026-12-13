# Interval Dynamic Programming Toolkit

A collection of four algorithm implementations demonstrating interval-based optimization, dynamic programming, optimal substructure, and greedy interval allocation.

The toolkit provides independent implementations in:

- Python 3
- JavaScript (Node.js)
- C++17
- Java 17
- PostgreSQL

## 1. Problem Overview

Interval dynamic programming solves optimization problems involving contiguous ranges of elements.

Instead of solving individual elements independently, the algorithm considers subintervals and combines previously calculated results to determine the optimal solution for larger intervals.

This project covers four important problems.

### 1.1 Matrix Chain Multiplication

Given a sequence of matrices, determine the multiplication order that minimizes the number of scalar multiplications.

For matrices with dimensions:

A1: p0 × p1

A2: p1 × p2

...

An: p(n-1) × pn

The recurrence is:

DP[i][j] = min(DP[i][k] + DP[k+1][j] + p[i] × p[k+1] × p[j+1])

Where:

- i represents the starting matrix.
- j represents the ending matrix.
- k represents the splitting position.
- DP[i][j] represents the minimum multiplication cost.

The base case is:

DP[i][i] = 0

The implementation also reconstructs the optimal parenthesization.

### 1.2 Burst Balloons

Given an array of balloon values, maximize the number of coins collected by bursting all balloons.

Bursting a balloon earns:

Left Neighbor × Current Balloon × Right Neighbor

The original neighboring balloons change as balloons are removed.

The key insight is to consider which balloon is burst LAST within an interval.

Define:

DP[left][right] = Maximum coins obtainable from the interval.

The recurrence is:

DP[left][right] = max(
    DP[left][k-1]
    + DP[k+1][right]
    + value[left-1] × value[k] × value[right+1]
)

The array is padded with boundary values of 1.

The implementation reconstructs a valid optimal balloon removal order.

### 1.3 Optimal Binary Search Tree

Given sorted keys and successful-search probabilities, construct a binary search tree minimizing expected search comparisons.

Define:

DP[i][j] = Minimum expected search cost for keys i through j.

The recurrence is:

DP[i][j] = min(
    DP[i][r-1] + DP[r+1][j] + SUM(probabilities[i..j])
)

Where r is the selected root.

Each key in the interval moves one level deeper when a root is selected, which explains the addition of the interval probability sum.

The implementations use prefix sums to calculate interval probabilities efficiently.

Important assumption:

This implementation handles successful searches only. It does not include unsuccessful-search probabilities.

The resulting expected comparison count assumes the root is at depth 1.

### 1.4 Interval Partitioning

Given intervals representing activities, meetings, or resource usage periods, allocate the minimum number of resources so that overlapping intervals never share a resource.

This problem is optimally solved using sorting and a minimum priority queue rather than interval dynamic programming.

The approach is:

1. Sort intervals by starting time.
2. Maintain a minimum heap of resource availability times.
3. Reuse a resource when its previous interval ends before or exactly when the next interval starts.
4. Allocate a new resource when no existing resource is available.

Intervals follow the half-open convention:

[start, end)

Therefore, intervals [1, 4) and [4, 7) can share a resource.

The greedy algorithm is optimal because the number of simultaneously active intervals provides a lower bound on the required resources, and the algorithm achieves that bound.

## 2. Implementation Architecture

Each language implements the same four underlying problems independently.

| Problem | Main data structure | Algorithm |
|---|---|---|
| Matrix Chain | 2D DP table | Bottom-up interval DP |
| Burst Balloons | 2D DP table | Last-element interval DP |
| Optimal BST | 2D DP table and prefix sums | Weighted interval DP |
| Interval Partitioning | Minimum heap | Greedy scheduling |

### Python

Features:

- Python 3 implementation.
- Arbitrary-precision integer arithmetic.
- Type annotations.
- JSON input support.
- Command-line execution.
- Input validation and exception handling.
- Reconstruction of optimal solutions.

### JavaScript

Features:

- Node.js implementation.
- BigInt for exact integer costs.
- Native arrays and custom binary min-heap.
- JSON input handling.
- CommonJS module exports.
- Input validation and error handling.

BigInt values are converted to strings before JSON serialization because JSON.stringify does not directly support BigInt.

### C++17

Features:

- Standard C++17.
- Vector-based dynamic programming tables.
- Priority queue for interval scheduling.
- Recursive solution reconstruction.
- Extended integer arithmetic using __int128 for DP costs.
- Structured result types.
- Exception-based validation.

### Java 17

Features:

- Java records for structured results.
- Primitive arrays for DP tables.
- PriorityQueue for scheduling.
- Math.addExact and Math.multiplyExact for overflow detection.
- Immutable result collections.
- Recursive tree reconstruction.
- Explicit validation.

### PostgreSQL

Features:

- Dedicated interval_dp schema.
- PL/pgSQL functions.
- NUMERIC arithmetic for DP costs.
- Array-based DP tables.
- JSONB representation for reconstructed trees and interval assignments.
- Prefix sums for optimal BST.
- Executable demonstration queries.

The PostgreSQL implementation uses temporary tables for resource allocation.

Run the demonstration statements within a transaction or ensure temporary-table cleanup between repeated executions.

## 3. Project Structure

A recommended repository structure is:

interval-dynamic-programming/

    interval_dp.py
    interval_dp.js
    interval_dp.cpp
    IntervalDP.java
    interval_dp.sql
    README.md

## 4. Execution Instructions

### 4.1 Python

Requirements:

- Python 3.10 or later.
- No third-party dependencies.

Run:

    python interval_dp.py

Run with a JSON input file:

    python interval_dp.py input.json

Example input.json:

    {
        "matrix_dimensions": [40, 20, 30, 10, 30],
        "balloons": [3, 1, 5, 8],
        "keys": [10, 20, 30],
        "probabilities": [0.3, 0.2, 0.5],
        "intervals": [[1, 4], [2, 5], [7, 9], [3, 6], [5, 8]]
    }

Individual problems can also be executed by supplying only their corresponding input fields.

### 4.2 JavaScript

Requirements:

- Node.js 18 or later.

Run:

    node interval_dp.js

Run with JSON input:

    node interval_dp.js input.json

The module also exports all four algorithms for reuse:

    const {
        matrixChainMultiplication,
        burstBalloons,
        optimalBST,
        intervalPartitioning
    } = require("./interval_dp.js");

### 4.3 C++17

Requirements:

- GCC 9+ or another C++17-compatible compiler.

Compile:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic interval_dp.cpp -o interval_dp

Run:

    ./interval_dp

On Windows:

    g++ -std=c++17 -O2 -Wall -Wextra interval_dp.cpp -o interval_dp.exe

    .\interval_dp.exe

The C++ demonstration uses fixed input examples.

### 4.4 Java 17

Requirements:

- JDK 17 or later.

Compile:

    javac IntervalDP.java

Run:

    java IntervalDP

### 4.5 PostgreSQL

Requirements:

- PostgreSQL 15 or later.
- Permission to create a schema and PL/pgSQL functions.
- Permission to create temporary tables.

Execute:

    psql -U postgres -d your_database -f interval_dp.sql

Alternatively, execute the SQL script using pgAdmin.

The script creates the interval_dp schema and its functions, followed by demonstration queries.

Example individual function calls:

    SELECT *
    FROM interval_dp.matrix_chain(
        ARRAY[40, 20, 30, 10, 30]::BIGINT[]
    );

    SELECT *
    FROM interval_dp.burst_balloons(
        ARRAY[3, 1, 5, 8]::BIGINT[]
    );

    SELECT *
    FROM interval_dp.optimal_bst(
        ARRAY[10, 20, 30]::BIGINT[],
        ARRAY[0.3, 0.2, 0.5]::NUMERIC[]
    );

    SELECT *
    FROM interval_dp.partition_intervals(
        '[[1,4],[2,5],[7,9],[3,6],[5,8]]'::JSONB
    );

## 5. Demonstration Inputs and Expected Results

### Matrix Chain Multiplication

Input:

    [40, 20, 30, 10, 30]

Expected minimum cost:

    26000

One optimal parenthesization:

    ((A1 x (A2 x A3)) x A4)

### Burst Balloons

Input:

    [3, 1, 5, 8]

Expected maximum coins:

    167

One optimal removal order:

    [1, 2, 0, 3]

Indices are zero-based and refer to the original input array.

### Optimal Binary Search Tree

Input keys:

    [10, 20, 30]

Probabilities:

    [0.3, 0.2, 0.5]

Expected minimum cost:

    1.5

One optimal tree:

        30
       /
      10
        \
         20

The expected comparisons are:

- Key 30: 1 comparison.
- Key 10: 2 comparisons.
- Key 20: 3 comparisons.

Expected cost:

    (0.5 × 1) + (0.3 × 2) + (0.2 × 3) = 1.7

The optimal tree is instead:

        30
       /
      10
        \
         20

For these probabilities, this tree has expected cost 1.7, while choosing 20 as root gives:

        20
       /  \
      10   30

Expected cost:

    (0.2 × 1) + (0.3 × 2) + (0.5 × 2) = 1.8

Therefore, the minimum expected cost is 1.7.

### Interval Partitioning

Input:

    [
        [1, 4],
        [2, 5],
        [7, 9],
        [3, 6],
        [5, 8]
    ]

Expected minimum resources:

    3

One valid assignment:

    [0, 1, 0, 2, 1]

Resource identifiers start at zero.

## 6. Complexity Analysis

Let:

- n represent the number of matrices, balloons, or keys.
- m represent the number of intervals.

| Algorithm | Time Complexity | Space Complexity |
|---|---:|---:|
| Matrix Chain Multiplication | O(n³) | O(n²) |
| Burst Balloons | O(n³) | O(n²) |
| Optimal BST | O(n³) | O(n²) |
| Interval Partitioning | O(m log m) | O(m) |

### Matrix Chain Multiplication

There are O(n²) intervals.

Each interval evaluates up to O(n) possible splitting positions.

Total time:

    O(n³)

DP and split tables:

    O(n²)

### Burst Balloons

Every interval considers each balloon as the last balloon.

There are O(n²) intervals and O(n) choices per interval.

Total time:

    O(n³)

DP and reconstruction tables:

    O(n²)

### Optimal BST

There are O(n²) possible key intervals.

Each interval examines O(n) possible roots.

Prefix sums reduce interval probability calculations to O(1).

Total time:

    O(n³)

DP, root, and prefix-sum storage:

    O(n²)

### Interval Partitioning

Sorting:

    O(m log m)

Heap operations:

    O(log m) per interval.

Total time:

    O(m log m)

Heap and assignment storage:

    O(m)

## 7. Validation and Edge Cases

The implementations validate inputs before processing.

### Matrix Chain Multiplication

- At least two dimensions are required.
- Dimensions must be positive integers.
- Single-matrix chains return zero cost.
- Invalid dimensions are rejected.
- Integer overflow is addressed through language-specific arithmetic.

### Burst Balloons

- Negative balloon values are rejected.
- Empty arrays return zero coins.
- Zero-valued balloons are supported.
- Boundary values are padded with 1.
- Reconstruction produces a valid removal order.

### Optimal BST

- Keys must be strictly increasing.
- Duplicate keys are rejected.
- Probabilities must be finite and non-negative.
- Probabilities must sum to one within a small tolerance.
- A single-key tree is supported.
- Zero-probability keys are supported.

### Interval Partitioning

- Intervals must contain exactly two boundaries.
- Start must be smaller than end.
- Empty input returns zero resources.
- Negative and decimal timestamps are supported where the language implementation permits.
- Adjacent intervals can reuse the same resource.
- Original input ordering is preserved in the assignment output.

## 8. Technical Considerations

### Numerical Precision

Matrix Chain Multiplication and Burst Balloons involve integer arithmetic.

Python provides arbitrary-precision integers.

JavaScript uses BigInt for integer DP calculations.

C++17 uses __int128 for intermediate and DP values.

Java uses checked long arithmetic.

PostgreSQL uses NUMERIC for DP calculations.

Optimal BST requires floating-point or decimal probability calculations. Minor differences in displayed decimal values may occur across implementations.

### Reconstruction

The toolkit stores the optimal splitting decision for each interval.

This enables reconstruction without rerunning the optimization algorithm.

The reconstructed solutions include:

- Matrix multiplication parenthesization.
- Balloon removal order.
- Optimal BST structure.
- Resource assignment for intervals.

### Interval Convention

The interval partitioning implementation uses half-open intervals:

    [start, end)

An interval ending at time 10 does not overlap an interval starting at time 10.

This convention is important when processing meetings, jobs, and scheduling workloads.

### Algorithm Selection

Not every interval-related optimization problem requires dynamic programming.

Matrix Chain Multiplication, Burst Balloons, and Optimal BST benefit from interval DP because their optimal decisions depend on splitting contiguous ranges.

Interval Partitioning has a greedy optimal solution using sorting and a priority queue.

Using the appropriate algorithm avoids unnecessary computational overhead.

## 9. Testing Recommendations

Validate the implementations using the following cases:

| Test | Input | Expected behavior |
|---|---|---|
| Single matrix | Dimensions [5, 10] | Cost 0 |
| Two matrices | Dimensions [10, 20, 30] | Cost 6000 |
| Empty balloons | [] | 0 coins |
| One balloon | [5] | 5 coins |
| Zero balloon | [0] | 0 coins |
| One BST key | Key [10], probability [1] | Expected cost 1 |
| Empty intervals | [] | 0 resources |
| Adjacent intervals | [[1, 3], [3, 5]] | 1 resource |
| Overlapping intervals | [[1, 5], [2, 6]] | 2 resources |

Additional tests should cover:

- Large input sizes.
- Invalid JSON.
- Negative dimensions.
- Unsorted BST keys.
- Invalid probability totals.
- Invalid interval boundaries.
- Arithmetic overflow.
- Repeated PostgreSQL function execution.

## 10. Learning Outcomes

After studying this project, learners should understand:

1. How interval DP differs from ordinary one-dimensional DP.
2. How to define states using left and right interval boundaries.
3. How to identify optimal splitting positions.
4. How to implement bottom-up interval transitions.
5. How to reconstruct optimal solutions.
6. How prefix sums improve interval calculations.
7. How to construct an optimal binary search tree.
8. Why Burst Balloons uses the last-element perspective.
9. Why interval partitioning is solved optimally using a greedy algorithm.
10. How to translate algorithmic solutions across five programming environments.

## 11. Further Optimization Opportunities

The following improvements can be explored independently:

- Apply Knuth optimization to suitable optimal BST formulations.
- Reduce auxiliary memory where full reconstruction is unnecessary.
- Introduce iterative reconstruction to avoid recursion depth limits.
- Add benchmark suites for different input sizes.
- Add randomized testing against brute-force implementations for small inputs.
- Introduce database-side performance benchmarking for PostgreSQL.
- Compare numeric precision and execution performance across languages.

The core implementations use conventional algorithms without relying on advanced optimizations that require additional assumptions.
