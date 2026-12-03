# Advanced Graph Algorithms

## 1. Project Overview

This project implements advanced graph algorithms using Python, JavaScript, C++17, Java 17, and PostgreSQL.

The implementations cover five interconnected areas:

- Bipartite graphs and two-color partitioning.
- General graph coloring and chromatic constraints.
- Eulerian paths and circuits.
- Hamiltonian paths and vertex-level traversal.
- Advanced traversal, connectivity, and dependency analysis.

The project distinguishes problems involving edges from problems involving vertices. This distinction is essential because Eulerian algorithms require every relevant edge to be traversed exactly once, whereas Hamiltonian algorithms require every vertex to be visited exactly once.

## 2. Mathematical Foundations

A graph is represented as:

G = (V, E)

Where:

- V is a finite set of vertices.
- E is a set or multiset of edges.
- An edge connects two vertices.
- A directed edge has an orientation.
- An undirected edge has no orientation.

The degree of a vertex in an undirected graph is the number of incident edges. A self-loop contributes two to the degree under the standard undirected multigraph convention.

An adjacency list stores the neighbors of each vertex. Its space requirement is O(V + E).

The implementations use adjacency lists rather than adjacency matrices because they provide efficient storage for sparse graphs.

## 3. Bipartite Graphs

### Definition

A bipartite graph is an undirected graph whose vertices can be partitioned into two disjoint sets, U and W, such that every edge connects a vertex in U to a vertex in W.

Formally:

V = U ∪ W

U ∩ W = ∅

For every edge (u, v):

u ∈ U and v ∈ W, or vice versa.

A graph is bipartite if and only if it contains no odd-length cycle.

### Two-coloring algorithm

The implementations use breadth-first search to assign colors.

- The starting vertex receives color 0.
- Every uncolored neighbor receives the opposite color.
- An edge connecting vertices with identical colors indicates a conflict.
- Every disconnected component is processed independently.

A self-loop immediately violates the bipartite condition.

### Complexity

| Operation | Complexity |
|---|---:|
| BFS-based bipartite validation | O(V + E) |
| Color assignment | O(V + E) |
| Auxiliary memory | O(V) |

### Practical applications

- Matching students with examination slots.
- Assigning employees to compatible tasks.
- Modeling two-sided marketplaces.
- Network resource allocation.
- Matching applicants with available positions.

The bipartite property is a structural restriction. It does not mean that every graph can be divided into two groups.

## 4. General Graph Coloring

### Definition

Graph coloring assigns colors to vertices so that adjacent vertices receive different colors.

For a graph G, a valid coloring satisfies:

For every edge (u, v):

color(u) ≠ color(v)

The chromatic number, χ(G), is the minimum number of colors required for a valid coloring.

The decision problem asks whether a graph can be colored using at most k colors.

### DSATUR algorithm

The implementations use a DSATUR-style vertex-selection strategy combined with backtracking.

DSATUR selects the uncolored vertex with the greatest saturation degree.

Saturation degree is the number of distinct colors already assigned to neighboring vertices.

When saturation degrees are equal, the algorithm selects the vertex with the larger degree.

The coloring procedure:

1. Selects the most constrained uncolored vertex.
2. Determines colors already used by its neighbors.
3. Tests available colors.
4. Recursively continues with a valid assignment.
5. Reverses the assignment when a conflict prevents completion.

### Complexity

Graph coloring is NP-complete for general graphs when the number of available colors is part of the input.

The backtracking implementation has exponential worst-case behavior.

DSATUR improves practical search order but does not eliminate the underlying computational difficulty.

### Practical applications

- University examination scheduling.
- Compiler register allocation.
- Frequency assignment.
- Timetable construction.
- Resource conflict resolution.

### Important distinction

Bipartite checking determines whether two colors are sufficient.

General graph coloring searches for a valid assignment under an arbitrary positive color limit.

A graph that is not bipartite can still be colored with three or more colors.

For example, a triangle requires three colors.

## 5. Eulerian Paths and Circuits

### Definition

An Eulerian trail traverses every edge exactly once.

An Eulerian circuit is an Eulerian trail that starts and ends at the same vertex.

The algorithms operate on undirected graphs.

### Eulerian circuit conditions

An undirected graph has an Eulerian circuit when:

- Every vertex with nonzero degree belongs to one connected component.
- Every vertex has even degree.

Isolated vertices do not prevent the existence of an Eulerian circuit.

### Eulerian trail conditions

An undirected graph has an Eulerian trail when:

- All non-isolated vertices belong to one connected component.
- Exactly zero or two vertices have odd degree.

Zero odd-degree vertices produce a circuit.

Two odd-degree vertices produce an open Eulerian trail.

### Hierholzer's algorithm

