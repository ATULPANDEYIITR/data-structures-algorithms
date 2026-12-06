# Advanced Greedy Algorithms

## 1. Problem Domain

Greedy algorithms construct solutions through a sequence of locally optimal decisions. At each decision point, the algorithm selects the available option that appears most beneficial according to a defined selection rule.

The objective is to obtain an optimal solution without examining every possible combination.

The implementations cover five major optimization problems:

- Huffman coding for lossless data compression.
- Interval merging for consolidating overlapping time ranges.
- Activity selection for maximizing compatible activities.
- Resource allocation for maximizing value under capacity constraints.
- Deadline scheduling for maximizing the profit of completed jobs.

Each problem requires a different selection rule and has different assumptions about the input.

## 2. Greedy Algorithm Design

A greedy algorithm generally consists of four elements:

| Element | Purpose |
|---|---|
| Candidate set | Available decisions |
| Selection rule | Determines the next candidate |
| Feasibility condition | Checks whether a decision satisfies constraints |
| Objective function | Measures the quality of the solution |

The algorithm repeatedly selects a feasible candidate until no useful candidate remains.

### Greedy-choice property

A problem has the greedy-choice property when an optimal solution can be constructed by making an appropriate locally optimal choice at each stage.

### Optimal substructure

A problem has optimal substructure when an optimal solution contains optimal solutions to its relevant subproblems.

These properties help establish whether a greedy algorithm is appropriate.

A locally optimal decision does not automatically produce a globally optimal result. Each implementation therefore depends on a specific mathematical justification.

## 3. Huffman Coding

### 3.1 Concept

Huffman coding is a lossless compression technique that assigns variable-length binary codes to symbols.

Frequently occurring symbols receive shorter codes, while less frequent symbols receive longer codes.

The objective is to minimize the weighted average code length:

\[
L = \sum_{i=1}^{n} f_i l_i
\]

Where:

- \(f_i\) represents the frequency of symbol \(i\).
- \(l_i\) represents the length of its binary code.
- \(n\) represents the number of distinct symbols.

### 3.2 Algorithm

The Huffman algorithm uses a minimum-priority queue.

1. Calculate the frequency of every symbol.
2. Create one leaf node for each symbol.
3. Insert all nodes into a minimum-priority queue.
4. Remove the two nodes with the smallest frequencies.
5. Create a parent node with their combined frequency.
6. Insert the parent node into the queue.
7. Repeat until one root node remains.
8. Traverse the tree to assign binary codes.

The left edge represents `0`, and the right edge represents `1`.

### 3.3 Prefix-free property

A Huffman code is prefix-free. No complete symbol code is the prefix of another complete symbol code.

This property allows unambiguous decoding without explicit separators between symbols.

### 3.4 Implementation decisions

| Implementation | Main mechanism |
|---|---|
| Python | `heapq`, dictionaries, recursive tree traversal |
| JavaScript | Custom binary minimum heap and `Map` |
| C++17 | `priority_queue` and shared tree nodes |
| Java 17 | `PriorityQueue` and immutable tree nodes |
| PostgreSQL | Character frequency collection and reporting |

The application implementations construct the actual Huffman tree and encode and decode messages.

The database implementation stores symbol frequencies. It does not independently construct the complete Huffman bitstream.

### 3.5 Complexity

Let \(n\) represent the number of distinct symbols.

- Frequency calculation: \(O(m)\), where \(m\) is the input length.
- Tree construction: \(O(n\log n)\).
- Code generation: \(O(n)\).
- Encoding: \(O(m)\) dictionary lookups, excluding output length.
- Decoding: \(O(b)\), where \(b\) is the encoded bit length.

A single-symbol input is handled using a one-bit code.

## 4. Interval Merging

### 4.1 Concept

Interval merging combines overlapping or touching intervals into consolidated ranges.

For example:

| Original interval | |
|---|---|
| First | [1, 4] |
| Second | [2, 6] |
| Third | [8, 10] |
| Fourth | [10, 12] |

The merged result is:

| Consolidated interval |
|---|
| [1, 6] |
| [8, 12] |

This operation is useful in reservation systems, calendar processing, maintenance planning, and availability management.

### 4.2 Greedy strategy

