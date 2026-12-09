import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Objects;
import java.util.Optional;
import java.util.OptionalLong;

/**
 * Enterprise-oriented 2D Dynamic Programming Engine.
 *
 * Java 17.
 *
 * Domain separation:
 * - GridDefinition: validated immutable input.
 * - GridState: computational state.
 * - PathResult: immutable result.
 * - DynamicProgrammingService: algorithm execution.
 * - GridPolicy: resource and input constraints.
 * - GridApplication: application-level orchestration.
 */
public class GridDynamicProgramming {

    enum CellType {
        OPEN,
        BLOCKED
    }

    record Coordinate(int row, int col) {
        Coordinate {
            if (row < 0 || col < 0) {
                throw new IllegalArgumentException(
                    "Coordinates cannot be negative."
                );
            }
        }
    }

    record GridPolicy(
        int maximumRows,
        int maximumColumns,
        long maximumCells
    ) {
        GridPolicy {
            if (maximumRows <= 0 ||
                maximumColumns <= 0 ||
                maximumCells <= 0) {
                throw new IllegalArgumentException(
                    "Grid policy limits must be positive."
                );
            }
        }

        void validateDimensions(int rows, int cols) {
            if (rows <= 0 || cols <= 0) {
                throw new GridValidationException(
                    "Grid dimensions must be positive."
                );
            }

            if (rows > maximumRows || cols > maximumColumns) {
                throw new GridValidationException(
                    "Grid exceeds configured dimension limits."
                );
            }

            if ((long) rows * cols > maximumCells) {
                throw new GridValidationException(
                    "Grid exceeds configured cell limit."
                );
            }
        }
    }

    static class GridValidationException extends RuntimeException {
        GridValidationException(String message) {
            super(message);
        }
    }

    static class UnreachablePathException extends RuntimeException {
        UnreachablePathException(String message) {
            super(message);
        }
    }

    static class GridDefinition {
        private final int rows;
        private final int cols;
        private final long[][] costs;
        private final CellType[][] cells;

        GridDefinition(
            long[][] inputCosts,
            CellType[][] inputCells,
            GridPolicy policy
        ) {
            Objects.requireNonNull(inputCosts, "Costs cannot be null.");
            Objects.requireNonNull(inputCells, "Cells cannot be null.");
            Objects.requireNonNull(policy, "Policy cannot be null.");

            if (inputCosts.length == 0 || inputCosts[0] == null) {
                throw new GridValidationException(
                    "Cost grid cannot be empty."
                );
            }

            rows = inputCosts.length;
            cols = inputCosts[0].length;

            policy.validateDimensions(rows, cols);

            if (inputCells.length != rows) {
                throw new GridValidationException(
                    "Cost and cell dimensions must match."
                );
            }

            costs = new long[rows][cols];
            cells = new CellType[rows][cols];

            for (int i = 0; i < rows; i++) {
                if (inputCosts[i] == null ||
                    inputCosts[i].length != cols ||
                    inputCells[i] == null ||
                    inputCells[i].length != cols) {
                    throw new GridValidationException(
                        "Grid must be rectangular."
                    );
                }

                for (int j = 0; j < cols; j++) {
                    if (inputCells[i][j] == null) {
                        throw new GridValidationException(
                            "Cell state cannot be null."
                        );
                    }

                    costs[i][j] = inputCosts[i][j];
                    cells[i][j] = inputCells[i][j];
                }
            }
        }

        int rows() {
            return rows;
        }

        int cols() {
            return cols;
        }

        long costAt(int row, int col) {
            return costs[row][col];
        }

        CellType cellAt(int row, int col) {
            return cells[row][col];
        }
    }

    record PathResult(
        long minimumCost,
        List<Coordinate> path
    ) {
        PathResult {
            path = List.copyOf(path);
        }
    }

    record MatrixResult(
        int maximalSide,
        long area
    ) {}

    static class GridState {
        private final OptionalLong[][] costs;
        private final Coordinate[][] parents;

        GridState(int rows, int cols) {
            costs = new OptionalLong[rows][cols];
            parents = new Coordinate[rows][cols];

            for (int i = 0; i < rows; i++) {
                for (int j = 0; j < cols; j++) {
                    costs[i][j] = OptionalLong.empty();
                }
            }
        }

        void setCost(int row, int col, long cost) {
            costs[row][col] = OptionalLong.of(cost);
        }

        OptionalLong getCost(int row, int col) {
            return costs[row][col];
        }

        void setParent(int row, int col, Coordinate parent) {
            parents[row][col] = parent;
        }

        Coordinate getParent(int row, int col) {
            return parents[row][col];
        }
    }

