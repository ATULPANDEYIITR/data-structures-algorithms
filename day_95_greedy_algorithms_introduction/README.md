# Greedy Algorithms: Introduction and Strategy Design

## 1. Introduction

A greedy algorithm constructs a solution through a sequence of decisions. At each stage, it selects the locally preferred available option according to a defined rule.

The algorithm generally commits to its choice without reconsidering previous decisions. Its objective is to produce a globally optimal solution through locally optimal decisions.

Greedy algorithms are useful when the problem structure supports this decision process. They are not universally optimal. A locally attractive choice can prevent a better global solution.

The central task in greedy algorithm design is therefore to identify a suitable selection rule and establish why that rule produces an optimal solution.

## 2. Fundamental Concepts

### 2.1 Greedy-choice property

The greedy-choice property states that an optimal solution exists that begins with the choice selected by the greedy rule.

This property provides the theoretical justification for making a locally optimal decision.

For example, in activity selection, choosing the activity with the earliest finishing time is a safe first decision. It leaves the largest possible remaining time interval for subsequent activities.

The property must be established for the particular problem. It cannot be assumed merely because a selection rule appears reasonable.

### 2.2 Optimal substructure

Optimal substructure means that an optimal solution to a problem contains optimal solutions to the relevant smaller subproblems.

After selecting an activity, the remaining problem is to select the maximum number of compatible activities from those beginning after the selected activity finishes.

The original problem is therefore reduced to a smaller problem of the same structure.

Optimal substructure is also present in many dynamic programming problems. Its existence alone does not establish that a greedy strategy is optimal.

### 2.3 Correctness intuition

A useful correctness argument for a greedy algorithm is the exchange argument.

Suppose an optimal solution begins with a decision different from the greedy choice.

If the first decision in the optimal solution can be replaced by the greedy choice without making the remaining solution infeasible or reducing its objective value, the replacement produces another optimal solution.

Repeating this reasoning establishes that an optimal solution can be constructed using the greedy decisions.

A second technique is the cut-and-stay-ahead argument. It establishes that after each selection, the greedy solution is at least as good as a competing solution according to a suitable measure.

### 2.4 Greedy strategy design

A systematic design process involves:

- Identifying the objective to maximize or minimize.
- Defining the available choices at each stage.
- Establishing feasibility constraints.
- Selecting a local decision rule.
- Determining how the decision changes the remaining problem.
- Proving the greedy-choice property.
- Establishing optimal substructure.
- Analyzing computational complexity.
- Testing boundary cases and constructing counterexamples.

The selection rule should be explicit, deterministic when possible, and supported by a correctness argument.

## 3. Four Important Distinctions

| Concept | Meaning | Role |
|---|---|---|
| Greedy-choice property | A locally optimal choice can begin an optimal solution | Justifies the decision rule |
| Optimal substructure | Optimal solutions contain optimal smaller solutions | Justifies problem reduction |
| Feasibility | A decision satisfies the problem constraints | Prevents invalid solutions |
| Correctness proof | Establishes that the complete algorithm is optimal | Validates the strategy |

A feasible greedy solution is not necessarily optimal. Similarly, a fast algorithm is not necessarily correct.

## 4. Activity Selection

<text></text>

The activity selection problem consists of activities with starting and finishing times.

The objective is to select the maximum number of mutually compatible activities.

Two activities are compatible when the earlier activity finishes before or at the starting time of the later activity.

### Greedy rule

Select the activity with the earliest finishing time among the available activities.

Then discard activities that overlap with the selected activity and repeat the process.

### Correctness argument

Consider an optimal solution whose first activity finishes at time `f`.

Let the greedy algorithm select an activity finishing at time `g`.

Because the greedy algorithm selects the earliest finishing activity:

`g <= f`

Replacing the first activity in the optimal solution with the greedy activity cannot invalidate the remaining activities. Every activity that was compatible with the original first activity remains compatible with the earlier-finishing greedy activity.

