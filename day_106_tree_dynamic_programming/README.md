# Tree Dynamic Programming

## 1. Problem description

Tree Dynamic Programming applies dynamic programming techniques to tree-shaped data structures.

Unlike linear arrays, trees have hierarchical relationships. A solution often depends on the solutions calculated for child nodes or neighboring subtrees.

This project implements four fundamental tree algorithms using Python 3, JavaScript, C++17, Java 17, and PostgreSQL.

All implementations solve the same underlying problem.

### Supported operations

1. Subtree sums: Calculate the sum of node weights in the subtree rooted at every node.
2. Maximum-weight independent set: Find the maximum total node weight such that no two selected nodes share an edge.
3. Tree diameter: Find the longest shortest path between any two nodes, measured in edges.
4. Rerooting DP: Calculate the sum of distances from every node to all other nodes.

The tree is initially rooted at node 1 for subtree calculations and bottom-up DP.

The maximum-weight independent set allows an empty selection. Therefore, its result cannot be negative.

## 2. Input format

All four programming implementations accept the following input:

    n
    w1 w2 ... wn
    u1 v1
    u2 v2
    ...
    u(n-1) v(n-1)

Where:

- n is the number of nodes.
- wi is the weight of node i.
- ui and vi represent an undirected edge.
- Nodes are numbered from 1 through n.
- Exactly n-1 edges must be supplied.
- The graph must be connected and contain no cycles.

Example:

    7
    3 2 1 10 1 3 2
    1 2
    1 3
    2 4
    2 5
    3 6
    3 7

The corresponding tree is:

             1
           /   \
          2     3
         / \   / \
        4   5 6   7

## 3. Algorithms and approaches

### 3.1 Tree traversal

An iterative depth-first traversal establishes:

- Parent of every node.
- Depth of every node.
- Processing order.

The traversal begins at node 1.

The reverse processing order guarantees that children are processed before their parents.

Iterative traversal avoids stack overflow on highly unbalanced trees.

### 3.2 Subtree sum DP

Define:

    subtree_sum[u] = weight[u] + SUM(subtree_sum[child])

Each node starts with its own weight.

Its children's subtree sums are added during bottom-up processing.

For the example:

    subtree_sum[4] = 10
    subtree_sum[5] = 1
    subtree_sum[2] = 2 + 10 + 1 = 13

The same calculation is applied to every node.

### 3.3 Maximum-weight independent set

An independent set is a collection of nodes in which no two selected nodes are directly connected.

Two DP states are maintained.

State 1: Select the current node.

    dp_take[u] =
        weight[u] + SUM(dp_skip[child])

State 2: Do not select the current node.

    dp_skip[u] =
        SUM(MAX(dp_take[child], dp_skip[child]))

When a node is selected, none of its children can be selected.

When a node is skipped, each child can independently choose its better state.

The final answer is:

    MAX(dp_take[root], dp_skip[root])

Both states are initialized correctly for negative node weights. The empty independent set remains a valid solution.

### 3.4 Tree diameter

The diameter is the longest path between any two nodes.

The implementation uses two BFS traversals:

1. Start BFS from node 1 and identify a farthest node A.
2. Start another BFS from A.
3. The maximum distance found in the second traversal is the diameter.

This approach works because the input is a tree.

The diameter is measured in edges rather than nodes.

### 3.5 Rerooting DP

Rerooting allows a tree DP result to be calculated for every possible root without independently traversing the entire tree.

First calculate the sum of distances from node 1:

    distance_sum[1] = SUM(depth[u])

Then calculate the result for every child:

    distance_sum[child] =
        distance_sum[parent] + n - 2 * subtree_size[child]

Explanation:

When moving the root from a parent to its child:

- Every node inside the child's subtree becomes one edge closer.
- Every node outside that subtree becomes one edge farther.

Therefore, the distance sum changes by:

    (nodes_outside - nodes_inside)

Which simplifies to:

    n - 2 * subtree_size[child]

This produces all distance sums in linear time.

## 4. Implementation details

### Python 3

File: tree_dp.py

Features:

- Lists for adjacency representation.
- Iterative DFS.
- Deque-based BFS.
- Reverse-order bottom-up DP.
- Type annotations.
- Input validation and exception handling.

Run:

    python tree_dp.py < input.txt

### JavaScript

File: tree_dp.js

Features:

- Node.js standard library.
- Array-based adjacency lists.
- Typed arrays for traversal metadata.
- Iterative DFS.
- Queue-based BFS.
- Explicit input validation.

Run:

    node tree_dp.js < input.txt

### C++17

File: tree_dp.cpp

Features:

- Vector-based adjacency representation.
- Long long for weight and distance calculations.
- Iterative DFS and BFS.
- Structured tree DP implementation.
- Exception-based input validation.
- Fast input/output configuration.

