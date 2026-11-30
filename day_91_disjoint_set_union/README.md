# Disjoint Set Union (Union-Find)

## 1. Problem Definition

Disjoint Set Union (DSU), also known as Union-Find, is a data structure that maintains a collection of mutually disjoint sets.

It efficiently supports two fundamental operations:

- `find(x)`: Identifies the representative of the set containing element `x`.
- `union(a, b)`: Combines the sets containing elements `a` and `b`.

DSU is particularly useful when relationships are continuously added to an initially disconnected collection of elements and connectivity queries must be answered efficiently.

Typical applications include:

- Connected components in undirected graphs.
- Computer network connectivity.
- Cycle detection.
- Social network grouping.
- Image segmentation.
- Island counting.
- Infrastructure dependency analysis.
- Minimum spanning tree algorithms.

The five implementations use the same fundamental algorithm but demonstrate different approaches to modeling, execution, validation, and persistence.

## 2. Mathematical Foundation

Let the universe of elements be:

\[
U = \{1,2,\ldots,n\}
\]

A disjoint-set collection partitions this universe into subsets:

\[
S = \{S_1,S_2,\ldots,S_k\}
\]

These subsets satisfy two conditions:

1. Every element belongs to exactly one subset.
2. No two different subsets share an element.

For example:

\[
S = \{\{1,2,3\},\{4,5\},\{6,7\}\}
\]

There are seven elements and three connected components.

Initially, every element forms its own set:

\[
S = \{\{1\},\{2\},\ldots,\{n\}\}
\]

A successful union reduces the number of components by one.

\[
C_{\text{new}} = C_{\text{old}} - 1
\]

An unsuccessful union does not change the partition because both elements already belong to the same set.

## 3. Internal Data Structure

The implementations represent each disjoint set as a rooted tree.

Every element maintains a parent reference.

The representative, also called the root, is the element whose parent points to itself.

Example:

    Initial:
    1    2    3    4    5

    After union(1, 2):
         1       3    4    5
         |
         2

    After union(2, 3):
             1       4    5
           /   \
          2     3

The parent relationship represents membership, not a direct graph edge.

For example, if the parent of node 3 is node 1, this does not necessarily mean that the original graph contains an edge between nodes 1 and 3.

The data structure uses three principal properties.

| Property | Meaning |
|---|---|
| Parent | Immediate parent of an element |
| Rank | Approximate upper bound on tree height |
| Component size | Number of elements in a component |

The component counter records the number of distinct sets.

## 4. Find Operation

The `find` operation identifies the representative of an element.

Its primary purpose is to determine whether two elements belong to the same connected component.

Two elements are connected if:

\[
find(a) = find(b)
\]

### 4.1 Basic Find

The basic algorithm follows parent pointers until it reaches a root.

    find(x):
        while parent[x] != x:
            x = parent[x]
        return x

Without optimization, a poorly structured tree can become a long chain.

A sequence of parent relationships might look like:

    1 → 2 → 3 → 4 → 5 → 6

Searching for the representative of node 1 would require traversing several parent references.

### 4.2 Path Compression

Path compression reduces the height of trees during find operations.

After finding the root, every visited element is redirected to that root.

Before compression:

    1 → 2 → 3 → 4 → 5

After compression:

    1 ─┐
    2 ─┤
    3 ─┤→ 5
    4 ─┤
    5 ─┘

Subsequent find operations require substantially fewer parent traversals.

The Python, JavaScript, C++17, and Java 17 implementations use iterative path compression.

The PostgreSQL implementation performs equivalent parent updates through database statements.

Iterative compression avoids recursion-depth limitations and reduces dependence on the programming language's call stack.

## 5. Union Operation

The `union` operation combines two different components.

Its procedure is:

1. Find the representative of the first element.
2. Find the representative of the second element.
3. Check whether the representatives are equal.
4. If they are equal, return without modifying the structure.
5. Otherwise, connect the two representative trees.
6. Update the component counter.

Example:

    Initial components:

    {1, 2}    {3, 4}    {5}

    union(2, 3)

    Result:

    {1, 2, 3, 4}    {5}

