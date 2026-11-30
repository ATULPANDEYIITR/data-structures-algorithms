# Kruskal's Algorithm: Minimum Spanning Tree

## 1. Project Overview

This project implements Kruskal's algorithm for constructing a Minimum Spanning Tree (MST) in a weighted, undirected graph.

The implementations demonstrate five complementary engineering perspectives:

- Python: graph simulation, algorithm execution, validation, and performance measurement.
- JavaScript: asynchronous execution, event-driven processing, and network planning.
- C++17: efficient graph processing and independent result verification.
- Java 17: enterprise-oriented domain modeling, immutable results, and service policies.
- PostgreSQL: relational graph storage, transactional execution, and persistent reporting.

The central problem is to connect all vertices using the minimum possible total edge weight without creating cycles.

## 2. Graph Theory Fundamentals

### 2.1 Weighted undirected graph

A weighted undirected graph is represented as:

`G = (V, E, W)`

Where:

| Symbol | Meaning |
|---|---|
| G | Graph |
| V | Set of vertices |
| E | Set of edges |
| W | Edge-weight function |
| u, v | Vertices connected by an edge |
| w(u, v) | Weight associated with an edge |

An edge connects two vertices and has an associated numerical cost.

For example:

`A --4-- B`

This represents an undirected connection between A and B with weight 4.

Undirected means that the connection can be traversed in either direction.

### 2.2 Spanning tree

A spanning tree is a connected, acyclic subgraph containing every vertex of the original connected graph.

For a graph containing V vertices, a spanning tree always contains:

`V - 1 edges`

Its important properties are:

- Every vertex belongs to the tree.
- Every vertex is reachable from every other vertex.
- No cycle exists.
- Removing any selected edge disconnects the tree.

### 2.3 Minimum spanning tree

A Minimum Spanning Tree is a spanning tree with the smallest possible sum of edge weights.

The optimization objective is:

`Minimize Σ w(e), for every selected edge e`

Subject to:

- All vertices are connected.
- No cycles are present.
- Exactly V - 1 edges are selected.

An MST minimizes total connection cost. It does not necessarily minimize the distance between every individual pair of vertices.

### 2.4 Minimum spanning forest

If a graph is disconnected, a spanning tree containing all vertices cannot exist.

Kruskal's algorithm can still construct a Minimum Spanning Forest.

A minimum spanning forest contains one minimum spanning tree for each connected component.

Its edge-count relationship is:

`Selected edges = V - C`

Where C represents the number of connected components.

## 3. Kruskal's Algorithm

### 3.1 Fundamental principle

Kruskal's algorithm is a greedy algorithm.

It repeatedly considers the cheapest available edge and accepts that edge only when it connects two different connected components.

The algorithm does not attempt to construct the complete tree in one operation.

Instead, it builds a collection of smaller trees that gradually become a single spanning tree when the original graph is connected.

### 3.2 Algorithm workflow

The execution process is:

1. Initialize every vertex as an independent component.
2. Sort all edges in ascending order of weight.
3. Select the next minimum-weight edge.
4. Find the components containing its endpoints.
5. If the endpoints belong to different components, accept the edge.
6. Merge the two components.
7. If the endpoints already belong to the same component, reject the edge.
8. Continue until V - 1 edges have been selected or all edges have been examined.

### 3.3 Plain-text execution diagram

Graph input

    |
    v
Extract vertices and weighted edges
    |
    v
Sort edges by ascending weight
    |
    v
Initialize Disjoint Set Union
    |
    v
Read next minimum-weight edge
    |
    v
Find both endpoint roots
    |
    +---- Same root? ---- Yes ----> Reject edge
    |                                  |
    No                                 |
    |                                  |
    v                                  |
Accept edge                            |
    |                                  |
    v                                  |
Merge components                       |
    |                                  |
    +----------------------------------+
    |
    v
V - 1 edges selected?
    |
    +---- Yes ----> MST completed
    |
    No
    |
    v
More edges available?
    |
    +---- Yes ----> Process next edge
    |
    No
    |
    v
Return minimum spanning forest

## 4. Edge Sorting

Sorting determines the order in which candidate connections are evaluated.

Consider the following edges:

| Edge | Weight |
|---|---:|
| A-B | 4 |
| A-C | 4 |
| B-C | 2 |
| B-D | 5 |
| C-D | 8 |
| C-E | 10 |
| D-E | 2 |
| D-F | 6 |
| E-F | 3 |

After ascending sorting:

| Order | Edge | Weight |
|---:|---|---:|
| 1 | B-C | 2 |
| 2 | D-E | 2 |
| 3 | E-F | 3 |
| 4 | A-B | 4 |
| 5 | A-C | 4 |
| 6 | B-D | 5 |
| 7 | D-F | 6 |
| 8 | C-D | 8 |
| 9 | C-E | 10 |

The implementation uses deterministic tie-breaking for equal weights.

This makes the execution output reproducible, although multiple valid MSTs can exist when edge weights are equal.

Sorting generally requires:

`O(E log E)`

Where E represents the number of edges.

## 5. Greedy Edge Selection

The greedy strategy makes a locally optimal decision at each iteration.

It selects the cheapest edge that does not create a cycle.

For the example graph:

| Step | Edge | Weight | Decision |
|---:|---|---:|---|
| 1 | B-C | 2 | Accept |
| 2 | D-E | 2 | Accept |
| 3 | E-F | 3 | Accept |
| 4 | A-B | 4 | Accept |
| 5 | A-C | 4 | Reject |
| 6 | B-D | 5 | Accept |

Five edges have been selected for six vertices.

The resulting tree has total weight:

`2 + 2 + 3 + 4 + 5 = 16`

The algorithm stops because the spanning-tree edge requirement has been satisfied.

The result demonstrates an important property: selecting an edge is not based exclusively on its weight. Its effect on connectivity must also be evaluated.

## 6. Cycle Prevention

### 6.1 Why cycle prevention matters

A tree cannot contain cycles.

Suppose the selected edges already connect:

`A -- B -- C`

Adding another edge from A to C would create:

`A -- B -- C -- A`

This connection does not improve connectivity because A and C are already connected.

It must therefore be rejected.

### 6.2 Disjoint Set Union

Kruskal's algorithm uses a Disjoint Set Union (DSU), also known as Union-Find.

DSU maintains a collection of disjoint sets.

Its two primary operations are:

| Operation | Purpose |
|---|---|
| Find(x) | Identifies the representative of x's component |
| Union(x, y) | Merges two different components |

Two vertices are connected if their representative roots are identical.

The cycle-prevention condition is:

`Find(u) == Find(v)`

If this condition is true, the edge is rejected.

Otherwise, the edge can be accepted and the two components merged.

### 6.3 Path compression

Path compression improves Find operations.

When a vertex's representative is discovered, intermediate vertices are connected directly to that representative.

This reduces the depth of the DSU structure.

### 6.4 Union by rank

Union by rank attaches the shallower component beneath the deeper component.

When both components have equal rank, one becomes the parent and its rank increases.

These optimizations substantially improve repeated connectivity operations.

The amortized complexity of DSU operations is:

`O(α(V))`

Here, α is the inverse Ackermann function, which grows extremely slowly.

## 7. Algorithm Complexity

Let:

- V = Number of vertices.
- E = Number of edges.

| Operation | Complexity |
|---|---|
| Initialize DSU | O(V) |
| Sort edges | O(E log E) |
| Find | O(α(V)) amortized |
| Union | O(α(V)) amortized |
| Process all edges | O(E α(V)) |
| Total | O(V + E log E) |
| Auxiliary storage | O(V + E) |

For most practical graphs, sorting dominates the execution time.

The implementation stops early when V - 1 edges have been selected. This can reduce the number of DSU operations, although sorting still processes the complete edge collection.

## 8. Python Implementation

The Python implementation uses object-oriented graph modeling.

### Important components

| Component | Responsibility |
|---|---|
| Edge | Immutable weighted-edge representation |
| MSTResult | Stores the spanning-forest result |
| DisjointSet | Implements connectivity operations |
| WeightedGraph | Manages graph construction |
| kruskal() | Executes the greedy algorithm |
| demonstrate_edge_cases() | Tests unusual graph configurations |

### Design decisions

