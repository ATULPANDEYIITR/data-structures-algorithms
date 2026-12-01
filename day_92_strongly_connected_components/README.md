# Strongly Connected Components: Kosaraju's and Tarjan's Algorithms

## 1. Problem Definition

A strongly connected component (SCC) is a maximal subset of vertices in a directed graph in which every vertex is reachable from every other vertex.

Let a directed graph be represented as:

\[
G=(V,E)
\]

where:

- \(V\) is the set of vertices.
- \(E\) is the set of directed edges.
- An edge \((u,v)\) represents a connection from \(u\) to \(v\).

Two vertices \(u\) and \(v\) belong to the same SCC if and only if:

\[
u \leadsto v \quad \land \quad v \leadsto u
\]

Here, \(\leadsto\) denotes directed reachability.

An SCC is maximal when no additional vertex can be included while preserving mutual reachability.

SCC decomposition partitions every vertex into exactly one component.

## 2. Mathematical Properties

Strong connectivity is an equivalence relation over graph vertices.

It satisfies:

| Property | Definition |
|---|---|
| Reflexivity | Every vertex reaches itself. |
| Symmetry | If \(u\) reaches \(v\) and \(v\) reaches \(u\), they are mutually reachable. |
| Transitivity | If \(u\) and \(v\) are mutually reachable, and \(v\) and \(w\) are mutually reachable, then \(u\) and \(w\) are mutually reachable. |

These properties establish equivalence classes, which are precisely the strongly connected components.

Important distinctions:

- A directed cycle containing multiple vertices forms an SCC.
- A vertex without edges forms an SCC containing only itself.
- A self-loop does not necessarily create a multi-vertex SCC.
- A directed edge between two SCCs does not make them strongly connected.
- A directed acyclic graph has only singleton SCCs.

## 3. Example Directed Graph

The implementations use the following graph:

| Source | Destination vertices |
|---|---|
| 0 | 1 |
| 1 | 2, 4, 5 |
| 2 | 3, 6 |
| 3 | 2, 7 |
| 4 | 0, 5 |
| 5 | 6 |
| 6 | 5 |
| 7 | 3, 6 |
| 8 | 9 |
| 9 | 10 |
| 10 | 8 |
| 11 | 11 |

The expected decomposition is:

| Component | Vertices | Size |
|---|---|---:|
| SCC 0 | 0, 1, 4 | 3 |
| SCC 1 | 2, 3, 7 | 3 |
| SCC 2 | 5, 6 | 2 |
| SCC 3 | 8, 9, 10 | 3 |
| SCC 4 | 11 | 1 |

The graph contains five strongly connected components.

The vertex sets are disjoint, and their union contains every graph vertex.

## 4. Kosaraju's Algorithm

Kosaraju's algorithm identifies SCCs using two DFS passes.

Its correctness depends on the relationship between DFS finishing times and the structure of the transposed graph.

### 4.1 Graph Transposition

The transpose of a directed graph reverses every edge.

If:

\[
u \rightarrow v
\]

exists in the original graph, the transpose contains:

\[
v \rightarrow u
\]

The vertex set remains unchanged.

Only edge directions change.

### 4.2 First DFS Pass

Perform DFS on the original graph.

Record each vertex after all its reachable unvisited descendants have been processed.

The resulting finishing-order sequence is:

\[
F=[v_1,v_2,\ldots,v_n]
\]

Vertices are appended when their DFS exploration finishes.

This is not the same as discovery order.

### 4.3 Second DFS Pass

Construct the transposed graph.

Process vertices in decreasing finishing-time order.

For every unvisited vertex:

1. Start DFS in the transposed graph.
2. Collect all reachable unvisited vertices.
3. Record them as one SCC.
4. Continue until all vertices are assigned.

The DFS traversal produces one complete strongly connected component at a time.

### 4.4 Pseudocode Description

The algorithm follows this logical sequence:

- Run DFS on the original graph.
- Record finishing order.
- Reverse every directed edge.
- Clear the visited structure.
- Process vertices in reverse finishing order.
- Collect each DFS traversal as one component.

### 4.5 Implementation in Python

The Python implementation provides:

- `DirectedGraph` for adjacency-list storage.
- `transpose()` for edge reversal.
- `kosaraju()` for two-pass decomposition.
- `SCCResult` for structured output.
- `verify_partition()` for assignment validation.

