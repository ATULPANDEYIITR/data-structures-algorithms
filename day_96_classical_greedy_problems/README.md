# Classical Greedy Problems

## 1. Problem Domain

Greedy algorithms construct a solution through a sequence of locally optimal decisions. At each stage, the algorithm selects an available option according to a defined criterion and updates the remaining problem.

The method is efficient when the problem has a suitable greedy-choice property and optimal substructure. A locally optimal choice is not automatically globally optimal. Each algorithm therefore requires a problem-specific justification.

This implementation covers five classical scheduling and optimization problems:

| Problem | Objective | Greedy decision |
|---|---|---|
| Activity Selection | Maximize compatible activities | Select earliest finishing activity |
| Fractional Knapsack | Maximize total value within capacity | Select highest value-to-weight ratio |
| Job Sequencing | Maximize profit before deadlines | Schedule highest-profit job in latest available slot |
| Interval Scheduling | Maximize compatible intervals | Select earliest finishing interval |
| Minimum Platforms | Minimize simultaneous resource requirements | Process arrival and departure events chronologically |

## 2. Activity Selection

### Problem definition

A collection of activities is represented by start and finish times.

Each activity occupies an interval:

`[start, finish)`

The objective is to select the maximum number of activities without overlapping.

Two activities are compatible when:

`next_activity.start >= previous_activity.finish`

The half-open interval convention permits one activity to begin exactly when another finishes.

### Greedy mechanism

The algorithm selects the activity with the earliest finishing time.

Its procedure is:

1. Sort activities by increasing finish time.
2. Examine activities in sorted order.
3. Select the first compatible activity.
4. Update the finish time of the last selected activity.
5. Continue until all activities have been examined.

The earliest finishing activity leaves the greatest possible remaining time for subsequent activities.

### Correctness principle

An optimal solution can be transformed to include an activity that finishes earliest without reducing the number of selected activities.

Replacing the first activity of an optimal schedule with the earliest finishing activity cannot make subsequent activities incompatible.

Repeating this argument establishes the greedy choice property.

### Implementation decisions

- Python uses immutable activity records.
- JavaScript uses validated objects.
- C++17 uses structures and sorting algorithms.
- Java uses immutable records.
- PostgreSQL uses an ordered cursor-based function.

All implementations use deterministic secondary sorting by start time and identifier.

### Complexity

| Operation | Complexity |
|---|---|
| Sorting | O(n log n) |
| Selection | O(n) |
| Total time | O(n log n) |
| Additional algorithmic space | O(n) for sorted copies and results |

## 3. Fractional Knapsack

### Problem definition

A knapsack has a maximum capacity W.

Each item has:

- Weight: w
- Value: v

Unlike the 0/1 knapsack problem, fractional knapsack permits partial item selection.

The objective is to maximize:

`Total Value = Σ(fraction × item value)`

Subject to:

`Σ(fraction × item weight) <= W`

Every fraction must satisfy:

`0 <= fraction <= 1`

### Greedy mechanism

Calculate each item's value density:

`Ratio = Value / Weight`

Sort items by decreasing ratio.

For each item:

- Take the complete item if sufficient capacity remains.
- Otherwise, take the fraction that fills the remaining capacity.
- Stop when capacity is exhausted.

For example:

| Item | Weight | Value | Ratio |
|---|---:|---:|---:|
| I1 | 10 | 60 | 6 |
| I2 | 20 | 100 | 5 |
| I3 | 30 | 120 | 4 |

For capacity 50:

| Item | Fraction | Weight taken | Value obtained |
|---|---:|---:|---:|
| I1 | 1.00 | 10 | 60 |
| I2 | 1.00 | 20 | 100 |
| I3 | 0.67 | 20 | 80 |
| Total | | 50 | 240 |

The maximum value is 240.

### Correctness principle

For divisible items, selecting an available unit of weight with the greatest value density produces the greatest possible marginal value.

An optimal solution cannot prefer a lower-density portion while leaving an available higher-density portion unused.

This exchange argument establishes the optimality of the ratio-based strategy.

### Important distinction

Fractional knapsack is not equivalent to 0/1 knapsack.

In 0/1 knapsack, each item must be selected completely or rejected. Sorting by value-to-weight ratio does not generally produce an optimal 0/1 solution.

### Implementation decisions

The implementations calculate ratios during sorting and maintain:

- Remaining capacity
- Selected fractions
- Allocated weight
- Allocated value
- Total value

Inputs reject non-positive weights, negative values, and negative capacities.

Floating-point arithmetic can introduce rounding errors. Financial or inventory applications should use suitable decimal arithmetic and explicit precision rules.

### Complexity

| Operation | Complexity |
|---|---|
| Ratio calculation | O(n) |
| Sorting | O(n log n) |
| Allocation | O(n) |
| Total time | O(n log n) |

