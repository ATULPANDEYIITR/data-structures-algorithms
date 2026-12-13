#include <algorithm>
#include <cmath>
#include <cstdint>
#include <exception>
#include <functional>
#include <iomanip>
#include <iostream>
#include <limits>
#include <queue>
#include <stdexcept>
#include <string>
#include <tuple>
#include <utility>
#include <vector>

using namespace std;

using int64 = long long;
using i128 = __int128_t;

string toString(i128 value) {
    if (value == 0) return "0";

    bool negative = value < 0;

    if (negative) value = -value;

    string result;

    while (value > 0) {
        result.push_back(static_cast<char>('0' + value % 10));
        value /= 10;
    }

    if (negative) result.push_back('-');

    reverse(result.begin(), result.end());
    return result;
}

struct MatrixChainResult {
    i128 minimumCost;
    string parenthesization;
};

MatrixChainResult matrixChainMultiplication(
    const vector<int64>& dimensions
) {
    if (dimensions.size() < 2) {
        throw invalid_argument("At least two dimensions are required.");
    }

    for (int64 dimension : dimensions) {
        if (dimension <= 0) {
            throw invalid_argument("Dimensions must be positive.");
        }
    }

    const int n = static_cast<int>(dimensions.size()) - 1;

    vector<vector<i128>> dp(n, vector<i128>(n, 0));
    vector<vector<int>> split(n, vector<int>(n, -1));

    for (int length = 2; length <= n; ++length) {
        for (int i = 0; i + length <= n; ++i) {
            int j = i + length - 1;
            dp[i][j] = numeric_limits<i128>::max();

            for (int k = i; k < j; ++k) {
                i128 cost =
                    dp[i][k] +
                    dp[k + 1][j] +
                    static_cast<i128>(dimensions[i]) *
                    dimensions[k + 1] *
                    dimensions[j + 1];

                if (cost < dp[i][j]) {
                    dp[i][j] = cost;
                    split[i][j] = k;
                }
            }
        }
    }

    function<string(int, int)> reconstruct =
        [&](int i, int j) -> string {
            if (i == j) return "A" + to_string(i + 1);

            int k = split[i][j];

            return "(" + reconstruct(i, k) +
                   " x " + reconstruct(k + 1, j) + ")";
        };

    return {dp[0][n - 1], reconstruct(0, n - 1)};
}

struct BurstResult {
    i128 maximumCoins;
    vector<int> lastBalloons;
};

BurstResult burstBalloons(const vector<int64>& values) {
    for (int64 value : values) {
        if (value < 0) {
            throw invalid_argument("Balloon values must be non-negative.");
        }
    }

    const int n = static_cast<int>(values.size());

    if (n == 0) return {0, {}};

    vector<int64> nums = {1};

    nums.insert(nums.end(), values.begin(), values.end());
    nums.push_back(1);

    vector<vector<i128>> dp(
        n + 2, vector<i128>(n + 2, 0)
    );

    vector<vector<int>> choice(
        n + 2, vector<int>(n + 2, -1)
    );

    for (int length = 1; length <= n; ++length) {
        for (int left = 1; left <= n - length + 1; ++left) {
            int right = left + length - 1;

            for (int k = left; k <= right; ++k) {
                i128 coins =
                    dp[left][k - 1] +
                    dp[k + 1][right] +
                    static_cast<i128>(nums[left - 1]) *
                    nums[k] * nums[right + 1];

                if (coins > dp[left][right]) {
                    dp[left][right] = coins;
                    choice[left][right] = k;
                }
            }
        }
    }

    vector<int> order;

    function<void(int, int)> reconstruct =
        [&](int left, int right) {
            if (left > right) return;

            int k = choice[left][right];

            reconstruct(left, k - 1);
            reconstruct(k + 1, right);
            order.push_back(k - 1);
        };

    reconstruct(1, n);

    return {dp[1][n], order};
}

struct BSTNode {
    int key;
    int left;
    int right;
};

struct OptimalBSTResult {
    long double expectedCost;
    vector<BSTNode> nodes;
    int root;
};

