#!/usr/bin/env python3
"""
Bridges and Articulation Points in Undirected Graphs.

Implements Tarjan's DFS low-link algorithm using an iterative DFS traversal.
Supports disconnected graphs, isolated vertices, parallel edges and self-loops.

Complexity:
    Time:  O(V + E)
    Space: O(V + E)
"""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Iterable


@dataclass(frozen=True)
class Edge:
    edge_id: int
    u: int
    v: int


@dataclass
class GraphAnalysis:
    discovery: list[int]
    low: list[int]
    parent: list[int]
    bridges: list[tuple[int, int, int]]
    articulation_points: list[int]
    connected_components: int
    traversal_order: list[int]

    def display(self) -> None:
        print("\nDISCOVERY TIMES")
        print(self.discovery)

        print("\nLOW-LINK VALUES")
        print(self.low)

        print("\nPARENT VERTICES")
        print(self.parent)

        print("\nBRIDGES")
        if self.bridges:
            for edge_id, u, v in self.bridges:
                print(f"Edge {edge_id}: {u} -- {v}")
        else:
            print("No bridges found.")

        print("\nARTICULATION POINTS")
        print(self.articulation_points or "None")

        print("\nCONNECTED COMPONENTS")
        print(self.connected_components)

        print("\nDFS TRAVERSAL")
        print(self.traversal_order)


class UndirectedGraph:
    """
    Undirected multigraph represented by adjacency lists.

    Each edge has a unique identifier. Tracking edge identifiers instead
    of only parent vertices correctly handles parallel edges.
    """

    def __init__(self, vertex_count: int):
        if not isinstance(vertex_count, int) or isinstance(vertex_count, bool):
            raise TypeError("Vertex count must be an integer.")

        if vertex_count < 0:
            raise ValueError("Vertex count cannot be negative.")

        self.vertex_count = vertex_count
        self.adjacency: list[list[tuple[int, int]]] = [
            [] for _ in range(vertex_count)
        ]
        self.edges: list[Edge] = []

    def _validate_vertex(self, vertex: int) -> None:
        if not isinstance(vertex, int) or isinstance(vertex, bool):
            raise TypeError("Vertex identifiers must be integers.")

        if not 0 <= vertex < self.vertex_count:
            raise ValueError(f"Invalid vertex: {vertex}")

    def add_edge(self, u: int, v: int) -> int:
        self._validate_vertex(u)
        self._validate_vertex(v)

        edge_id = len(self.edges)
        edge = Edge(edge_id, u, v)

        self.edges.append(edge)

        # An undirected edge is stored in both adjacency lists.
        # Self-loops are represented twice and do not become bridges.
        self.adjacency[u].append((v, edge_id))
        self.adjacency[v].append((u, edge_id))

        return edge_id

    def analyze(self) -> GraphAnalysis:
        """
        Iterative Tarjan DFS.

        Discovery[u]:
            Time at which vertex u is first visited.

        Low[u]:
            Earliest discovery time reachable from the DFS subtree of u
            using tree edges and at most one back edge.

        Bridge condition:
            Low[v] > Discovery[u]

        Non-root articulation condition:
            Low[v] >= Discovery[u]

        Root articulation condition:
            Root has more than one DFS child.
        """

        n = self.vertex_count

        discovery = [-1] * n
        low = [-1] * n
        parent = [-1] * n
        parent_edge = [-1] * n
        child_count = [0] * n
        next_neighbor = [0] * n
        is_articulation = [False] * n

        bridges: list[tuple[int, int, int]] = []
        traversal_order: list[int] = []

        timer = 0
        components = 0

        for root in range(n):
            if discovery[root] != -1:
                continue

            components += 1

            discovery[root] = timer
            low[root] = timer
            timer += 1

            traversal_order.append(root)

            # Each stack element is a vertex. next_neighbor stores
            # the next adjacency entry to inspect for that vertex.
            stack = [root]

            while stack:
                u = stack[-1]

                if next_neighbor[u] < len(self.adjacency[u]):
                    v, edge_id = self.adjacency[u][next_neighbor[u]]
                    next_neighbor[u] += 1

                    # Ignore only the exact tree edge, not every edge
                    # connecting u to its parent.
                    if edge_id == parent_edge[u]:
                        continue

                    if discovery[v] == -1:
                        parent[v] = u
                        parent_edge[v] = edge_id
                        child_count[u] += 1

                        discovery[v] = timer
                        low[v] = timer
                        timer += 1

                        traversal_order.append(v)
                        stack.append(v)

                    else:
                        # A visited neighbor can provide a back edge.
                        low[u] = min(low[u], discovery[v])

                else:
                    # All neighbors of u have been processed.
                    stack.pop()

                    p = parent[u]

                    if p != -1:
                        # Propagate the child's low-link value upward.
                        low[p] = min(low[p], low[u])

                        # Removing this tree edge disconnects the
                        # subtree when no back edge reaches p or above.
                        if low[u] > discovery[p]:
                            edge = self.edges[parent_edge[u]]
                            bridges.append(
                                (edge.edge_id, min(edge.u, edge.v),
                                 max(edge.u, edge.v))
                            )

                        # A non-root vertex is an articulation point
                        # if one child cannot reach an ancestor of p.
                        if parent[p] != -1 and low[u] >= discovery[p]:
                            is_articulation[p] = True

                    elif child_count[u] > 1:
                        # DFS root has a special articulation condition.
                        is_articulation[u] = True

        bridges.sort(key=lambda item: (item[1], item[2], item[0]))

        articulation_points = [
            vertex
            for vertex, marked in enumerate(is_articulation)
            if marked
        ]

        return GraphAnalysis(
            discovery=discovery,
            low=low,
            parent=parent,
            bridges=bridges,
            articulation_points=articulation_points,
            connected_components=components,
            traversal_order=traversal_order,
        )

    def is_two_edge_connected(self) -> bool:
        """A nonempty connected graph is two-edge-connected if it has no bridges."""
        if self.vertex_count == 0:
            return False

        result = self.analyze()

        return (
            result.connected_components == 1
            and len(result.bridges) == 0
        )

    def is_biconnected(self) -> bool:
        """A connected graph without articulation points is biconnected."""
        if self.vertex_count < 2:
            return False

        result = self.analyze()

        return (
            result.connected_components == 1
            and len(result.articulation_points) == 0
        )


