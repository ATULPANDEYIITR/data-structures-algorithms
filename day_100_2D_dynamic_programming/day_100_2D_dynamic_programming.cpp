#include <algorithm>
#include <cstdint>
#include <iostream>
#include <limits>
#include <optional>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

using namespace std;

using Grid = vector<vector<int64_t>>;
using ObstacleGrid = vector<vector<int>>;

class GridValidationError : public invalid_argument {
public:
    explicit GridValidationError(const string& message)
        : invalid_argument(message) {}
};

struct Coordinate {
    size_t row;
    size_t col;
};

struct PathResult {
    int64_t minimumCost;
    vector<Coordinate> path;
};

class GridGovernanceEngine {
private:
    static constexpr size_t MAX_CELLS = 10'000'000;

    static pair<size_t, size_t> validate(const Grid& grid) {
        if (grid.empty() || grid.front().empty()) {
            throw GridValidationError("Grid cannot be empty.");
        }

        const size_t rows = grid.size();
        const size_t cols = grid.front().size();

        if (rows > MAX_CELLS / cols) {
            throw GridValidationError("Grid exceeds the cell limit.");
        }

        for (const auto& row : grid) {
            if (row.size() != cols) {
                throw GridValidationError("Grid must be rectangular.");
            }
        }

        return {rows, cols};
    }

    static pair<size_t, size_t> validateObstacles(
        const ObstacleGrid& obstacles
    ) {
        if (obstacles.empty() || obstacles.front().empty()) {
            throw GridValidationError("Obstacle grid cannot be empty.");
        }

        const size_t rows = obstacles.size();
        const size_t cols = obstacles.front().size();

        if (rows > MAX_CELLS / cols) {
            throw GridValidationError("Grid exceeds the cell limit.");
        }

        for (const auto& row : obstacles) {
            if (row.size() != cols) {
                throw GridValidationError(
                    "Obstacle grid must be rectangular."
                );
            }

            for (int value : row) {
                if (value != 0 && value != 1) {
                    throw GridValidationError(
                        "Obstacle values must be zero or one."
                    );
                }
            }
        }

        return {rows, cols};
    }

    static int64_t safeAdd(int64_t a, int64_t b) {
        if ((b > 0 && a > numeric_limits<int64_t>::max() - b) ||
            (b < 0 && a < numeric_limits<int64_t>::min() - b)) {
            throw overflow_error("Path cost exceeds int64_t range.");
        }

        return a + b;
    }

public:
    static uint64_t uniquePaths(size_t rows, size_t cols) {
        if (rows == 0 || cols == 0) {
            throw GridValidationError("Dimensions must be positive.");
        }

        if (rows > MAX_CELLS / cols) {
            throw GridValidationError("Grid exceeds the cell limit.");
        }

        vector<uint64_t> dp(cols, 1);

        for (size_t i = 1; i < rows; ++i) {
            for (size_t j = 1; j < cols; ++j) {
                if (dp[j] >
                    numeric_limits<uint64_t>::max() - dp[j - 1]) {
                    throw overflow_error(
                        "Path count exceeds uint64_t range."
                    );
                }

                dp[j] += dp[j - 1];
            }
        }

        return dp.back();
    }

    static uint64_t uniquePathsWithObstacles(
        const ObstacleGrid& obstacles
    ) {
        const size_t rows = obstacles.size();

        if (rows == 0 || obstacles.front().empty()) {
            throw GridValidationError("Grid cannot be empty.");
        }

        const auto [validatedRows, cols] =
            validateObstacles(obstacles);

        vector<uint64_t> dp(cols, 0);

        if (obstacles[0][0] == 1) {
            return 0;
        }

        dp[0] = 1;

        for (size_t i = 0; i < validatedRows; ++i) {
            for (size_t j = 0; j < cols; ++j) {
                if (obstacles[i][j] == 1) {
                    dp[j] = 0;
                } else if (j > 0) {
                    if (dp[j] >
                        numeric_limits<uint64_t>::max() - dp[j - 1]) {
                        throw overflow_error("Path count overflow.");
                    }

                    dp[j] += dp[j - 1];
                }
            }
        }

        return dp.back();
    }