The first pass uses explicit DFS frames containing a vertex and an exit-state flag.

This reproduces recursive DFS finishing behavior without depending on Python's recursion limit.

The second pass uses a conventional iterative traversal.

### 4.6 Complexity

| Operation | Complexity |
|---|---|
| First DFS | \(O(V+E)\) |
| Graph transposition | \(O(V+E)\) |
| Second DFS | \(O(V+E)\) |
| Total time | \(O(V+E)\) |
| Auxiliary graph storage | \(O(V+E)\) |

Kosaraju requires access to both the original graph and its transpose.

Its two-pass structure makes the algorithm relatively straightforward to understand and verify.

## 5. Tarjan's Algorithm

Tarjan's algorithm identifies all SCCs in a single DFS traversal.

It maintains discovery timestamps, low-link values, an active-vertex set, and a component stack.

Unlike Kosaraju, it does not require constructing a transposed graph.

### 5.1 Discovery Time

Each vertex receives a unique discovery timestamp when DFS first visits it.

Define:

\[
disc[v]
\]

as the discovery time of vertex \(v\).

The timestamps increase as new vertices are discovered.

### 5.2 Low-Link Value

Define:

\[
low[v]
\]

as the smallest discovery timestamp reachable from \(v\) through DFS-tree edges followed by at most one edge to an ancestor that remains active on the component stack.

The low-link value helps determine whether a vertex can reach an earlier vertex within the current DFS component.

The implementation uses two maps:

- `discovery` stores discovery timestamps.
- `low` stores low-link values.

### 5.3 Active Stack

Tarjan maintains a stack of vertices that have been discovered but have not yet been assigned to a completed SCC.

A separate active-membership structure supports efficient membership checks.

A visited vertex is not automatically an active vertex.

This distinction is essential.

An edge to an already completed SCC must not reduce the current vertex's low-link value.

### 5.4 SCC Root Condition

A vertex \(v\) is the root of an SCC when:

\[
low[v]=disc[v]
\]

When this condition holds, the component stack is popped until \(v\) is removed.

All popped vertices form one SCC.

### 5.5 Tree Edges and Back Edges

Tarjan must distinguish two cases.

**Unvisited neighbor**

An unvisited neighbor becomes a DFS child.

After its DFS exploration completes, its low-link value contributes to the parent's low-link value:

\[
low[u]=\min(low[u],low[v])
\]

where \(v\) is the completed child of \(u\).

**Neighbor already active**

An edge to an active vertex can provide an earlier reachable discovery time:

\[
low[u]=\min(low[u],disc[v])
\]

The distinction between `low[child]` and `disc[active neighbor]` is important for correctness.

### 5.6 Iterative Implementation

The Python, JavaScript, C++17, and Java 17 implementations use explicit DFS frames.

Each frame records:

- Current vertex.
- Position of the next outgoing edge to examine.

A frame remains active while its outgoing edges are processed.

When all outgoing edges have been examined, the frame is removed and its low-link value is propagated to its parent.

This preserves recursive DFS completion semantics while avoiding call-stack overflow on long directed paths.

### 5.7 Complexity

| Operation | Complexity |
|---|---|
| Vertex initialization | \(O(V)\) |
| Edge traversal | \(O(E)\) |
| SCC extraction | \(O(V)\) total |
| Total time | \(O(V+E)\) |
| Auxiliary space | \(O(V)\) |

The adjacency-list graph itself requires \(O(V+E)\) storage.

Tarjan is particularly useful when avoiding a second graph representation is important.

## 6. Comparison of Kosaraju and Tarjan

| Characteristic | Kosaraju | Tarjan |
|---|---|---|
| DFS passes | Two | One |
| Graph transpose | Required | Not required |
| Main state | Visited and finishing order | Discovery and low-link |
| Component stack | Second DFS stack | Dedicated active stack |
| Active membership | Second-pass visited state | Explicit active set |
| Time complexity | \(O(V+E)\) | \(O(V+E)\) |
| Auxiliary graph storage | \(O(V+E)\) | \(O(V)\) |
| Main advantage | Simpler conceptual structure | Single-pass decomposition |
| Main challenge | Correct finishing-order processing | Correct low-link propagation |