    static class DynamicProgrammingService {

        private final GridPolicy policy;

        DynamicProgrammingService(GridPolicy policy) {
            this.policy = Objects.requireNonNull(policy);
        }

        private void validateDimensions(int rows, int cols) {
            policy.validateDimensions(rows, cols);
        }

        long uniquePaths(int rows, int cols) {
            validateDimensions(rows, cols);

            long[] dp = new long[cols];
            java.util.Arrays.fill(dp, 1L);

            for (int i = 1; i < rows; i++) {
                for (int j = 1; j < cols; j++) {
                    dp[j] = Math.addExact(dp[j], dp[j - 1]);
                }
            }

            return dp[cols - 1];
        }

        long uniquePathsWithObstacles(GridDefinition grid) {
            Objects.requireNonNull(grid);

            int rows = grid.rows();
            int cols = grid.cols();

            long[] dp = new long[cols];

            if (grid.cellAt(0, 0) == CellType.BLOCKED) {
                return 0;
            }

            dp[0] = 1;

            for (int i = 0; i < rows; i++) {
                for (int j = 0; j < cols; j++) {
                    if (grid.cellAt(i, j) == CellType.BLOCKED) {
                        dp[j] = 0;
                    } else if (j > 0) {
                        dp[j] = Math.addExact(dp[j], dp[j - 1]);
                    }
                }
            }

            return dp[cols - 1];
        }

        long minimumPathSum(GridDefinition grid) {
            Objects.requireNonNull(grid);

            int rows = grid.rows();
            int cols = grid.cols();

            long[] dp = new long[cols];

            dp[0] = grid.costAt(0, 0);

            for (int j = 1; j < cols; j++) {
                dp[j] = Math.addExact(
                    dp[j - 1],
                    grid.costAt(0, j)
                );
            }

            for (int i = 1; i < rows; i++) {
                dp[0] = Math.addExact(
                    dp[0],
                    grid.costAt(i, 0)
                );

                for (int j = 1; j < cols; j++) {
                    dp[j] = Math.addExact(
                        Math.min(dp[j], dp[j - 1]),
                        grid.costAt(i, j)
                    );
                }
            }

            return dp[cols - 1];
        }

        Optional<PathResult> minimumPathWithObstacles(
            GridDefinition grid
        ) {
            Objects.requireNonNull(grid);

            int rows = grid.rows();
            int cols = grid.cols();

            if (grid.cellAt(0, 0) == CellType.BLOCKED ||
                grid.cellAt(rows - 1, cols - 1) == CellType.BLOCKED) {
                return Optional.empty();
            }

            GridState state = new GridState(rows, cols);

            state.setCost(0, 0, grid.costAt(0, 0));

            for (int i = 0; i < rows; i++) {
                for (int j = 0; j < cols; j++) {
                    if (grid.cellAt(i, j) == CellType.BLOCKED ||
                        (i == 0 && j == 0)) {
                        continue;
                    }

                    OptionalLong best = OptionalLong.empty();
                    Coordinate parent = null;

                    if (i > 0) {
                        OptionalLong top = state.getCost(i - 1, j);

                        if (top.isPresent()) {
                            best = top;
                            parent = new Coordinate(i - 1, j);
                        }
                    }

                    if (j > 0) {
                        OptionalLong left = state.getCost(i, j - 1);

                        if (left.isPresent() &&
                            (best.isEmpty() ||
                             left.getAsLong() < best.getAsLong())) {
                            best = left;
                            parent = new Coordinate(i, j - 1);
                        }
                    }

                    if (best.isPresent()) {
                        long value = Math.addExact(
                            best.getAsLong(),
                            grid.costAt(i, j)
                        );

                        state.setCost(i, j, value);
                        state.setParent(i, j, parent);
                    }
                }
            }

            OptionalLong destination = state.getCost(rows - 1, cols - 1);

            if (destination.isEmpty()) {
                return Optional.empty();
            }

            List<Coordinate> reversedPath = new ArrayList<>();

            Coordinate current = new Coordinate(rows - 1, cols - 1);

            while (current != null) {
                reversedPath.add(current);
                current = state.getParent(
                    current.row(),
                    current.col()
                );
            }

            Collections.reverse(reversedPath);

            return Optional.of(
                new PathResult(
                    destination.getAsLong(),
                    reversedPath
                )
            );
        }