The `Edge` dataclass stores an edge's weight and endpoints.

The `DisjointSet` class maintains parent and rank arrays.

The graph stores edges in a list and sorts them before processing.

The result object retains:

- Selected edges.
- Total weight.
- Number of connected components.
- Graph connectivity.
- Execution time.

The implementation also supports disconnected graphs, negative weights, parallel edges, empty graphs, and single-vertex graphs.

### Validation

Assertions verify expected MST weights and edge counts.

Input validation rejects:

- Invalid vertex identifiers.
- Self-loops.
- Non-numeric weights.
- NaN values.
- Infinite weights.
- Negative graph sizes.

The large-graph demonstration uses reproducible random data to make performance comparisons consistent.

## 9. JavaScript Implementation

The JavaScript implementation models graph processing as an event-driven service.

### Important components

| Component | Responsibility |
|---|---|
| WeightedGraph | Stores vertices and edges |
| DisjointSet | Performs component management |
| NetworkPlanner | Interprets MST results |
| EventEmitter | Publishes processing events |
| minimumSpanningForest() | Asynchronous algorithm execution |

### Event-driven processing

The graph emits three important events:

| Event | Meaning |
|---|---|
| edgeAdded | A valid edge entered the graph |
| edgeSelected | An edge became part of the forest |
| cycleRejected | An edge would create a cycle |

This separation allows other application components to monitor graph processing without being embedded in the algorithm itself.

### Asynchronous execution

The implementation periodically yields to the Node.js event loop using `setImmediate`.

This allows other event-loop work to proceed during larger graph computations.

An `AbortSignal` can cancel processing.

Cancellation is cooperative. It is checked during the edge-processing loop.

### Engineering considerations

The implementation uses:

- Private class fields.
- Immutable edge objects.
- Maps for event counters.
- Promises for asynchronous execution.
- Structured error handling.
- Deterministic edge sorting.

Asynchronous execution does not make sorting or DSU operations intrinsically faster. It improves event-loop responsiveness for sufficiently large workloads.

## 10. C++17 Implementation

The C++ implementation emphasizes explicit data structures and efficient memory management.

### Important components

| Component | Responsibility |
|---|---|
| Edge | Stores edge attributes |
| MSTResult | Stores algorithm output |
| DisjointSet | Maintains component representatives |
| WeightedGraph | Stores graph data |
| NetworkGovernance | Independently validates the result |

### STL usage

The implementation uses:

- `std::vector` for graph storage.
- `std::sort` for edge ordering.
- `std::iota` for DSU initialization.
- `std::chrono` for timing.
- `std::exception` for error handling.
- `std::isfinite` for weight validation.

### Result integrity

The independent validator reconstructs the selected components.

It verifies that:

- No selected edge creates a cycle.
- The component count is correct.
- The selected-edge count is correct.
- The calculated weight matches the reported weight.

This separates algorithm execution from result verification.

The program supports negative weights, parallel edges, disconnected graphs, empty graphs, and single-vertex graphs.

## 11. Java 17 Enterprise Implementation

The Java implementation introduces explicit domain types and service policies.

### Domain model

| Type | Responsibility |
|---|---|
| Edge | Immutable edge record |
| Decision | Records edge-selection decisions |
| MSTResult | Immutable algorithm result |
| NetworkStatus | Represents network connectivity |
| EdgeDecision | Represents selection outcomes |
| DisjointSet | Manages connected components |
| WeightedGraph | Manages graph construction |
| NetworkPlanningService | Executes MST construction |
| SpanningTreePolicy | Defines connectivity requirements |
| ResultValidator | Verifies result integrity |

### Records and immutability

Java records provide compact immutable representations for domain objects.

The `MSTResult` record uses `List.copyOf()` to prevent callers from modifying the returned collections.

This is useful in enterprise applications where algorithm results may be shared across multiple services.

### Policy-based design

The `SpanningTreePolicy` interface separates algorithm execution from application requirements.

`ConnectedNetworkPolicy` determines whether the result satisfies a complete-connectivity requirement.

This distinction is important:

- Kruskal's algorithm can successfully return a minimum spanning forest.
- An application may still reject that forest when a fully connected network is mandatory.