1. Sort intervals by their starting positions.
2. Initialize the result with the first interval.
3. Compare each subsequent interval with the current result interval.
4. If the intervals overlap or touch, extend the ending position.
5. Otherwise, append a new interval.

Two intervals merge when:

\[
start_{current} \leq end_{previous}
\]

### 4.3 Complexity

- Sorting: \(O(n\log n)\).
- Merging: \(O(n)\).
- Total: \(O(n\log n)\).
- Additional storage: \(O(n)\).

The PostgreSQL implementation uses a window function with a running maximum of preceding interval endpoints. This handles nested intervals correctly, including cases where comparing only with the immediately preceding interval would produce an incorrect result.

## 5. Activity Selection

### 5.1 Concept

Activity selection determines the maximum number of mutually compatible activities that can be performed by a single resource.

Each activity has:

- A starting time.
- An ending time.

Two activities are compatible when the next activity begins at or after the previous activity finishes.

\[
start_{next} \geq end_{previous}
\]

### 5.2 Greedy strategy

The optimal strategy for the unweighted activity-selection problem is to select the activity with the earliest finishing time.

Procedure:

1. Sort activities by ending time.
2. Select the first activity.
3. Examine subsequent activities.
4. Accept an activity when its starting time is not earlier than the ending time of the previously selected activity.
5. Continue until all activities have been examined.

### 5.3 Complexity

- Sorting: \(O(n\log n)\).
- Selection: \(O(n)\).
- Total: \(O(n\log n)\).

The implementation maximizes the number of compatible activities, not their combined financial value.

Weighted interval scheduling is a different problem and generally requires dynamic programming rather than this simple greedy strategy.

## 6. Resource Allocation

### 6.1 Concept

Resource allocation distributes a limited capacity among competing resources.

Each resource has:

- An available capacity.
- An associated total value.
- A value density.

Value density is calculated as:

\[
D_i = \frac{V_i}{C_i}
\]

Where:

- \(V_i\) is the total resource value.
- \(C_i\) is its available capacity.
- \(D_i\) is value per capacity unit.

### 6.2 Fractional knapsack

The fractional knapsack algorithm allows resources to be allocated partially.

The selection rule is to prioritize the highest value density.

The optimization objective is:

\[
\max \sum_{i=1}^{n} x_i V_i
\]

Subject to:

\[
\sum_{i=1}^{n} x_i C_i \leq W
\]

\[
0 \leq x_i \leq 1
\]

Where \(W\) represents the available total capacity.

### 6.3 Example

| Resource | Capacity | Total value | Density |
|---|---:|---:|---:|
| CPU | 10 | 60 | 6 |
| RAM | 20 | 100 | 5 |
| DISK | 30 | 120 | 4 |

Available capacity: 50 units.

The allocation algorithm selects CPU, RAM, and 20 units of DISK.

The resulting value is:

\[
60 + 100 + 20(4) = 240
\]

### 6.4 Important distinction

Fractional allocation is not equivalent to 0/1 knapsack.

| Fractional knapsack | 0/1 knapsack |
|---|---|
| Partial allocation permitted | Entire item accepted or rejected |
| Greedy density ordering is optimal | Greedy density ordering is not generally optimal |
| Efficient sorting-based solution | Commonly solved using dynamic programming |

The implementation explicitly models divisible resources.

In practical infrastructure planning, some resources are indivisible. A server, database instance, or physical machine cannot necessarily be allocated as a fraction. Such problems require a different optimization model.

### 6.5 Complexity

- Sorting: \(O(n\log n)\).
- Allocation: \(O(n)\).
- Total: \(O(n\log n)\).

## 7. Deadline-Based Job Scheduling

### 7.1 Concept

Job scheduling selects independent jobs to maximize total profit.

Each job has:

- A unique identifier.
- A deadline.
- A profit.
- A unit execution duration.

Only one job can occupy a particular time slot.

A job must be scheduled in a slot that does not exceed its deadline.

### 7.2 Greedy strategy

The algorithm prioritizes jobs with the highest profit.

For each job:

1. Sort jobs by descending profit.
2. Identify the latest available slot before its deadline.
3. Assign the job to that slot.
4. Reject the job if no feasible slot remains.

Assigning a job to the latest available slot preserves earlier slots for jobs with tighter deadlines.

### 7.3 Disjoint-set optimization

