# Knapsack Dynamic Programming

## 1. Problem Domain

Knapsack dynamic programming is an optimization technique used to select elements under resource constraints.

A typical problem contains:

- A collection of items.
- A weight or resource cost associated with each item.
- A value or benefit associated with each item.
- A maximum permitted capacity.

The objective is to identify a valid selection that maximizes total value without exceeding the available capacity.

The implementations cover six related problems:

| Problem | Objective | Item usage |
|---|---|---|
| 0/1 Knapsack | Maximize total value | Each item at most once |
| Unbounded Knapsack | Maximize total value | Unlimited repetitions |
| Subset Sum | Find a subset matching a target | Each element at most once |
| Equal Partition | Divide elements into equal-sum groups | Each element assigned once |
| Minimum Coin Change | Minimize the number of coins | Unlimited repetitions |
| Coin Change Combinations | Count valid combinations | Unlimited repetitions |

These problems share a dynamic programming foundation but require different state transitions.

## 2. Mathematical Foundation

Dynamic programming solves a complex problem by dividing it into smaller overlapping subproblems.

It is particularly useful when two properties exist:

**Optimal substructure:** An optimal solution can be constructed from optimal solutions to smaller subproblems.

**Overlapping subproblems:** The same smaller problems are encountered repeatedly during computation.

A dynamic programming implementation generally contains:

1. A state representing a smaller problem.
2. A transition describing how to calculate a new state.
3. An initialization condition.
4. An iteration order.
5. A final state representing the answer.

For knapsack problems, the capacity is usually the principal state dimension.

Let:

- \(n\) represent the number of items.
- \(W\) represent the maximum capacity.
- \(w_i\) represent the weight of item \(i\).
- \(v_i\) represent the value of item \(i\).

The standard time complexity for capacity-based knapsack algorithms is \(O(nW)\).

This is pseudo-polynomial complexity because the running time depends on the numeric value of capacity, not merely its number of binary digits.

## 3. 0/1 Knapsack

### Definition

The 0/1 Knapsack problem permits each item to be selected either once or not at all.

An item cannot be selected multiple times.

The optimization objective is:

\[
\max \sum_{i=1}^{n} v_i x_i
\]

Subject to:

\[
\sum_{i=1}^{n} w_i x_i \leq W
\]

Where:

\[
x_i \in \{0,1\}
\]

### State Definition

Define:

\[
DP[i][w]
\]

as the maximum achievable value using the first \(i\) items with capacity \(w\).

### State Transition

When the current item exceeds the available capacity:

\[
DP[i][w] = DP[i-1][w]
\]

When the item fits:

\[
DP[i][w] =
\max(
DP[i-1][w],
v_i + DP[i-1][w-w_i]
)
\]

The two possibilities represent:

- Excluding the current item.
- Including the current item.

The transition references the previous item row. This prevents an item from being selected repeatedly.

### One-Dimensional Optimization

The two-dimensional table can be reduced to one dimension.

The capacity loop must run backwards:

\[
w = W, W-1, \ldots, w_i
\]

Backward iteration prevents the current item from using a state that already includes itself.

### Implementation Coverage

- Python: `zero_one()`
- JavaScript: `zeroOneKnapsack()`
- C++17: `zeroOne()`
- Java 17: `zeroOne()`
- PostgreSQL: `solve_zero_one()`

The Python, C++, and Java implementations retain a two-dimensional table to support reconstruction of selected items.

The JavaScript implementation uses the same reconstruction strategy.

### Complexity

| Measure | Complexity |
|---|---|
| Time | \(O(nW)\) |
| Space with reconstruction | \(O(nW)\) |
| Space without reconstruction | \(O(W)\) |

### Practical Applications

- Selecting equipment under a weight limit.
- Allocating a fixed project budget.
- Choosing network components.
- Selecting independent investment projects.
- Optimizing limited warehouse capacity.

## 4. Unbounded Knapsack

### Definition

Unbounded Knapsack allows unlimited selection of each available item.

An item may appear multiple times in the final solution.

The optimization objective remains:

\[
\max \sum_{i=1}^{n} v_i x_i
\]

Subject to:

\[
\sum_{i=1}^{n} w_i x_i \leq W
\]

Where:

\[
x_i \in \{0,1,2,\ldots\}
\]

### State Transition

Using a one-dimensional DP array:

\[
DP[w] =
\max(
DP[w],
v_i + DP[w-w_i]
)
\]

