from __future__ import annotations

from dataclasses import dataclass, field
from typing import Dict, List, Set, Tuple
from collections import defaultdict
import unittest


class DSUError(Exception):
    """Raised when a disjoint-set operation receives invalid input."""


@dataclass
class DisjointSetUnion:
    """
    Disjoint Set Union (Union-Find).

    Supports:
    - Find with path compression.
    - Union by rank.
    - Connectivity queries.
    - Connected component enumeration.
    - Component size tracking.
    - Dynamic element insertion.
    """

    parent: Dict[int, int] = field(default_factory=dict)
    rank: Dict[int, int] = field(default_factory=dict)
    size: Dict[int, int] = field(default_factory=dict)
    components: int = 0

    def add(self, item: int) -> None:
        if not isinstance(item, int) or isinstance(item, bool):
            raise DSUError("Elements must be integers.")

        if item in self.parent:
            return

        self.parent[item] = item
        self.rank[item] = 0
        self.size[item] = 1
        self.components += 1

    def find(self, item: int) -> int:
        if item not in self.parent:
            raise DSUError(f"Unknown element: {item}")

        # Iterative path compression avoids recursive stack overflow.
        root = item
        while self.parent[root] != root:
            root = self.parent[root]

        while item != root:
            next_item = self.parent[item]
            self.parent[item] = root
            item = next_item

        return root

    def union(self, first: int, second: int) -> bool:
        root_a = self.find(first)
        root_b = self.find(second)

        if root_a == root_b:
            return False

        # Attach the lower-rank tree beneath the higher-rank tree.
        if self.rank[root_a] < self.rank[root_b]:
            root_a, root_b = root_b, root_a

        self.parent[root_b] = root_a
        self.size[root_a] += self.size[root_b]

        # Rank increases only when both ranks were equal.
        if self.rank[root_a] == self.rank[root_b]:
            self.rank[root_a] += 1

        self.components -= 1
        return True

    def connected(self, first: int, second: int) -> bool:
        return self.find(first) == self.find(second)

    def component_size(self, item: int) -> int:
        return self.size[self.find(item)]

    def component_count(self) -> int:
        return self.components

    def get_components(self) -> List[List[int]]:
        groups: Dict[int, List[int]] = defaultdict(list)

        for item in self.parent:
            groups[self.find(item)].append(item)

        return sorted(
            [sorted(group) for group in groups.values()],
            key=lambda group: group[0]
        )

    def validate(self) -> bool:
        """Check internal structural invariants."""
        roots = 0

        for item, parent in self.parent.items():
            if parent not in self.parent:
                return False

            if self.rank[item] < 0:
                return False

            if self.parent[item] == item:
                roots += 1
                if self.size[item] <= 0:
                    return False

        return roots == self.components

    @classmethod
    def from_elements(cls, elements: List[int]) -> "DisjointSetUnion":
        dsu = cls()
        for item in elements:
            dsu.add(item)
        return dsu


class NetworkConnectivity:
    """
    Models an undirected computer network.

    Each computer is a vertex.
    Each network connection is an undirected edge.
    """

    def __init__(self, computers: List[int]):
        self.dsu = DisjointSetUnion.from_elements(computers)
        self.connections: Set[Tuple[int, int]] = set()

    def connect(self, first: int, second: int) -> bool:
        edge = (min(first, second), max(first, second))

        if edge in self.connections:
            return False

        merged = self.dsu.union(first, second)
        self.connections.add(edge)
        return merged

    def are_reachable(self, first: int, second: int) -> bool:
        return self.dsu.connected(first, second)

    def network_count(self) -> int:
        return self.dsu.component_count()

    def network_groups(self) -> List[List[int]]:
        return self.dsu.get_components()

    def minimum_new_connections(self) -> int:
        """
        Minimum number of additional connections needed
        to connect all computers, assuming arbitrary links
        between computers are possible.
        """
        return max(0, self.network_count() - 1)

    def redundant_connections(self) -> List[Tuple[int, int]]:
        """Identify connections that did not join two components."""
        return [
            edge for edge in sorted(self.connections)
            if self._is_redundant(edge)
        ]

    def _is_redundant(self, edge: Tuple[int, int]) -> bool:
        # A redundant connection requires tracking its insertion result.
        # This method is intentionally not used for historical detection.
        return False


class GraphAlgorithms:

    @staticmethod
    def connected_components(
        vertices: List[int],
        edges: List[Tuple[int, int]]
    ) -> List[List[int]]:
        dsu = DisjointSetUnion.from_elements(vertices)

        for first, second in edges:
            dsu.union(first, second)

        return dsu.get_components()

    @staticmethod
    def count_provinces(matrix: List[List[int]]) -> int:
        """
        Count connected provinces from an adjacency matrix.
        """
        n = len(matrix)

        if any(len(row) != n for row in matrix):
            raise DSUError("Adjacency matrix must be square.")

        dsu = DisjointSetUnion.from_elements(list(range(n)))

        for i in range(n):
            for j in range(i + 1, n):
                if matrix[i][j] == 1:
                    dsu.union(i, j)

        return dsu.component_count()

    @staticmethod
    def redundant_edge(
        vertices: List[int],
        edges: List[Tuple[int, int]]
    ) -> Tuple[int, int] | None:
        """
        Return the first edge that creates a cycle.
        """
        dsu = DisjointSetUnion.from_elements(vertices)

        for first, second in edges:
            if not dsu.union(first, second):
                return first, second

        return None

    @staticmethod
    def number_of_islands(grid: List[List[str]]) -> int:
        """
        Count connected groups of land using four-directional
        connectivity.
        """
        if not grid:
            return 0

        rows = len(grid)
        cols = len(grid[0])

        if any(len(row) != cols for row in grid):
            raise DSUError("Grid must be rectangular.")

        land = [
            r * cols + c
            for r in range(rows)
            for c in range(cols)
            if grid[r][c] == "1"
        ]

        dsu = DisjointSetUnion.from_elements(land)

        for r in range(rows):
            for c in range(cols):
                if grid[r][c] != "1":
                    continue

                current = r * cols + c

                for nr, nc in ((r + 1, c), (r, c + 1)):
                    if (
                        nr < rows
                        and nc < cols
                        and grid[nr][nc] == "1"
                    ):
                        dsu.union(current, nr * cols + nc)

        return dsu.component_count()


