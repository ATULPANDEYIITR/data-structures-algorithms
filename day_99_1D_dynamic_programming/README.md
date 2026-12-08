
# One-Dimensional Dynamic Programming

## 1. Introduction

One-Dimensional Dynamic Programming (1D DP) is an algorithmic technique used to solve problems by dividing them into smaller overlapping subproblems.

Each subproblem produces a result that can be reused when calculating larger problems.

A DP solution generally requires:

- A clearly defined state.
- A recurrence relation.
- Base cases.
- An evaluation order.
- A storage strategy.
- An optimization objective where applicable.

The implementations cover Fibonacci numbers, climbing stairs, house robbery, maximum non-adjacent sum, minimum coin change, and rod cutting.

The five implementations use different engineering approaches:

| Implementation | Primary approach |
|---|---|
| Python | Algorithm simulation and result reconstruction |
| JavaScript | Asynchronous calculation service and event handling |
| C++17 | Efficient algorithm engine with overflow protection |
| Java 17 | Enterprise-oriented service and immutable result models |
| PostgreSQL | Relational execution, caching, validation, and reporting |

---

## 2. Foundations of One-Dimensional DP

### 2.1 State

A state represents the result of a smaller subproblem.

For Fibonacci:

`dp[i]` represents the Fibonacci number at position `i`.

For climbing stairs:

`dp[i]` represents the number of ways to reach stair `i`.

For house robbery:

`dp[i]` represents the maximum value obtainable from the first `i` houses without selecting adjacent houses.

For coin change:

`dp[a]` represents the minimum number of coins required to produce amount `a`.

### 2.2 Recurrence Relations

| Problem | Recurrence |
|---|---|
| Fibonacci | `dp[i] = dp[i-1] + dp[i-2]` |
| Climbing stairs | `dp[i] = dp[i-1] + dp[i-2]` |
| House robber | `dp[i] = max(dp[i-1], value[i-1] + dp[i-2])` |
| Non-adjacent sum | `current = max(previousOne, previousTwo + value)` |
| Minimum coins | `dp[a] = min(dp[a], dp[a-coin] + 1)` |
| Rod cutting | `dp[n] = max(price[k] + dp[n-k])` |

### 2.3 Base Cases

Base cases prevent invalid state access and define the smallest solvable problems.

**Fibonacci**

- `F(0) = 0`
- `F(1) = 1`

**Climbing stairs**

- `dp[0] = 1`
- `dp[1] = 1`

The zero-stair state has one valid arrangement: taking no steps.

**House robber**

- Empty input produces zero.
- A single house produces its value.
- Selecting adjacent houses is prohibited.

**Coin change**

- Amount zero requires zero coins.
- An unreachable amount returns `-1`.

**Rod cutting**

- A rod of length zero produces zero revenue.
- Each cut uses a price associated with its length.

---

## 3. Fibonacci Sequence

Fibonacci is a fundamental example of overlapping subproblems.

Each number is calculated using the two preceding numbers.

### Recurrence

`F(n) = F(n-1) + F(n-2)`

### Approaches

**Recursive approach**

Calculates the same subproblems repeatedly. Its time complexity is exponential.

**Memoization**

Stores previously calculated results and reuses them.

**Tabulation**

Calculates values from the smallest state to the largest state.

**Space optimization**

Only the previous two values are retained.

The Python, JavaScript, C++17, Java 17, and PostgreSQL implementations use iterative Fibonacci calculations. Python, C++17, and Java also demonstrate memoization.

| Approach | Time | Auxiliary space |
|---|---:|---:|
| Naive recursion | O(2^n) | O(n) |
| Memoization | O(n) | O(n) |
| Tabulation | O(n) | O(n) |
| Optimized iteration | O(n) | O(1) |

The C++17 and Java implementations restrict inputs to values that fit in signed 64-bit integers. Python supports arbitrary-precision integers. PostgreSQL uses `NUMERIC` for larger exact integer results.

JavaScript uses safe-integer validation because its ordinary `Number` representation cannot exactly represent every large integer.

---

## 4. Climbing Stairs

The climbing-stairs problem determines the number of ways to reach a destination using steps of size one or two.

For a destination containing `n` stairs, the final move must originate from either:

- Stair `n-1`, using one step.
- Stair `n-2`, using two steps.

Therefore:

`dp[n] = dp[n-1] + dp[n-2]`

### Example

For five stairs, the number of possible arrangements is eight.