The capacity loop runs forwards:

\[
w = w_i, w_i+1,\ldots,W
\]

Forward iteration allows a state created using the current item to contribute to another state during the same iteration.

This is the defining difference between one-dimensional 0/1 and unbounded knapsack implementations.

### Example

Consider:

| Item | Weight | Value |
|---|---:|---:|
| A | 2 | 3 |
| B | 3 | 4 |

For capacity 6:

- Three copies of A produce value 9.
- Two copies of B produce value 8.
- One A and one B produce value 7.

The optimal result is three copies of A.

### Implementation Coverage

- Python: `unbounded()`
- JavaScript: `unboundedKnapsack()`
- C++17: `unbounded()`
- Java 17: `unbounded()`
- PostgreSQL: `solve_unbounded()`

The implementations maintain a choice array or equivalent reconstruction information to identify selected items.

### Complexity

| Measure | Complexity |
|---|---|
| Time | \(O(nW)\) |
| Optimization space | \(O(W)\) |
| Reconstruction space | \(O(W)\) |

### Practical Applications

- Repeated production of standardized components.
- Unlimited stock selection.
- Cutting and packing.
- Resource allocation with reusable units.
- Production planning.

## 5. Subset Sum

### Definition

Subset Sum determines whether a subset of an integer collection can produce a specified target.

Unlike ordinary knapsack optimization, the objective is feasibility rather than maximum value.

Given:

\[
A = \{a_1,a_2,\ldots,a_n\}
\]

Determine whether:

\[
\sum_{i=1}^{n} a_i x_i = T
\]

Where:

\[
x_i \in \{0,1\}
\]

### State Definition

\[
DP[s]
\]

indicates whether a subset with sum \(s\) exists.

Initialization:

\[
DP[0] = true
\]

All other states initially equal false.

### State Transition

For every input number \(a_i\):

\[
DP[s] =
DP[s] \lor DP[s-a_i]
\]

The sum is traversed backwards.

This guarantees that an input element cannot be reused.

### Example

Input:

\[
A = [3,34,4,12,5,2]
\]

Target:

\[
T = 9
\]

A valid subset is:

\[
4+5=9
\]

Therefore, the result is true.

### Implementation Coverage

- Python: `subset_sum()`
- JavaScript: `subsetSum()`
- C++17: `subsetSum()`
- Java 17: `subsetSum()`
- PostgreSQL: `solve_subset_sum()`

The implementations use one-dimensional Boolean arrays or equivalent structures.

### Complexity

| Measure | Complexity |
|---|---|
| Time | \(O(nT)\) |
| Space | \(O(T)\) |

### Important Edge Cases

- An empty collection with target zero returns true.
- An empty collection with a positive target returns false.
- Zero-valued elements do not change reachability.
- Negative numbers require a different state representation.
- Large targets can make the algorithm computationally expensive.

The supplied implementations deliberately restrict the input domain to non-negative integers.

## 6. Equal Sum Partition

### Definition

Equal Partition determines whether an array can be divided into two disjoint subsets having identical sums.

Let the total sum be:

\[
S = \sum_{i=1}^{n} a_i
\]

If \(S\) is odd, equal partition is impossible.

If \(S\) is even, the problem becomes a subset sum problem with target:

\[
T = \frac{S}{2}
\]

Therefore:

\[
Partition(A) = SubsetSum(A,S/2)
\]

### Example A

Input:

\[
[1,5,11,5]
\]

Total:

\[
S=22
\]

Target:

\[
T=11
\]

Partition:

\[
[11]
\]

and:

\[
[1,5,5]
\]

Both subsets have sum 11.

Result: true.

### Example B

Input:

\[
[1,2,3,5]
\]

Total:

\[
S=11
\]

Since the total is odd, equal partition is impossible.

Result: false.

### Implementation Coverage

- Python: `partition_equal()`
- JavaScript: `equalPartition()`
- C++17: `equalPartition()`
- Java 17: `equalPartition()`
- PostgreSQL: `solve_equal_partition()`

The implementations reuse subset sum rather than duplicating its transition logic.

### Complexity

\[
O(nS)
\]

Time complexity is dominated by the subset sum computation.

Space complexity:

\[
O(S)
\]

## 7. Minimum Coin Change

### Definition

Minimum Coin Change determines the smallest number of coins required to produce a target amount.

Each denomination may be used unlimited times.

