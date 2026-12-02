# Bridges and Articulation Points in Undirected Graphs

## 1. Problem Definition

An undirected graph consists of a set of vertices and a set of edges connecting pairs of vertices.

Graph connectivity describes whether vertices remain reachable through paths of edges.

Two important structures identify vulnerabilities in an undirected graph:

- **Bridge:** An edge whose removal increases the number of connected components.
- **Articulation point:** A vertex whose removal, together with its incident edges, increases the number of connected components.

These structures are important in network reliability, infrastructure analysis, communication networks, transportation systems, dependency analysis and fault-tolerant architecture.

The implementations use Tarjan's depth-first search (DFS) low-link algorithm to identify both structures in linear time.

## 2. Mathematical Foundations

### 2.1 Undirected graph

An undirected graph is represented as:

\[
G=(V,E)
\]

Where:

- \(V\) is the set of vertices.
- \(E\) is the set of undirected edges.
- \(V=|V|\) is the number of vertices.
- \(E=|E|\) is the number of edges.

An edge connecting vertices \(u\) and \(v\) is represented as:

\[
(u,v)=(v,u)
\]

Unlike directed graphs, an undirected edge permits traversal in both directions.

### 2.2 Depth-first search

DFS explores a graph by visiting an unvisited neighbor before returning to previously visited vertices.

Every vertex receives a discovery time when it is first encountered.

The discovery time is:

\[
disc[u]
\]

A DFS traversal classifies edges conceptually into:

- Tree edges: Used to discover previously unvisited vertices.
- Back edges: Connect a vertex to an ancestor in the DFS tree.

In an undirected DFS, these relationships provide the information needed to identify bridges and articulation points.

### 2.3 Low-link values

The low-link value of a vertex \(u\), written as \(low[u]\), represents the earliest discovery time reachable from its DFS subtree using tree edges and at most one back edge.

Its recurrence is:

\[
low[u]=\min
\begin{cases}
disc[u]\\
disc[w] \text{ for applicable back edges}\\
low[v] \text{ for DFS children }v
\end{cases}
\]

The three principal operations are:

1. Initialize the low-link value when discovering a vertex.
2. Update it when encountering a back edge.
3. Propagate child low-link values to the parent after completing a DFS subtree.

Low-link values are not simply the minimum discovery times of all adjacent vertices. They summarize reachability through the DFS subtree.

## 3. Bridge Identification

A bridge is a critical edge.

Consider a DFS tree edge connecting parent \(u\) and child \(v\).

The edge is a bridge when:

\[
\boxed{low[v]>disc[u]}
\]

The strict inequality is essential.

### Interpretation

If:

\[
low[v]>disc[u]
\]

No back edge from the subtree rooted at \(v\) reaches \(u\) or an ancestor of \(u\).

Therefore, removing the edge connecting \(u\) and \(v\) separates the subtree from the remaining graph.

If:

\[
low[v]\leq disc[u]
\]

An alternative connection exists from the subtree to \(u\) or an ancestor of \(u\).

Consequently, the tree edge is not a bridge.

### Example

Consider:

    A ----- B ----- C
            |       |
            |       |
            D ----- E ----- F

The vertices B, C, D and E form a cycle.

The connections A-B and E-F are bridges.

Removing either edge increases the number of connected components.

The connections within the cycle are not bridges because alternative paths exist.

## 4. Articulation Point Identification

An articulation point is a critical vertex.

Removing an articulation point disconnects portions of the graph that were previously connected.

For a non-root vertex \(u\), the articulation condition is:

\[
\boxed{low[v]\geq disc[u]}
\]

Where \(v\) is a DFS child of \(u\).

The non-strict inequality is important.

A child subtree may reach \(u\), but that does not provide a connection to an ancestor of \(u\) after removing \(u\).

### Root exception

The DFS root requires a different condition.

A DFS root is an articulation point if:

\[
\boxed{children(root)>1}
\]

