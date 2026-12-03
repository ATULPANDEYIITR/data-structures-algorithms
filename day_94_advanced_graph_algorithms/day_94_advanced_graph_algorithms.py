from __future__ import annotations

from collections import defaultdict, deque
from dataclasses import dataclass
from enum import Enum
from typing import Iterable


class GraphError(Exception):
    """Raised when graph operations receive invalid input."""


class GraphType(Enum):
    DIRECTED = "directed"
    UNDIRECTED = "undirected"


@dataclass
class Graph:
    vertices: set[int]
    adjacency: dict[int, list[int]]
    graph_type: GraphType = GraphType.UNDIRECTED

    @classmethod
    def create(
        cls,
        vertices: Iterable[int],
        edges: Iterable[tuple[int, int]],
        directed: bool = False,
    ) -> Graph:
        vertex_set = set(vertices)

        if not vertex_set:
            raise GraphError("A graph must contain at least one vertex.")

        if any(not isinstance(v, int) for v in vertex_set):
            raise GraphError("Vertices must be integers.")

        adjacency = {v: [] for v in vertex_set}

        for u, v in edges:
            if u not in vertex_set or v not in vertex_set:
                raise GraphError(f"Invalid edge: ({u}, {v})")

            adjacency[u].append(v)

            if not directed and u != v:
                adjacency[v].append(u)

        for neighbors in adjacency.values():
            neighbors.sort()

        return cls(
            vertex_set,
            adjacency,
            GraphType.DIRECTED if directed else GraphType.UNDIRECTED,
        )

    def validate_undirected(self) -> None:
        if self.graph_type != GraphType.UNDIRECTED:
            raise GraphError("This algorithm requires an undirected graph.")

    def edge_count(self) -> int:
        total = sum(map(len, self.adjacency.values()))
        return total if self.graph_type == GraphType.DIRECTED else (
            total + sum(
                1 for v in self.vertices
                if v in self.adjacency[v]
            )
        ) // 2


def breadth_first_search(graph: Graph, start: int) -> list[int]:
    """O(V + E) breadth-first traversal."""

    if start not in graph.vertices:
        raise GraphError("Starting vertex does not exist.")

    visited = {start}
    queue = deque([start])
    order = []

    while queue:
        vertex = queue.popleft()
        order.append(vertex)

        for neighbor in graph.adjacency[vertex]:
            if neighbor not in visited:
                visited.add(neighbor)
                queue.append(neighbor)

    return order


def depth_first_search(graph: Graph, start: int) -> list[int]:
    """Iterative DFS avoids recursive stack overflow."""

    if start not in graph.vertices:
        raise GraphError("Starting vertex does not exist.")

    visited = set()
    stack = [start]
    order = []

    while stack:
        vertex = stack.pop()

        if vertex in visited:
            continue

        visited.add(vertex)
        order.append(vertex)

        for neighbor in reversed(graph.adjacency[vertex]):
            if neighbor not in visited:
                stack.append(neighbor)

    return order


def connected_components(graph: Graph) -> list[list[int]]:
    graph.validate_undirected()

    visited = set()
    components = []

    for start in sorted(graph.vertices):
        if start in visited:
            continue

        component = []
        queue = deque([start])
        visited.add(start)

        while queue:
            vertex = queue.popleft()
            component.append(vertex)

            for neighbor in graph.adjacency[vertex]:
                if neighbor not in visited:
                    visited.add(neighbor)
                    queue.append(neighbor)

        components.append(component)

    return components


def bipartite_check(graph: Graph) -> tuple[bool, dict[int, int]]:
    """
    Two-coloring using BFS.

    A self-loop immediately violates bipartiteness.
    Disconnected components are processed independently.
    """

    graph.validate_undirected()
    colors = {}

    for start in graph.vertices:
        if start in colors:
            continue

        colors[start] = 0
        queue = deque([start])

        while queue:
            vertex = queue.popleft()

            for neighbor in graph.adjacency[vertex]:
                if neighbor not in colors:
                    colors[neighbor] = 1 - colors[vertex]
                    queue.append(neighbor)

                elif colors[neighbor] == colors[vertex]:
                    return False, {}

    return True, colors


def graph_coloring(
    graph: Graph,
    max_colors: int = 4,
) -> dict[int, int] | None:
    """
    DSATUR-style backtracking graph coloring.

    Selects the uncolored vertex with the greatest saturation,
    then greatest degree. Returns None if coloring is impossible.
    """

    graph.validate_undirected()

    if max_colors < 1:
        raise GraphError("At least one color is required.")

    if any(v in graph.adjacency[v] for v in graph.vertices):
        return None

    colors: dict[int, int] = {}

    def select_vertex() -> int:
        uncolored = graph.vertices - colors.keys()

        return max(
            uncolored,
            key=lambda v: (
                len({
                    colors[n]
                    for n in graph.adjacency[v]
                    if n in colors
                }),
                len(graph.adjacency[v]),
                -v,
            ),
        )

    def solve() -> bool:
        if len(colors) == len(graph.vertices):
            return True

        vertex = select_vertex()

        forbidden = {
            colors[n]
            for n in graph.adjacency[vertex]
            if n in colors
        }

        for color in range(max_colors):
            if color in forbidden:
                continue

            colors[vertex] = color

            if solve():
                return True

            del colors[vertex]

        return False

    return colors.copy() if solve() else None