The objective is:

\[
\min \sum_{i=1}^{n} x_i
\]

Subject to:

\[
\sum_{i=1}^{n} c_i x_i = A
\]

Where:

- \(c_i\) represents a coin denomination.
- \(x_i\) represents its quantity.
- \(A\) represents the target amount.

### State Definition

\[
DP[a]
\]

represents the minimum number of coins required to produce amount \(a\).

Initialization:

\[
DP[0]=0
\]

All other states initially represent infinity.

### State Transition

\[
DP[a] =
\min_{c_i \leq a}
(DP[a-c_i]+1)
\]

If the target cannot be formed, the implementation returns -1.

### Example

Denominations:

\[
[1,2,5]
\]

Target:

\[
11
\]

Optimal selection:

\[
5+5+1=11
\]

Minimum number of coins:

\[
3
\]

### Why Greedy Selection Is Not Sufficient

A greedy algorithm selects the largest available denomination first.

This does not always produce an optimal solution.

For example:

- Denominations: [1, 3, 4]
- Amount: 6

Greedy selection:

\[
4+1+1
\]

This requires three coins.

Dynamic programming identifies:

\[
3+3
\]

This requires only two coins.

### Implementation Coverage

- Python: `minimum_coins()`
- JavaScript: `minimumCoinChange()`
- C++17: `minimumCoins()`
- Java 17: `minimumCoinChange()`
- PostgreSQL: `solve_minimum_coins()`

### Complexity

| Measure | Complexity |
|---|---|
| Time | \(O(nA)\) |
| Space | \(O(A)\) |

## 8. Coin Change Combinations

### Definition

Coin Change Combinations counts the number of distinct unordered ways to produce an amount using unlimited coin denominations.

It is different from Minimum Coin Change.

Minimum Coin Change minimizes the number of coins.

Coin Change Combinations counts valid selections.

### State Definition

\[
DP[a]
\]

represents the number of combinations producing amount \(a\).

Initialization:

\[
DP[0]=1
\]

The empty combination is one valid way of producing zero.

### State Transition

For each denomination \(c\):

\[
DP[a] = DP[a] + DP[a-c]
\]

The outer loop processes denominations.

The inner loop processes amounts forwards.

This ordering prevents different arrangements of the same denominations from being counted as different combinations.

### Example

Denominations:

\[
[1,2,5]
\]

Target:

\[
5
\]

The four combinations are:

| Combination | Number of coins |
|---|---:|
| 1 + 1 + 1 + 1 + 1 | 5 |
| 1 + 1 + 1 + 2 | 4 |
| 1 + 2 + 2 | 3 |
| 5 | 1 |

Result:

\[
4
\]

### Implementation Coverage

- Python: `coin_combinations()`
- JavaScript: `coinChangeCombinations()`
- C++17: `coinCombinations()`
- Java 17: `coinCombinations()`
- PostgreSQL: `solve_coin_combinations()`

### Complexity

| Measure | Complexity |
|---|---|
| Time | \(O(nA)\) |
| Space | \(O(A)\) |

Combination counts can grow rapidly.

The JavaScript implementation uses `BigInt`.

The Python implementation uses arbitrary-precision integers.

The Java implementation uses `long` with explicit overflow detection.

The C++ implementation uses `uint64_t` with overflow detection.

The PostgreSQL implementation uses `NUMERIC`.

## 9. Critical Iteration-Order Distinctions

The direction of iteration determines whether an element can be reused.

| Algorithm | Capacity iteration | Reason |
|---|---|---|
| 0/1 Knapsack | Backward | Prevent item reuse |
| Unbounded Knapsack | Forward | Permit repeated selection |
| Subset Sum | Backward | Each element used once |
| Equal Partition | Backward through Subset Sum | Each element assigned once |
| Minimum Coin Change | Forward | Unlimited coin reuse |
| Coin Change Combinations | Forward | Unlimited coin reuse |

An incorrect iteration direction can produce mathematically incorrect results even when the recurrence appears correct.

This is one of the most important implementation details in capacity-based dynamic programming.

## 10. Implementation Architecture

The five implementations use different programming-language features while preserving the mathematical definitions.

### Python

The Python implementation uses:

- `dataclass` for immutable item definitions.
- `Enum` for algorithm classification.
- Functions for individual algorithms.
- A service class for execution.
- Exceptions for invalid input.
- Assertions for automated verification.
- Dictionaries for reconstruction of selected items.