Compile:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic tree_dp.cpp -o tree_dp

Run:

    ./tree_dp < input.txt

On Windows PowerShell:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic tree_dp.cpp -o tree_dp.exe

    .\tree_dp.exe < input.txt

### Java 17

File: Main.java

Features:

- ArrayList adjacency representation.
- Primitive arrays for DP states.
- ArrayDeque for BFS.
- Iterative traversal.
- Buffered input.
- StringBuilder output.
- Long integer arithmetic.

Compile:

    javac Main.java

Run:

    java Main < input.txt

### PostgreSQL

File: tree_dp.sql

Features:

- Temporary input tables.
- Primary-key constraints.
- Input validation.
- Recursive CTE traversal.
- PL/pgSQL bottom-up DP.
- Rerooting calculations.
- Recursive diameter calculation.
- Final tabular results.

The SQL implementation includes a runnable seven-node example.

Execute:

    psql -U postgres -d your_database -f tree_dp.sql

Change the INSERT statements in the input section to run the SQL implementation against another tree.

The SQL script uses temporary tables and does not permanently modify application tables.

## 5. Expected output

For the supplied example:

    Subtree sums:
    22 13 6 10 1 3 2

    Maximum weight independent set:
    16

    Tree diameter:
    4

    Sum of distances:
    10 11 11 16 16 16 16

The maximum-weight independent set selects nodes 2, 4, 6, and 7.

Their combined weight is:

    2 + 10 + 3 + 2 = 17

Correction to the expected independent-set value: the correct result is 17.

The subtree sums are calculated with node 1 as the root.

The distance sums represent the sum of edge distances from each node to all seven nodes, including distance zero to itself.

## 6. Complexity analysis

Let:

- V represent the number of vertices.
- E represent the number of edges.

For a tree:

    E = V - 1

| Operation | Time complexity | Space complexity |
|---|---|---|
| Adjacency construction | O(V) | O(V) |
| Tree traversal | O(V) | O(V) |
| Subtree sum DP | O(V) | O(V) |
| Independent set DP | O(V) | O(V) |
| First BFS | O(V) | O(V) |
| Second BFS | O(V) | O(V) |
| Rerooting DP | O(V) | O(V) |
| Complete algorithm | O(V) | O(V) |

The complete programming implementations use linear time and linear auxiliary space.

The PostgreSQL version uses recursive CTEs and procedural updates. Its execution overhead can be higher than the native programming implementations, especially for large trees.

## 7. Validation and edge cases

The implementations handle or validate the following situations:

1. Empty input.
2. Invalid node count.
3. Missing node weights.
4. Missing edges.
5. Invalid node identifiers.
6. Self-loops.
7. Cyclic graphs.
8. Disconnected graphs.
9. Single-node trees.
10. Negative node weights.
11. Zero node weights.
12. Deeply unbalanced trees.

The C++ and Java implementations use 64-bit integers for weight sums and distance calculations.

Python uses arbitrary-precision integers.

JavaScript uses safe integer validation for input values. Its arithmetic results should remain within JavaScript's safe integer range for exact calculations.

For PostgreSQL, NUMERIC is used for independent-set DP values to reduce integer overflow risk.

## 8. Technical considerations

### Why iterative traversal?

A recursive DFS can exceed the language's recursion limit when a tree resembles a long chain.

An iterative stack avoids this limitation and supports large trees.

### Why reverse traversal order?

Every parent must be calculated after its children.

Reversing the DFS processing order guarantees that all child states are available before calculating the parent state.

### Why rerooting?

Running a separate DFS from every node would require O(V²) time.

Rerooting reuses the parent result and subtree sizes to calculate every node's answer in O(V).

### Why two BFS traversals?

For an unweighted tree, two BFS traversals efficiently determine the diameter without calculating every pairwise distance.

### Weighted versus unweighted trees

Node weights affect subtree sums and the maximum-weight independent set.

The diameter and distance-sum calculations use unweighted edges, where each edge has a distance of one.

For weighted-edge trees, the BFS-based diameter and rerooting formulas must be adapted to account for edge lengths.

## 9. Learning outcomes

This project demonstrates important tree DP concepts:

- Rooted tree representation.
- Parent-child relationships.
- Postorder processing.
- Bottom-up dynamic programming.
- Multiple DP states per node.
- Maximum-weight independent sets.
- Subtree aggregation.
- Tree diameter.
- Rerooting techniques.
- Iterative DFS and BFS.
- Recursive SQL queries.
- Cross-language algorithm implementation.

These techniques form the foundation for more advanced problems involving tree matching, vertex covers, longest paths, centroid decomposition, subtree queries, and rerooting optimization.