## 4. Job Sequencing with Deadlines

### Problem definition

A collection of jobs is given. Every job has:

- A deadline
- A profit
- A processing duration of exactly one time slot

A job earns its profit only when completed no later than its deadline.

The objective is to maximize total scheduled profit.

The implementation assumes that all jobs are available at the beginning and that one machine processes at most one job per slot.

### Greedy mechanism

The algorithm sorts jobs by decreasing profit.

For each job, it attempts to allocate the latest available slot not exceeding its deadline.

The latest-slot decision preserves earlier slots for jobs with tighter deadlines.

Consider:

| Job | Deadline | Profit |
|---|---:|---:|
| J1 | 2 | 100 |
| J2 | 1 | 19 |
| J3 | 2 | 27 |
| J4 | 1 | 25 |
| J5 | 3 | 15 |

A valid optimal schedule is:

| Slot | Job | Profit |
|---|---|---:|
| 1 | J3 | 27 |
| 2 | J1 | 100 |
| 3 | J5 | 15 |
| Total | | 142 |

### Disjoint Set Union optimization

A straightforward implementation scans backward from each job's deadline until it finds an empty slot.

That approach can require O(nD) time, where D is the maximum deadline.

The implementations use Disjoint Set Union (DSU) to find the latest available slot efficiently.

Each slot initially represents itself.

When slot k becomes occupied, its parent points to the representative of slot k-1.

The `find` operation identifies the latest remaining free slot. Path compression reduces repeated traversal.

The maximum useful deadline is limited to the number of jobs because no schedule can contain more jobs than the input collection.

### Complexity

| Operation | Complexity |
|---|---|
| Job sorting | O(n log n) |
| DSU operations | O(n α(n)) |
| Total | O(n log n + n α(n)) |
| DSU space | O(n) |

Here, α(n) is the inverse Ackermann function, which grows extremely slowly.

### Limitations

This implementation addresses unit-duration jobs.

It does not directly solve scheduling problems involving:

- Different processing durations
- Multiple machines
- Release times
- Precedence constraints
- Arbitrary job dependencies

Those variations require different scheduling models.

## 5. Interval Scheduling

### Problem definition

Interval scheduling selects a maximum-cardinality collection of mutually compatible intervals.

Each interval has a start and finish time.

The compatibility condition is:

`next.start >= previous.finish`

The algorithm maximizes the number of selected intervals rather than the total duration or financial value of selected intervals.

### Greedy mechanism

The algorithm sorts intervals by finishing time and repeatedly selects the earliest finishing compatible interval.

This is the same mathematical greedy strategy as activity selection.

The two names describe closely related problem formulations:

| Activity Selection | Interval Scheduling |
|---|---|
| Activities represent tasks or events | Intervals represent occupied time ranges |
| Select compatible activities | Select compatible intervals |
| Maximize selected activity count | Maximize selected interval count |
| Earliest finish time | Earliest finish time |

The implementations reuse the same selection mechanism rather than introducing an unnecessary second algorithm.

### Example

Given:

| Interval | Start | Finish |
|---|---:|---:|
| X1 | 1 | 4 |
| X2 | 3 | 5 |
| X3 | 5 | 7 |
| X4 | 6 | 9 |
| X5 | 8 | 10 |

The selected intervals are X1, X3, and X5.

They are compatible and produce a maximum-cardinality schedule.

### Complexity

- Sorting: O(n log n)
- Selection: O(n)
- Total: O(n log n)

### Weighted interval scheduling distinction

If intervals have different values and the objective is to maximize total value instead of interval count, earliest finishing time alone is insufficient.

Weighted interval scheduling generally uses dynamic programming with a recurrence based on the previous compatible interval.

The current implementation intentionally solves the unweighted maximum-cardinality problem.

## 6. Minimum Railway Platforms

### Problem definition

A railway station has trains arriving and departing at different times.

A platform remains occupied while a train is present.

The objective is to calculate the minimum number of platforms required to accommodate every train without simultaneous platform conflicts.

This is an interval-overlap problem.

### Event-based greedy mechanism

Every train produces two events:

- Arrival: +1 occupied platform
- Departure: -1 occupied platform

Events are sorted chronologically.

At equal timestamps, arrivals are processed before departures.

This convention means that a platform is not considered available for another arriving train at the exact departure instant.

The running occupancy is:

`Current Occupancy = Previous Occupancy + Event Change`

The maximum observed occupancy is the minimum platform requirement.

### Example

| Train | Arrival | Departure |
|---|---|---|
| T1 | 09:00 | 09:40 |
| T2 | 09:10 | 12:00 |
| T3 | 09:50 | 11:20 |
| T4 | 11:00 | 11:30 |

