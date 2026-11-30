from __future__ import annotations

from dataclasses import dataclass
from typing import Iterable
import logging
import random
import time


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)
logger = logging.getLogger(__name__)


@dataclass(frozen=True, order=True)
class Edge:
    weight: float
    source: int
    destination: int

    def __post_init__(self):
        if not isinstance(self.source, int) or isinstance(self.source, bool):
            raise TypeError("Source vertex must be an integer.")
        if not isinstance(self.destination, int) or isinstance(self.destination, bool):
            raise TypeError("Destination vertex must be an integer.")
        if self.source < 0 or self.destination < 0:
            raise ValueError("Vertex identifiers cannot be negative.")
        if self.source == self.destination:
            raise ValueError("Self-loop edges are not allowed in this graph.")
        if isinstance(self.weight, bool) or not isinstance(self.weight, (int, float)):
            raise TypeError("Edge weight must be numeric.")
        if not float("-inf") < self.weight < float("inf"):
            raise ValueError("Edge weight must be finite.")


@dataclass
class MSTResult:
    edges: list[Edge]
    total_weight: float
    components: int
    vertices: int
    execution_time: float

    @property
    def is_connected(self) -> bool:
        return self.vertices <= 1 or self.components == 1

    def display(self) -> None:
        print("\nMINIMUM SPANNING TREE")
        print("-" * 45)
        for index, edge in enumerate(self.edges, 1):
            print(
                f"{index}. {edge.source} -- {edge.destination} "
                f"(weight: {edge.weight})"
            )
        print("-" * 45)
        print(f"Selected edges: {len(self.edges)}")
        print(f"Total weight: {self.total_weight}")
        print(f"Vertices: {self.vertices}")
        print(f"Connected components: {self.components}")
        print(f"Connected graph: {self.is_connected}")
        print(f"Execution time: {self.execution_time:.8f} seconds")


class DisjointSet:
    """Disjoint Set Union with path compression and union by rank."""

    def __init__(self, size: int):
        if size < 0:
            raise ValueError("Size cannot be negative.")

        self.parent = list(range(size))
        self.rank = [0] * size
        self.components = size

    def find(self, vertex: int) -> int:
        if not 0 <= vertex < len(self.parent):
            raise IndexError("Vertex is outside the graph.")

        if self.parent[vertex] != vertex:
            self.parent[vertex] = self.find(self.parent[vertex])

        return self.parent[vertex]

    def union(self, first: int, second: int) -> bool:
        root_first = self.find(first)
        root_second = self.find(second)

        if root_first == root_second:
            return False

        if self.rank[root_first] < self.rank[root_second]:
            root_first, root_second = root_second, root_first

        self.parent[root_second] = root_first

        if self.rank[root_first] == self.rank[root_second]:
            self.rank[root_first] += 1

        self.components -= 1
        return True

    def connected(self, first: int, second: int) -> bool:
        return self.find(first) == self.find(second)


class WeightedGraph:
    def __init__(self, vertices: int):
        if not isinstance(vertices, int) or isinstance(vertices, bool):
            raise TypeError("Vertex count must be an integer.")
        if vertices < 0:
            raise ValueError("Vertex count cannot be negative.")

        self.vertices = vertices
        self.edges: list[Edge] = []

    def add_edge(self, source: int, destination: int, weight: float) -> None:
        if not 0 <= source < self.vertices:
            raise ValueError(f"Invalid source vertex: {source}")
        if not 0 <= destination < self.vertices:
            raise ValueError(f"Invalid destination vertex: {destination}")

        self.edges.append(Edge(weight, source, destination))

    def add_edges(self, edges: Iterable[tuple[int, int, float]]) -> None:
        for source, destination, weight in edges:
            self.add_edge(source, destination, weight)

    def kruskal(self) -> MSTResult:
        """Construct a minimum spanning forest using Kruskal's algorithm."""

        start = time.perf_counter()

        # Sorting is the principal O(E log E) operation.
        # Vertex identifiers provide deterministic tie-breaking.
        sorted_edges = sorted(self.edges)

        dsu = DisjointSet(self.vertices)
        selected: list[Edge] = []
        total_weight = 0

        for edge in sorted_edges:
            # An edge is accepted only if it joins two different components.
            if dsu.union(edge.source, edge.destination):
                selected.append(edge)
                total_weight += edge.weight

                if len(selected) == self.vertices - 1:
                    break

        elapsed = time.perf_counter() - start

        return MSTResult(
            edges=selected,
            total_weight=total_weight,
            components=dsu.components,
            vertices=self.vertices,
            execution_time=elapsed
        )


