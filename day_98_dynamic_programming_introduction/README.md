# Dynamic Programming: Introduction and Implementation

## 1. Introduction

Dynamic Programming (DP) is an algorithm design technique used to solve problems by dividing them into smaller subproblems and storing previously computed results.

It is particularly useful when a problem contains overlapping subproblems and optimal substructure.

Instead of solving the same subproblem repeatedly, dynamic programming calculates its result once and reuses it.

The implementations in this repository demonstrate dynamic programming through mathematical sequences, resource allocation, sequence comparison, grid traversal, and financial optimization.

## 2. Fundamental Concepts

### 2.1 Overlapping Subproblems

A problem has overlapping subproblems when the same smaller problems are evaluated repeatedly during computation.

Consider the Fibonacci recurrence:

F(n) = F(n - 1) + F(n - 2)

With the base cases:

- F(0) = 0
- F(1) = 1

For F(5), the recursive calculation evaluates F(3), F(2), and other states multiple times.

This creates unnecessary computation.

A normal recursive implementation has exponential time complexity, approximately O(2^n).

Memoization and tabulation eliminate repeated calculations by storing intermediate results.

### 2.2 Optimal Substructure

A problem has optimal substructure when its optimal solution can be constructed from optimal solutions to smaller subproblems.

For example, consider the 0/1 Knapsack problem.

Given a collection of items, each item has:

- A weight
- A value
- A selection decision

The objective is to maximize total value without exceeding the available capacity.

The optimal solution for a particular item and capacity depends on optimal solutions involving earlier items and smaller capacities.

This property permits a dynamic programming recurrence.

### 2.3 Dynamic Programming State

A state represents a subproblem whose result is required by the algorithm.

For Fibonacci:

`dp[n]` represents the nth Fibonacci number.

For Knapsack:

`dp[i][w]` represents the maximum achievable value using the first `i` items with capacity `w`.

For Longest Common Subsequence:

`dp[i][j]` represents the LCS length for the first `i` characters of one sequence and the first `j` characters of another.

Correct state definitions are essential because they determine the recurrence, initialization, and final answer.

### 2.4 State Transition

A state transition describes how an existing state produces another state.

For Fibonacci:

`dp[n] = dp[n - 1] + dp[n - 2]`

For grid traversal:

`dp[i][j] = dp[i - 1][j] + dp[i][j - 1]`

For Knapsack:

`dp[i][w] = max(dp[i - 1][w], dp[i - 1][w - weight] + value)`

The Knapsack transition uses the previous item row, ensuring that each item is selected at most once.

### 2.5 Base Cases

Base cases provide known solutions for the smallest states.

Without correctly initialized base cases, the recurrence cannot produce reliable results.

Examples:

| Problem | Base case |
|---|---|
| Fibonacci | F(0) = 0, F(1) = 1 |
| Grid paths | One path to the starting cell |
| Knapsack | Zero value with zero items or zero capacity |
| LCS | Zero common characters when either sequence is empty |
| Coin change | Zero coins required for amount zero |

## 3. Memoization and Tabulation

Dynamic programming has two major implementation approaches.

### 3.1 Memoization: Top-Down

Memoization begins with the original problem and recursively solves the smaller states required to obtain its answer.

A cache stores computed results.

Execution process:

1. Receive the original problem.
2. Check whether its state exists in the cache.
3. Return the cached result when available.
4. Otherwise, solve the smaller subproblems.
5. Store the calculated result.
6. Return the result to the calling operation.

Advantages:

- Natural relationship with recursive mathematical definitions.
- Calculates only states required by the requested result.
- Useful when only a portion of the state space is needed.

Limitations:

- Recursive function calls consume stack space.
- Deep recursion can cause stack overflow.
- Cache management introduces additional memory requirements.

### 3.2 Tabulation: Bottom-Up

Tabulation begins with the smallest known states and progressively calculates larger states.

Execution process:

1. Define a DP table.
2. Initialize base cases.
3. Identify the order in which states depend on one another.
4. Calculate states using previously completed states.
5. Return the required final table entry.

Advantages:

- Avoids recursive call overhead.
- Provides explicit control over computation order.
- Often makes memory optimization easier.

Limitations:

- May calculate states that are not needed.
- Requires a valid iteration order.
- Incorrect table initialization can produce incorrect results.

### 3.3 Comparison