def eulerian_circuit(
    graph: Graph,
    start: int | None = None,
) -> list[int] | None:
    """
    Hierholzer's algorithm for an undirected Eulerian circuit.

    Every non-isolated vertex must have even degree.
    Runtime: O(V + E).
    """

    graph.validate_undirected()

    adjacency = {
        v: list(neighbors)
        for v, neighbors in graph.adjacency.items()
    }

    active = {
        v for v in graph.vertices
        if adjacency[v]
    }

    if not active:
        return [start] if start in graph.vertices else [
            min(graph.vertices)
        ]

    if any(len(adjacency[v]) % 2 for v in graph.vertices):
        return None

    components = connected_components(graph)

    active_components = [
        component for component in components
        if any(v in active for v in component)
    ]

    if len(active_components) != 1:
        return None

    if start is None:
        start = min(active)

    if start not in active:
        return None

    stack = [start]
    circuit = []

    while stack:
        vertex = stack[-1]

        if adjacency[vertex]:
            neighbor = adjacency[vertex].pop()

            # Remove exactly one reverse edge, including
            # the special case of parallel edges.
            adjacency[neighbor].remove(vertex)

            stack.append(neighbor)
        else:
            circuit.append(stack.pop())

    circuit.reverse()

    if len(circuit) != graph.edge_count() + 1:
        return None

    return circuit


def eulerian_trail(
    graph: Graph,
) -> list[int] | None:
    """Find an Eulerian trail, allowing two odd-degree vertices."""

    graph.validate_undirected()

    odd = [
        v for v in graph.vertices
        if len(graph.adjacency[v]) % 2
    ]

    if len(odd) not in (0, 2):
        return None

    start = odd[0] if odd else None
    return eulerian_circuit(graph, start)


def hamiltonian_path(
    graph: Graph,
    start: int | None = None,
    max_vertices: int = 25,
) -> list[int] | None:
    """
    Backtracking Hamiltonian path search.

    Visits each vertex exactly once.
    Worst-case time is O(V!); the size limit prevents
    accidental execution on excessively large instances.
    """

    graph.validate_undirected()

    n = len(graph.vertices)

    if n > max_vertices:
        raise GraphError(
            f"Hamiltonian search limited to {max_vertices} vertices."
        )

    if start is not None and start not in graph.vertices:
        raise GraphError("Invalid starting vertex.")

    if n == 1:
        return [next(iter(graph.vertices))]

    starts = [start] if start is not None else sorted(
        graph.vertices,
        key=lambda v: len(graph.adjacency[v]),
    )

    path = []
    visited = set()

    def solve(vertex: int) -> bool:
        path.append(vertex)
        visited.add(vertex)

        if len(path) == n:
            return True

        candidates = sorted(
            (
                neighbor
                for neighbor in graph.adjacency[vertex]
                if neighbor not in visited
            ),
            key=lambda v: len(graph.adjacency[v]),
        )

        for neighbor in candidates:
            if solve(neighbor):
                return True

        visited.remove(vertex)
        path.pop()
        return False

    for vertex in starts:
        if solve(vertex):
            return path.copy()

    return None


def topological_sort(graph: Graph) -> list[int] | None:
    """Kahn's algorithm. Returns None when a directed cycle exists."""

    if graph.graph_type != GraphType.DIRECTED:
        raise GraphError("Topological sorting requires a directed graph.")

    indegree = {v: 0 for v in graph.vertices}

    for neighbors in graph.adjacency.values():
        for neighbor in neighbors:
            indegree[neighbor] += 1

    queue = deque(
        sorted(v for v in graph.vertices if indegree[v] == 0)
    )

    result = []

    while queue:
        vertex = queue.popleft()
        result.append(vertex)

        for neighbor in graph.adjacency[vertex]:
            indegree[neighbor] -= 1

            if indegree[neighbor] == 0:
                queue.append(neighbor)

    return result if len(result) == len(graph.vertices) else None