def demonstrate_basic_example() -> MSTResult:
    graph = WeightedGraph(6)

    graph.add_edges([
        (0, 1, 4),
        (0, 2, 4),
        (1, 2, 2),
        (1, 3, 5),
        (2, 3, 8),
        (2, 4, 10),
        (3, 4, 2),
        (3, 5, 6),
        (4, 5, 3),
    ])

    print("\nEXAMPLE 1: CONNECTED GRAPH")
    result = graph.kruskal()
    result.display()

    assert len(result.edges) == 5
    assert result.total_weight == 15
    assert result.is_connected

    return result


def demonstrate_disconnected_graph() -> MSTResult:
    graph = WeightedGraph(6)

    graph.add_edges([
        (0, 1, 3),
        (1, 2, 2),
        (3, 4, 5),
    ])

    print("\nEXAMPLE 2: DISCONNECTED GRAPH")
    result = graph.kruskal()
    result.display()

    assert len(result.edges) == 3
    assert result.components == 3
    assert not result.is_connected

    return result


def demonstrate_negative_weights() -> MSTResult:
    graph = WeightedGraph(4)

    graph.add_edges([
        (0, 1, -5),
        (1, 2, -2),
        (2, 3, 1),
        (0, 3, 4),
        (0, 2, 3),
    ])

    print("\nEXAMPLE 3: NEGATIVE WEIGHTS")
    result = graph.kruskal()
    result.display()

    assert result.total_weight == -6
    assert result.is_connected

    return result


def demonstrate_edge_cases() -> None:
    print("\nEXAMPLE 4: EDGE CASES")

    # Empty graph.
    empty = WeightedGraph(0)
    assert empty.kruskal().total_weight == 0

    # Single vertex.
    single = WeightedGraph(1)
    assert single.kruskal().is_connected

    # Parallel edges.
    parallel = WeightedGraph(2)
    parallel.add_edges([
        (0, 1, 10),
        (0, 1, 3),
        (0, 1, 7),
    ])
    assert parallel.kruskal().total_weight == 3

    # Duplicate and cycle-forming connections.
    cycle = WeightedGraph(3)
    cycle.add_edges([
        (0, 1, 1),
        (1, 2, 2),
        (0, 2, 3),
    ])
    result = cycle.kruskal()
    assert len(result.edges) == 2
    assert result.total_weight == 3

    # Invalid inputs.
    try:
        WeightedGraph(3).add_edge(0, 3, 5)
    except ValueError as error:
        logger.info("Expected validation failure: %s", error)

    try:
        WeightedGraph(2).add_edge(0, 1, float("nan"))
    except ValueError as error:
        logger.info("Expected validation failure: %s", error)

    print("All edge-case assertions passed.")


def demonstrate_large_graph() -> None:
    """Generate a reproducible graph for a performance demonstration."""

    print("\nEXAMPLE 5: LARGER GRAPH")

    random_generator = random.Random(42)
    vertices = 1000
    graph = WeightedGraph(vertices)

    # Create a connected backbone.
    for vertex in range(vertices - 1):
        graph.add_edge(
            vertex,
            vertex + 1,
            random_generator.randint(1, 100)
        )

    # Add additional edges.
    for _ in range(4000):
        source = random_generator.randrange(vertices)
        destination = random_generator.randrange(vertices)

        if source != destination:
            graph.add_edge(
                source,
                destination,
                random_generator.randint(1, 1000)
            )

    result = graph.kruskal()

    print(f"Vertices: {vertices}")
    print(f"Input edges: {len(graph.edges)}")
    print(f"MST edges: {len(result.edges)}")
    print(f"MST weight: {result.total_weight}")
    print(f"Runtime: {result.execution_time:.6f} seconds")

    assert len(result.edges) == vertices - 1
    assert result.is_connected


def main() -> None:
    print("=" * 55)
    print("KRUSKAL'S MINIMUM SPANNING TREE ALGORITHM")
    print("=" * 55)

    demonstrate_basic_example()
    demonstrate_disconnected_graph()
    demonstrate_negative_weights()
    demonstrate_edge_cases()
    demonstrate_large_graph()

    print("\nALL DEMONSTRATIONS COMPLETED SUCCESSFULLY.")


if __name__ == "__main__":
    main()