Both algorithms produce the same mathematical partition, although component numbering and extraction order can differ.

Their outputs should therefore be compared by component membership rather than by the order in which components are discovered.

## 7. Condensation Graph

After identifying SCCs, a directed graph can be compressed into a condensation graph.

Each original SCC becomes one vertex.

An edge between two original SCCs becomes an edge between their corresponding condensation vertices.

Internal edges are removed.

Duplicate component-level edges are consolidated.

Formally, let \(C_i\) and \(C_j\) be distinct SCCs.

The condensation graph contains:

\[
C_i \rightarrow C_j
\]

if at least one original edge connects a vertex in \(C_i\) to a vertex in \(C_j\).

### 7.1 Important Property

The condensation graph is always a directed acyclic graph (DAG).

If it contained a directed cycle between distinct components, all vertices in those components would be mutually reachable.

They would therefore belong to one larger SCC, contradicting maximality.

### 7.2 Applications

A condensation DAG supports:

- Dependency ordering.
- Cyclic dependency identification.
- Module architecture analysis.
- Service dependency analysis.
- Directed network analysis.
- Identification of tightly connected subsystems.

The Python, JavaScript, C++17, and Java implementations construct this DAG and perform topological sorting using Kahn's algorithm.

The topological ordering is valid only after SCC compression.

The original directed graph may contain cycles and therefore may not admit a topological ordering.

## 8. Python Implementation

The Python program uses a domain-oriented graph representation.

### Implemented mechanisms

| Component | Responsibility |
|---|---|
| `DirectedGraph` | Stores vertices and directed edges |
| `GraphEdge` | Represents an individual directed edge |
| `Algorithm` | Identifies the selected algorithm |
| `SCCResult` | Stores components and performance information |
| `kosaraju()` | Performs two-pass decomposition |
| `tarjan()` | Performs low-link decomposition |
| `verify_partition()` | Checks complete vertex assignment |
| `verify_equivalence()` | Compares algorithm results |
| `condensation_graph()` | Compresses SCCs into a DAG |
| `topological_sort()` | Orders condensation vertices |

### Design decisions

The graph uses dictionaries containing adjacency lists.

Sets are used for visited and active membership checks.

The iterative implementations avoid recursion-depth problems.

The result structure includes a vertex-to-component mapping, allowing constant-time component lookup on average.

The test suite covers:

- Empty graphs.
- Disconnected graphs.
- Self-loops.
- Duplicate edges.
- A large directed cycle.
- Agreement between both algorithms.

The program also writes an analysis report to `scc_analysis.json`.

## 9. JavaScript Implementation

The JavaScript program emphasizes event-driven graph analysis and structured data handling.

### Implemented mechanisms

| Component | Responsibility |
|---|---|
| `DirectedGraph` | Encapsulates adjacency storage |
| `GraphError` | Represents graph validation failures |
| `kosaraju()` | Computes SCCs using two DFS passes |
| `tarjan()` | Computes SCCs using low-link values |
| `SCCAnalyzer` | Coordinates analysis |
| `EventEmitter` | Publishes graph-analysis lifecycle events |
| `createCondensationGraph()` | Produces the component DAG |
| `topologicalSort()` | Calculates dependency order |

### Event-driven behavior

The analyzer emits two events:

- `analysisStarted`
- `analysisCompleted`

This separates graph-analysis logic from monitoring and reporting behavior.

The asynchronous service uses Promise-based execution.

The algorithms themselves are synchronous CPU-bound operations. Wrapping them in Promises does not provide parallel CPU execution or prevent event-loop blocking for very large graphs.

For production workloads requiring non-blocking execution, worker threads or separate processing services are appropriate.

### Data handling

The graph uses `Map` and `Set` structures.

The `toJSON()` method exports a structured representation.

The `fromJSON()` method validates imported vertices and edges before constructing a graph.

The report is written through a temporary file and renamed after successful writing.

## 10. C++17 Implementation

The C++ implementation emphasizes explicit domain modeling and deterministic graph processing.

### Main components

| Component | Responsibility |
|---|---|
| `DirectedGraph` | Stores directed graph data |
| `SCCResult` | Stores component assignments |
| `SCCEngine` | Implements Kosaraju and Tarjan |
| `GovernanceEngine` | Validates equivalence and manages condensation |
| `buildExample()` | Creates the demonstration graph |
| `runTests()` | Verifies expected behavior |