The problem has the same recurrence as Fibonacci, but the initial conditions differ.

| Stairs | Number of ways |
|---:|---:|
| 0 | 1 |
| 1 | 1 |
| 2 | 2 |
| 3 | 3 |
| 4 | 5 |
| 5 | 8 |
| 6 | 13 |

The implementations use constant-space iteration.

- Time complexity: O(n)
- Auxiliary space: O(1)

---

## 5. House Robber

The house robber problem introduces a selection constraint.

Each house has a monetary value. Selecting two adjacent houses is prohibited.

The objective is to maximize the total selected value.

### State definition

`dp[i]` represents the maximum amount obtainable from the first `i` houses.

For each house, two decisions are possible.

**Take the current house**

The previous adjacent house cannot be selected.

`take = value[i-1] + dp[i-2]`

**Skip the current house**

Retain the best result from the preceding state.

`skip = dp[i-1]`

The recurrence becomes:

`dp[i] = max(take, skip)`

### Example

Input:

`[2, 7, 9, 3, 1]`

Optimal selection:

- House index 0: value 2.
- House index 2: value 9.
- House index 4: value 1.

Maximum obtainable value: `12`.

The Python, C++17, and Java implementations reconstruct the selected indexes.

The JavaScript implementation focuses on calculating the optimal value using constant auxiliary space.

| Approach | Time | Auxiliary space |
|---|---:|---:|
| Full DP table | O(n) | O(n) |
| Space optimized | O(n) | O(1) |
| Reconstruction | O(n) | O(n) |

The reconstruction approach requires the DP table because previous optimal decisions must remain accessible.

---

## 6. Maximum Non-Adjacent Sum

Maximum non-adjacent sum generalizes the house robber problem.

It selects elements from an array while prohibiting the selection of adjacent positions.

The objective is to maximize the sum.

Unlike the house robber implementation, this problem accepts negative values and permits selecting no elements.

Consequently, an array containing only negative numbers returns zero.

### State variables

- `previousTwo`: Best result before the preceding position.
- `previousOne`: Best result through the preceding position.
- `current`: Best result after processing the current value.

The recurrence is:

`current = max(previousOne, previousTwo + value)`

The variables are updated after each element.

### Example

Input:

`[3, 2, 7, 10]`

Optimal selection:

- Value 3.
- Value 10.

Maximum sum: `13`.

Complexity:

- Time: O(n)
- Auxiliary space: O(1)

The implementations demonstrate that a full DP array is not always necessary.

---

## 7. Minimum Coin Change

Minimum coin change is an optimization problem.

Given a set of positive coin denominations and a target amount, determine the minimum number of coins required to form that amount.

Each denomination can be used repeatedly.

### State

`dp[a]` represents the minimum number of coins needed to produce amount `a`.

### Recurrence

For every denomination `coin`:

`dp[a] = min(dp[a], dp[a-coin] + 1)`

The algorithm starts with:

- `dp[0] = 0`
- All other states initialized to an unreachable value.

If the target remains unreachable, the algorithm returns `-1`.

### Example

Denominations:

`[1, 2, 5]`

Target:

`11`

Optimal combination:

- 5
- 5
- 1

Minimum coins: `3`.

### Why greedy selection is insufficient

A greedy algorithm selects the largest available denomination first.

This does not always produce the minimum number of coins.

For denominations `[1, 3, 4]` and amount `6`:

- Greedy selection can choose `4 + 1 + 1`.
- Optimal selection is `3 + 3`.

Dynamic programming evaluates the possible combinations rather than relying on a locally largest denomination.

Complexity:

- Time: O(A × C)
- Auxiliary space: O(A)

Where:

- `A` is the target amount.
- `C` is the number of denominations.

---

## 8. Rod Cutting

Rod cutting is an unbounded optimization problem.

A rod of length `n` can be divided into smaller pieces. Each piece has an associated selling price.

The objective is to maximize total revenue.

### State

`dp[n]` represents the maximum revenue obtainable from a rod of length `n`.

### Recurrence

`dp[n] = max(price[k] + dp[n-k])`

For each possible first cut, the algorithm calculates the revenue from that cut plus the optimal revenue from the remaining rod.

### Example

Prices:

| Length | Price |
|---:|---:|
| 1 | 1 |
| 2 | 5 |
| 3 | 8 |
| 4 | 9 |

For a rod of length four, the optimal result is:

- First piece: length 2, price 5.
- Second piece: length 2, price 5.

