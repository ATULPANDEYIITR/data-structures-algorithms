from __future__ import annotations

from collections import defaultdict
from dataclasses import dataclass
from enum import Enum
from pathlib import Path
from typing import Iterable
import json
import time


class Algorithm(Enum):
    KOSARAJU = "kosaraju"
    TARJAN = "tarjan"


@dataclass(frozen=True)
class GraphEdge:
    source: int
    target: int


@dataclass
class SCCResult:
    algorithm: str
    components: list[list[int]]
    component_of: dict[int, int]
    execution_time_ms: float

    @property
    def count(self) -> int:
        return len(self.components)


class GraphValidationError(ValueError):
    pass


class DirectedGraph:
    """Directed graph using adjacency lists."""

    def __init__(self, vertices: Iterable[int] = ()):
        self.adjacency: dict[int, list[int]] = {}
        self._edge_count = 0

        for vertex in vertices:
            self.add_vertex(vertex)

    def add_vertex(self, vertex: int) -> None:
        if not isinstance(vertex, int) or isinstance(vertex, bool):
            raise GraphValidationError("Vertex identifiers must be integers.")

        if vertex not in self.adjacency:
            self.adjacency[vertex] = []

    def add_edge(self, source: int, target: int) -> None:
        self.add_vertex(source)
        self.add_vertex(target)

        if target not in self.adjacency[source]:
            self.adjacency[source].append(target)
            self._edge_count += 1

    @property
    def vertices(self) -> list[int]:
        return sorted(self.adjacency)

    @property
    def vertex_count(self) -> int:
        return len(self.adjacency)

    @property
    def edge_count(self) -> int:
        return self._edge_count

    def transpose(self) -> DirectedGraph:
        reversed_graph = DirectedGraph(self.vertices)

        for source, neighbors in self.adjacency.items():
            for target in neighbors:
                reversed_graph.add_edge(target, source)

        return reversed_graph

    def validate(self) -> None:
        for source, neighbors in self.adjacency.items():
            if len(neighbors) != len(set(neighbors)):
                raise GraphValidationError(
                    f"Duplicate edges detected at vertex {source}."
                )

            for target in neighbors:
                if target not in self.adjacency:
                    raise GraphValidationError(
                        f"Unknown destination vertex: {target}"
                    )


def kosaraju(graph: DirectedGraph) -> SCCResult:
    """
    Kosaraju's two-pass algorithm.

    Pass 1:
        Calculate finishing order using iterative DFS.

    Pass 2:
        Traverse the transposed graph in reverse finishing order.

    Time: O(V + E)
    Space: O(V + E)
    """

    graph.validate()
    start = time.perf_counter()

    visited: set[int] = set()
    finish_order: list[int] = []

    # First DFS pass: calculate finishing order.
    for root in graph.vertices:
        if root in visited:
            continue

        stack = [(root, False)]

        while stack:
            vertex, exiting = stack.pop()

            if exiting:
                finish_order.append(vertex)
                continue

            if vertex in visited:
                continue

            visited.add(vertex)
            stack.append((vertex, True))

            for neighbor in reversed(graph.adjacency[vertex]):
                if neighbor not in visited:
                    stack.append((neighbor, False))

    # Second DFS pass on the transposed graph.
    reversed_graph = graph.transpose()
    visited.clear()

    components: list[list[int]] = []

    for root in reversed(finish_order):
        if root in visited:
            continue

        component = []
        stack = [root]
        visited.add(root)

        while stack:
            vertex = stack.pop()
            component.append(vertex)

            for neighbor in reversed_graph.adjacency[vertex]:
                if neighbor not in visited:
                    visited.add(neighbor)
                    stack.append(neighbor)

        components.append(sorted(component))

    components.sort(key=lambda component: component[0])

    component_of = {
        vertex: index
        for index, component in enumerate(components)
        for vertex in component
    }

    elapsed = (time.perf_counter() - start) * 1000

    return SCCResult(
        algorithm=Algorithm.KOSARAJU.value,
        components=components,
        component_of=component_of,
        execution_time_ms=elapsed,
    )


