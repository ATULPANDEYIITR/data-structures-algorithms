# 2D Dynamic Programming: Grid Paths, Minimum Path Sum and Matrix Problems

A practical implementation of two-dimensional dynamic programming using Python, JavaScript, C++17, Java 17 and PostgreSQL.

The implementations cover grid traversal, path counting, obstacle handling, minimum-cost optimization, path reconstruction and maximal square detection.

## 1. Problem Domain

Two-dimensional dynamic programming solves problems in which the result at a particular grid position depends on previously computed states.

A grid can represent:

- A navigation environment.
- A matrix of numerical costs.
- A binary matrix.
- A collection of blocked and available positions.
- A state space with restricted transitions.

For the standard grid traversal problems, movement is restricted to two directions:

- Right: `(i, j + 1)`
- Down: `(i + 1, j)`

This restriction makes the grid a directed acyclic state graph. States can be evaluated in row-major order without revisiting previously completed states.

### Dynamic programming structure

A typical two-dimensional DP problem contains four components:

| Component | Meaning |
|---|---|
| State | Information associated with a grid position |
| Transition | Relationship between the current and previous states |
| Base case | Initial conditions of the problem |
| Evaluation order | Order in which states are calculated |

The general process is:

Grid input
    |
    v
State initialization
    |
    v
Transition evaluation
    |
    v
State table or rolling array
    |
    v
Destination state
    |
    v
Final result

## 2. Unique Paths

### Problem definition

Given a grid with `m` rows and `n` columns, calculate the number of different paths from the top-left position to the bottom-right position.

Only right and down movements are permitted.

### State definition

Let `dp[i][j]` represent the number of valid paths from the starting position to position `(i, j)`.

### Base cases

The first row can only be reached through right movements.

The first column can only be reached through down movements.

Therefore:

`dp[0][j] = 1`

`dp[i][0] = 1`

### Transition

Every other position can be reached from its upper or left neighbor.

`dp[i][j] = dp[i-1][j] + dp[i][j-1]`

The final answer is:

`dp[m-1][n-1]`

### Example

For a 3 × 7 grid:

`uniquePaths(3, 7) = 28`

### Space optimization

The current state depends only on the previous row and the current row's left neighbor.

A one-dimensional array is sufficient.

`dp[j] = dp[j] + dp[j-1]`

This reduces auxiliary space from O(m × n) to O(n).

### Complexity

| Approach | Time | Auxiliary space |
|---|---:|---:|
| Two-dimensional tabulation | O(m × n) | O(m × n) |
| Rolling array | O(m × n) | O(n) |

Path counts can grow rapidly. Python integers and PostgreSQL NUMERIC support arbitrary-precision integer arithmetic, while the C++ and Java implementations explicitly detect fixed-width integer overflow.

## 3. Unique Paths With Obstacles

### Problem definition

Some grid positions are unavailable.

The obstacle representation is:

| Value | Meaning |
|---|---|
| 0 | Available cell |
| 1 | Blocked cell |

A valid path must never enter a blocked cell.

### State transition

The transition remains:

`dp[i][j] = dp[i-1][j] + dp[i][j-1]`

For an obstacle:

`dp[i][j] = 0`

The starting state is initialized to one only when the starting cell is available.

### Example

Input matrix:

| 0 | 0 | 0 |
|---|---|---|
| 0 | 1 | 0 |
| 0 | 0 | 0 |

The center position cannot be visited.

The resulting number of valid paths is 2.

### Important edge cases

- Blocked starting position.
- Blocked destination.
- Single-cell grid.
- Entirely blocked row.
- Entirely blocked column.
- Multiple obstacles.
- No possible route.

A blocked destination produces zero valid paths.

### Complexity

- Time: O(m × n)
- Space: O(n)

The implementations use rolling arrays because the previous row and current row are sufficient to calculate the next state.

## 4. Minimum Path Sum

### Problem definition

Each grid position contains a numerical cost.

Calculate the minimum total cost from the top-left to the bottom-right position.

Only right and down movements are permitted.

The starting and destination cell costs are included.

### State definition

`dp[i][j]` represents the minimum accumulated cost required to reach position `(i, j)`.

### Base cases

The initial position:

`dp[0][0] = grid[0][0]`

First row:

`dp[0][j] = dp[0][j-1] + grid[0][j]`

First column:

`dp[i][0] = dp[i-1][0] + grid[i][0]`

### Transition

`dp[i][j] = grid[i][j] + min(dp[i-1][j], dp[i][j-1])`

### Example

Input:

| 1 | 3 | 1 |
|---|---|---|
| 1 | 5 | 1 |
| 4 | 2 | 1 |

One optimal route is:

`1 → 3 → 1 → 1 → 1`

The minimum total cost is 7.

### Negative cell costs

The implementations permit negative cell costs.

This is valid because movement is restricted to right and down. The resulting directed state graph contains no cycles, so negative costs do not introduce cyclic path optimization problems.

### Complexity

- Time: O(m × n)
- Space: O(n) for the optimized implementation.

## 5. Minimum Path Sum With Obstacles

This problem combines two independent conditions:

1. Each cell contributes a numerical cost.
2. Some cells cannot be visited.

The optimization objective is to find the least expensive valid path.

### State representation

An unreachable position is represented separately from a numerical cost.

The implementations use:

- Python: `None`
- JavaScript: `null`
- C++17: `std::optional`
- Java 17: `OptionalLong`
- PostgreSQL: `NULL`

This distinction is important because a cost of zero or a negative cost is valid. Using zero or a large arbitrary number as an unreachable-state marker would create incorrect results.

### Transition

For an available cell:

`dp[i][j] = grid[i][j] + min(valid_top, valid_left)`

If neither predecessor is reachable, the current position remains unreachable.

### Path reconstruction

Calculating the minimum cost does not automatically identify the actual route.

The reconstruction implementations maintain a parent reference for every reachable position.

The parent identifies the predecessor that produced the minimum cost.

After calculating the destination state:

1. Start at the bottom-right position.
2. Follow the parent references.
3. Continue until the starting position.
4. Reverse the collected coordinates.

This produces an optimal route rather than only its cost.

### Example

Cost matrix:

| 1 | 3 | 1 |
|---|---|---|
| 1 | 5 | 1 |
| 4 | 2 | 1 |

Obstacle matrix:

| 0 | 0 | 0 |
|---|---|---|
| 0 | 1 | 0 |
| 0 | 0 | 0 |

The central cell is unavailable.

The minimum valid cost remains 7.

### Complexity

| Operation | Time | Space |
|---|---:|---:|
| Minimum cost calculation | O(m × n) | O(n) |
| Cost with path reconstruction | O(m × n) | O(m × n) |

Path reconstruction requires additional parent information.

## 6. Maximal Square in a Binary Matrix

### Problem definition

Given a binary matrix, determine the area of the largest square containing only ones.

The output is the square's area, not its side length.

### State definition

`dp[i][j]` represents the maximum side length of a valid square whose bottom-right corner is the current matrix position.

### Transition

When the current matrix position contains one:

`dp[i][j] = 1 + min(top, left, diagonal)`

When the current position contains zero:

`dp[i][j] = 0`

The maximum side length is tracked during evaluation.

The final area is:

`maximumSide × maximumSide`

### Example

For the matrix:

| 1 | 0 | 1 | 0 | 0 |
|---|---|---|---|---|
| 1 | 0 | 1 | 1 | 1 |
| 1 | 1 | 1 | 1 | 1 |
| 1 | 0 | 0 | 1 | 0 |

The largest valid square has side length 2.

Its area is 4.

### Complexity

- Time: O(m × n)
- Auxiliary space: O(n)

The optimized implementation preserves the previous diagonal state before overwriting the current row.

## 7. Implementation Architecture

Each language provides a different engineering perspective on the same mathematical problems.

| Language | Primary implementation approach |
|---|---|
| Python | Algorithm-oriented service with dataclasses, validation and assertions |
| JavaScript | Event-driven computation service using EventEmitter and asynchronous job execution |
| C++17 | Grid governance engine using STL containers, optional states and checked arithmetic |
| Java 17 | Enterprise domain model with records, immutable definitions, policy validation and service classes |
| PostgreSQL | Relational grid model with constraints, PL/pgSQL functions, procedures, execution history and reporting |