The `KnapsackResult` structure separates the optimization result from the algorithm implementation.

### JavaScript

The JavaScript implementation uses:

- Classes for the domain and algorithm engine.
- `Map` and `Set` for collection management.
- `EventEmitter` for execution notifications.
- Promises for asynchronous batch execution.
- `BigInt` for combination counting.
- Immutable item objects.
- Assertions for validation of expected results.

The event-driven design separates algorithm execution from execution notifications.

### C++17

The C++ implementation uses:

- Structures for item and result modeling.
- Classes for algorithm encapsulation.
- STL vectors for dynamic programming tables.
- Maps for item reconstruction.
- Unordered sets for duplicate detection.
- Exceptions for invalid input and overflow.
- Assertions for verification.

The implementation uses explicit numeric types and avoids third-party libraries.

### Java 17

The Java implementation uses:

- Records for immutable domain objects.
- Enums for algorithm and execution states.
- Interfaces for algorithm execution.
- Collections for item management.
- A validation service.
- A dedicated execution service.
- An execution audit log.
- Custom domain exceptions.
- Immutable result maps.

The execution service records successful and rejected operations separately.

### PostgreSQL

The PostgreSQL implementation uses:

- A dedicated database schema.
- Relational domain tables.
- Primary and foreign keys.
- Unique constraints.
- Check constraints.
- PL/pgSQL functions.
- Triggers for execution-state validation.
- Execution audit records.
- Reporting views.
- Indexes for retrieval and reporting.
- Transactional validation examples.

The database stores problem definitions and execution records independently.

The algorithm functions calculate results from stored input data.

## 11. Database Architecture

The relational model separates problem definitions, input values, algorithm execution, and results.

### Entity Relationships

    Problem Sets
        |
        +---- Items
        |
        +---- Problem Inputs
        |
        +---- Coin Denominations
        |
        +---- Algorithm Executions
                    |
                    +---- Selected Items
                    |
                    +---- Execution Events

### Table Responsibilities

| Table | Responsibility |
|---|---|
| `problem_sets` | Stores individual problem collections |
| `items` | Stores knapsack items and their attributes |
| `problem_inputs` | Stores integer sequences |
| `coin_denominations` | Stores available coin values |
| `algorithm_executions` | Stores execution state and results |
| `selected_items` | Stores reconstructed item quantities |
| `execution_events` | Stores execution audit events |

### Execution State Management

The execution lifecycle is:

    PENDING
       |
       v
    RUNNING
       |
       +------> COMPLETED
       |
       +------> FAILED

Terminal states cannot be changed.

The trigger validates state transitions and records execution events.

The SQL implementation demonstrates workflow and audit persistence. Its sample execution lifecycle is separate from the actual algorithm function calls.

### Database Integrity

The database applies the following restrictions:

- Item weights must be positive.
- Item values cannot be negative.
- Coin denominations must be positive.
- Problem input values cannot be negative.
- Duplicate item codes within a problem set are rejected.
- Duplicate coin denominations within a problem set are rejected.
- Execution capacity and target values are bounded.
- Failed executions require an error message.
- Completed executions cannot contain an error message.

Indexes support searches by problem set, item weight, algorithm, execution status, and event time.

## 12. Algorithm Comparison

| Algorithm | DP state | Transition | Time | Space |
|---|---|---|---|---|
| 0/1 Knapsack | Capacity and item index | Maximum | \(O(nW)\) | \(O(nW)\) |
| Unbounded Knapsack | Capacity | Maximum | \(O(nW)\) | \(O(W)\) |
| Subset Sum | Target sum | Boolean OR | \(O(nT)\) | \(O(T)\) |
| Equal Partition | Half of total sum | Boolean OR | \(O(nS)\) | \(O(S)\) |
| Minimum Coin Change | Amount | Minimum | \(O(nA)\) | \(O(A)\) |
| Coin Change Combinations | Amount | Addition | \(O(nA)\) | \(O(A)\) |

Here:

- \(n\) is the number of items or denominations.
- \(W\) is the knapsack capacity.
- \(T\) is the subset target.
- \(S\) is the total partition sum.
- \(A\) is the target coin amount.

The two-dimensional reconstruction approach requires additional memory compared with a one-dimensional optimization-only implementation.

## 13. Validation and Failure Handling

The implementations explicitly address invalid input and computational limits.