def build_graph(
    vertex_count: int,
    edges: Iterable[tuple[int, int]]
) -> UndirectedGraph:
    graph = UndirectedGraph(vertex_count)

    for u, v in edges:
        graph.add_edge(u, v)

    return graph


def demonstrate_basic_graph() -> GraphAnalysis:
    """
    Graph:

        0 ----- 1 ----- 2
                |       |
                |       |
                3 ----- 4 ----- 5

    Additional connections:
        2 -- 3
        3 -- 4

    The graph contains a cycle among vertices 1, 2, 3 and 4.
    """

    graph = build_graph(
        6,
        [
            (0, 1),
            (1, 2),
            (1, 3),
            (2, 3),
            (2, 4),
            (3, 4),
            (4, 5),
        ],
    )

    result = graph.analyze()

    result.display()

    assert result.bridges == [
        (0, 0, 1),
        (6, 4, 5),
    ]

    assert result.articulation_points == [1, 4]
    assert result.connected_components == 1

    return result


def demonstrate_parallel_edges() -> None:
    """Parallel edges prevent either copy from being a bridge."""

    graph = build_graph(
        3,
        [
            (0, 1),
            (0, 1),
            (1, 2),
        ],
    )

    result = graph.analyze()

    assert result.bridges == [(2, 1, 2)]
    assert result.articulation_points == [1]

    print("\nParallel edge test passed.")


def demonstrate_disconnected_graph() -> None:
    graph = build_graph(
        7,
        [
            (0, 1),
            (1, 2),
            (3, 4),
            (4, 5),
            (5, 3),
        ],
    )

    result = graph.analyze()

    assert result.connected_components == 3
    assert result.bridges == [(0, 0, 1), (1, 1, 2)]
    assert result.articulation_points == [1]

    print("\nDisconnected graph test passed.")


def demonstrate_edge_cases() -> None:
    # Empty graph.
    empty = UndirectedGraph(0)
    assert empty.analyze().connected_components == 0

    # One isolated vertex.
    isolated = UndirectedGraph(1)
    assert isolated.analyze().articulation_points == []
    assert isolated.analyze().bridges == []

    # A self-loop does not create a bridge.
    self_loop = build_graph(1, [(0, 0)])
    assert self_loop.analyze().bridges == []

    # A path has every edge as a bridge.
    path = build_graph(4, [(0, 1), (1, 2), (2, 3)])
    result = path.analyze()

    assert len(result.bridges) == 3
    assert result.articulation_points == [1, 2]

    print("\nEdge-case tests passed.")


def demonstrate_invalid_input() -> None:
    try:
        graph = UndirectedGraph(3)
        graph.add_edge(0, 3)
    except ValueError as error:
        print(f"\nExpected validation error: {error}")


def performance_information() -> None:
    print("\nCOMPLEXITY")
    print("Time:  O(V + E)")
    print("Space: O(V + E)")
    print("Each vertex is discovered once.")
    print("Each undirected edge is examined a constant number of times.")
    print("Iterative DFS avoids Python recursion-depth failures.")


def main() -> None:
    print("=" * 60)
    print("BRIDGES AND ARTICULATION POINTS")
    print("TARJAN LOW-LINK DFS ALGORITHM")
    print("=" * 60)

    demonstrate_basic_graph()
    demonstrate_parallel_edges()
    demonstrate_disconnected_graph()
    demonstrate_edge_cases()
    demonstrate_invalid_input()

    graph = build_graph(
        5,
        [(0, 1), (1, 2), (2, 3), (3, 0), (2, 4)],
    )

    print("\nCONNECTIVITY CLASSIFICATION")
    print("Two-edge-connected:", graph.is_two_edge_connected())
    print("Biconnected:", graph.is_biconnected())

    performance_information()


if __name__ == "__main__":
    main()