OptimalBSTResult optimalBST(
    const vector<int64>& keys,
    const vector<long double>& probabilities
) {
    int n = static_cast<int>(keys.size());

    if (n == 0 || probabilities.size() != keys.size()) {
        throw invalid_argument(
            "Keys and probabilities must have equal nonzero lengths."
        );
    }

    for (int i = 0; i < n; ++i) {
        if (i > 0 && keys[i] <= keys[i - 1]) {
            throw invalid_argument("Keys must be strictly increasing.");
        }

        if (!isfinite(probabilities[i]) || probabilities[i] < 0) {
            throw invalid_argument(
                "Probabilities must be finite and non-negative."
            );
        }
    }

    long double total = 0;

    for (long double p : probabilities) total += p;

    if (fabs(total - 1.0L) > 1e-9L) {
        throw invalid_argument("Probabilities must sum to 1.");
    }

    vector<vector<long double>> dp(
        n, vector<long double>(n, 0)
    );

    vector<vector<int>> root(
        n, vector<int>(n, -1)
    );

    vector<long double> prefix(n + 1, 0);

    for (int i = 0; i < n; ++i) {
        prefix[i + 1] = prefix[i] + probabilities[i];
    }

    for (int length = 1; length <= n; ++length) {
        for (int i = 0; i + length <= n; ++i) {
            int j = i + length - 1;

            long double weight = prefix[j + 1] - prefix[i];
            long double best = numeric_limits<long double>::infinity();

            for (int r = i; r <= j; ++r) {
                long double left = r > i ? dp[i][r - 1] : 0;
                long double right = r < j ? dp[r + 1][j] : 0;

                long double cost = left + right + weight;

                if (cost < best) {
                    best = cost;
                    root[i][j] = r;
                }
            }

            dp[i][j] = best;
        }
    }

    vector<BSTNode> nodes;

    function<int(int, int)> reconstruct =
        [&](int i, int j) -> int {
            if (i > j) return -1;

            int r = root[i][j];
            int index = static_cast<int>(nodes.size());

            nodes.push_back({keys[r], -1, -1});

            int left = reconstruct(i, r - 1);
            int right = reconstruct(r + 1, j);

            nodes[index].left = left;
            nodes[index].right = right;

            return index;
        };

    int rootIndex = reconstruct(0, n - 1);

    return {dp[0][n - 1], nodes, rootIndex};
}

struct IntervalResult {
    int minimumResources;
    vector<int> assignments;
};

IntervalResult intervalPartitioning(
    const vector<pair<int64, int64>>& intervals
) {
    vector<tuple<int64, int64, int>> sorted;

    for (int i = 0; i < static_cast<int>(intervals.size()); ++i) {
        auto [start, end] = intervals[i];

        if (start >= end) {
            throw invalid_argument("Every interval must have start < end.");
        }

        sorted.emplace_back(start, end, i);
    }

    sort(sorted.begin(), sorted.end());

    using Resource = pair<int64, int>;

    priority_queue<
        Resource,
        vector<Resource>,
        greater<Resource>
    > available;

    vector<int> assignments(intervals.size(), -1);
    int resourceCount = 0;

    for (const auto& [start, end, originalIndex] : sorted) {
        int resourceId;

        if (!available.empty() && available.top().first <= start) {
            resourceId = available.top().second;
            available.pop();
        } else {
            resourceId = resourceCount++;
        }

        assignments[originalIndex] = resourceId;
        available.emplace(end, resourceId);
    }

    return {resourceCount, assignments};
}

void printAssignments(const vector<int>& assignments) {
    cout << "[";

    for (size_t i = 0; i < assignments.size(); ++i) {
        if (i) cout << ", ";
        cout << assignments[i];
    }

    cout << "]";
}

int main() {
    try {
        auto matrix = matrixChainMultiplication(
            {40, 20, 30, 10, 30}
        );

        auto balloons = burstBalloons({3, 1, 5, 8});

        auto bst = optimalBST(
            {10, 20, 30},
            {0.3L, 0.2L, 0.5L}
        );

        auto intervals = intervalPartitioning({
            {1, 4},
            {2, 5},
            {7, 9},
            {3, 6},
            {5, 8}
        });

        cout << fixed << setprecision(6);

        cout << "Matrix Chain Multiplication\n";
        cout << "Minimum cost: "
             << toString(matrix.minimumCost) << "\n";
        cout << "Parenthesization: "
             << matrix.parenthesization << "\n\n";

        cout << "Burst Balloons\n";
        cout << "Maximum coins: "
             << toString(balloons.maximumCoins) << "\n";
        cout << "Last balloon removal order: ";
        printAssignments(balloons.lastBalloons);
        cout << "\n\n";

        cout << "Optimal Binary Search Tree\n";
        cout << "Expected cost: "
             << bst.expectedCost << "\n";
        cout << "Root key: "
             << bst.nodes[bst.root].key << "\n";

        cout << "Nodes (key, left index, right index):\n";

        for (const auto& node : bst.nodes) {
            cout << node.key << " "
                 << node.left << " "
                 << node.right << "\n";
        }

        cout << "\nInterval Partitioning\n";
        cout << "Minimum resources: "
             << intervals.minimumResources << "\n";
        cout << "Assignments: ";
        printAssignments(intervals.assignments);
        cout << "\n";

        return 0;
    } catch (const exception& error) {
        cerr << "Error: " << error.what() << "\n";
        return 1;
    }
}