Maximum revenue: `10`.

Complexity:

- Time: O(n²)
- Auxiliary space: O(n)

Unlike minimum coin change, rod cutting maximizes revenue rather than minimizing the number of selected pieces.

---

## 9. Implementation Architecture

### Python

The Python implementation provides a direct algorithm laboratory.

Key mechanisms:

- Functions for individual DP problems.
- `dataclass` for structured house-robber results.
- `lru_cache` for memoization.
- Lists for tabulation.
- Tuple-based decision results.
- Explicit input validation.
- Assertions for automated verification.

The house robber implementation retains the DP table to reconstruct selected indexes.

The other optimized algorithms use constant auxiliary space where possible.

### JavaScript

The JavaScript implementation uses an asynchronous service model.

Key mechanisms:

- Private class fields.
- `Map` for result caching.
- `Set` for duplicate coin removal.
- `EventEmitter` for calculation notifications.
- Promises for asynchronous service calls.
- `Promise.all` for independent calculations.
- Explicit safe-integer validation.

The service distinguishes a cache hit from a new calculation.

Calculation events are emitted only when a new result is produced.

The cache is process-local and is not persistent storage. Production systems should use bounded caching, input-size limits, and appropriate cache eviction.

### C++17

The C++ implementation focuses on performance and explicit numeric constraints.

Key mechanisms:

- Classes and private helper methods.
- STL vectors.
- `unordered_map` for memoization.
- `numeric_limits` for numeric boundaries.
- Checked arithmetic.
- Exception-based error handling.
- Decision reconstruction.

Signed 64-bit overflow is detected rather than silently accepted.

The minimum coin implementation sorts and removes duplicate denominations to avoid unnecessary transitions.

### Java 17

The Java implementation models calculations as a service.

Key mechanisms:

- Enums for problem classification.
- Records for immutable results.
- Interfaces for algorithm contracts.
- Generic collection types.
- Streams for denomination processing.
- Custom validation and calculation exceptions.
- Synchronized memoization.

`HousePlan` uses an immutable copy of selected indexes.

The memoization service provides synchronized access to its cache. Synchronization protects the cache operations, although expensive calculations should be managed carefully under high concurrent workloads.

### PostgreSQL

The PostgreSQL implementation provides a relational execution environment.

The `dp_lab` schema contains:

| Database object | Responsibility |
|---|---|
| `algorithm_runs` | Execution records and failure states |
| `dp_cache` | Previously calculated results |
| `coin_denominations` | Coin configuration |
| `house_scenarios` | House selection test cases |
| `fibonacci_dp` | Fibonacci calculation |
| `climbing_stairs_dp` | Stair calculation |
| `maximum_non_adjacent_sum_dp` | Non-adjacent optimization |
| `house_robber_dp` | House selection and reconstruction |
| `minimum_coins_dp` | Minimum coin optimization |
| `rod_cutting_dp` | Revenue optimization |
| `execute_dp` | Algorithm dispatch |
| `process_dp_run` | Execution workflow |
| `algorithm_performance_report` | Aggregated execution statistics |

The workflow records successful and failed executions.

The cache uses an algorithm identifier and serialized input as its composite key.

The reporting view separates completed executions from failed executions.

---

## 10. PostgreSQL Execution Workflow

The database workflow follows this sequence:

`Input JSON → Validation → Algorithm Dispatch → Cache Lookup → Calculation → Result Storage → Reporting`

### Input validation

`validate_dp_input` checks:

- Supported algorithm names.
- Required JSON fields.
- Numeric input types.
- Integer boundaries.
- Array lengths.
- Positive coin denominations.
- Rod price availability.

### Algorithm dispatch

`execute_dp` selects the appropriate calculation function.

The dispatcher converts JSON values into PostgreSQL arrays where required.

### Execution tracking

`process_dp_run` creates an execution record before calculating the result.

Successful calculations receive the `COMPLETED` state.

Invalid inputs and calculation errors receive the `FAILED` state with an error message.

The nested exception block isolates calculation failures so that the run record can retain its failure information.

### Caching

`dp_cache` stores results using:

- Algorithm name.
- Serialized input.
- Computed result.
- Computation timestamp.

The composite primary key prevents duplicate cache entries for the same algorithm and input representation.

Different JSON representations of equivalent inputs may produce separate cache entries.

### Reporting

`algorithm_performance_report` provides:

- Total executions.
- Successful executions.
- Failed executions.
- Success percentage.
- Latest execution timestamp.

The indexes support common algorithm-history and execution-status queries.

---

## 11. Complexity Comparison

| Algorithm | Time complexity | Auxiliary space |
|---|---:|---:|
| Fibonacci | O(n) | O(1) |
| Climbing stairs | O(n) | O(1) |
| House robber | O(n) | O(1) optimized |
| House reconstruction | O(n) | O(n) |
| Maximum non-adjacent sum | O(n) | O(1) |
| Minimum coin change | O(A × C) | O(A) |
| Rod cutting | O(n²) | O(n) |

The complexities describe the core algorithmic operations, not database indexing, JSON conversion, logging, or service-level overhead.

---

## 12. Edge Cases and Failure Handling

The implementations address the following cases:

| Condition | Expected behavior |
|---|---|
| Fibonacci input is zero | Return zero |
| Negative Fibonacci input | Reject input |
| Zero stairs | Return one arrangement |
| Empty house array | Return zero |
| Single house | Return its value |
| Negative house values | Reject in house robber |
| Negative non-adjacent values | Permit and return zero when all are negative |
| Empty coin list | Reject input |
| Zero coin denomination | Reject input |
| Unreachable amount | Return -1 |
| Zero target amount | Return zero coins |
| Insufficient rod prices | Reject input |
| Zero rod length | Return zero revenue |
| Integer overflow | Reject or report calculation failure |
| Unknown algorithm | Reject dispatch request |

Numeric behavior differs between languages.

- Python integers support arbitrary precision.
- JavaScript `Number` requires safe-integer validation.
- C++17 and Java implementations use signed 64-bit integer limits.
- PostgreSQL uses `NUMERIC` for exact large integer calculations.

---

## 13. Testing Strategy

The implementations include executable assertions or equivalent validation checks.

### Fibonacci tests

- Zero input.
- Small sequence values.
- Memoized calculations.
- Upper numeric boundaries.

### Climbing-stairs tests

- Zero stairs.
- One stair.
- Multiple stairs.

### House-robber tests

- Empty arrays.
- Single-element arrays.
- Adjacent high-value houses.
- Reconstruction of selected indexes.

### Non-adjacent-sum tests

- Positive values.
- Negative values.
- Mixed values.
- Empty input.

### Coin-change tests

- Reachable amounts.
- Unreachable amounts.
- Duplicate denominations.
- Invalid denominations.

### Rod-cutting tests

- Zero length.
- Exact price coverage.
- Multiple possible partitions.
- Optimal revenue selection.

For Java, assertions must be enabled with the `-ea` runtime option.

---

## 14. Practical Applications

| Problem | Application |
|---|---|
| Fibonacci | Recurrence analysis and DP fundamentals |
| Climbing stairs | Counting constrained paths |
| House robber | Resource selection under adjacency restrictions |
| Maximum non-adjacent sum | Scheduling and constrained selection |
| Minimum coin change | Resource minimization |
| Rod cutting | Revenue maximization and inventory partitioning |

These problems demonstrate two important optimization patterns:

**Maximization**

Select the best available combination while respecting constraints.

Examples: house robber and rod cutting.

**Minimization**

Find the least expensive or smallest feasible combination.

Example: minimum coin change.

Counting problems, such as Fibonacci and climbing stairs, calculate the number of valid arrangements instead of optimizing a monetary or numerical objective.

---

## 15. Limitations and Design Considerations

- One-dimensional DP is appropriate when the state depends on a limited number of previous states or a single changing dimension.
- Problems with multiple independent state dimensions may require two-dimensional or higher-dimensional DP.
- Memoization can consume substantial memory when many distinct states are retained.
- Tabulation requires a valid state evaluation order.
- Constant-space optimization may prevent reconstruction of the original decisions.
- Coin change assumes unlimited use of each denomination.
- Rod cutting assumes unlimited reuse of available piece lengths.
- The JavaScript implementation uses ordinary numeric values and cannot safely represent arbitrarily large integers.
- The PostgreSQL cache stores serialized inputs, so semantically equivalent inputs may not share cache entries.
- PostgreSQL array-based DP is suitable for educational and moderate workloads, not necessarily large-scale numerical processing.
- Database execution records and cache entries require retention and cleanup policies in long-running production environments.

The central engineering decision is to choose the smallest sufficient state representation while preserving correctness, numeric safety, and the information needed for the required output.