Therefore, an optimal solution exists that begins with the greedy choice.

The remaining compatible activities form a smaller activity selection problem.

This establishes the greedy-choice property and supports an inductive correctness proof.

### Complexity

Sorting requires `O(n log n)` time. Selecting compatible activities requires `O(n)` time.

Total time complexity is `O(n log n)`.

The Python, JavaScript, C++17, and Java 17 implementations use this strategy.

## 5. Fractional Knapsack

The fractional knapsack problem involves items with values and weights and a container with limited capacity.

Unlike the 0/1 knapsack problem, fractional knapsack permits taking part of an item.

The objective is to maximize the total value within the available capacity.

### Greedy rule

Calculate the value-to-weight ratio for each item:

`ratio = value / weight`

Sort items in descending ratio order.

Take as much as possible from the highest-ratio item before considering the next item.

If an entire item cannot fit, take the fraction that fills the remaining capacity.

### Correctness intuition

Suppose a proposed solution allocates capacity to a lower-value-density item while leaving some capacity allocated to a higher-value-density item.

Moving a small quantity of weight from the lower-density item to the higher-density item cannot decrease the total value.

Repeated exchanges produce an allocation ordered by descending value-to-weight ratio.

This proves the optimality of the greedy rule for fractional knapsack.

### Important limitation

The same strategy is not generally optimal for 0/1 knapsack because indivisible items cannot be exchanged in arbitrary fractions.

| Feature | Fractional knapsack | 0/1 knapsack |
|---|---|---|
| Partial items | Permitted | Not permitted |
| Greedy ratio rule | Optimal | Not generally optimal |
| Typical exact approach | Sorting | Dynamic programming or other optimization methods |
| Standard complexity | `O(n log n)` | `O(nW)` for capacity-based dynamic programming |

Here, `W` represents an integer capacity in the standard dynamic programming formulation.

## 6. Job Sequencing with Deadlines

Job sequencing considers jobs that each require one time slot, have a deadline, and provide a profit.

The objective is to maximize total profit while ensuring every selected job finishes before its deadline.

### Greedy rule

1. Sort jobs by decreasing profit.
2. Consider each job in that order.
3. Place it in the latest available time slot not exceeding its deadline.
4. Reject it if no feasible slot exists.

Placing a job in its latest feasible slot preserves earlier slots for jobs with tighter deadlines.

### Correctness intuition

For unit-time jobs with deadlines and independent nonnegative profits, feasible job subsets have the structure of a scheduling matroid.

Selecting the highest-profit job that preserves feasibility produces a maximum-weight feasible subset.

The latest-slot placement maintains feasibility while preserving earlier scheduling opportunities.

This justification depends on the unit-time job and deadline assumptions. It does not automatically extend to arbitrary processing times, precedence constraints, or resource-dependent jobs.

## 7. Coin Change: A Greedy Counterexample

Coin change illustrates why a greedy algorithm requires a correctness proof.

The objective is to represent an amount using the minimum number of coins.

### Example: A denomination system where greedy fails

Consider denominations:

`[1, 3, 4]`

The requested amount is:

`6`

The greedy algorithm selects the largest available denomination repeatedly:

| Decision | Selected coin | Remaining amount |
|---|---:|---:|
| 1 | 4 | 2 |
| 2 | 1 | 1 |
| 3 | 1 | 0 |

Greedy solution: `4 + 1 + 1`

Number of coins: 3.

An optimal solution is:

`3 + 3`

Number of coins: 2.

The greedy strategy is therefore not optimal for this denomination system.

### Dynamic programming comparison

The implementations also contain a dynamic programming solution.

Let `dp[x]` represent the minimum number of coins required to construct amount `x`.

The recurrence is:

`dp[x] = 1 + min(dp[x - c])`

for every denomination `c` satisfying `c <= x`.