Algorithm correctness and business eligibility are separate concerns.

### Auditability

Every processed edge can produce a decision:

- `ACCEPTED`
- `REJECTED_CYCLE`

This provides a record of why an edge entered or did not enter the spanning forest.

## 12. PostgreSQL Implementation

The PostgreSQL implementation persists graph data and execution history.

### Relational architecture

The principal relationships are:

    Graphs
       |
       +---- Vertices
       |
       +---- Edges
       |
       +---- MST Runs
                  |
                  +---- MST Results

### Database tables

| Table | Purpose |
|---|---|
| graphs | Stores graph definitions |
| vertices | Stores graph vertices |
| edges | Stores weighted connections |
| mst_runs | Stores algorithm executions |
| mst_results | Stores selected edges and their order |

### Integrity constraints

The schema uses:

- Primary keys.
- Foreign keys.
- Unique constraints.
- Check constraints.
- Referential integrity.
- Database triggers.

The edge-validation trigger ensures that both endpoints belong to the graph associated with the edge.

This prevents connections between unrelated graphs.

### Union-Find in PostgreSQL

The `find_root` function identifies the representative of a component.

The `execute_kruskal` procedure maintains parent and rank arrays.

The procedure:

1. Acquires a transaction-scoped advisory lock.
2. Validates the graph.
3. Initializes the DSU arrays.
4. Retrieves edges in ascending weight order.
5. Evaluates endpoint representatives.
6. Accepts or rejects each edge.
7. Records accepted edges.
8. Updates execution statistics.

The advisory lock prevents concurrent executions from processing the same graph simultaneously through this procedure.

It does not prevent unrelated direct modifications to graph tables. Production access controls should restrict such modifications appropriately.

### Database indexing

The principal index is:

`(graph_id, weight, edge_id)`

This supports graph-specific edge retrieval in cost order.

Additional endpoint indexes support graph relationship lookups.

### Transaction management

The schema uses explicit transactions for database initialization and sample-data insertion.

The procedure runs within its caller's transaction.

A failed procedure call can therefore be rolled back without retaining a partially committed MST execution.

### Reporting

The `mst_run_report` view presents execution-level statistics.

The `mst_edge_report` view displays selected connections and their selection order.

Additional queries provide:

- Execution aggregation.
- Edge ranking.
- Edge-count invariant validation.
- Connectivity evaluation.
- MST eligibility determination.

## 13. Practical Example: Enterprise Network Design

Consider an organization with six infrastructure locations:

| Vertex | Infrastructure location |
|---|---|
| 0 | Data Center A |
| 1 | Data Center B |
| 2 | Regional Hub A |
| 3 | Regional Hub B |
| 4 | Operations Center |
| 5 | Disaster Recovery Center |

The edges represent possible network connections.

Their weights represent estimated connection costs.

The objective is to connect all six locations while minimizing the combined cost.

Kruskal's algorithm evaluates the cheapest connections first and avoids redundant connections that introduce cycles.

The resulting network contains five connections.

The example is an abstract optimization model. Actual infrastructure planning must also account for capacity, reliability, latency, geographic diversity, and failure-domain requirements.

## 14. Important Edge Cases

| Scenario | Expected behavior |
|---|---|
| Empty graph | Empty forest with zero components |
| One vertex | Empty tree, considered connected |
| Disconnected graph | Minimum spanning forest |
| Negative weights | Process normally |
| Equal weights | Deterministic tie-breaking |
| Parallel edges | Cheapest useful edge preferred |
| Self-loop | Reject during validation |
| Invalid vertex | Reject input |
| Infinite weight | Reject input |
| NaN weight | Reject input |
| Cycle-forming edge | Reject during DSU evaluation |
| No available edges | Return disconnected forest when multiple vertices exist |

Negative edge weights are mathematically valid for Kruskal's algorithm. The greedy ordering remains based on ascending numerical weight.

## 15. Kruskal's Algorithm vs Prim's Algorithm

Both algorithms construct minimum spanning trees, but their selection strategies differ.