| Characteristic | Memoization | Tabulation |
|---|---|---|
| Approach | Top-down | Bottom-up |
| Execution | Recursive | Iterative |
| Storage | Cache | DP table |
| State evaluation | On demand | In predetermined order |
| Stack usage | Recursive stack | Usually constant call stack |
| Typical complexity | Depends on states evaluated | Depends on table size |
| Suitable for | Sparse state spaces | Dense state spaces |

### 3.4 Space Optimization

Some problems do not require retaining every previously computed state.

Fibonacci only requires the previous two values.

Instead of storing an entire array, two variables can maintain the required information.

This changes auxiliary space complexity from O(n) to O(1).

The same principle applies to other algorithms when their transitions depend only on a limited number of previous rows or columns.

## 4. Implementation Architecture

The five source files provide different engineering perspectives.

| File | Implementation perspective |
|---|---|
| Python | Algorithm experimentation and mathematical modeling |
| JavaScript | Event-driven computation and reusable state management |
| C++17 | Efficient algorithmic implementation using STL containers |
| Java 17 | Enterprise resource allocation and domain modeling |
| PostgreSQL | Relational storage and database-side computation |

All implementations are self-contained and use standard language capabilities rather than third-party libraries.

## 5. Python Implementation

The Python implementation provides a collection of independent dynamic programming algorithms.

### 5.1 Fibonacci

Three implementations demonstrate the evolution of the algorithm:

- Recursive memoization using `lru_cache`.
- Bottom-up tabulation using a list.
- Space-optimized computation using two variables.

The implementations return the same mathematical result while using different memory and execution strategies.

### 5.2 Grid Path Counting

The grid algorithm counts the number of ways to reach the bottom-right cell from the top-left cell.

Only two movements are permitted:

- Right
- Down

The recurrence combines the number of paths arriving from the upper cell and the left cell.

The implementation uses a one-dimensional list.

Time complexity is O(rows × columns).

Auxiliary space complexity is O(columns).

### 5.3 0/1 Knapsack

The implementation models items as immutable dataclasses.

Each item contains a name, weight, and value.

The algorithm constructs a two-dimensional DP table and reconstructs the selected items by moving backward through the states.

The reconstruction step is important because calculating the maximum value does not automatically identify which items produced that value.

Time complexity is O(n × W), where n is the number of items and W is the capacity.

Space complexity is O(n × W).

### 5.4 Longest Common Subsequence

The LCS algorithm compares two strings and identifies their longest common subsequence.

A subsequence preserves relative character order but does not require consecutive positions.

The implementation stores intermediate lengths and reconstructs one valid subsequence.

Time and space complexity are O(m × n).

### 5.5 Minimum Coin Change

This algorithm determines the minimum number of coins required to construct a target amount.

Coin denominations can be used repeatedly.

The implementation maintains:

- A minimum-count table.
- A parent array for reconstruction.
- An unreachable-state representation using infinity.

An amount that cannot be constructed returns `-1`.

### 5.6 Longest Increasing Subsequence

The LIS implementation uses binary search to maintain a list of minimum possible tail values.

It also maintains predecessor indices to reconstruct an actual subsequence.

Its time complexity is O(n log n), improving on the conventional O(n²) DP implementation.

## 6. JavaScript Implementation

The JavaScript implementation emphasizes reusable computation services and event-driven execution.

### 6.1 Computation Engine

`DynamicProgrammingEngine` extends Node.js `EventEmitter`.

It provides:

- A Map-based memoization cache.
- Cache hit and miss statistics.
- State transition statistics.
- Event notifications.
- Multiple DP algorithms.

The events distinguish between newly computed states and previously cached states.

### 6.2 Asynchronous Execution

`executeTask()` wraps computations in Promises.

`Promise.all()` executes the independent demonstration tasks concurrently.

Each task returns a structured result containing:

- Task name.
- Execution status.
- Result or error.
- Execution duration.

This design separates task execution from reporting.

The algorithms themselves are synchronous CPU-bound operations. Promises provide asynchronous task coordination but do not make a single CPU-intensive algorithm execute in parallel.

### 6.3 Numeric Precision

JavaScript's ordinary Number type uses floating-point representation.

Large integer results can exceed its exact integer range.

The Fibonacci implementation therefore uses `BigInt`.

This permits exact integer arithmetic for large Fibonacci values.

`BigInt` values are converted to strings before JSON serialization because native JSON serialization does not directly support them.

## 7. C++17 Implementation

The C++ implementation emphasizes algorithmic efficiency, explicit data structures, and type safety.