    static int64_t minimumPathSum(const Grid& grid) {
        const auto [rows, cols] = validate(grid);

        vector<int64_t> dp(cols, 0);

        dp[0] = grid[0][0];

        for (size_t j = 1; j < cols; ++j) {
            dp[j] = safeAdd(dp[j - 1], grid[0][j]);
        }

        for (size_t i = 1; i < rows; ++i) {
            dp[0] = safeAdd(dp[0], grid[i][0]);

            for (size_t j = 1; j < cols; ++j) {
                dp[j] = safeAdd(
                    min(dp[j], dp[j - 1]),
                    grid[i][j]
                );
            }
        }

        return dp.back();
    }

    static optional<PathResult> minimumPathWithObstacles(
        const Grid& costs,
        const ObstacleGrid& obstacles
    ) {
        const auto [rows, cols] = validate(costs);
        const auto [obstacleRows, obstacleCols] =
            validateObstacles(obstacles);

        if (rows != obstacleRows || cols != obstacleCols) {
            throw GridValidationError(
                "Cost and obstacle dimensions must match."
            );
        }

        if (obstacles[0][0] || obstacles[rows - 1][cols - 1]) {
            return nullopt;
        }

        vector<vector<optional<int64_t>>> dp(
            rows,
            vector<optional<int64_t>>(cols, nullopt)
        );

        vector<vector<optional<Coordinate>>> parent(
            rows,
            vector<optional<Coordinate>>(cols, nullopt)
        );

        dp[0][0] = costs[0][0];

        for (size_t i = 0; i < rows; ++i) {
            for (size_t j = 0; j < cols; ++j) {
                if (obstacles[i][j] || (i == 0 && j == 0)) {
                    continue;
                }

                optional<int64_t> best;
                optional<Coordinate> previous;

                if (i > 0 && dp[i - 1][j]) {
                    best = dp[i - 1][j];
                    previous = Coordinate{i - 1, j};
                }

                if (j > 0 && dp[i][j - 1]) {
                    if (!best || *dp[i][j - 1] < *best) {
                        best = dp[i][j - 1];
                        previous = Coordinate{i, j - 1};
                    }
                }

                if (best) {
                    dp[i][j] = safeAdd(*best, costs[i][j]);
                    parent[i][j] = previous;
                }
            }
        }

        if (!dp[rows - 1][cols - 1]) {
            return nullopt;
        }

        vector<Coordinate> path;

        size_t i = rows - 1;
        size_t j = cols - 1;

        while (true) {
            path.push_back({i, j});

            if (!parent[i][j]) {
                break;
            }

            const Coordinate previous = *parent[i][j];
            i = previous.row;
            j = previous.col;
        }

        reverse(path.begin(), path.end());

        return PathResult{
            *dp[rows - 1][cols - 1],
            move(path)
        };
    }

    static size_t maximalSquareArea(const Grid& matrix) {
        const auto [rows, cols] = validate(matrix);

        for (const auto& row : matrix) {
            for (int64_t value : row) {
                if (value != 0 && value != 1) {
                    throw GridValidationError(
                        "Binary matrix must contain zero or one."
                    );
                }
            }
        }

        vector<size_t> dp(cols + 1, 0);
        size_t maximumSide = 0;

        for (size_t i = 1; i <= rows; ++i) {
            size_t diagonal = 0;

            for (size_t j = 1; j <= cols; ++j) {
                size_t previousTop = dp[j];

                if (matrix[i - 1][j - 1] == 1) {
                    dp[j] = 1 + min({
                        dp[j],
                        dp[j - 1],
                        diagonal
                    });

                    maximumSide = max(maximumSide, dp[j]);
                } else {
                    dp[j] = 0;
                }

                diagonal = previousTop;
            }
        }

        return maximumSide * maximumSide;
    }
};