| Property | Kruskal | Prim |
|---|---|---|
| Strategy | Select globally cheapest eligible edge | Expand from an existing tree |
| Main data structure | Disjoint Set Union | Priority queue |
| Edge processing | Globally sorted | Frontier-based |
| Cycle prevention | DSU | Visited-vertex tracking |
| Disconnected graphs | Naturally produces a forest | Requires restarting for each component |
| Typical implementation | Edge list | Adjacency list |
| Common use | Sparse graphs | Dense or adjacency-oriented graph workloads |

Kruskal is particularly suitable when the graph is naturally represented as an edge list.

## 16. Correctness Properties

Kruskal's algorithm is correct because of the cut property of minimum spanning trees.

A cut divides the graph's vertices into two disjoint groups.

A minimum-weight edge crossing a cut is a safe choice when it is the minimum edge crossing that cut.

The greedy algorithm repeatedly selects safe edges while maintaining an acyclic forest.

Each accepted edge joins two previously separate components.

Consequently:

- The selected edges never create cycles.
- Each accepted edge increases the number of connected vertices within a component.
- A connected graph eventually reaches exactly one component.
- The resulting tree has V - 1 edges.
- The cut property guarantees minimum total weight.

For disconnected graphs, the same reasoning applies independently to each connected component.

## 17. Performance and Production Considerations

### Performance

Sorting is generally the most expensive operation.

For large graphs:

- Avoid repeated sorting when the edge collection is unchanged.
- Use compact edge representations.
- Avoid unnecessary object creation.
- Use appropriate graph storage structures.
- Measure memory usage as well as runtime.
- Consider external sorting when the edge collection exceeds available memory.

### Numerical precision

The Python, JavaScript, C++ and Java implementations use floating-point values.

Floating-point addition can introduce small numerical errors.

For financial or infrastructure cost calculations requiring exact decimal precision, scaled integers or decimal arithmetic may be more appropriate.

The PostgreSQL implementation uses `NUMERIC` for decimal edge weights.

### Security

Graph-processing systems should validate all incoming identifiers and weights.

Database deployments should also:

- Restrict modification permissions.
- Use parameterized queries.
- Protect execution history.
- Apply appropriate transaction isolation.
- Monitor unusually large graph submissions.
- Limit resource consumption.

### Limitations

A minimum spanning tree optimizes total edge weight under the supplied graph model.

It does not automatically optimize:

- Network throughput.
- Fault tolerance.
- Redundant connectivity.
- Maximum connection latency.
- Geographic resilience.
- Network capacity.
- Operational risk.

Additional constraints require an expanded optimization model.

The implementations are educational, executable demonstrations rather than complete production network-planning platforms.

## 18. Cross-Language Comparison

| Capability | Python | JavaScript | C++17 | Java 17 | PostgreSQL |
|---|---|---|---|---|---|
| Graph representation | Dataclasses and lists | Classes and arrays | Structs and vectors | Records and collections | Relational tables |
| DSU | Parent and rank lists | Private arrays | STL vectors | Primitive arrays | PL/pgSQL arrays |
| Sorting | `sorted()` | `sort()` | `std::sort` | Stream sorting | `ORDER BY` |
| Cycle prevention | Union-Find | Union-Find | Union-Find | Union-Find | Parent-array operations |
| Error handling | Exceptions | Exceptions and rejected promises | Exceptions | Custom exceptions | SQL exceptions |
| Result verification | Assertions | Runtime assertions | Independent validator | ResultValidator | SQL invariants |
| Persistence | Runtime objects | Runtime objects | Runtime objects | Runtime objects | Database tables |
| Monitoring | Logging | EventEmitter | Execution timing | Decision audit | Reporting views |

## 19. Learning Outcomes

The implementations establish practical understanding of:

- Weighted undirected graphs.
- Greedy optimization.
- Edge sorting.
- Minimum spanning trees.
- Minimum spanning forests.
- Disjoint Set Union.
- Path compression.
- Union by rank.
- Cycle detection.
- Graph connectivity.
- Algorithm complexity.
- Immutable domain models.
- Asynchronous event-driven processing.
- Enterprise policy separation.
- Database constraints and transactions.
- Algorithm result verification.

The central relationship is:

`Edge Sorting → Greedy Selection → Cycle Prevention → Component Union → Minimum Spanning Tree`