def find_bridges(graph: Graph) -> list[tuple[int, int]]:
    """
    Tarjan low-link algorithm.

    Identifies edges whose removal increases the number
    of connected components. Supports disconnected graphs.
    """

    graph.validate_undirected()

    discovery = {}
    low = {}
    bridges = []
    timer = 0

    def dfs(vertex: int, parent: int) -> None:
        nonlocal timer

        discovery[vertex] = low[vertex] = timer
        timer += 1

        for neighbor in graph.adjacency[vertex]:
            if neighbor == parent:
                continue

            if neighbor not in discovery:
                dfs(neighbor, vertex)
                low[vertex] = min(low[vertex], low[neighbor])

                if low[neighbor] > discovery[vertex]:
                    bridges.append((min(vertex, neighbor),
                                    max(vertex, neighbor)))
            else:
                low[vertex] = min(low[vertex], discovery[neighbor])

    for vertex in graph.vertices:
        if vertex not in discovery:
            dfs(vertex, -1)

    return sorted(bridges)


def run_tests() -> None:
    # Bipartite graph.
    bipartite = Graph.create(
        range(1, 7),
        [(1, 4), (1, 5), (2, 4), (2, 6), (3, 5)],
    )

    valid, colors = bipartite_check(bipartite)
    assert valid
    assert all(
        colors[u] != colors[v]
        for u in bipartite.vertices
        for v in bipartite.adjacency[u]
    )

    # Odd cycle is not bipartite.
    triangle = Graph.create(
        [1, 2, 3],
        [(1, 2), (2, 3), (3, 1)],
    )
    assert not bipartite_check(triangle)[0]
    assert graph_coloring(triangle, 3) is not None
    assert graph_coloring(triangle, 2) is None

    # Eulerian circuit.
    euler = Graph.create(
        [1, 2, 3, 4],
        [(1, 2), (2, 3), (3, 4), (4, 1)],
    )
    circuit = eulerian_circuit(euler)
    assert circuit is not None
    assert len(circuit) == 5

    # Eulerian trail with two odd-degree vertices.
    trail_graph = Graph.create(
        [1, 2, 3, 4],
        [(1, 2), (2, 3), (3, 4)],
    )
    assert eulerian_trail(trail_graph) is not None

    # Hamiltonian path.
    path_graph = Graph.create(
        [1, 2, 3, 4],
        [(1, 2), (2, 3), (3, 4), (1, 4)],
    )
    path = hamiltonian_path(path_graph, start=1)
    assert path is not None
    assert len(path) == 4
    assert len(set(path)) == 4

    # Directed acyclic graph.
    dag = Graph.create(
        range(1, 6),
        [(1, 2), (1, 3), (2, 4), (3, 4), (4, 5)],
        directed=True,
    )
    ordering = topological_sort(dag)
    assert ordering is not None

    # Every directed edge respects the ordering.
    position = {v: i for i, v in enumerate(ordering)}
    for u in dag.vertices:
        for v in dag.adjacency[u]:
            assert position[u] < position[v]

    # Directed cycle.
    cyclic = Graph.create(
        [1, 2, 3],
        [(1, 2), (2, 3), (3, 1)],
        directed=True,
    )
    assert topological_sort(cyclic) is None

    # Bridges.
    bridge_graph = Graph.create(
        [1, 2, 3, 4, 5],
        [(1, 2), (2, 3), (3, 1), (3, 4), (4, 5)],
    )
    assert find_bridges(bridge_graph) == [(3, 4), (4, 5)]

    # Self-loop.
    loop_graph = Graph.create([1, 2], [(1, 1)])
    assert not bipartite_check(loop_graph)[0]
    assert graph_coloring(loop_graph, 3) is None

    # Empty-edge graph.
    isolated = Graph.create([1, 2, 3], [])
    assert len(connected_components(isolated)) == 3

    print("All graph algorithm tests passed.")


def demonstrate() -> None:
    print("\nADVANCED GRAPH ALGORITHMS")
    print("=" * 45)

    graph = Graph.create(
        range(1, 7),
        [
            (1, 2), (1, 3), (2, 4),
            (3, 4), (4, 5), (5, 6),
        ],
    )

    print("BFS:", breadth_first_search(graph, 1))
    print("DFS:", depth_first_search(graph, 1))
    print("Connected components:", connected_components(graph))

    valid, coloring = bipartite_check(graph)
    print("Bipartite:", valid)
    print("Bipartite coloring:", coloring)

    print("Three-color solution:", graph_coloring(graph, 3))
    print("Bridges:", find_bridges(graph))

    cycle_graph = Graph.create(
        [1, 2, 3, 4],
        [(1, 2), (2, 3), (3, 4), (4, 1)],
    )

    print("Eulerian circuit:", eulerian_circuit(cycle_graph))
    print("Hamiltonian path:", hamiltonian_path(cycle_graph))

    dag = Graph.create(
        [1, 2, 3, 4, 5],
        [(1, 2), (1, 3), (2, 4), (3, 4), (4, 5)],
        directed=True,
    )

    print("Topological ordering:", topological_sort(dag))


if __name__ == "__main__":
    run_tests()
    demonstrate()