The operation modifies the internal representation of the partition rather than modifying the original graph's edges.

## 6. Union by Rank

Union by rank controls tree height.

Rank is an upper bound on the height of a tree under the union-by-rank strategy.

The rules are:

- Attach the lower-rank root beneath the higher-rank root.
- If both ranks are equal, select one root as the new representative.
- Increase the selected root's rank by one when equal-rank trees are combined.

Example:

    Tree A, rank 2:

           1
          / \
         2   3

    Tree B, rank 1:

         4
         |
         5

    Union(A, B):

           1
         / | \
        2  3  4
              |
              5

The smaller-rank tree is attached beneath the larger-rank tree.

Rank is not necessarily the exact height after path compression.

Path compression can reduce actual tree height without decreasing the stored rank.

### 6.1 Rank Versus Component Size

Rank and size are different properties.

| Property | Rank | Component size |
|---|---|---|
| Meaning | Height-related balancing value | Number of elements |
| Updated during union | According to rank comparison | Added after successful union |
| Reduced by path compression | No | No |
| Typical use | Tree balancing | Component statistics |

The implementations maintain both properties to demonstrate balancing and component-size queries.

Only the representative's component size is authoritative.

## 7. Time and Space Complexity

Let:

- \(n\) represent the number of elements.
- \(m\) represent the number of find and union operations.
- \(\alpha(n)\) represent the inverse Ackermann function.

With path compression and union by rank:

\[
O(m\alpha(n))
\]

This is the amortized complexity of a sequence of operations.

For practical input sizes, the inverse Ackermann function grows extremely slowly.

| Operation | Complexity |
|---|---|
| Initializing n elements | \(O(n)\) |
| Find with both optimizations | Amortized \(O(\alpha(n))\) |
| Union with both optimizations | Amortized \(O(\alpha(n))\) |
| Connectivity query | Amortized \(O(\alpha(n))\) |
| Enumerating components | \(O(n\alpha(n))\) |
| Component count | \(O(1)\) |
| Component size lookup | Amortized \(O(\alpha(n))\) |
| Storage | \(O(n)\) |

The complexity of component enumeration includes representative lookup for each element. Sorting the resulting groups, as performed by the implementations, adds sorting overhead.

Without the two optimizations, an unbalanced tree can have linear height.

## 8. Connected Components in Undirected Graphs

A connected component is a maximal set of vertices in which every pair of vertices has a path between them.

Consider this graph:

    1 ----- 2 ----- 3

    4 ----- 5

    6 ----- 7 ----- 8

Its connected components are:

\[
C_1 = \{1,2,3\}
\]

\[
C_2 = \{4,5\}
\]

\[
C_3 = \{6,7,8\}
\]

There are three components.

To determine connected components using DSU:

1. Initialize every vertex as an independent set.
2. Process every undirected edge.
3. Execute union on the edge's endpoints.
4. Group vertices by their representative.

For \(V\) vertices and \(E\) edges, the processing complexity is:

\[
O(V + E\alpha(V))
\]

This makes DSU suitable for large connectivity workloads.

## 9. Cycle Detection

DSU can detect cycles in an undirected graph.

For every edge \((u,v)\):

- If `find(u)` and `find(v)` return different representatives, merge the components.
- If both representatives are equal, the edge connects vertices already connected through another path.

That edge creates a cycle when processed in an undirected graph.

Example:

    1 ----- 2
    |       |
    |       |
    4 ----- 3

The first three edges can construct a spanning tree.

Adding the final edge creates a cycle.

The Python and C++17 implementations include redundant-edge detection.

A redundant edge is one that does not merge two previously separate components.

## 10. Application: Network Connectivity

A computer network can be modeled as an undirected graph.

| Network concept | DSU representation |
|---|---|
| Computer | Element |
| Network connection | Edge |
| Connected network | Component |
| Component representative | Root |
| Network merge | Union |
| Reachability | Find comparison |

Suppose eight computers form three disconnected groups.

The minimum number of additional connections needed to connect all components is:

\[
C-1
\]

where \(C\) is the current component count.

For three components:

\[
3-1=2
\]

This result assumes arbitrary new connections between components are permitted.

DSU can determine the number of additional connections required, but it does not independently determine whether a particular physical connection is permitted by network topology, security policy, or infrastructure constraints.

## 11. Application: Province Detection

A province is a group of cities connected directly or indirectly.

An adjacency matrix represents city relationships.

For \(n\) cities:

\[
M[i][j] =
\begin{cases}
1 & \text{if cities i and j are connected}\\
0 & \text{otherwise}
\end{cases}
\]

Each city begins as an individual component.

The algorithm processes the upper triangular portion of the matrix when the matrix represents an undirected graph.

For every connection:

\[
union(i,j)
\]

The resulting component count represents the number of provinces.

The Python and C++17 implementations demonstrate this application.

The matrix must be square. For an undirected graph, its connectivity information must also be consistent with an undirected relationship.

## 12. Application: Number of Islands

An island is a connected group of land cells surrounded by water.

A two-dimensional grid can be converted into a one-dimensional DSU index.

For a grid with \(R\) rows and \(C\) columns:

\[
id(r,c)=rC+c
\]

This mapping provides a unique identifier for each cell.

For four-directional connectivity, the relevant neighbors are:

- Above.
- Below.
- Left.
- Right.

The Python and C++17 implementations process previously visited neighbors to avoid duplicate unions.

Water cells are not included in the initial land-element collection.

The number of remaining DSU components equals the number of islands.

For a grid containing only land and water, the algorithm has:

\[
O(RC\alpha(RC))
\]

amortized processing complexity and \(O(RC)\) space complexity.

Diagonal adjacency is excluded. A different neighbor definition is necessary if eight-directional connectivity is required.

## 13. Python Implementation

The Python implementation uses a dataclass-based DSU model.

Its main components are:

| Component | Responsibility |
|---|---|
| `DisjointSetUnion` | Parent, rank, size, and component management |
| `NetworkConnectivity` | Computer network modeling |
| `GraphAlgorithms` | Province, island, and cycle applications |
| `DSUError` | Domain-specific validation errors |
| `TestDisjointSetUnion` | Automated correctness tests |

Dictionaries provide flexible element identifiers.

Sets and tuples support connection tracking.

The implementation supports dynamic element insertion through `add()`.

An existing element can be added again without changing the component count.

The validation method checks structural properties such as parent existence, root count, and component-size validity.

The unit tests cover:

- Initialization.
- Successful union.
- Repeated union.
- Transitive connectivity.
- Component sizes.
- Dynamic insertion.
- Unknown elements.
- Empty collections.
- Cycle detection.
- Island detection.
- Structural invariants.

The network implementation tracks connections separately from DSU membership. This distinction is important because DSU stores component relationships rather than the complete original graph.

## 14. JavaScript Implementation

The JavaScript implementation adopts an event-driven network monitoring model.

It uses:

- `Map` for parent, rank, and size storage.
- `EventEmitter` for network events.
- Private class fields for encapsulation.
- `Promise` and `async` functions for batch processing.
- `Set`-like connectivity semantics through representative comparison.
- Assertions for automated verification.

The principal classes are:

| Class | Responsibility |
|---|---|
| `DisjointSet` | Core union-find operations |
| `ConnectivityMonitor` | Network monitoring and reporting |
| `ConnectionProcessor` | Sequential asynchronous batch processing |
| `DSUError` | Validation and operational errors |

Three events are exposed:

- `nodeAdded`
- `componentMerged`
- `redundantConnection`

The event model separates the internal connectivity algorithm from external monitoring logic.

The batch processor handles invalid records independently and preserves the results of previously processed records.

Sequential processing is deliberate. Concurrent union operations against the same DSU instance would require synchronization to avoid inconsistent parent and rank updates.

The asynchronous implementation provides cooperative scheduling, not parallel execution.

## 15. C++17 Implementation

The C++17 implementation uses contiguous vectors for DSU storage.

This design provides efficient indexed access and avoids the additional allocation overhead associated with per-element objects.

Its principal components are:

| Component | Responsibility |
|---|---|
| `DisjointSet` | Core connectivity algorithm |
| `NetworkGovernance` | Network management |
| `GraphAlgorithms` | Graph application algorithms |
| `Connection` | Undirected edge representation |
| `DSUError` | Domain-specific exceptions |

The implementation uses:

- `std::vector` for parent, rank, and component size.
- `std::unordered_map` for grouping representatives.
- `std::iota` for initialization.
- `std::sort` for deterministic component reporting.
- `std::move` for transferring component vectors.
- `assert` for test verification.

Node identifiers are zero-based integers in the range:

\[
0 \leq x < n
\]

This makes vector indexing efficient.

The C++ implementation records successful and redundant connections separately.

It also validates the parent structure and verifies that the stored component count matches the number of roots.

## 16. Java 17 Implementation

The Java implementation models network connectivity as an enterprise service.

It separates domain types, algorithmic operations, and application-level services.

The main types are:

| Type | Responsibility |
|---|---|
| `Connection` | Immutable connection record |
| `ConnectionResult` | Result of a connection operation |
| `NetworkReport` | Network reporting structure |
| `ConnectionStatus` | Connection operation outcome |
| `NetworkState` | Overall network condition |
| `DisjointSet` | Union-find implementation |
| `ConnectivityService` | Service contract |
| `EnterpriseNetworkService` | Connectivity service implementation |
| `NetworkAnalytics` | Network statistics |

Java records provide immutable representations for connection inputs and operation results.

The service layer validates all endpoints in a batch before applying the batch.

This provides predictable failure handling for invalid node references.

It does not provide full transactional rollback if an unexpected runtime failure occurs during processing. A persistent production implementation would need a database transaction or an explicit rollback mechanism.

The implementation uses collections and streams for component reporting, statistics, and immutable result lists.

Java assertions require the `-ea` runtime option to be enabled.

## 17. PostgreSQL Implementation

The PostgreSQL script implements DSU as persistent relational state.

It introduces a dedicated `connectivity` schema.

The database model contains:

| Table | Purpose |
|---|---|
| `network` | Network definitions |
| `network_node` | Computers and infrastructure devices |
| `network_edge` | Actual undirected connections |
| `dsu_state` | Network-level component count |
| `dsu_node` | Parent, rank, and component-size information |

The model deliberately separates actual network edges from DSU parent relationships.

A DSU parent relationship is an internal algorithmic relationship. It is not necessarily an actual network connection.

### 17.1 Registration

The `register_node_in_dsu()` trigger automatically creates an initial singleton set when a network node is registered.

Each new node initially has:

\[
parent(x)=x
\]

\[
rank(x)=0
\]

\[
size(x)=1
\]

The network component count increases by one.

### 17.2 Find

The `dsu_find()` function:

1. Validates that the requested element exists.
2. Traverses parent relationships to locate the root.
3. Updates traversed parent references to the root.
4. Returns the representative.

### 17.3 Union

The `dsu_union()` function:

1. Locks the network's state row.
2. Finds both representatives.
3. Returns false if they are equal.
4. Retrieves rank and component-size information.
5. Attaches the lower-rank tree to the higher-rank tree.
6. Updates component size.
7. Updates rank when necessary.
8. Decreases the component counter.

The state-row lock serializes DSU mutations for the same network when callers use appropriate transactions.

### 17.4 Connectivity Queries

The `dsu_connected()` function compares two representatives.

The `dsu_component_size()` function retrieves the size associated with the representative.

The `connected_component_members` view provides a relational report based on the stored DSU relationships.

### 17.5 Integrity Constraints

The schema includes:

- Primary keys.
- Foreign keys.
- Unique network and node relationships.
- Nonnegative rank constraints.
- Positive component-size constraints.
- Self-connection restrictions.
- Canonical edge ordering.
- Unique undirected edges.

These constraints protect relational integrity.

The database does not automatically guarantee that every manually modified DSU parent relationship is logically correct. Direct writes to the DSU tables should therefore be restricted.

## 18. Important Distinctions

DSU is not a complete graph representation.