The base case is:

`dp[0] = 0`

If no denomination can construct an amount, its state remains unreachable.

This provides an optimal reference against which the greedy solution can be evaluated.

Greedy coin change can be optimal for particular denomination systems, but the denomination structure must justify that conclusion.

## 8. Greedy Set Cover

Set cover provides another important application of greedy strategy design.

Given a universe of elements and a collection of candidate sets, the objective is to cover every element while minimizing total cost.

A useful greedy rule selects the candidate with the greatest ratio of newly covered elements to cost.

The JavaScript implementation uses:

`newly_covered_elements / candidate_cost`

After selecting a candidate, its elements are removed from the uncovered set.

The algorithm terminates when all elements are covered or reports failure when no remaining candidate can cover an uncovered element.

For weighted set cover, this strategy is an approximation algorithm rather than a guarantee of exact optimality.

Its value lies in providing a computationally efficient solution with a provable approximation bound under the standard assumptions.

## 9. Implementation Architecture

The five source files use different engineering approaches while implementing the same underlying principles.

| File | Main engineering perspective | Implemented mechanisms |
|---|---|---|
| Python | Algorithm simulation | Dataclasses, enums, functions, validation, assertions, dynamic programming |
| JavaScript | Event-driven execution | EventEmitter, Maps, Sets, strategy execution, audit history |
| C++17 | Algorithm engine | Structs, STL containers, sorting, exceptions, explicit state management |
| Java 17 | Enterprise architecture | Records, interfaces, generics, immutable results, service classes |
| PostgreSQL | Relational workflow | Tables, constraints, functions, procedures, triggers, views, transactions |

### Python implementation

The Python script uses dataclasses to represent activities, items, and jobs.

Independent functions implement the greedy algorithms.

The `GreedyTests` class checks:

- Compatible activity selection.
- Fractional knapsack value.
- Greedy coin change failure.
- Unrepresentable amounts.
- Zero-capacity behavior.
- Job sequencing.

The script also uses dynamic programming to compare greedy and optimal coin change results.

### JavaScript implementation

The JavaScript file models algorithm execution as an event-driven process.

`GreedyEngine` extends Node.js `EventEmitter` and records execution events.

The engine distinguishes successful executions from failed executions and exposes metrics through a reporting method.

The implementation also uses:

- Maps for execution metrics.
- Sets for set-cover operations.
- Immutable input objects.
- Promises and event-driven-compatible Node.js execution architecture.
- Explicit validation and failure handling.

The set-cover algorithm demonstrates a different greedy selection rule from the activity and knapsack algorithms.

### C++17 implementation

The C++ program organizes the algorithms into `GreedyGovernanceEngine`.

The engine manages:

- Activity selection.
- Fractional knapsack.
- Job sequencing.
- Greedy coin change.
- Dynamic programming coin change.
- Execution audit records.

STL algorithms perform sorting, while vectors maintain ordered selections and scheduling slots.

Exceptions handle invalid inputs and unsuccessful representations.

The implementation uses explicit data structures and deterministic selection rules.

### Java 17 implementation

The Java program separates domain models, strategies, services, and execution coordination.

Records represent immutable activities, items, jobs, allocations, and results.

The `GreedyStrategy` interface defines a common strategy contract.

`StrategyRegistry` provides strategy registration and duplicate-registration protection.

`GreedyService` contains the algorithm implementations.

`ExecutionCoordinator` manages execution states:

`CREATED → RUNNING → COMPLETED`

A failed execution transitions to `FAILED`.

The separation makes it possible to extend the service with additional strategy implementations without combining every algorithm into a single method.

### PostgreSQL implementation

The SQL script uses the `greedy_lab` schema.

Its relational model separates input data, decisions, allocations, and execution outcomes.