The implementations use Hierholzer's algorithm.

The algorithm:

1. Selects an appropriate starting vertex.
2. Follows unused edges.
3. Removes each traversed edge from a temporary adjacency structure.
4. Backtracks when no unused edge remains.
5. Reverses the resulting circuit.

The original graph remains unchanged because the algorithm operates on a copy of its adjacency representation.

### Complexity

| Operation | Complexity |
|---|---:|
| Degree validation | O(V + E) |
| Connectivity validation | O(V + E) |
| Hierholzer traversal | O(V + E) |
| Additional storage | O(V + E) |

### Practical applications

- Postal delivery routes.
- Street inspection.
- Network link testing.
- Circuit inspection.
- Edge-based transportation planning.

### Multigraph considerations

Parallel edges must be treated as separate edges.

Removing an edge must remove only one corresponding adjacency entry.

A traversal that removes all edges between two vertices simultaneously can produce an incorrect result.

## 6. Hamiltonian Paths

### Definition

A Hamiltonian path visits every vertex exactly once.

A Hamiltonian cycle additionally returns to the starting vertex.

Hamiltonian algorithms focus on vertices rather than edges.

This differs fundamentally from Eulerian traversal.

### Backtracking implementation

The implementations use depth-first backtracking.

The procedure:

1. Selects a starting vertex.
2. Marks it as visited.
3. Examines unvisited neighboring vertices.
4. Extends the current path.
5. Backtracks when no valid extension exists.
6. Terminates when all vertices have been visited.

The implementations prioritize low-degree candidates to explore constrained choices earlier.

### Complexity

Hamiltonian path search has factorial worst-case behavior in the general case.

A simple upper bound for the search is O(V!).

The search implementations therefore enforce a configurable vertex limit.

The limit is an operational safeguard, not a mathematical restriction on Hamiltonian graphs.

### Practical applications

- Route planning with mandatory destinations.
- Manufacturing sequence planning.
- Circuit layout.
- Scheduling with unique task visits.
- Combinatorial optimization.

### Eulerian versus Hamiltonian traversal

| Property | Eulerian | Hamiltonian |
|---|---|---|
| Primary object | Edges | Vertices |
| Required coverage | Every edge | Every vertex |
| Repetition | Vertices may repeat | Vertices cannot repeat |
| Main technique | Hierholzer | Backtracking |
| General computational difficulty | Polynomial | NP-complete decision problem |

An Eulerian circuit does not necessarily imply a Hamiltonian cycle, and a Hamiltonian cycle does not necessarily imply an Eulerian circuit.

## 7. Advanced Traversal Algorithms

### Breadth-First Search

BFS explores vertices level by level.

It uses a queue and is suitable for shortest paths in unweighted graphs.

Time complexity: O(V + E).

### Depth-First Search

DFS explores one branch as deeply as possible before backtracking.

It uses a stack in the supplied implementations.

Time complexity: O(V + E).

An iterative implementation avoids recursion-depth problems on large graphs.

### Connected Components

A connected component is a maximal set of vertices in which every pair of vertices is connected by a path.

The implementations repeatedly perform BFS from unvisited vertices.

Time complexity: O(V + E).

### Topological Sorting

A topological ordering is a linear ordering of vertices in a directed acyclic graph.

For every directed edge u → v, u must appear before v.

The Python, C++, and Java implementations use Kahn's algorithm:

- Calculate indegrees.
- Insert zero-indegree vertices into a queue.
- Remove eligible vertices.
- Reduce the indegree of their outgoing neighbors.
- Detect a cycle when not all vertices can be processed.

Time complexity: O(V + E).

Topological sorting is not defined for directed graphs containing cycles.

### Bridge Detection

The Python implementation also includes Tarjan's low-link algorithm.

A bridge is an edge whose removal increases the number of connected components.

The algorithm maintains:

- Discovery time: when a vertex is first visited.
- Low-link value: the earliest reachable discovery time through tree edges and back edges.

For a DFS tree edge u → v, the edge is a bridge when:

low[v] > discovery[u]

Time complexity: O(V + E).

## 8. Python Implementation

The Python script provides a reusable graph model and independent algorithm functions.

### Main components

| Component | Responsibility |
|---|---|
| Graph | Vertex and adjacency management |
| GraphType | Directed and undirected graph distinction |
| GraphError | Input and operation validation |
| BFS | Level-order traversal |
| DFS | Depth-first traversal |
| bipartite_check | Two-color validation |
| graph_coloring | DSATUR-style search |
| eulerian_circuit | Eulerian circuit construction |
| eulerian_trail | Eulerian trail construction |
| hamiltonian_path | Hamiltonian path search |
| topological_sort | Directed dependency ordering |
| find_bridges | Connectivity-critical edge detection |