def tarjan(graph: DirectedGraph) -> SCCResult:
    """
    Tarjan's single-pass algorithm using iterative DFS.

    discovery[v]:
        DFS discovery timestamp.

    low[v]:
        Earliest discovery timestamp reachable from v using
        tree edges followed by at most one back edge.

    active:
        Vertices currently present on the Tarjan component stack.

    A vertex v is an SCC root when low[v] == discovery[v].

    Time: O(V + E)
    Space: O(V)
    """

    graph.validate()
    start = time.perf_counter()

    discovery: dict[int, int] = {}
    low: dict[int, int] = {}

    active: set[int] = set()
    component_stack: list[int] = []

    components: list[list[int]] = []
    timestamp = 0

    for root in graph.vertices:
        if root in discovery:
            continue

        # Frames contain vertex and next-neighbor position.
        frames: list[list[int]] = [[root, 0]]

        discovery[root] = timestamp
        low[root] = timestamp
        timestamp += 1

        component_stack.append(root)
        active.add(root)

        while frames:
            vertex, next_index = frames[-1]
            neighbors = graph.adjacency[vertex]

            if next_index < len(neighbors):
                neighbor = neighbors[next_index]
                frames[-1][1] += 1

                if neighbor not in discovery:
                    discovery[neighbor] = timestamp
                    low[neighbor] = timestamp
                    timestamp += 1

                    component_stack.append(neighbor)
                    active.add(neighbor)

                    frames.append([neighbor, 0])

                elif neighbor in active:
                    low[vertex] = min(
                        low[vertex],
                        discovery[neighbor]
                    )

            else:
                frames.pop()

                # Propagate the completed child's low-link value.
                if frames:
                    parent = frames[-1][0]
                    low[parent] = min(low[parent], low[vertex])

                # Extract an SCC when its root is completed.
                if low[vertex] == discovery[vertex]:
                    component = []

                    while True:
                        member = component_stack.pop()
                        active.remove(member)
                        component.append(member)

                        if member == vertex:
                            break

                    components.append(sorted(component))

    components.sort(key=lambda component: component[0])

    component_of = {
        vertex: index
        for index, component in enumerate(components)
        for vertex in component
    }

    elapsed = (time.perf_counter() - start) * 1000

    return SCCResult(
        algorithm=Algorithm.TARJAN.value,
        components=components,
        component_of=component_of,
        execution_time_ms=elapsed,
    )


def verify_partition(
    graph: DirectedGraph,
    result: SCCResult
) -> None:
    """Check that every vertex belongs to exactly one component."""

    flattened = [
        vertex
        for component in result.components
        for vertex in component
    ]

    if len(flattened) != graph.vertex_count:
        raise AssertionError("Incorrect SCC vertex count.")

    if len(set(flattened)) != len(flattened):
        raise AssertionError("A vertex occurs in multiple components.")

    if set(flattened) != set(graph.vertices):
        raise AssertionError("SCC partition does not cover the graph.")

    if len(result.component_of) != graph.vertex_count:
        raise AssertionError("Incorrect component mapping.")

    for index, component in enumerate(result.components):
        for vertex in component:
            if result.component_of[vertex] != index:
                raise AssertionError("Incorrect component identifier.")


def verify_equivalence(
    first: SCCResult,
    second: SCCResult,
    vertices: list[int]
) -> None:
    """Compare SCC membership without relying on component numbering."""

    for source in vertices:
        for target in vertices:
            same_first = (
                first.component_of[source]
                == first.component_of[target]
            )

            same_second = (
                second.component_of[source]
                == second.component_of[target]
            )

            if same_first != same_second:
                raise AssertionError(
                    f"Algorithm disagreement for {source}, {target}."
                )


def condensation_graph(
    graph: DirectedGraph,
    result: SCCResult
) -> dict[int, set[int]]:
    """
    Construct the condensation DAG.

    Every original SCC becomes one vertex.
    Inter-component edges become directed DAG edges.
    Internal edges and duplicate component edges are removed.
    """

    dag = {
        index: set()
        for index in range(result.count)
    }

    for source, neighbors in graph.adjacency.items():
        source_component = result.component_of[source]

        for target in neighbors:
            target_component = result.component_of[target]

            if source_component != target_component:
                dag[source_component].add(target_component)

    return dag


def topological_sort(
    dag: dict[int, set[int]]
) -> list[int]:
    """Kahn's algorithm for the condensation DAG."""

    indegree = {vertex: 0 for vertex in dag}

    for neighbors in dag.values():
        for neighbor in neighbors:
            indegree[neighbor] += 1

    queue = sorted(
        vertex for vertex, degree in indegree.items()
        if degree == 0
    )

    order = []

    while queue:
        vertex = queue.pop(0)
        order.append(vertex)

        for neighbor in sorted(dag[vertex]):
            indegree[neighbor] -= 1

            if indegree[neighbor] == 0:
                queue.append(neighbor)

    if len(order) != len(dag):
        raise AssertionError("Condensation graph contains a cycle.")

    return order