The graph uses ordered maps for deterministic vertex traversal.

Vectors store adjacency lists.

Unordered sets support efficient membership checks.

The iterative algorithms use explicit frame structures to preserve DFS state.

The `GovernanceEngine` compares component assignments and validates the condensation DAG.

The large-cycle test uses 100,000 vertices to demonstrate that iterative traversal avoids recursive call-stack limitations.

### Engineering trade-offs

Ordered maps provide deterministic traversal but have higher lookup overhead than hash-based adjacency structures.

Vectors offer efficient sequential edge traversal and compact storage.

The implementation uses standard-library facilities only and requires no external dependencies.

## 11. Java 17 Implementation

The Java program presents an enterprise-oriented graph-analysis architecture.

### Domain model

The implementation defines:

- `Edge` as an immutable record.
- `SCCReport` as an immutable analysis result.
- `AnalysisReport` as a consolidated report.
- `DirectedGraph` as the graph aggregate.
- `KosarajuService` as the two-pass analysis service.
- `TarjanService` as the low-link analysis service.
- `CondensationService` as the DAG construction service.
- `GraphAnalysisService` as the analysis coordinator.

### Enterprise-oriented decisions

Immutable records prevent accidental modification of completed analysis results.

The graph encapsulates its adjacency structure.

Custom exceptions distinguish graph-related validation failures.

The analysis service verifies agreement between independent implementations before publishing the final report.

The condensation service produces an immutable external representation.

The graph supports disconnected vertices, self-loops, and duplicate-edge prevention.

## 12. PostgreSQL Implementation

The PostgreSQL script models graph data and SCC analysis as a relational workflow.

### Database structure

| Table | Purpose |
|---|---|
| `graphs` | Stores graph metadata |
| `vertices` | Stores graph vertices |
| `edges` | Stores directed relationships |
| `analysis_runs` | Stores analysis execution history |
| `scc_results` | Stores vertex-to-component assignments |

The schema uses composite foreign keys to ensure that edge endpoints belong to the same graph.

A unique constraint prevents duplicate directed edges within a graph.

Self-loops remain valid.

### Recursive reachability

The SQL function `strongly_connected_components()` uses a recursive CTE.

Its initial relation includes:

\[
(v,v)
\]

for every graph vertex.

This represents zero-length reachability.

The recursive term follows outgoing edges to calculate additional reachable pairs.

`UNION` removes duplicate pairs.

This is essential for terminating recursive evaluation in cyclic graphs.

### Mutual reachability

Two vertices belong to the same SCC if their reachability pairs exist in both directions.

The SQL implementation groups mutually reachable vertices and selects the minimum vertex identifier as the component identifier.

For example:

\[
SCC(0,1,4)=0
\]

The smallest vertex is used as a deterministic representative.

### Analysis persistence

The function `execute_scc_analysis()`:

1. Validates the graph.
2. Records vertex and edge counts.
3. Creates an analysis-run record.
4. Calculates SCC assignments.
5. Stores component membership.
6. Validates the assignment count.
7. Updates the analysis status.
8. Records completion time.

The operation runs within the calling transaction.

Historical analysis results are retained.

### Reporting

Two views support reporting:

- `v_component_summary`
- `v_analysis_report`

Additional queries provide:

- Vertex retrieval.
- Edge retrieval.
- Component-size aggregation.
- Assignment validation.
- Representative validation.
- Mutual-reachability evaluation.
- Condensation graph construction.
- Query-plan inspection.

### SQL implementation limitation

The recursive reachability approach is a relational method for calculating SCCs through mutual reachability.

It is not a direct implementation of either Kosaraju's DFS finishing-order procedure or Tarjan's low-link procedure.

Its intermediate reachability relation can become very large.

For large sparse graphs, an application-level linear-time implementation is generally more efficient.

The SQL implementation is useful when graph data must remain relational and SCC assignments must be integrated with database reporting and transactions.

## 13. Validation and Failure Conditions

The five implementations address important graph edge cases.