| Concept | DSU | Graph representation |
|---|---|---|
| Parent relationship | Yes | Not required |
| Original edge list | Not inherently | Yes |
| Adjacency information | No | Yes |
| Connectivity queries | Efficient | Depends on algorithm |
| Component merging | Direct operation | Requires graph processing |
| Shortest paths | Not supported | Supported by separate algorithms |
| Path reconstruction | Not supported | Possible with graph traversal |

DSU cannot independently answer:

- What is the shortest path between two vertices?
- Which exact edges connect two vertices?
- What is the distance between two nodes?
- What happens when an existing edge is deleted?
- What is the direction of a connection?

These questions require additional graph structures and algorithms.

## 19. Limitations and Advanced Considerations

### 19.1 Edge Deletion

Standard DSU supports merging components but does not efficiently support arbitrary edge deletion.

Suppose:

    1 ----- 2 ----- 3

All three nodes belong to one component.

Removing the connection between 2 and 3 may split the component.

DSU does not retain enough information to determine whether another path still connects the two resulting groups.

Dynamic connectivity with deletions requires more advanced techniques, such as offline processing with rollback DSU or specialized dynamic graph structures.

### 19.2 Rollback DSU

Rollback DSU records changes made during union operations.

When a rollback is requested, previously modified parent, rank, size, and component-count values can be restored.

A rollback implementation usually avoids ordinary path compression because path compression can modify many parent pointers during one find operation.

Union by size or rank without path compression provides predictable tree height and simpler rollback bookkeeping.

### 19.3 Concurrency

A conventional DSU instance is not automatically thread-safe.

Concurrent union operations can modify shared parent and rank values.

Parallel implementations require synchronization or specialized concurrent algorithms.

The PostgreSQL implementation uses a per-network state-row lock for mutation serialization. The JavaScript implementation uses sequential batch processing.

### 19.4 Distributed Systems

A single DSU structure is generally unsuitable for independently modified distributed replicas without a coordination strategy.

Two replicas can make conflicting component-merging decisions.

Distributed connectivity requires consistent ownership, coordination, synchronization, or periodic graph reconciliation.

### 19.5 Directed Graphs

Standard DSU models undirected connectivity.

It does not compute strongly connected components or reachability in directed graphs.

Algorithms such as Tarjan's or Kosaraju's are appropriate for strongly connected component detection.

## 20. Practical Design Considerations

| Requirement | Appropriate approach |
|---|---|
| Many connectivity queries | DSU with path compression |
| Large graph with static edges | DSU or DFS/BFS |
| Minimum spanning tree | Kruskal's algorithm with DSU |
| Undirected cycle detection | DSU |
| Dynamic edge insertion | DSU |
| Arbitrary edge deletion | Dynamic connectivity structure |
| Shortest path | BFS, Dijkstra, or another path algorithm |
| Directed strongly connected components | Tarjan's or Kosaraju's algorithm |
| Network component statistics | DSU with component-size tracking |

For large datasets, vector-based storage is generally efficient when identifiers are dense integers.

Map-based storage is useful when identifiers are sparse or dynamically assigned.

Database-backed DSU introduces persistence and transactional requirements that do not exist in an ordinary in-memory implementation.

The correct implementation therefore depends on the required operations, data volume, identifier model, persistence requirements, and concurrency model.

## 21. Execution and Validation

The source files use standard language facilities without third-party dependencies.

| Implementation | Execution |
|---|---|
| Python | Run the script using Python 3.10 or later |
| JavaScript | Run with Node.js |
| C++17 | Compile with `g++ -std=c++17` |
| Java 17 | Compile and run `Main.java` with assertions enabled |
| PostgreSQL | Execute the SQL script against a PostgreSQL database |

The C++17 implementation uses standard assertions for testing.

The Java implementation uses Java assertions, which should be enabled at runtime.

The Python and JavaScript implementations execute their tests as part of the program.

The PostgreSQL script creates its schema, database objects, sample data, functions, triggers, procedures, indexes, and reporting queries within a transaction.

The sample workflows demonstrate successful unions, redundant connections, connected components, connectivity queries, and component reporting.