def analyze_graph(graph: DirectedGraph) -> dict:
    """Run both algorithms and compare their partitions."""

    first = kosaraju(graph)
    second = tarjan(graph)

    verify_partition(graph, first)
    verify_partition(graph, second)

    verify_equivalence(first, second, graph.vertices)

    dag = condensation_graph(graph, first)

    return {
        "vertices": graph.vertex_count,
        "edges": graph.edge_count,
        "scc_count": first.count,
        "kosaraju": {
            "components": first.components,
            "time_ms": round(first.execution_time_ms, 6),
        },
        "tarjan": {
            "components": second.components,
            "time_ms": round(second.execution_time_ms, 6),
        },
        "condensation_dag": {
            str(key): sorted(value)
            for key, value in dag.items()
        },
        "topological_order": topological_sort(dag),
        "algorithms_agree": True,
    }


def build_example_graph() -> DirectedGraph:
    """
    Example directed graph:

        0 -> 1
        1 -> 2, 4, 5
        2 -> 3, 6
        3 -> 2, 7
        4 -> 0, 5
        5 -> 6
        6 -> 5
        7 -> 3, 6
        8 -> 9
        9 -> 10
        10 -> 8
        11 -> 11

    Expected SCCs:
        [0, 1, 4]
        [2, 3, 7]
        [5, 6]
        [8, 9, 10]
        [11]
    """

    graph = DirectedGraph(range(12))

    edges = [
        (0, 1),
        (1, 2), (1, 4), (1, 5),
        (2, 3), (2, 6),
        (3, 2), (3, 7),
        (4, 0), (4, 5),
        (5, 6),
        (6, 5),
        (7, 3), (7, 6),
        (8, 9),
        (9, 10),
        (10, 8),
        (11, 11),
    ]

    for source, target in edges:
        graph.add_edge(source, target)

    return graph


def run_tests() -> None:
    # Main scenario.
    graph = build_example_graph()

    expected = [
        [0, 1, 4],
        [2, 3, 7],
        [5, 6],
        [8, 9, 10],
        [11],
    ]

    first = kosaraju(graph)
    second = tarjan(graph)

    assert first.components == expected
    assert second.components == expected

    verify_partition(graph, first)
    verify_partition(graph, second)
    verify_equivalence(first, second, graph.vertices)

    # Empty graph.
    empty = DirectedGraph()
    assert kosaraju(empty).components == []
    assert tarjan(empty).components == []

    # Disconnected vertices.
    disconnected = DirectedGraph([1, 2, 3, 4])
    assert kosaraju(disconnected).count == 4
    assert tarjan(disconnected).count == 4

    # Self-loops.
    self_loop = DirectedGraph([1, 2])
    self_loop.add_edge(1, 1)
    assert tarjan(self_loop).components == [[1], [2]]

    # One large SCC.
    cycle = DirectedGraph(range(1000))

    for vertex in range(999):
        cycle.add_edge(vertex, vertex + 1)

    cycle.add_edge(999, 0)

    assert tarjan(cycle).count == 1
    assert kosaraju(cycle).count == 1

    # Duplicate edges are ignored.
    duplicate = DirectedGraph()
    duplicate.add_edge(1, 2)
    duplicate.add_edge(1, 2)
    assert duplicate.edge_count == 1

    # Invalid vertex identifiers.
    try:
        duplicate.add_vertex(True)
    except GraphValidationError:
        pass
    else:
        raise AssertionError("Boolean vertex identifier was accepted.")

    print("All SCC tests passed.")


def main() -> None:
    run_tests()

    graph = build_example_graph()
    report = analyze_graph(graph)

    print("\nSTRONGLY CONNECTED COMPONENT ANALYSIS")
    print(json.dumps(report, indent=4))

    dag = condensation_graph(graph, kosaraju(graph))

    print("\nCONDENSATION DAG")
    for component, destinations in sorted(dag.items()):
        print(f"{component} -> {sorted(destinations)}")

    # Optional JSON export using a context manager.
    output_path = Path("scc_analysis.json")

    with output_path.open("w", encoding="utf-8") as file:
        json.dump(report, file, indent=4)

    print(f"\nReport saved to {output_path.resolve()}")


if __name__ == "__main__":
    main()