void runTests() {
    using Engine = GridGovernanceEngine;

    if (Engine::uniquePaths(3, 7) != 28) {
        throw runtime_error("Unique paths test failed.");
    }

    if (Engine::uniquePaths(1, 1) != 1) {
        throw runtime_error("Single-cell test failed.");
    }

    ObstacleGrid obstacles = {
        {0, 0, 0},
        {0, 1, 0},
        {0, 0, 0}
    };

    if (Engine::uniquePathsWithObstacles(obstacles) != 2) {
        throw runtime_error("Obstacle path test failed.");
    }

    Grid costs = {
        {1, 3, 1},
        {1, 5, 1},
        {4, 2, 1}
    };

    if (Engine::minimumPathSum(costs) != 7) {
        throw runtime_error("Minimum path sum test failed.");
    }

    auto result = Engine::minimumPathWithObstacles(
        costs, obstacles
    );

    if (!result || result->minimumCost != 7) {
        throw runtime_error("Path reconstruction test failed.");
    }

    Grid negativeCosts = {
        {-2, 3},
        {1, -5}
    };

    auto negativeResult = Engine::minimumPathWithObstacles(
        negativeCosts,
        {{0, 0}, {0, 0}}
    );

    if (!negativeResult || negativeResult->minimumCost != -6) {
        throw runtime_error("Negative cost test failed.");
    }

    auto unreachable = Engine::minimumPathWithObstacles(
        {{1, 2}, {3, 4}},
        {{0, 1}, {1, 0}}
    );

    if (unreachable.has_value()) {
        throw runtime_error("Unreachable path test failed.");
    }

    Grid binaryMatrix = {
        {1, 0, 1, 0, 0},
        {1, 0, 1, 1, 1},
        {1, 1, 1, 1, 1},
        {1, 0, 0, 1, 0}
    };

    if (Engine::maximalSquareArea(binaryMatrix) != 4) {
        throw runtime_error("Maximal square test failed.");
    }

    bool rejected = false;

    try {
        Engine::uniquePaths(0, 5);
    } catch (const GridValidationError&) {
        rejected = true;
    }

    if (!rejected) {
        throw runtime_error("Invalid dimensions were accepted.");
    }

    cout << "All C++17 tests passed.\n";
}

void printPath(const vector<Coordinate>& path) {
    for (const auto& cell : path) {
        cout << "(" << cell.row << ", " << cell.col << ") ";
    }

    cout << '\n';
}

int main() {
    try {
        runTests();

        using Engine = GridGovernanceEngine;

        cout << "\n2D Dynamic Programming Engine\n";

        cout << "Unique paths: "
             << Engine::uniquePaths(3, 7) << '\n';

        ObstacleGrid obstacles = {
            {0, 0, 0},
            {0, 1, 0},
            {0, 0, 0}
        };

        cout << "Paths with obstacles: "
             << Engine::uniquePathsWithObstacles(obstacles)
             << '\n';

        Grid costs = {
            {1, 3, 1},
            {1, 5, 1},
            {4, 2, 1}
        };

        cout << "Minimum path sum: "
             << Engine::minimumPathSum(costs) << '\n';

        auto result = Engine::minimumPathWithObstacles(
            costs, obstacles
        );

        if (result) {
            cout << "Obstacle-aware minimum cost: "
                 << result->minimumCost << '\n';

            cout << "Path: ";
            printPath(result->path);
        } else {
            cout << "Destination unreachable.\n";
        }

        Grid matrix = {
            {1, 0, 1, 0, 0},
            {1, 0, 1, 1, 1},
            {1, 1, 1, 1, 1},
            {1, 0, 0, 1, 0}
        };

        cout << "Maximal square area: "
             << Engine::maximalSquareArea(matrix) << '\n';

        return 0;
    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << '\n';
        return 1;
    }
}