The dataclass-based graph representation keeps the adjacency structure explicit.

The implementation includes assertions covering:

- Bipartite graphs.
- Odd cycles.
- Eulerian circuits.
- Eulerian trails.
- Hamiltonian paths.
- Directed acyclic graphs.
- Directed cycles.
- Bridges.
- Self-loops.
- Isolated vertices.

The script uses standard-library modules and does not require external packages.

## 9. JavaScript Implementation

The JavaScript implementation provides an event-driven graph-analysis model.

### Main components

The `Graph` class maintains:

- A vertex `Set`.
- An adjacency `Map`.
- An explicit edge collection.
- Directed or undirected graph semantics.

The `GraphAnalyzer` class provides the algorithm implementations.

### Event-driven architecture

The analyzer extends Node.js `EventEmitter`.

Successful analyses publish structured events containing:

- Algorithm name.
- Result.
- Timestamp.

Consumers can subscribe to analysis events without modifying algorithm implementations.

The asynchronous `analyzeAll` method schedules independent analyses using `setImmediate`.

This provides an event-loop-friendly workflow between analysis operations.

It does not make CPU-intensive backtracking algorithms parallel.

### JavaScript-specific considerations

- `Map` provides explicit vertex-to-neighbor relationships.
- `Set` provides efficient membership checks.
- Arrays support stack and queue implementations.
- `EventEmitter` separates computation from event consumers.
- Exceptions provide consistent validation failures.

The implementation uses only Node.js built-in functionality.

## 10. C++17 Implementation

The C++ program uses STL containers and functional abstractions to implement a graph-algorithm engine.

### Main components

| Component | Responsibility |
|---|---|
| Graph | Graph domain model |
| GraphType | Graph orientation |
| GraphError | Exception handling |
| GraphAlgorithms | Algorithm collection |
| map | Deterministic adjacency representation |
| set | Visited and color tracking |
| queue | Breadth-first traversal |
| vector | Paths and adjacency lists |
| optional | Algorithms that may have no solution |
| function | Recursive backtracking |

`std::optional` distinguishes a valid result from an unsuccessful search without requiring artificial sentinel paths.

The graph stores its original edge collection separately from its adjacency representation.

This distinction supports edge-count verification and correct Eulerian traversal validation.

The implementation uses standard C++17 and requires no third-party libraries.

## 11. Java 17 Implementation

The Java implementation uses an enterprise-oriented service architecture.

### Domain model

The principal domain types are:

- `Graph`
- `Edge`
- `GraphType`
- `ColoringResult`
- `EulerResult`
- `AnalysisReport`

Java records provide immutable result structures.

### Service separation

| Service | Responsibility |
|---|---|
| TraversalService | BFS, DFS, connected components |
| BipartiteService | Two-color validation |
| ColoringService | DSATUR-style coloring |
| EulerService | Eulerian circuit generation |
| HamiltonianService | Hamiltonian path search |
| TopologicalService | Dependency ordering |
| GraphAnalysisService | Coordinated analysis |

The service-oriented structure separates graph representation from algorithm execution.

This design makes individual services easier to test and maintain.

Immutable result collections prevent consumers from accidentally modifying completed analysis results.

### Failure handling

The implementation uses `GraphException` for invalid operations.

Examples include:

- Unknown vertices.
- Directed versus undirected algorithm mismatches.
- Invalid color limits.
- Excessive Hamiltonian search sizes.
- Inconsistent adjacency structures.

Java assertions are used in the test suite and should be enabled with the JVM assertion option.

## 12. PostgreSQL Implementation

The PostgreSQL script provides relational persistence for graph structures and algorithm execution records.

### Database schema

The `graph_lab` schema contains the following tables:

| Table | Purpose |
|---|---|
| graphs | Graph metadata and orientation |
| vertices | Vertex definitions |
| edges | Edge relationships and weights |
| algorithm_runs | Algorithm execution records |
| vertex_colors | Assigned vertex colors |

### Referential integrity

Composite foreign keys ensure that every edge endpoint belongs to the graph containing that edge.

The database also enforces:

- Unique graph names.
- Unique vertex identifiers within each graph.
- Valid graph types.
- Nonnegative edge weights.
- Canonical endpoint ordering for undirected edges.
- Valid color assignments.

### Recursive queries

Recursive common table expressions provide reachability analysis.

The `reachable_vertices` function returns reachable vertices and their minimum traversal depths.

The implementation uses recursive SQL rather than storing precomputed reachability results.

### Bipartite validation

The `is_bipartite` function checks for odd cycles using recursive path enumeration.

Its approach is intended for small educational datasets.

Enumerating simple paths can require exponential work. Production-scale bipartite analysis should normally use an iterative BFS or DFS implementation with explicit color tracking.