| Scenario | Expected behavior |
|---|---|
| Empty graph | Zero SCCs |
| Single isolated vertex | One singleton SCC |
| Multiple isolated vertices | One SCC per vertex |
| Self-loop | Valid singleton SCC unless connected bidirectionally to other vertices |
| Directed cycle | One SCC containing all cycle vertices |
| One-way connection | Does not merge two existing SCCs |
| Duplicate edge | Ignored or rejected according to the implementation |
| Unknown endpoint | Rejected during validation or prevented by database constraints |
| Long directed path | Processed without recursive DFS stack overflow |
| Multiple disconnected regions | Each region is decomposed independently |

### Partition validation

A correct SCC result must satisfy three conditions:

1. Every graph vertex appears in the result.
2. No graph vertex appears more than once.
3. Every vertex maps to exactly one component.

### Cross-algorithm validation

Kosaraju and Tarjan should produce equivalent partitions.

Comparing component identifiers directly is insufficient because their numbering can differ.

The implementations compare whether every pair of vertices belongs to the same component in both results.

For \(V\) vertices, this verification takes \(O(V^2)\) time.

It is suitable for demonstration and testing but should not be performed on every production graph when quadratic verification cost is unacceptable.

## 14. Practical Applications

### Dependency analysis

A package manager or build system can use SCCs to identify mutually dependent modules.

A component containing multiple modules represents a cyclic dependency group.

The condensation DAG provides the higher-level dependency structure.

### Microservice architecture

A directed service-dependency graph can identify tightly connected service groups.

An SCC containing multiple services indicates that each service can reach the others through directed dependency paths.

This can reveal architectural coupling and deployment complexity.

### Compiler construction

Compiler dependency analysis can use SCCs to identify mutually recursive definitions.

The condensation graph provides a dependency order between groups of definitions.

### Network analysis

SCC decomposition identifies regions in a directed communication or transition network where every vertex can reach every other vertex.

### State-transition systems

In a directed state-transition graph, SCCs identify groups of states that can mutually reach each other.

A condensation DAG exposes the larger progression between groups of states.

## 15. Performance and Production Considerations

Both Kosaraju and Tarjan achieve:

\[
O(V+E)
\]

time complexity when adjacency-list operations are efficient.

Implementation performance also depends on memory layout, allocation overhead, edge representation, and graph density.

### Graph representation

| Representation | Advantage | Limitation |
|---|---|---|
| Adjacency list | Efficient sparse-graph traversal | Additional references or container overhead |
| Adjacency matrix | Constant-time edge lookup | \(O(V^2)\) memory |
| Compressed sparse row | Compact sequential edge storage | More complex updates |

For large static graphs, compressed sparse row storage can improve cache locality.

### Production considerations

- Validate vertex identifiers and edge endpoints.
- Prevent accidental cross-graph edges.
- Define duplicate-edge behavior explicitly.
- Preserve deterministic component identifiers when required.
- Monitor graph size and memory consumption.
- Avoid recursive DFS on potentially deep graphs.
- Use transaction boundaries for persisted analysis results.
- Separate graph mutation from analysis snapshots.
- Record algorithm version and execution metadata for reproducibility.
- Avoid exposing untrusted graph files directly to unrestricted processing services.
- Apply input-size limits to imported graphs.
- Consider worker-based execution for large CPU-intensive JavaScript workloads.

### Algorithm selection

Choose Kosaraju when its two-pass structure and simple finishing-order explanation are useful.

Choose Tarjan when avoiding graph transposition and reducing auxiliary graph storage are priorities.

Both are correct linear-time SCC algorithms when their DFS invariants are maintained.

## 16. Integrated Workflow

The five implementations follow the same high-level graph-analysis workflow while using different engineering structures.

    Directed Graph
          |
          v
    Graph Validation
          |
          v
    Adjacency Representation
          |
          v
    +--------------------+
    |                    |
    v                    v
    Kosaraju             Tarjan
    Two DFS passes       One DFS traversal
    Transposed graph     Low-link values
    |                    |
    +---------+----------+
              |
              v
       SCC Partition
              |
              v
       Partition Validation
              |
              v
       Condensation DAG
              |
              v
       Topological Ordering
              |
              v
       Analysis and Reporting

The central mathematical requirement remains unchanged across all five implementations: every vertex must belong to exactly one maximal strongly connected component.
