from __future__ import annotations

from dataclasses import dataclass
from typing import Optional


@dataclass(frozen=True)
class GridResult:
    value: int
    path: tuple[tuple[int, int], ...] = ()


class GridValidationError(ValueError):
    pass


class GridDP:
    """
    Two-dimensional dynamic programming algorithms.

    Supported operations:
    1. Unique paths in an unobstructed grid.
    2. Unique paths with obstacles.
    3. Minimum path sum.
    4. Minimum path sum with obstacles.
    5. Minimum path reconstruction.
    6. Maximal square in a binary matrix.
    7. Tabulation and space-optimized approaches.
    """

    @staticmethod
    def validate_dimensions(rows: int, cols: int) -> None:
        if not isinstance(rows, int) or isinstance(rows, bool):
            raise GridValidationError("Rows must be integers.")
        if not isinstance(cols, int) or isinstance(cols, bool):
            raise GridValidationError("Columns must be integers.")
        if rows <= 0 or cols <= 0:
            raise GridValidationError("Grid dimensions must be positive.")

    @staticmethod
    def validate_grid(grid: list[list[int]]) -> tuple[int, int]:
        if not isinstance(grid, list) or not grid:
            raise GridValidationError("Grid cannot be empty.")

        if not all(isinstance(row, list) for row in grid):
            raise GridValidationError("Every grid row must be a list.")

        rows = len(grid)
        cols = len(grid[0])

        if cols == 0:
            raise GridValidationError("Grid rows cannot be empty.")

        if any(len(row) != cols for row in grid):
            raise GridValidationError("Grid must be rectangular.")

        for row in grid:
            for value in row:
                if not isinstance(value, int) or isinstance(value, bool):
                    raise GridValidationError("Grid values must be integers.")

        return rows, cols

    @classmethod
    def unique_paths(cls, rows: int, cols: int) -> int:
        """Count paths moving only right or down."""

        cls.validate_dimensions(rows, cols)

        dp = [[0] * cols for _ in range(rows)]

        for i in range(rows):
            dp[i][0] = 1

        for j in range(cols):
            dp[0][j] = 1

        for i in range(1, rows):
            for j in range(1, cols):
                dp[i][j] = dp[i - 1][j] + dp[i][j - 1]

        return dp[-1][-1]

    @classmethod
    def unique_paths_optimized(cls, rows: int, cols: int) -> int:
        """Unique paths using O(columns) auxiliary space."""

        cls.validate_dimensions(rows, cols)

        dp = [1] * cols

        for _ in range(1, rows):
            for j in range(1, cols):
                dp[j] += dp[j - 1]

        return dp[-1]

    @classmethod
    def unique_paths_with_obstacles(
        cls,
        obstacles: list[list[int]]
    ) -> int:
        """
        Zero represents an available cell.
        One represents an obstacle.
        """

        rows, cols = cls.validate_grid(obstacles)

        if any(value not in (0, 1) for row in obstacles for value in row):
            raise GridValidationError("Obstacle cells must contain 0 or 1.")

        dp = [0] * cols

        if obstacles[0][0] == 1:
            return 0

        dp[0] = 1

        for i in range(rows):
            for j in range(cols):
                if obstacles[i][j] == 1:
                    dp[j] = 0
                elif j > 0:
                    dp[j] += dp[j - 1]

        return dp[-1]

    @classmethod
    def minimum_path_sum(cls, grid: list[list[int]]) -> int:
        """Minimum cost path from top-left to bottom-right."""

        rows, cols = cls.validate_grid(grid)

        dp = [0] * cols

        dp[0] = grid[0][0]

        for j in range(1, cols):
            dp[j] = dp[j - 1] + grid[0][j]

        for i in range(1, rows):
            dp[0] += grid[i][0]

            for j in range(1, cols):
                dp[j] = grid[i][j] + min(dp[j], dp[j - 1])

        return dp[-1]

    @classmethod
    def minimum_path_with_obstacles(
        cls,
        grid: list[list[int]],
        obstacles: list[list[int]]
    ) -> Optional[GridResult]:
        """
        Find minimum cost path while avoiding obstacles.

        Costs may be negative. Since movement is restricted to
        right and down, the state graph contains no cycles.
        """

        rows, cols = cls.validate_grid(grid)
        obstacle_rows, obstacle_cols = cls.validate_grid(obstacles)

        if (rows, cols) != (obstacle_rows, obstacle_cols):
            raise GridValidationError("Grid dimensions must match.")

        if any(value not in (0, 1) for row in obstacles for value in row):
            raise GridValidationError("Obstacle cells must contain 0 or 1.")

        if obstacles[0][0] or obstacles[-1][-1]:
            return None

        dp: list[list[Optional[int]]] = [
            [None] * cols for _ in range(rows)
        ]

        parent: list[list[Optional[tuple[int, int]]]] = [
            [None] * cols for _ in range(rows)
        ]

        dp[0][0] = grid[0][0]

        for i in range(rows):
            for j in range(cols):
                if obstacles[i][j] or (i == 0 and j == 0):
                    continue

                candidates = []

                if i > 0 and dp[i - 1][j] is not None:
                    candidates.append((dp[i - 1][j], (i - 1, j)))

                if j > 0 and dp[i][j - 1] is not None:
                    candidates.append((dp[i][j - 1], (i, j - 1)))

                if candidates:
                    previous_cost, previous_cell = min(
                        candidates, key=lambda item: item[0]
                    )
                    dp[i][j] = previous_cost + grid[i][j]
                    parent[i][j] = previous_cell

        if dp[-1][-1] is None:
            return None

        path = []
        current = (rows - 1, cols - 1)

        while current is not None:
            path.append(current)
            i, j = current
            current = parent[i][j]

        path.reverse()

        return GridResult(
            value=dp[-1][-1],
            path=tuple(path)
        )

    @classmethod
    def maximal_square(cls, matrix: list[list[int]]) -> int:
        """
        Find the area of the largest square containing only ones.
        """

        rows, cols = cls.validate_grid(matrix)

        if any(value not in (0, 1) for row in matrix for value in row):
            raise GridValidationError("Matrix must contain only 0 or 1.")

        dp = [0] * (cols + 1)
        maximum_side = 0

        for i in range(1, rows + 1):
            diagonal = 0

            for j in range(1, cols + 1):
                previous_top = dp[j]

                if matrix[i - 1][j - 1] == 1:
                    dp[j] = 1 + min(
                        dp[j],
                        dp[j - 1],
                        diagonal
                    )
                    maximum_side = max(maximum_side, dp[j])
                else:
                    dp[j] = 0

                diagonal = previous_top

        return maximum_side * maximum_side