The Python, C++, and Java implementations use a disjoint-set structure to locate available slots efficiently.

The `find` operation identifies the latest remaining available slot.

After occupying a slot, the structure redirects that slot to its preceding available slot.

This avoids repeatedly searching occupied positions.

### 7.4 Complexity

With disjoint-set path compression:

- Sorting: \(O(n\log n)\).
- Slot discovery: approximately \(O(n\alpha(n))\).
- Total: \(O(n\log n)\).

Here, \(\alpha(n)\) is the inverse Ackermann function, which grows extremely slowly.

The PostgreSQL implementation uses a simpler occupied-slot search. Its worst-case scheduling work can be \(O(n^2)\).

### 7.5 Limitations

This implementation assumes:

- Every job requires exactly one time unit.
- Jobs are independent.
- Jobs cannot be interrupted.
- There is one execution resource.
- Profit is independent of execution order.

Multi-resource scheduling, variable-duration jobs, precedence constraints, and machine-dependent execution times require more advanced optimization techniques.

## 8. Implementation Architecture

The five source implementations have different engineering responsibilities.

| Language | Main engineering approach |
|---|---|
| Python | Algorithm simulation and executable validation |
| JavaScript | Event-driven optimization coordination |
| C++17 | Efficient algorithm and data-structure implementation |
| Java 17 | Enterprise-oriented domain services and policies |
| PostgreSQL | Persistent optimization data and relational reporting |

### Python

The Python implementation uses:

- `dataclasses` for structured domain objects.
- `Enum`-compatible domain modeling where appropriate.
- Dictionaries and lists for algorithm state.
- `heapq` for Huffman tree construction.
- A disjoint-set structure for job scheduling.
- Exceptions for invalid inputs.
- Assertions for functional testing.

The `GreedyEngine` class provides a common interface for executing the algorithms.

### JavaScript

The JavaScript implementation uses:

- `Map` for frequency and result storage.
- `Set` for duplicate detection.
- A custom minimum heap.
- `EventEmitter` for execution events.
- Promises and asynchronous execution.
- UUIDs for execution identification.
- Atomic file replacement for exported reports.

The coordinator distinguishes between operation initiation, successful completion, and failure.

An asynchronous wrapper does not make a CPU-intensive algorithm execute in parallel. Large workloads may require worker threads or a separate execution service.

### C++17

The C++ implementation emphasizes data structures and memory management.

Its principal components include:

- `priority_queue` for Huffman construction.
- `shared_ptr` for Huffman tree ownership.
- STL sorting algorithms.
- `unordered_map` for frequency and code lookup.
- `vector` for interval and scheduling state.
- Disjoint-set path compression.
- Exceptions for invalid input and execution failures.

The use of standard-library containers avoids external dependencies.

### Java 17

The Java implementation uses explicit service boundaries.

| Component | Responsibility |
|---|---|
| `IntervalService` | Interval consolidation and activity selection |
| `ResourceAllocationService` | Capacity allocation |
| `JobSchedulingService` | Deadline scheduling |
| `HuffmanService` | Prefix-code construction |
| `EnterpriseOptimizationService` | Coordinates the optimization operations |

Records represent immutable domain data.

The `GreedyPolicy` interface separates resource-ranking decisions from allocation mechanics.

This makes alternative ranking policies possible without changing the allocation service.

The implementation also distinguishes accepted, partially accepted, and rejected resources.

### PostgreSQL

The database implementation defines a relational schema named `greedy_lab`.

Its primary entities are:

| Table | Responsibility |
|---|---|
| `optimization_runs` | Execution state and objective values |
| `huffman_symbols` | Character frequencies and codes |
| `intervals` | Original time intervals |
| `merged_intervals` | Consolidated intervals |
| `resources` | Resource capacity and value |
| `resource_allocations` | Allocation outcomes |
| `jobs` | Job requirements and profits |
| `job_schedule` | Scheduling decisions |

Primary keys identify records, foreign keys maintain relationships, and check constraints reject invalid values.

Indexes support common filtering and sorting operations.

The database also includes functions, a stored procedure, a state-validation trigger, and reporting views.

## 9. Optimization Workflow