The maximum simultaneous occupancy is three trains.

Therefore, three platforms are required.

### Overnight journeys

The implementations normalize a departure time earlier than arrival by adding 24 hours to the departure value.

For example:

- Arrival: 23:00
- Departure: 01:00
- Normalized departure: 25:00

This supports overnight intervals in the event-sorting model.

The current model assumes each journey occupies a continuous interval shorter than 24 hours. It does not model train dates across multiple calendar days.

### Complexity

For n trains:

- Generate events: O(n)
- Sort 2n events: O(n log n)
- Calculate occupancy: O(n)
- Total: O(n log n)
- Event storage: O(n)

## 7. Relationship Between the Five Problems

Although all five problems use greedy decisions, their objectives and state representations differ.

| Problem | Decision variable | State maintained | Optimality basis |
|---|---|---|---|
| Activity Selection | Select or reject activity | Last finishing time | Earliest-finish exchange argument |
| Fractional Knapsack | Select item fraction | Remaining capacity | Value-density exchange argument |
| Job Sequencing | Assign job to slot | Available time slots | Profit ordering and deadline feasibility |
| Interval Scheduling | Select or reject interval | Last finishing time | Earliest-finish exchange argument |
| Minimum Platforms | Process an event | Current occupancy | Maximum simultaneous interval overlap |

The distinction is important because a greedy strategy must be justified against the objective and constraints of its particular problem.

## 8. Implementation Architecture

The five source files use different engineering approaches.

| Language | Main design |
|---|---|
| Python | Immutable dataclasses, enums, functions, exceptions, and assertions |
| JavaScript | Object validation, event-driven orchestration, Promises, Maps, and Sets |
| C++17 | Domain structures, STL algorithms, DSU, and exception-based validation |
| Java 17 | Records, interfaces, generic execution results, immutable collections, and service classes |
| PostgreSQL | Relational tables, constraints, indexes, functions, triggers, views, and transactions |

### Python implementation

The Python program models each input as an immutable dataclass.

`GreedyEngine` provides a common execution interface for the algorithms.

`run_tests()` checks expected outcomes, invalid inputs, duplicate identifiers, and empty datasets.

The implementation uses only the standard library.

### JavaScript implementation

The JavaScript implementation introduces an event-driven execution service.

`GreedyScheduler` extends Node.js `EventEmitter`.

It publishes three events:

| Event | Meaning |
|---|---|
| started | An algorithm execution has begun |
| completed | An execution returned a result |
| failed | An execution encountered an error |

Promises provide asynchronous orchestration while the underlying algorithms remain deterministic synchronous computations.

The execution service prevents overlapping executions within one scheduler instance.

This is an in-process coordination mechanism, not a distributed locking system.

### C++17 implementation

The C++ implementation separates the algorithms into domain-specific classes:

- `ActivitySelector`
- `FractionalKnapsack`
- `JobSequencer`
- `IntervalScheduler`
- `PlatformAllocator`

`DisjointSet` is an independent data structure used by job sequencing.

The design uses STL sorting, vectors, hash sets, and numeric utilities.

Exceptions provide consistent failure handling.

### Java 17 implementation

The Java implementation uses records for immutable domain objects.

`AlgorithmService` provides a common execution boundary.

`ExecutionResult` separates:

- Successful execution
- Rejected input
- Unexpected execution failure

`DisjointSet` manages available job slots.

The service architecture allows scheduling algorithms to be integrated into larger enterprise applications without coupling their core calculations to presentation or storage.

### PostgreSQL implementation

The database uses the `greedy_lab` schema.

Its relational model contains:

| Table | Purpose |
|---|---|
| activities | Activity intervals |
| knapsack_items | Item weights and values |
| jobs | Deadlines and profits |
| train_schedules | Train arrival and departure times |
| algorithm_runs | Execution tracking |
| activity_results | Selected activities |
| knapsack_results | Selected item fractions |
| job_results | Job-to-slot assignments |
| platform_results | Platform requirements |

Primary keys identify individual records.

Foreign keys preserve relationships between algorithm executions and their results.

Unique constraints prevent duplicate assignments within an execution.

Check constraints reject invalid numerical values.

Indexes support frequent sorting and filtering operations.

The execution-state trigger prevents completed and failed executions from being reopened.

The knapsack validation trigger checks whether stored allocation values correspond to the original item fractions.

## 9. Data Integrity and Failure Handling

The implementations validate inputs before performing optimization.

| Failure condition | Expected behavior |
|---|---|
| Duplicate identifiers | Reject input |
| Empty activity identifier | Reject input |
| Negative activity start | Reject input |
| Finish time not after start | Reject input |
| Zero or negative item weight | Reject input |
| Negative item value | Reject input |
| Negative capacity | Reject input |
| Non-positive job deadline | Reject input |
| Negative job profit | Reject input |
| Invalid train time | Reject input |
| Equal arrival and departure | Reject input |
| Empty collection | Return an empty or zero-valued result |