### Python

The `GridDP` class contains independent methods for each algorithm.

`GridResult` is an immutable dataclass containing the optimized cost and reconstructed coordinates.

`GridValidationError` distinguishes invalid grid input from algorithmic results.

The test suite uses assertions to verify:

- Standard path counts.
- Obstacle handling.
- Minimum cost.
- Negative costs.
- Unreachable destinations.
- Maximal square.
- Invalid dimensions.
- Irregular matrices.

The script uses only the Python standard library.

### JavaScript

`GridDPService` extends Node.js `EventEmitter`.

The service emits:

| Event | Purpose |
|---|---|
| `jobStarted` | Reports the start of a computation |
| `jobCompleted` | Reports a successful result |
| `jobFailed` | Reports a failed computation |

The `executeJob` method provides asynchronous job orchestration.

Independent calculations can be scheduled through `Promise.all`.

The numerical implementation uses JavaScript safe integers for grid costs and validates dimensions. Unlike Python and PostgreSQL NUMERIC, JavaScript Number cannot represent every integer exactly beyond its safe integer range.

The implementation rejects unsafe numerical inputs rather than silently accepting inaccurate results.

### C++17

`GridGovernanceEngine` separates algorithm execution from the demonstration program.

Important structures include:

- `Grid`: numerical matrix.
- `ObstacleGrid`: binary obstacle matrix.
- `Coordinate`: matrix position.
- `PathResult`: minimum cost and reconstructed route.

`std::optional` represents states that may be unreachable.

The `safeAdd` function detects signed integer overflow before addition.

The path-count implementation similarly checks unsigned integer overflow.

This makes numeric failure conditions explicit.

### Java 17

The Java implementation follows an enterprise-oriented design.

Its principal components are:

| Component | Responsibility |
|---|---|
| `GridPolicy` | Enforces resource limits |
| `GridDefinition` | Validates and stores immutable grid data |
| `GridState` | Maintains computed states and parent references |
| `Coordinate` | Represents a validated matrix position |
| `PathResult` | Holds an immutable result |
| `DynamicProgrammingService` | Executes the algorithms |

Java records are used for immutable value objects.

`OptionalLong` represents potentially unreachable states.

`Math.addExact` detects arithmetic overflow.

The separation between input definitions, computational state and execution services makes the implementation suitable for extension into a larger application.

### PostgreSQL

The SQL implementation stores grid problems and their cells as relational records.

The main entities are:

- `grid_problem`
- `grid_cell`
- `grid_execution`

The `grid_cell` table stores each position independently.

The composite primary key prevents duplicate coordinates within a grid.

Foreign keys enforce problem-to-cell relationships.

A trigger rejects coordinates outside the declared grid dimensions.

The execution table preserves the outcomes of algorithm runs, including failures and unreachable destinations.

The stored functions implement the actual DP transitions rather than relying on hardcoded answers.

## 8. PostgreSQL Execution Workflow

The database workflow is:

Grid problem
    |
    v
Grid dimensions
    |
    v
Individual cell records
    |
    v
Cell validation trigger
    |
    v
PL/pgSQL algorithm
    |
    v
Execution procedure
    |
    v
Execution history
    |
    v
Reporting and aggregation

### Database functions

| Function | Responsibility |
|---|---|
| `calculate_unique_paths` | Counts paths without obstacles |
| `calculate_obstacle_paths` | Counts valid paths around obstacles |
| `calculate_minimum_path` | Computes minimum reachable cost |
| `calculate_maximal_square` | Calculates the largest binary square area |
| `execute_grid_problem` | Selects and executes the configured algorithm |

### Integrity mechanisms

The database uses:

- Identity primary keys.
- Composite primary keys.
- Foreign keys.
- Unique problem names.
- Positive dimension constraints.
- Maximum cell-count restrictions.
- Coordinate validation triggers.
- Execution-state constraints.
- Performance-oriented indexes.

The execution procedure records successful, unreachable and failed outcomes.

Its exception handler records the failure message and rethrows the error. The caller's transaction therefore retains control over whether the operation is committed or rolled back.

### Reporting

The final SQL statements demonstrate:

- Individual grid retrieval.
- Execution history retrieval.
- Execution-time aggregation.
- Independent algorithm evaluation.
- Reachability classification.

PostgreSQL `NUMERIC` is used for path counts because the number of valid paths can exceed the capacity of standard integer types.

## 9. Complexity Comparison

Let:

- `m` represent the number of rows.
- `n` represent the number of columns.

| Problem | Time complexity | Optimized auxiliary space |
|---|---:|---:|
| Unique paths | O(m × n) | O(n) |
| Unique paths with obstacles | O(m × n) | O(n) |
| Minimum path sum | O(m × n) | O(n) |
| Minimum path with obstacles | O(m × n) | O(m × n) with reconstruction |
| Maximal square | O(m × n) | O(n) |

The input grid requires O(m × n) storage independently of auxiliary DP storage.

The reconstructed-path algorithm also requires O(m × n) parent storage in the worst case.

## 10. Important Technical Distinctions

### Memoization versus tabulation

Memoization is a top-down technique that calculates states recursively and caches their results.

Tabulation is a bottom-up technique that calculates states in an established evaluation order.

The implementations primarily use tabulation because grid dependencies are known and the row-major traversal avoids recursive call-stack overhead.

### Two-dimensional versus one-dimensional DP

A complete DP table is useful when earlier states must be revisited or a route must be reconstructed.

A rolling array is preferable when the current state depends only on the previous row and the current row's left neighbor.

Space optimization must preserve every dependency required by the recurrence.

### Path counting versus path optimization

Path counting combines predecessor counts using addition.

Minimum path optimization combines predecessor costs using minimum selection.

The mathematical operations are different even though both use the same grid structure.

### Obstacles versus costs

An obstacle determines whether a state can be entered.

A cost determines the numerical contribution of entering an available state.

A valid cell can have a zero or negative cost. A blocked cell cannot be entered regardless of its stored cost.

### Result versus route

The destination DP value represents the optimal numerical result.

It does not contain the complete route.

Parent tracking is necessary when the actual sequence of visited coordinates is required.

## 11. Validation and Failure Conditions

The implementations explicitly address the following conditions:

| Condition | Expected behavior |
|---|---|
| Zero dimensions | Reject input |
| Negative dimensions | Reject input |
| Empty grid | Reject input |
| Irregular matrix | Reject input |
| Invalid obstacle value | Reject input |
| Invalid binary matrix value | Reject input |
| Blocked starting position | Return no valid path |
| Blocked destination | Return no valid path |
| No valid route | Represent as unreachable |
| Negative path cost | Accept for right/down movement |
| Arithmetic overflow | Report an error in fixed-width implementations |
| Incomplete SQL grid | Reject execution |
| SQL coordinate outside dimensions | Reject insertion or update |

## 12. Limitations and Design Trade-offs

- These path-counting algorithms assume right and down movement only.
- They do not directly solve arbitrary movement graphs containing cycles.
- A four-direction navigation problem requires a different state-graph approach.
- Rolling arrays cannot independently reconstruct the complete optimal path.
- Parent tracking increases memory requirements.
- JavaScript Number and fixed-width integer implementations have numerical limits.
- PostgreSQL stores individual cells as relational records, which introduces database access and storage overhead compared with in-memory matrices.
- The SQL maximal-square function expects an unblocked binary matrix.
- The implementations use row-major traversal and do not implement parallel DP evaluation.
- Resource limits are enforced to reduce excessive memory allocation and computational workloads.

## 13. Execution

### Python

Run the script using Python 3.10 or later.

The script executes its assertions and then displays the demonstration results.

### JavaScript

Run the file using Node.js 18 or later.

The asynchronous service demonstrates independent job execution and event notifications.

### C++17

Compile with a C++17-compatible compiler.

The program runs its internal tests before displaying the algorithm results.

### Java 17

Compile and run the `GridDynamicProgramming` class using Java 17.

The program performs domain validation and executes the test scenarios.

### PostgreSQL

Execute the SQL script in a PostgreSQL 15 or later database.

The script creates the `grid_dp` schema, database objects, sample grids, algorithm functions and execution records within a transaction.

The five implementations use the same underlying DP principles while applying language-specific data structures, numerical safeguards, validation mechanisms and execution models.