### 7.1 Domain Classes

Separate classes represent:

- Fibonacci computation.
- Grid path computation.
- Knapsack optimization.
- LCS analysis.
- Coin change.
- LIS computation.

Each algorithm has a defined responsibility.

### 7.2 STL Usage

The implementation uses:

| STL component | Purpose |
|---|---|
| `vector` | DP tables and reconstructed solutions |
| `unordered_map` | Memoization cache |
| `function` | Recursive callable |
| `lower_bound` | Binary search for LIS |
| `reverse` | Solution reconstruction |
| `numeric_limits` | Numeric boundary validation |

### 7.3 Numeric Safety

Fibonacci uses signed 64-bit integers.

The implementation rejects inputs above 92 because the next Fibonacci result would exceed the signed 64-bit range.

Grid path calculations also check for integer overflow before addition.

For larger state spaces or unrestricted numeric ranges, arbitrary-precision integer arithmetic would be required.

### 7.4 Memory Considerations

The two-dimensional Knapsack and LCS tables consume memory proportional to their state-space dimensions.

For large inputs, rolling arrays can reduce memory when only the final result is required.

Reconstruction requirements may require additional information to be retained.

## 8. Java 17 Implementation

The Java implementation models dynamic programming as an enterprise resource allocation problem.

### 8.1 Project Domain Model

Each project is represented by an immutable record containing:

- Project identifier.
- Project name.
- Required budget.
- Expected business value.

Record constructors enforce input validation.

### 8.2 Resource Allocation

The enterprise allocation service determines which projects should receive funding under a fixed budget.

The optimization objective is to maximize expected business value.

The service:

1. Validates project records.
2. Checks identifier uniqueness.
3. Constructs the DP table.
4. Calculates the maximum achievable value.
5. Reconstructs project selection decisions.
6. Produces an immutable allocation report.

This represents the 0/1 Knapsack problem in a business setting.

Each project is either selected or not selected.

A project cannot receive partial funding, and the same project cannot be selected multiple times.

### 8.3 Enterprise Reporting

The allocation report separates:

- Maximum business value.
- Available budget.
- Allocated budget.
- Individual project decisions.

This distinction separates the optimization result from the operational decisions derived from it.

### 8.4 Additional Services

The Java implementation also contains:

- Memoization service.
- Tabulation service.
- Sequence analysis service.
- Financial optimization service.

The services have separate responsibilities, making their algorithms easier to test and maintain.

## 9. PostgreSQL Implementation

The SQL implementation demonstrates dynamic programming inside a relational database environment.

### 9.1 Database Schema

The `dp_lab` schema contains the following principal tables.

| Table | Purpose |
|---|---|
| `problem_runs` | Stores computation execution records |
| `dp_states` | Stores intermediate DP states |
| `allocation_projects` | Stores resource allocation projects |
| `allocation_decisions` | Stores project selection decisions |
| `coin_denominations` | Stores valid coin values |
| `coin_solutions` | Stores reconstructed coin solutions |

Primary keys, foreign keys, unique constraints, and check constraints enforce data integrity.

### 9.2 Fibonacci Computation

Two functions demonstrate alternative computational approaches.

`fibonacci_memoized()` uses recursive evaluation.

`fibonacci_tabulated()` uses iterative state progression with two variables.

The second function demonstrates space optimization.

The memoized SQL function is a recursive demonstration rather than a persistent cross-request cache. The `dp_states` table provides a separate structure for storing recorded states.

### 9.3 Grid Path Computation

`grid_path_count()` implements one-dimensional tabulation using a PostgreSQL numeric array.

It updates each column using the current and preceding state.

The function avoids maintaining a complete two-dimensional table.

### 9.4 Database-Side Knapsack

`solve_knapsack()` implements the 0/1 Knapsack recurrence.

It performs the following operations:

- Validates the computation run.
- Reads available projects.
- Builds the DP state array.
- Calculates optimal values.
- Reconstructs project selections.
- Records allocation decisions.
- Updates the computation status.

The computation is associated with a registered execution record.

The function restricts the maximum state-space size to avoid excessive memory consumption.

### 9.5 Sequence Analysis

`longest_common_subsequence()` calculates the LCS using PostgreSQL arrays.

It returns both the subsequence length and a reconstructed sequence.

### 9.6 Coin Change

`minimum_coin_change()` calculates the minimum number of coins for a specified amount.