The implementations also use deterministic tie-breaking to improve reproducibility.

For production applications, validation should occur at both the application and persistence boundaries.

Database constraints protect stored data even when records are inserted by another application.

## 10. Performance and Memory Considerations

Sorting is the dominant operation in four of the five algorithms.

The job-sequencing implementation uses DSU to avoid repeatedly scanning occupied time slots.

The platform algorithm stores two events per train, resulting in linear event storage.

For large datasets, the following design considerations apply:

- Avoid sorting the same dataset repeatedly.
- Use database indexes for frequently accessed ordering columns.
- Limit the scheduling horizon when deadlines are excessively large.
- Use decimal arithmetic when financial precision is important.
- Avoid materializing unnecessary intermediate records.
- Keep execution results separate from original input data.
- Record execution status and failures for operational traceability.

The PostgreSQL implementation stores result records independently from source records, allowing multiple algorithm executions to be compared without overwriting the original data.

## 11. Security and Operational Considerations

These algorithms primarily perform computation, but their integration into enterprise systems requires appropriate controls.

Important controls include:

- Validate all externally supplied numeric values.
- Apply database permissions according to application roles.
- Use parameterized database statements.
- Prevent unauthorized modification of source records.
- Restrict execution-result modification.
- Maintain audit information for algorithm executions.
- Apply resource limits to excessively large input collections.
- Avoid accepting unbounded deadlines or capacities.
- Use transactions when persisting execution results.

The PostgreSQL schema demonstrates integrity controls but does not implement a complete application authentication or authorization system.

## 12. Practical Applications

| Algorithm | Application |
|---|---|
| Activity Selection | Meeting-room allocation and task selection |
| Fractional Knapsack | Divisible resource allocation and cargo loading |
| Job Sequencing | Unit-duration production and task scheduling |
| Interval Scheduling | Reservation systems and appointment planning |
| Minimum Platforms | Railway stations, shared equipment, and concurrent resource planning |

The mathematical model must match the real operating conditions.

For example, railway platform allocation based only on arrival and departure times does not account for platform compatibility, track layout, train priorities, maintenance windows, or operational safety restrictions.

Likewise, fractional knapsack is appropriate only when resources can genuinely be divided.

## 13. Execution and Verification

### Python

Requires Python 3.10 or later.

Run the program using `python greedy_algorithms.py`.

The program executes all five algorithms and runs its assertions.

### JavaScript

Requires Node.js 18 or later.

Run the file using `node greedy_algorithms.js`.

The execution service publishes lifecycle events and the validation routine checks expected algorithm results.

### C++17

Compile using a C++17-compatible compiler.

The program uses standard-library facilities and requires no external libraries.

The executable runs the scheduling examples and assertion-based tests.

### Java 17

Save the source as `GreedyAlgorithms.java`.

Compile and execute with Java 17.

Enable assertions using the `-ea` runtime option to execute the assertions in `runTests()`.

### PostgreSQL

Execute the SQL script against a PostgreSQL 14 or later database.

The script creates the schema, tables, indexes, functions, triggers, sample records, and reports.

The script uses a transaction for schema initialization and demonstration operations.

## 14. Comparative Algorithm Analysis

| Algorithm | Time complexity | Auxiliary space | Greedy optimality |
|---|---|---|---|
| Activity Selection | O(n log n) | O(n) | Yes, for maximum-cardinality compatible activities |
| Fractional Knapsack | O(n log n) | O(n) | Yes, for divisible items |
| Job Sequencing | O(n log n + n α(n)) | O(n) | Yes, for unit-duration jobs with deadlines and non-negative profits |
| Interval Scheduling | O(n log n) | O(n) | Yes, for unweighted maximum-cardinality scheduling |
| Minimum Platforms | O(n log n) | O(n) | Yes, for maximum simultaneous interval occupancy |

These complexities describe the implementations in the source files. Actual execution time also depends on input size, sorting behavior, memory allocation, and the underlying runtime or database engine.

## 15. Technical Learning Outcomes

The implementations demonstrate five distinct greedy optimization patterns:

- Earliest finishing time for selecting compatible intervals.
- Maximum marginal value per unit of capacity for divisible resources.
- Profit ordering with efficient deadline-slot allocation.
- Reuse of interval-selection logic across equivalent scheduling formulations.
- Chronological event processing for concurrent resource allocation.

They also demonstrate how the same mathematical problem can be represented using different data structures, execution models, and persistence mechanisms while preserving its underlying optimization objective.