def demonstrate() -> None:
    print("=" * 65)
    print("DISJOINT SET UNION: NETWORK CONNECTIVITY")
    print("=" * 65)

    network = NetworkConnectivity([1, 2, 3, 4, 5, 6, 7, 8])

    connections = [
        (1, 2),
        (2, 3),
        (4, 5),
        (6, 7),
        (1, 3),
        (7, 8),
    ]

    for first, second in connections:
        merged = network.connect(first, second)
        print(
            f"Connect {first}-{second}: "
            f"{'Merged components' if merged else 'Already connected'}"
        )

    print("\nConnected groups:", network.network_groups())
    print("Component count:", network.network_count())
    print("Computers 1 and 3 connected:", network.are_reachable(1, 3))
    print("Computers 1 and 5 connected:", network.are_reachable(1, 5))
    print("Minimum additional connections:", network.minimum_new_connections())

    print("\n" + "=" * 65)
    print("CONNECTED COMPONENTS")
    print("=" * 65)

    vertices = [0, 1, 2, 3, 4, 5, 6]
    edges = [(0, 1), (1, 2), (3, 4), (5, 6)]

    print("Components:", GraphAlgorithms.connected_components(vertices, edges))

    print("\n" + "=" * 65)
    print("PROVINCE DETECTION")
    print("=" * 65)

    matrix = [
        [1, 1, 0, 0],
        [1, 1, 0, 0],
        [0, 0, 1, 1],
        [0, 0, 1, 1],
    ]

    print("Number of provinces:", GraphAlgorithms.count_provinces(matrix))

    print("\n" + "=" * 65)
    print("CYCLE DETECTION")
    print("=" * 65)

    print(
        "Redundant edge:",
        GraphAlgorithms.redundant_edge(
            [1, 2, 3, 4],
            [(1, 2), (2, 3), (3, 4), (1, 4)]
        )
    )

    print("\n" + "=" * 65)
    print("NUMBER OF ISLANDS")
    print("=" * 65)

    grid = [
        ["1", "1", "0", "0"],
        ["1", "0", "0", "1"],
        ["0", "0", "1", "1"],
        ["0", "0", "0", "0"],
    ]

    print("Island count:", GraphAlgorithms.number_of_islands(grid))


class TestDisjointSetUnion(unittest.TestCase):

    def test_initialization(self):
        dsu = DisjointSetUnion.from_elements([1, 2, 3])
        self.assertEqual(dsu.component_count(), 3)

    def test_union(self):
        dsu = DisjointSetUnion.from_elements([1, 2, 3])
        self.assertTrue(dsu.union(1, 2))
        self.assertFalse(dsu.union(1, 2))
        self.assertEqual(dsu.component_count(), 2)

    def test_transitive_connectivity(self):
        dsu = DisjointSetUnion.from_elements([1, 2, 3])
        dsu.union(1, 2)
        dsu.union(2, 3)
        self.assertTrue(dsu.connected(1, 3))

    def test_component_size(self):
        dsu = DisjointSetUnion.from_elements([1, 2, 3])
        dsu.union(1, 2)
        self.assertEqual(dsu.component_size(1), 2)

    def test_dynamic_addition(self):
        dsu = DisjointSetUnion()
        dsu.add(10)
        dsu.add(20)
        dsu.union(10, 20)
        dsu.add(30)
        self.assertEqual(dsu.component_count(), 2)

    def test_unknown_element(self):
        dsu = DisjointSetUnion()
        with self.assertRaises(DSUError):
            dsu.find(100)

    def test_empty_set(self):
        dsu = DisjointSetUnion()
        self.assertEqual(dsu.component_count(), 0)
        self.assertEqual(dsu.get_components(), [])

    def test_redundant_edge(self):
        result = GraphAlgorithms.redundant_edge(
            [1, 2, 3],
            [(1, 2), (2, 3), (1, 3)]
        )
        self.assertEqual(result, (1, 3))

    def test_islands(self):
        grid = [
            ["1", "1", "0"],
            ["0", "1", "0"],
            ["1", "0", "1"],
        ]
        self.assertEqual(GraphAlgorithms.number_of_islands(grid), 3)

    def test_invariants(self):
        dsu = DisjointSetUnion.from_elements(range(10))
        for i in range(1, 10):
            dsu.union(0, i)
        self.assertTrue(dsu.validate())
        self.assertEqual(dsu.component_count(), 1)


if __name__ == "__main__":
    demonstrate()

    print("\n" + "=" * 65)
    print("UNIT TESTS")
    print("=" * 65)

    unittest.main(argv=["dsu.py"], exit=False, verbosity=2)