        MatrixResult maximalSquare(int[][] matrix) {
            Objects.requireNonNull(matrix);

            if (matrix.length == 0 || matrix[0] == null ||
                matrix[0].length == 0) {
                throw new GridValidationException(
                    "Binary matrix cannot be empty."
                );
            }

            int rows = matrix.length;
            int cols = matrix[0].length;

            validateDimensions(rows, cols);

            int[] dp = new int[cols + 1];
            int maximumSide = 0;

            for (int i = 1; i <= rows; i++) {
                if (matrix[i - 1] == null ||
                    matrix[i - 1].length != cols) {
                    throw new GridValidationException(
                        "Matrix must be rectangular."
                    );
                }

                int diagonal = 0;

                for (int j = 1; j <= cols; j++) {
                    int value = matrix[i - 1][j - 1];

                    if (value != 0 && value != 1) {
                        throw new GridValidationException(
                            "Matrix must contain only zero or one."
                        );
                    }

                    int previousTop = dp[j];

                    if (value == 1) {
                        dp[j] = 1 + Math.min(
                            Math.min(dp[j], dp[j - 1]),
                            diagonal
                        );

                        maximumSide = Math.max(
                            maximumSide,
                            dp[j]
                        );
                    } else {
                        dp[j] = 0;
                    }

                    diagonal = previousTop;
                }
            }

            return new MatrixResult(
                maximumSide,
                (long) maximumSide * maximumSide
            );
        }
    }

    static CellType[][] createCells(int[][] obstacles) {
        CellType[][] cells = new CellType[obstacles.length][];

        for (int i = 0; i < obstacles.length; i++) {
            cells[i] = new CellType[obstacles[i].length];

            for (int j = 0; j < obstacles[i].length; j++) {
                if (obstacles[i][j] != 0 &&
                    obstacles[i][j] != 1) {
                    throw new GridValidationException(
                        "Obstacle values must be zero or one."
                    );
                }

                cells[i][j] = obstacles[i][j] == 1
                    ? CellType.BLOCKED
                    : CellType.OPEN;
            }
        }

        return cells;
    }

    public static void main(String[] args) {
        GridPolicy policy = new GridPolicy(
            10000,
            10000,
            10_000_000
        );

        DynamicProgrammingService service =
            new DynamicProgrammingService(policy);

        try {
            if (service.uniquePaths(3, 7) != 28) {
                throw new AssertionError("Unique paths failed.");
            }

            int[][] obstacleValues = {
                {0, 0, 0},
                {0, 1, 0},
                {0, 0, 0}
            };

            GridDefinition obstacleGrid = new GridDefinition(
                new long[][]{
                    {1, 3, 1},
                    {1, 5, 1},
                    {4, 2, 1}
                },
                createCells(obstacleValues),
                policy
            );

            if (service.uniquePathsWithObstacles(obstacleGrid) != 2) {
                throw new AssertionError("Obstacle paths failed.");
            }

            if (service.minimumPathSum(obstacleGrid) != 7) {
                throw new AssertionError("Minimum path sum failed.");
            }

            Optional<PathResult> path =
                service.minimumPathWithObstacles(obstacleGrid);

            if (path.isEmpty() || path.get().minimumCost() != 7) {
                throw new AssertionError("Path reconstruction failed.");
            }

            int[][] binaryMatrix = {
                {1, 0, 1, 0, 0},
                {1, 0, 1, 1, 1},
                {1, 1, 1, 1, 1},
                {1, 0, 0, 1, 0}
            };

            MatrixResult square = service.maximalSquare(binaryMatrix);

            if (square.area() != 4) {
                throw new AssertionError("Maximal square failed.");
            }

            System.out.println("All Java 17 tests passed.");

            System.out.println(
                "Unique paths: " + service.uniquePaths(3, 7)
            );

            System.out.println(
                "Obstacle-aware paths: " +
                service.uniquePathsWithObstacles(obstacleGrid)
            );

            System.out.println(
                "Minimum path sum: " +
                service.minimumPathSum(obstacleGrid)
            );

            System.out.println(
                "Minimum path: " + path.get().path()
            );

            System.out.println(
                "Maximal square area: " + square.area()
            );

            // A blocked destination produces an empty result.
            GridDefinition unreachableGrid = new GridDefinition(
                new long[][]{{1, 2}, {3, 4}},
                createCells(new int[][]{{0, 1}, {1, 0}}),
                policy
            );

            if (service.minimumPathWithObstacles(
                unreachableGrid
            ).isPresent()) {
                throw new AssertionError(
                    "Unreachable destination was incorrectly accepted."
                );
            }

            System.out.println("Unreachable-path test passed.");

        } catch (ArithmeticException error) {
            System.err.println(
                "Numeric overflow: " + error.getMessage()
            );
            System.exit(1);
        } catch (RuntimeException error) {
            System.err.println(
                "Application failure: " + error.getMessage()
            );
            System.exit(1);
        }
    }
}