def run_tests() -> None:
    # Basic unique paths.
    assert GridDP.unique_paths(3, 7) == 28
    assert GridDP.unique_paths(1, 1) == 1
    assert GridDP.unique_paths_optimized(3, 7) == 28

    # Obstacles.
    obstacle_grid = [
        [0, 0, 0],
        [0, 1, 0],
        [0, 0, 0]
    ]

    assert GridDP.unique_paths_with_obstacles(obstacle_grid) == 2
    assert GridDP.unique_paths_with_obstacles([[1]]) == 0
    assert GridDP.unique_paths_with_obstacles([[0]]) == 1

    # Minimum path sum.
    cost_grid = [
        [1, 3, 1],
        [1, 5, 1],
        [4, 2, 1]
    ]

    assert GridDP.minimum_path_sum(cost_grid) == 7

    # Minimum path with obstacles and reconstruction.
    weighted_grid = [
        [1, 3, 1],
        [1, 5, 1],
        [4, 2, 1]
    ]

    blocked = [
        [0, 0, 0],
        [0, 1, 0],
        [0, 0, 0]
    ]

    result = GridDP.minimum_path_with_obstacles(
        weighted_grid, blocked
    )

    assert result is not None
    assert result.value == 7
    assert result.path[0] == (0, 0)
    assert result.path[-1] == (2, 2)

    # Negative values are valid for right/down movement.
    negative_grid = [
        [-2, 3],
        [1, -5]
    ]

    negative_result = GridDP.minimum_path_with_obstacles(
        negative_grid,
        [[0, 0], [0, 0]]
    )

    assert negative_result is not None
    assert negative_result.value == -6

    # Unreachable destination.
    unreachable = GridDP.minimum_path_with_obstacles(
        [[1, 2], [3, 4]],
        [[0, 1], [1, 0]]
    )

    assert unreachable is None

    # Maximal square.
    binary_matrix = [
        [1, 0, 1, 0, 0],
        [1, 0, 1, 1, 1],
        [1, 1, 1, 1, 1],
        [1, 0, 0, 1, 0]
    ]

    assert GridDP.maximal_square(binary_matrix) == 4
    assert GridDP.maximal_square([[0]]) == 0
    assert GridDP.maximal_square([[1]]) == 1

    # Invalid input.
    try:
        GridDP.unique_paths(0, 3)
        raise AssertionError("Invalid dimensions were accepted.")
    except GridValidationError:
        pass

    try:
        GridDP.minimum_path_sum([[1, 2], [3]])
        raise AssertionError("Ragged grid was accepted.")
    except GridValidationError:
        pass

    print("All 2D Dynamic Programming tests passed.")


def main() -> None:
    run_tests()

    print("\n2D Dynamic Programming Demonstration")

    print("Unique paths (3 x 7):", GridDP.unique_paths(3, 7))

    print(
        "Space-optimized unique paths:",
        GridDP.unique_paths_optimized(3, 7)
    )

    obstacles = [
        [0, 0, 0],
        [0, 1, 0],
        [0, 0, 0]
    ]

    print(
        "Unique paths with obstacles:",
        GridDP.unique_paths_with_obstacles(obstacles)
    )

    costs = [
        [1, 3, 1],
        [1, 5, 1],
        [4, 2, 1]
    ]

    print("Minimum path sum:", GridDP.minimum_path_sum(costs))

    result = GridDP.minimum_path_with_obstacles(
        costs, obstacles
    )

    if result:
        print("Obstacle-aware minimum cost:", result.value)
        print("Reconstructed path:", result.path)
    else:
        print("Destination is unreachable.")

    matrix = [
        [1, 0, 1, 0, 0],
        [1, 0, 1, 1, 1],
        [1, 1, 1, 1, 1],
        [1, 0, 0, 1, 0]
    ]

    print("Maximal square area:", GridDP.maximal_square(matrix))


if __name__ == "__main__":
    main()