Here, the child count refers to independent DFS tree children, not the number of adjacent vertices.

A root with exactly one DFS child is not an articulation point under this criterion.

### Difference between bridge and articulation conditions

| Property | Bridge | Articulation point |
|---|---|---|
| Examines | Edge | Vertex |
| Main condition | \(low[v]>disc[u]\) | \(low[v]\geq disc[u]\) |
| Root exception | No special root rule | More than one DFS child |
| Effect of removal | Increases connected components | Increases connected components |
| Typical application | Critical physical connection | Critical intermediate node |

The inequalities must not be interchanged.

## 5. Complete DFS Workflow

The algorithm processes every connected component.

Its execution follows this sequence:

    Initialize discovery and low-link arrays
                   |
                   v
          Select an unvisited root
                   |
                   v
             Discover vertex
                   |
                   v
          Examine adjacent edges
                   |
             +-----+------+
             |            |
        Unvisited       Visited
        neighbor        neighbor
             |            |
             v            v
        DFS tree edge   Back-edge update
             |            |
             +-----+------+
                   |
                   v
           Complete DFS child
                   |
                   v
          Propagate low-link value
                   |
                   v
           Evaluate bridge condition
                   |
                   v
       Evaluate articulation condition
                   |
                   v
          Process remaining vertices
                   |
                   v
             Final results

The traversal must continue from unvisited vertices after completing one DFS tree. This ensures correct results for disconnected graphs.

## 6. Python Implementation

The Python implementation provides a reusable `UndirectedGraph` class.

### Main structures

| Structure | Purpose |
|---|---|
| `Edge` | Stores an edge identifier and endpoints |
| `UndirectedGraph` | Maintains the graph and performs analysis |
| `GraphAnalysis` | Stores the analysis results |
| `adjacency` | Represents neighboring vertices and edge identifiers |
| `discovery` | Stores discovery times |
| `low` | Stores low-link values |
| `parent` | Stores DFS parent relationships |
| `parent_edge` | Identifies the exact incoming tree edge |
| `child_count` | Tracks DFS tree children |
| `is_articulation` | Tracks articulation-point status |

### Iterative DFS

The implementation uses an explicit stack rather than recursive Python function calls.

The `next_neighbor` array tracks the next adjacency entry to examine for every vertex.

This preserves DFS post-order behavior without depending on Python's recursion limit.

When all neighbors of a vertex have been processed, the vertex is removed from the stack. Its low-link value is then propagated to its parent.

This is the point at which bridge and articulation conditions can be evaluated correctly.

### Parallel-edge handling

Every edge receives a unique identifier.

The DFS skips only the exact incoming tree edge.

It does not skip every edge connecting the current vertex to its parent.

This distinction matters when multiple edges connect the same pair of vertices. A second parallel edge is an alternative connection and prevents the corresponding tree edge from being classified as a bridge.

### Additional operations

The implementation includes:

- Connected-component counting.
- Two-edge-connectivity evaluation.
- Biconnectivity evaluation.
- Invalid vertex detection.
- Empty graph handling.
- Isolated vertex handling.
- Self-loop handling.
- Assertion-based tests.

## 7. JavaScript Implementation

The JavaScript implementation provides an event-driven graph analysis model.

It uses Node.js standard-library functionality, particularly `EventEmitter` and `assert`.

### Event-driven design

The graph emits events during construction and analysis:

| Event | Meaning |
|---|---|
| `edgeAdded` | An edge has been inserted |
| `vertexDiscovered` | DFS has discovered a vertex |
| `bridgeFound` | A bridge has been identified |
| `analysisCompleted` | Analysis has finished |

This structure separates graph computation from event consumers.

A monitoring application can subscribe to analysis events without modifying the underlying algorithm.

### Data structures

- Arrays store adjacency lists and DFS state.
- `Set` stores articulation vertices.
- Immutable event payloads prevent accidental modification by listeners.
- Private class fields protect internal graph state.
- Promises provide an asynchronous integration point.