| Condition | Handling |
|---|---|
| Negative capacity | Reject |
| Excessive capacity | Reject |
| Negative item value | Reject |
| Zero or negative item weight | Reject |
| Duplicate item identifiers | Reject |
| Zero or negative coin denomination | Reject |
| Duplicate coin denominations | Reject |
| Null or invalid collection | Reject |
| Unreachable coin amount | Return -1 |
| Odd partition total | Return false |
| Empty subset with target zero | Return true |
| Arithmetic overflow | Detect where fixed-width types are used |

Non-negative integer inputs are an explicit design constraint.

Supporting negative numbers in Subset Sum would require a different state representation because the current capacity-indexed DP array cannot represent negative intermediate sums.

## 14. Testing Scenarios

The source files contain executable assertions for the principal algorithms.

| Test | Input | Expected result |
|---|---|---|
| 0/1 Knapsack | Weights [2,3], values [3,4], capacity 3 | 4 |
| Unbounded Knapsack | Weights [2,3], values [3,4], capacity 6 | 9 |
| Subset Sum | [3,4,5], target 9 | True |
| Subset Sum | [3,4,5], target 20 | False |
| Equal Partition | [1,5,11,5] | True |
| Equal Partition | [1,2,3,5] | False |
| Minimum Coin Change | [1,2,5], amount 11 | 3 |
| Minimum Coin Change | [2], amount 3 | -1 |
| Coin Combinations | [1,2,5], amount 5 | 4 |
| Empty Subset | [], target 0 | True |

These cases cover valid solutions, infeasible solutions, empty inputs, and invalid denominations.

## 15. Execution Instructions

### Python

Requirements:

- Python 3.10 or later.
- No external packages.

Run:

`python knapsack.py`

### JavaScript

Requirements:

- Node.js 18 or later.
- No npm dependencies.

Run:

`node knapsack.js`

### C++17

Compile:

`g++ -std=c++17 -O2 -Wall -Wextra -pedantic knapsack.cpp -o knapsack`

Run:

`./knapsack`

On Windows PowerShell:

`.\knapsack.exe`

### Java 17

Compile:

`javac KnapsackDynamicProgramming.java`

Run:

`java -ea KnapsackDynamicProgramming`

Assertions are enabled with `-ea`.

### PostgreSQL

Requirements:

- PostgreSQL 15 or later.
- Permission to create a schema, tables, functions, and triggers.

Execute:

`psql -U postgres -d postgres -f knapsack.sql`

The script creates the `dp_lab` schema, inserts sample records, defines the algorithms, executes example queries, and produces database reports.

## 16. Limitations and Engineering Trade-offs

### Pseudo-Polynomial Complexity

Capacity-based dynamic programming becomes expensive when the target is extremely large.

An input with a small number of items but an enormous capacity can still require substantial memory and processing time.

The implementations apply configured capacity limits to prevent uncontrolled allocations.

### Reconstruction Versus Memory

An optimization-only 0/1 Knapsack algorithm needs \(O(W)\) space.

Recovering the selected items generally requires retaining additional information or using a reconstruction technique.

The source implementations favor straightforward reconstruction over minimum memory consumption.

### Integer Overflow

Different languages use different numeric representations.

Python integers expand automatically.

JavaScript uses safe integer checks for ordinary numeric calculations and `BigInt` for combination counts.

C++ uses explicit fixed-width integer types and overflow checks for combination counting.

Java uses `Math.addExact()` where fixed-width arithmetic could overflow.

PostgreSQL uses `NUMERIC` for result storage and combination counting.

### Domain Restrictions

The supplied algorithms assume:

- Non-negative item values.
- Positive item weights.
- Non-negative subset values.
- Positive coin denominations.
- Unlimited coin usage for both coin-change algorithms.

These assumptions are part of the mathematical models rather than incidental programming restrictions.

### Greedy Versus Dynamic Programming

Greedy selection makes locally optimal decisions.

Dynamic programming compares the available states and preserves the globally optimal result under the defined recurrence.

Greedy methods can be faster for particular problem structures, but they do not generally solve arbitrary 0/1 Knapsack or Minimum Coin Change instances optimally.

### Practical Implications

The six algorithms demonstrate how small changes in item reuse, objective function, and state transitions produce fundamentally different optimization problems.

Understanding these distinctions is essential when implementing resource allocation, production planning, partitioning, and monetary optimization systems.