It stores the selected denominations in a JSONB column.

An unreachable amount produces a result of `-1`.

### 9.7 Transactions and Integrity

The SQL script uses transaction boundaries to ensure that its schema, sample records, and demonstration operations are applied together.

Foreign keys preserve relationships between computation runs and their associated results.

Unique constraints prevent duplicate project identifiers and repeated allocation decisions within the same run.

The execution registry provides an auditable record of computation status.

## 10. Algorithm Complexity Reference

Let:

- n represent the input size.
- r represent grid rows.
- c represent grid columns.
- W represent Knapsack capacity.
- m and n represent string lengths.
- A represent the target coin amount.
- k represent the number of coin denominations.

| Algorithm | Time complexity | Auxiliary space |
|---|---|---|
| Recursive Fibonacci | O(2^n) | O(n) stack |
| Memoized Fibonacci | O(n) | O(n) |
| Tabulated Fibonacci | O(n) | O(n) |
| Optimized Fibonacci | O(n) | O(1) |
| Grid paths | O(r × c) | O(c) |
| 0/1 Knapsack | O(n × W) | O(n × W) |
| LCS | O(m × n) | O(m × n) |
| Minimum coin change | O(A × k) | O(A) |
| LIS with binary search | O(n log n) | O(n) |

Complexity describes how resource consumption changes with input size. Actual execution time also depends on hardware, memory allocation, implementation language, and input characteristics.

## 11. Correctness and Testing

The source files include executable assertions and validation cases.

The tests cover:

- Fibonacci values at zero and positive indices.
- Agreement between memoization and tabulation.
- Grid dimensions.
- Knapsack capacity constraints.
- LCS reconstruction.
- Coin change with a valid solution.
- Coin change without a valid solution.
- Empty increasing subsequences.
- Invalid negative inputs.
- Numeric boundary conditions.

A DP algorithm should be tested against both ordinary examples and boundary conditions.

For optimization problems, testing the final objective value is not sufficient. The reconstructed solution must also satisfy the original constraints.

## 12. Common Failure Modes

| Failure | Cause | Effect |
|---|---|---|
| Incorrect base case | Missing initial state | Incorrect recurrence results |
| Incorrect transition | Invalid dependency | Incorrect optimum |
| Wrong iteration order | Dependencies unavailable | Incorrect tabulation |
| Missing memoization | Repeated state evaluation | Unnecessary computation |
| Incorrect Knapsack update | Reusing current row | Changes 0/1 Knapsack into unbounded selection |
| Insufficient memory | Excessive state space | Memory exhaustion |
| Numeric overflow | Fixed-width arithmetic | Incorrect values |
| Invalid reconstruction | Incorrect parent tracking | Invalid selected solution |
| Incorrect coin assumptions | Greedy selection instead of DP | Non-optimal coin count |

## 13. Important Distinctions

### Memoization vs. Caching

Memoization is a specific caching strategy applied to function results.

General caching can store many kinds of information, including database records and API responses.

### Subsequence vs. Substring

A subsequence preserves relative order but permits gaps.

A substring must contain consecutive characters.

The LCS implementation calculates a subsequence, not necessarily a substring.

### 0/1 Knapsack vs. Unbounded Knapsack

In 0/1 Knapsack, each item can be selected at most once.

In unbounded Knapsack, an item may be selected repeatedly.

Their recurrence implementations differ because they have different state dependencies.

### Greedy Algorithms vs. Dynamic Programming

A greedy algorithm makes a locally preferred decision at each stage.

Dynamic programming evaluates combinations of subproblem solutions according to a recurrence.

A greedy strategy is not automatically optimal for every optimization problem.

For example, selecting the largest available coin denomination first does not always produce the minimum number of coins.

## 14. Practical Limitations

Dynamic programming does not automatically make every problem efficient.

Its effectiveness depends on the number of distinct states and the cost of transitions.

Important constraints include:

- State-space size.
- Memory consumption.
- Recursion depth.
- Numeric precision.
- Input validation.
- Reconstruction requirements.
- Dependency order.
- Whether the problem has optimal substructure.

Some problems require multidimensional states, additional constraints, or specialized optimization techniques.

The implementations demonstrate foundational and intermediate dynamic programming techniques. Their algorithms use exact problem-specific assumptions, including unrestricted coin reuse, unit-cost grid movements, and indivisible Knapsack items.

These assumptions must be preserved when adapting the algorithms to different applications.