The core DFS remains synchronous because its computation does not require network or file-system operations.

The asynchronous application entry point allows the analysis service to be incorporated into larger Node.js workflows.

### Error handling

`GraphError` represents invalid graph construction and vertex references.

The implementation also includes assertions for parallel edges, disconnected graphs, self-loops and path graphs.

## 8. C++17 Implementation

The C++ implementation emphasizes efficient memory management and explicit domain structures.

### Main structures

| Structure | Responsibility |
|---|---|
| `Edge` | Represents an undirected edge |
| `AdjacentEdge` | Stores a neighbor and edge identifier |
| `AnalysisResult` | Stores all analysis outputs |
| `UndirectedGraph` | Owns graph storage and connectivity operations |

The implementation uses:

- `std::vector` for adjacency lists.
- `std::vector<bool>` for articulation-point flags.
- `std::min` for low-link propagation.
- `std::sort` for deterministic bridge reporting.
- Exceptions for invalid input.
- Assertions for test validation.

### Memory considerations

An adjacency-list representation is preferable to an adjacency matrix for sparse graphs.

An adjacency matrix requires:

\[
O(V^2)
\]

Space.

An adjacency-list representation requires:

\[
O(V+E)
\]

Space.

For large sparse infrastructure graphs, this difference is significant.

The implementation also uses iterative DFS to avoid recursive call-stack exhaustion.

## 9. Java 17 Implementation

The Java implementation uses an enterprise-oriented service design.

### Domain model

The principal domain types are:

- `Edge`
- `AdjacentEdge`
- `Bridge`
- `AnalysisResult`
- `UndirectedGraph`
- `GraphAnalysisService`

Java records represent immutable result structures.

The analysis service separates graph operations from result presentation.

### State management

The graph maintains its internal state through private collections.

The analysis result is returned using immutable lists.

This prevents callers from modifying discovery times, low-link values, parent relationships or bridge collections after analysis.

The graph's edge insertion and analysis methods are synchronized to prevent concurrent modification through those methods.

For production use, synchronization must also cover every graph mutation and the lifetime of any analysis operation. Large-scale concurrent graph processing may require immutable graph snapshots instead.

### Exception handling

`GraphValidationException` identifies invalid graph construction and vertex references.

The implementation validates:

- Negative vertex counts.
- Invalid vertex identifiers.
- Null graph references at the service boundary.
- Incorrect algorithm results through test assertions.

The service layer can be extended to expose analysis results through application APIs without exposing internal adjacency structures.

## 10. PostgreSQL Implementation

The SQL implementation models graph storage, analysis execution and result reporting as relational operations.

### Relational schema

The main relationships are:

    graphs
       |
       +------ vertices
       |          |
       |          +------ vertex_metrics
       |          |
       |          +------ articulation_results
       |
       +------ edges
       |          |
       |          +------ bridge_results
       |
       +------ analysis_runs
                  |
                  +------ vertex_metrics
                  +------ bridge_results
                  +------ articulation_results

### Table responsibilities

| Table | Purpose |
|---|---|
| `graphs` | Stores graph definitions |
| `vertices` | Stores graph vertices |
| `edges` | Stores undirected connections |
| `analysis_runs` | Records analysis executions |
| `vertex_metrics` | Stores discovery and low-link values |
| `bridge_results` | Stores critical edges |
| `articulation_results` | Stores critical vertices |

### Referential integrity

Primary keys uniquely identify graph entities and analysis results.

Foreign keys maintain relationships between graphs, vertices, edges and analysis runs.

The composite foreign keys on the edge table ensure that both endpoints belong to the same graph.

Unique constraints prevent duplicate vertex labels within a graph.

The edge model deliberately permits parallel edges and self-loops.

### SQL algorithm execution

The `analyze_graph(graph_id)` function implements the DFS using temporary tables.

The temporary structures are:

- `tmp_graph_state`
- `tmp_graph_adjacency`
- `tmp_graph_stack`

`tmp_graph_state` maintains discovery times, low-link values, parent relationships and child counts.

`tmp_graph_adjacency` stores ordered adjacency entries.

`tmp_graph_stack` implements iterative traversal.

The function persists completed results into the analysis tables.

### Analysis history

Each execution creates an analysis run.

This allows multiple analyses to be retained and compared.

The `latest_graph_analysis` view identifies the latest completed execution for each graph.

The reporting views provide bridge and articulation-point information without requiring users to reconstruct the underlying joins.

### Transaction handling

The script executes schema creation, sample data insertion and analysis within a transaction.

The graph-analysis function also uses a graph-level row lock to serialize analyses that follow the same locking protocol.

For production systems, graph mutation operations should use the same locking protocol, or an appropriate snapshot and isolation strategy, to prevent analysis against inconsistent graph versions.

## 11. Edge Cases and Correctness

A reliable implementation must account for more than a simple connected graph.

### Disconnected graphs

A DFS started from one vertex cannot discover every vertex in a disconnected graph.

Therefore, the algorithm iterates over every vertex and starts a new DFS whenever it encounters an unvisited vertex.

The connected-component count is incremented for each new DFS root.

### Isolated vertices

An isolated vertex has no adjacency entries.

It is discovered and immediately completed.

It is neither a bridge nor an articulation point.

### Self-loops

A self-loop connects a vertex to itself.

It cannot disconnect a graph when removed.

Consequently, it is never a bridge.

### Parallel edges

Consider:

    A ===== B ----- C

There are two independent edges between A and B.

Removing either individual edge does not disconnect A from B.

The second parallel edge provides an alternative connection.

An implementation that tracks only the parent vertex can incorrectly identify a parallel edge as the incoming tree edge.

Tracking the exact parent edge identifier avoids this error.

### Path graph

Consider:

    A ----- B ----- C ----- D

Every edge is a bridge.

Both B and C are articulation points.

Removing an endpoint does not disconnect the remaining graph.

### Cycle graph

Consider:

    A ----- B
    |       |
    D ----- C

No edge is a bridge.

No vertex is an articulation point.

Every pair of vertices in the cycle retains an alternative connection after removing one edge or one vertex.

### Empty graph

An empty graph has no vertices and no edges.

Its connected-component count is zero.

The implementations explicitly handle this condition.

## 12. Connectivity Properties

Bridge and articulation-point analysis supports several related graph classifications.

### Connected graph

A graph is connected if every pair of vertices has a path between them.

For a nonempty graph, the DFS connected-component count must be one.

### Two-edge-connected graph

Under the convention used in these implementations, a graph is two-edge-connected if it is connected and contains no bridges.

The test is:

\[
components(G)=1
\]

and:

\[
Bridges(G)=\varnothing
\]

For simple undirected graphs with at least three vertices, this corresponds to the absence of single-edge failures that disconnect the graph.

### Biconnected graph

A graph is biconnected if it is connected and contains no articulation points, using the minimum-size convention applied in the implementations.

The test is:

\[
components(G)=1
\]

and:

\[
ArticulationPoints(G)=\varnothing
\]

A biconnected graph remains connected after removal of any single vertex.

The term vertex-biconnectivity should not be confused with edge-biconnectivity.

A graph may have no bridges while still containing articulation points.

For example, two cycles sharing a single vertex have no bridges, but their shared vertex is an articulation point.

## 13. Algorithmic Complexity

Let:

- \(V\) represent the number of vertices.
- \(E\) represent the number of edges.

The algorithm visits each vertex once.

Each adjacency entry is examined a constant number of times.

Therefore:

\[
T(V,E)=O(V+E)
\]

The adjacency representation requires:

\[
O(V+E)
\]

The discovery, low-link, parent, child-count and traversal structures require:

\[
O(V)
\]

The complete auxiliary and graph storage requirement is:

\[
S(V,E)=O(V+E)
\]

Sorting the reported bridges adds:

\[
O(B\log B)
\]

where \(B\) is the number of bridges.

Since \(B\leq V-1\), this optional reporting operation does not change the linear complexity of the core graph analysis.

## 14. Practical Applications

### Communication networks

A bridge can represent a single physical connection whose failure separates two network segments.

An articulation point can represent a critical network device connecting otherwise independent network regions.

### Transportation infrastructure

A bridge in a road-network graph may represent a critical road connection.

An articulation point may represent a critical junction or interchange.

### Cloud infrastructure

Vertices can represent infrastructure components, while edges represent network or service dependencies.

Bridge and articulation analysis can identify single points of connectivity failure.

### Distributed systems

Service dependency graphs can reveal components whose removal disconnects parts of a system.

### Electrical networks

A graph abstraction can identify critical connections and junctions, although actual electrical reliability also depends on capacities, electrical properties and operational constraints.

## 15. Limitations and Engineering Considerations

The implementations operate on static undirected graphs.

They do not calculate:

- Maximum flow.
- Minimum cuts of arbitrary size.
- Network capacity.
- Weighted shortest paths.
- Failure probabilities.
- Dynamic bridge updates.
- Dynamic articulation-point updates.

Edge weights are stored in PostgreSQL to support graph-domain extensions, but Tarjan's connectivity algorithm does not use them.

The algorithm also assumes that the graph is undirected. Applying the same low-link conditions directly to directed graphs would be incorrect.

For frequently changing, extremely large graphs, repeatedly performing a complete DFS may be expensive. Dynamic connectivity algorithms and graph snapshot management may be more appropriate.

For concurrent database workloads, graph mutations and analysis execution must follow a consistent locking or snapshot policy.

The implementations use unique edge identifiers to preserve multigraph correctness, deterministic reporting to support reproducibility, and explicit input validation to prevent invalid graph references.

## 16. Implementation Comparison

| Feature | Python | JavaScript | C++17 | Java 17 | PostgreSQL |
|---|---|---|---|---|---|
| Graph storage | Adjacency lists | Private adjacency arrays | STL vectors | Collections | Relational tables |
| DFS | Iterative | Iterative | Iterative | Iterative | Temporary-table stack |
| Low-link values | Lists | Arrays | Vectors | Arrays | Temporary state table |
| Bridge output | Edge tuples | Objects | Edge structures | Records | Relational results |
| Articulation output | Lists | Sets and arrays | Vectors | Immutable lists | Relational results |
| Parallel edges | Supported | Supported | Supported | Supported | Supported |
| Disconnected graphs | Supported | Supported | Supported | Supported | Supported |
| Self-loops | Supported | Supported | Supported | Supported | Supported |
| Error handling | Exceptions | Custom errors | Exceptions | Custom exceptions | SQL exceptions |
| Complexity | \(O(V+E)\) | \(O(V+E)\) | \(O(V+E)\) | \(O(V+E)\) | \(O(V+E)\) algorithmic traversal |

## 17. Verification Scenarios

The following expected results provide a cross-implementation validation reference.

| Scenario | Bridges | Articulation points | Components |
|---|---|---|---:|
| Six-vertex sample | A-B, E-F | B, E | 1 |
| Four-vertex path | All three edges | B, C | 1 |
| Four-vertex cycle | None | None | 1 |
| Disconnected sample | 0-1, 1-2 | 1 | 3 |
| Parallel-edge sample | 1-2 | 1 | 1 |
| Single self-loop | None | None | 1 |
| Empty graph | None | None | 0 |

The central correctness conditions are:

\[
Bridge(u,v)\iff low[v]>disc[u]
\]

\[
Articulation(u)\iff
\exists v:
low[v]\geq disc[u]
\]

for non-root vertices, and:

\[
Articulation(root)\iff children(root)>1
\]

These conditions provide the foundation for all five implementations.