| Table group | Purpose |
|---|---|
| `strategy_executions` | Execution identity, strategy, status, and results |
| `activities` | Activity intervals |
| `activity_decisions` | Selection and rejection decisions |
| `knapsack_instances` | Capacity and aggregate allocation |
| `knapsack_items` | Item values and weights |
| `knapsack_allocations` | Fractional selections |
| `jobs` | Job deadlines and profits |
| `job_assignments` | Allocated time slots |
| `coin_denominations` | Available denominations |
| `coin_results` | Greedy and optimal comparison results |
| `coin_selections` | Individual denomination quantities |
| `execution_audit` | Execution event history |

Database constraints prevent invalid intervals, negative values, duplicate denominations, invalid fractions, and duplicate time-slot assignments.

Functions implement the main selection algorithms.

Triggers record activity insertions and enforce terminal execution-state restrictions.

Views provide structured reports without duplicating the underlying records.

The SQL implementation uses transactions to ensure that related operations can be committed or rolled back together.

## 10. Algorithm Complexity

Let:

- `n` represent the number of input activities, items, or jobs.
- `D` represent the maximum job deadline.
- `A` represent the requested coin amount.
- `k` represent the number of coin denominations.
- `u` represent the number of elements in a set-cover universe.

| Algorithm | Time complexity | Main space requirement |
|---|---|---|
| Activity selection | `O(n log n)` | `O(n)` |
| Fractional knapsack | `O(n log n)` | `O(n)` |
| Job sequencing with direct slot scanning | `O(n log n + nD)` | `O(D)` |
| Greedy coin change | `O(k log k + number of selected coins)` | `O(number of selected coins)` |
| Optimal coin change | `O(Ak)` | `O(A)` |
| Greedy set cover implementation | `O(u × total candidate coverage × selection iterations)` | Depends on the stored sets |

The direct job-sequencing implementations use deadline-based slot scanning. For large deadline ranges, a disjoint-set data structure can improve the process of locating the latest available slot.

The dynamic programming coin-change implementation is pseudo-polynomial because its complexity depends on the numerical amount rather than only the number of input denominations.

## 11. Failure Conditions and Edge Cases

Greedy implementations require explicit input validation.

| Condition | Expected behavior |
|---|---|
| Negative activity start time | Reject invalid activity |
| Finish time not greater than start time | Reject invalid activity |
| Negative knapsack capacity | Reject execution |
| Zero item weight | Reject item |
| Negative item value | Reject item |
| Negative coin amount | Reject request |
| Zero or negative denomination | Reject denomination |
| Unrepresentable coin amount | Report failure |
| Zero job deadline | Reject job |
| Negative job profit | Reject job |
| Uncoverable set-cover element | Report failure |
| Empty input collection | Return an empty feasible selection where appropriate |

Additional production considerations include input-size limits, integer overflow, floating-point precision, deterministic tie-breaking, execution logging, and transaction isolation.

For financial calculations, decimal arithmetic is preferable to binary floating-point arithmetic. The PostgreSQL implementation uses `NUMERIC` for monetary and allocation values.

The implementations are educational algorithm engines rather than distributed scheduling services. They do not provide concurrent job locking across independent application instances or persistent execution coordination outside the database transaction.

## 12. Greedy Algorithm Correctness Checklist

Before accepting a greedy solution, establish the following:

- [ ] The optimization objective is clearly defined.
- [ ] Feasibility constraints are explicit.
- [ ] The local selection rule is deterministic.
- [ ] The greedy-choice property is established.
- [ ] Optimal substructure is established.
- [ ] The remaining problem is correctly constructed.
- [ ] An exchange argument, induction, or another valid proof establishes correctness.
- [ ] Boundary conditions are handled.
- [ ] Counterexamples have been considered.
- [ ] Time and space complexity are justified.

The most important distinction is between a strategy that makes attractive local decisions and a strategy that can be mathematically justified as globally optimal. A greedy algorithm should be accepted as an optimal solution only when its assumptions and correctness argument support that claim.