The general processing architecture is:

    Input Data
        |
        v
    Input Validation
        |
        v
    Problem Classification
        |
        v
    Candidate Ordering
        |
        v
    Greedy Selection
        |
        v
    Feasibility Validation
        |
        v
    State Update
        |
        v
    Objective Calculation
        |
        v
    Result Reporting

Each algorithm uses a different candidate-ordering rule.

| Problem | Greedy selection rule |
|---|---|
| Huffman coding | Lowest frequency |
| Interval merging | Earliest starting position |
| Activity selection | Earliest finishing position |
| Fractional resource allocation | Highest value density |
| Job scheduling | Highest profit |

## 10. Algorithm Comparison

| Algorithm | Time complexity | Principal data structure |
|---|---|---|
| Huffman coding | \(O(m+n\log n)\) | Minimum heap |
| Interval merging | \(O(n\log n)\) | Sorted array |
| Activity selection | \(O(n\log n)\) | Sorted array |
| Fractional allocation | \(O(n\log n)\) | Sorted resources |
| Job scheduling | \(O(n\log n)\) with disjoint set | Disjoint-set structure |

For Huffman coding, \(m\) is the input length and \(n\) is the number of distinct symbols.

For the other algorithms, \(n\) represents the number of intervals, activities, resources, or jobs.

## 11. Validation and Failure Handling

The implementations validate important domain constraints.

| Failure condition | Expected behavior |
|---|---|
| Empty Huffman input | Reject input |
| Unknown encoded character | Reject encoding |
| Invalid binary sequence | Reject decoding |
| Incomplete Huffman sequence | Reject decoding |
| Reversed interval boundaries | Reject interval |
| Negative capacity | Reject allocation |
| Zero resource capacity | Reject resource |
| Duplicate resource identifiers | Reject allocation |
| Invalid job deadline | Reject job |
| Duplicate job identifiers | Reject scheduling |
| No available scheduling slot | Mark job unscheduled |

The PostgreSQL schema uses constraints to enforce data integrity independently of application validation.

The database trigger also prevents completed optimization runs from being moved back into an earlier execution state.

## 12. Testing Strategy

The source implementations include executable test cases for the principal algorithms.

Testing covers:

- Huffman encoding and decoding round trips.
- Single-character Huffman input.
- Overlapping and nested interval behavior.
- Touching interval boundaries.
- Compatible activity selection.
- Resource capacity limits.
- Partial resource allocation.
- Duplicate identifiers.
- Deadline conflicts.
- Unscheduled jobs.
- Invalid numerical values.

The Huffman round-trip property is:

\[
Decode(Encode(S)) = S
\]

The allocation feasibility property is:

\[
\sum_i AllocatedCapacity_i \leq W
\]

The job scheduling feasibility property requires:

\[
1 \leq Slot_i \leq Deadline_i
\]

No two accepted jobs may occupy the same slot.

## 13. Security and Operational Considerations

Optimization systems can influence financial, infrastructure, and operational decisions.

The following controls are important:

- Validate all incoming numerical values.
- Reject non-finite capacities and values.
- Enforce database constraints.
- Use parameterized database operations when integrating application inputs.
- Apply appropriate database roles and permissions.
- Restrict modification of completed execution records.
- Record execution status and timestamps.
- Protect exported reports with appropriate file permissions.
- Avoid exposing confidential resource and scheduling information in logs.
- Use transactions when multiple related database records must change together.

For production workloads, resource allocation should also account for resource compatibility, minimum allocation units, reservation policies, and operational constraints.

## 14. Limitations and Algorithm Selection

Greedy optimization is appropriate when the problem has a valid greedy-choice property and the implementation satisfies its assumptions.

It should not be selected solely because it is computationally efficient.

| Problem variation | More suitable approach |
|---|---|
| Weighted interval scheduling | Dynamic programming |
| 0/1 knapsack | Dynamic programming or approximation |
| General precedence-constrained scheduling | Scheduling optimization methods |
| Multiple execution machines | Multi-machine scheduling |
| Indivisible resource allocation | Integer optimization or approximation |
| Complex constrained allocation | Linear or integer programming |

The distinction between a mathematically optimal greedy algorithm and a heuristic greedy algorithm is important.

Huffman coding, unweighted activity selection, and fractional knapsack have established greedy optimality results under their defined assumptions.

Other greedy approaches may provide useful approximations but require separate analysis before their results can be treated as globally optimal.