### Eulerian eligibility

The database functions evaluate:

- Odd-degree vertex counts.
- Connectivity among non-isolated vertices.
- Eulerian circuit eligibility.
- Eulerian trail eligibility.

The database evaluates existence conditions rather than constructing an Eulerian route.

Hierholzer's algorithm remains better suited to application-layer path construction.

### Graph coloring

The `vertex_colors` table stores color assignments.

A trigger prevents adjacent vertices from sharing the same color and rejects self-loop coloring.

The trigger validates individual assignments. Concurrent changes to different adjacent vertices require transaction-level coordination to guarantee global consistency under concurrent writes.

### Performance indexes

The indexes support:

- Graph-specific edge retrieval.
- Source-vertex traversal.
- Destination-vertex traversal.
- Endpoint-pair lookup.
- Recent algorithm execution retrieval.

Index selection should be reviewed against actual query plans and dataset size.

## 13. Algorithm Comparison

| Algorithm | Purpose | Time complexity |
|---|---|---:|
| BFS | Graph traversal | O(V + E) |
| DFS | Graph traversal | O(V + E) |
| Connected components | Connectivity partitioning | O(V + E) |
| Bipartite checking | Two-color validation | O(V + E) |
| DSATUR-style coloring | General coloring | Exponential worst case |
| Hierholzer | Eulerian circuit | O(V + E) |
| Hamiltonian backtracking | Hamiltonian path | O(V!) upper bound |
| Kahn's algorithm | Topological sorting | O(V + E) |
| Tarjan's algorithm | Bridge detection | O(V + E) |

These complexity bounds assume adjacency-list representations and appropriate constant-time membership operations.

The practical running time of backtracking algorithms depends strongly on graph structure, vertex ordering, and pruning effectiveness.

## 14. Edge Cases and Failure Conditions

The implementations account for several important graph conditions.

| Condition | Expected behavior |
|---|---|
| Unknown vertex | Reject the operation |
| Empty edge collection | Allow isolated vertices |
| Disconnected graph | Process components independently |
| Self-loop | Reject bipartiteness |
| Self-loop in coloring | Reject proper coloring |
| Odd cycle | Reject bipartite classification |
| Triangle with three colors | Accept valid coloring |
| Odd-degree Eulerian vertices | Reject Eulerian circuit |
| Two odd-degree vertices | Permit Eulerian trail |
| Disconnected active Eulerian components | Reject Eulerian traversal |
| Directed graph passed to undirected algorithm | Reject the operation |
| Directed cycle | Reject topological ordering |
| No Hamiltonian path | Return an unsuccessful result |
| Excessive Hamiltonian search size | Reject the search |

Parallel edges are supported by the application-level adjacency representations and Eulerian implementations.

The SQL schema permits parallel edges and stores each edge independently.

## 15. Security and Reliability Considerations

Graph algorithms frequently operate on externally supplied structures. Input validation is therefore important.

The implementations apply the following controls:

- Validate every edge endpoint.
- Reject invalid graph types.
- Validate algorithm-specific constraints.
- Avoid unrestricted Hamiltonian search on large inputs.
- Keep traversal state separate from the original graph.
- Use database constraints for relational integrity.
- Avoid dynamic SQL constructed from untrusted graph values.
- Preserve execution records for auditing.

For large production graphs, additional controls should include:

- Request-level execution timeouts.
- Maximum vertex and edge limits.
- Memory consumption limits.
- Query cancellation.
- Rate limiting.
- Monitoring of algorithm execution duration.
- Isolation of expensive combinatorial workloads.

## 16. Implementation Differences

| Language | Engineering emphasis |
|---|---|
| Python | Reusable algorithms, dataclasses, validation, assertions |
| JavaScript | Event-driven analysis, Maps, Sets, asynchronous orchestration |
| C++17 | STL containers, explicit state management, optional results |
| Java 17 | Domain types, immutable results, service separation |
| PostgreSQL | Relational integrity, recursive queries, triggers, reporting |

The implementations share the same mathematical foundations but use different software structures.

They are not intended to be mechanically identical translations.

## 17. Execution Requirements

| Deliverable | Runtime |
|---|---|
| Python | Python 3.10 or later |
| JavaScript | Node.js 18 or later |
| C++17 | C++ compiler supporting C++17 |
| Java | JDK 17 |
| PostgreSQL | PostgreSQL 14 or later |

The application-language implementations use standard libraries.

The PostgreSQL script creates the `graph_lab` schema and its associated tables, functions, procedures, triggers, views, indexes, and sample data.

The algorithms should be evaluated according to their actual computational complexity. In particular, general graph coloring and Hamiltonian path search should not be treated as linear-time operations.
