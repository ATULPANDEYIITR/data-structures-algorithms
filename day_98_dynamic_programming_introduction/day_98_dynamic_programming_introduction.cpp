/*
 * Dynamic Programming: C++17 Repository of Algorithms
 *
 * Implements:
 * 1. Fibonacci using memoization and tabulation
 * 2. Grid path counting
 * 3. 0/1 Knapsack
 * 4. Longest Common Subsequence
 * 5. Minimum Coin Change
 * 6. Longest Increasing Subsequence
 *
 * Compile:
 * g++ -std=c++17 -O2 -Wall -Wextra -pedantic dynamic_programming.cpp -o dp
 *
 * Execute:
 * ./dp
 */

#include <algorithm>
#include <cassert>
#include <climits>
#include <cstdint>
#include <functional>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <vector>

using namespace std;

using Integer = long long;

class DPError : public runtime_error {
public:
    explicit DPError(const string& message)
        : runtime_error(message) {}
};

void validateNonNegative(int value, const string& name) {
    if (value < 0) {
        throw DPError(name + " must be non-negative.");
    }
}

class FibonacciSolver {
private:
    unordered_map<int, Integer> memo;

public:
    Integer memoized(int n) {
        validateNonNegative(n, "n");

        if (n > 92) {
            throw DPError("Fibonacci result exceeds int64_t range.");
        }

        function<Integer(int)> solve = [&](int state) -> Integer {
            auto it = memo.find(state);

            if (it != memo.end()) {
                return it->second;
            }

            Integer result;

            if (state <= 1) {
                result = state;
            } else {
                result =
                    solve(state - 1) +
                    solve(state - 2);
            }

            memo[state] = result;
            return result;
        };

        return solve(n);
    }

    Integer tabulated(int n) {
        validateNonNegative(n, "n");

        if (n > 92) {
            throw DPError("Fibonacci result exceeds int64_t range.");
        }

        if (n <= 1) {
            return n;
        }

        vector<Integer> dp(n + 1, 0);
        dp[1] = 1;

        for (int i = 2; i <= n; ++i) {
            dp[i] = dp[i - 1] + dp[i - 2];
        }

        return dp[n];
    }

    Integer optimized(int n) {
        validateNonNegative(n, "n");

        if (n > 92) {
            throw DPError("Fibonacci result exceeds int64_t range.");
        }

        Integer previous = 0;
        Integer current = 1;

        for (int i = 0; i < n; ++i) {
            Integer next = previous + current;
            previous = current;
            current = next;
        }

        return previous;
    }
};

class GridPathSolver {
public:
    static Integer countPaths(int rows, int columns) {
        if (rows <= 0 || columns <= 0) {
            throw DPError("Grid dimensions must be positive.");
        }

        vector<Integer> dp(columns, 0);
        dp[0] = 1;

        for (int i = 0; i < rows; ++i) {
            for (int j = 1; j < columns; ++j) {
                if (dp[j] >
                    numeric_limits<Integer>::max() - dp[j - 1]) {
                    throw DPError("Grid path count overflow.");
                }

                dp[j] += dp[j - 1];
            }
        }

        return dp.back();
    }
};

struct Item {
    string name;
    int weight;
    Integer value;
};

struct KnapsackResult {
    Integer maximumValue;
    int totalWeight;
    vector<string> selectedItems;
};

class KnapsackSolver {
public:
    static KnapsackResult solve(
        const vector<Item>& items,
        int capacity
    ) {
        if (capacity < 0) {
            throw DPError("Capacity cannot be negative.");
        }

        for (const auto& item : items) {
            if (
                item.name.empty() ||
                item.weight <= 0 ||
                item.value < 0
            ) {
                throw DPError("Invalid knapsack item.");
            }
        }

        const size_t n = items.size();

        vector<vector<Integer>> dp(
            n + 1,
            vector<Integer>(capacity + 1, 0)
        );

        for (size_t i = 1; i <= n; ++i) {
            const Item& item = items[i - 1];

            for (int w = 0; w <= capacity; ++w) {
                dp[i][w] = dp[i - 1][w];

                if (item.weight <= w) {
                    Integer candidate =
                        dp[i - 1][w - item.weight] + item.value;

                    dp[i][w] = max(dp[i][w], candidate);
                }
            }
        }

        KnapsackResult result;
        result.maximumValue = dp[n][capacity];
        result.totalWeight = 0;

        int remaining = capacity;

        for (size_t i = n; i > 0; --i) {
            if (dp[i][remaining] != dp[i - 1][remaining]) {
                const Item& item = items[i - 1];

                result.selectedItems.push_back(item.name);
                result.totalWeight += item.weight;
                remaining -= item.weight;
            }
        }

        reverse(
            result.selectedItems.begin(),
            result.selectedItems.end()
        );

        return result;
    }
};

struct LCSResult {
    int length;
    string sequence;
};

class LCSSolver {
public:
    static LCSResult solve(
        const string& first,
        const string& second
    ) {
        const size_t m = first.size();
        const size_t n = second.size();

        vector<vector<int>> dp(
            m + 1,
            vector<int>(n + 1, 0)
        );

        for (size_t i = 1; i <= m; ++i) {
            for (size_t j = 1; j <= n; ++j) {
                if (first[i - 1] == second[j - 1]) {
                    dp[i][j] = dp[i - 1][j - 1] + 1;
                } else {
                    dp[i][j] = max(
                        dp[i - 1][j],
                        dp[i][j - 1]
                    );
                }
            }
        }

        size_t i = m;
        size_t j = n;
        string sequence;

        while (i > 0 && j > 0) {
            if (first[i - 1] == second[j - 1]) {
                sequence.push_back(first[i - 1]);
                --i;
                --j;
            } else if (dp[i - 1][j] >= dp[i][j - 1]) {
                --i;
            } else {
                --j;
            }
        }

        reverse(sequence.begin(), sequence.end());

        return {
            dp[m][n],
            sequence
        };
    }
};

struct CoinChangeResult {
    int minimumCoins;
    vector<int> selectedCoins;
};

class CoinChangeSolver {
public:
    static CoinChangeResult solve(
        const vector<int>& coins,
        int amount
    ) {
        if (amount < 0) {
            throw DPError("Amount cannot be negative.");
        }

        if (coins.empty() && amount != 0) {
            throw DPError("Coin denominations are required.");
        }

        for (int coin : coins) {
            if (coin <= 0) {
                throw DPError("Coin values must be positive.");
            }
        }

        const int INF = numeric_limits<int>::max() / 2;

        vector<int> dp(amount + 1, INF);
        vector<int> parent(amount + 1, -1);

        dp[0] = 0;

        for (int current = 1; current <= amount; ++current) {
            for (int coin : coins) {
                if (
                    coin <= current &&
                    dp[current - coin] != INF &&
                    dp[current - coin] + 1 < dp[current]
                ) {
                    dp[current] = dp[current - coin] + 1;
                    parent[current] = coin;
                }
            }
        }

        if (dp[amount] == INF) {
            return {-1, {}};
        }

        vector<int> selected;
        int remaining = amount;

        while (remaining > 0) {
            int coin = parent[remaining];

            if (coin == -1) {
                throw DPError("Invalid reconstruction state.");
            }

            selected.push_back(coin);
            remaining -= coin;
        }

        return {
            dp[amount],
            selected
        };
    }
};

class LISolver {
public:
    static vector<int> solve(const vector<int>& numbers) {
        if (numbers.empty()) {
            return {};
        }

        vector<int> tails;
        vector<int> tailIndices;
        vector<int> previous(numbers.size(), -1);

        for (size_t i = 0; i < numbers.size(); ++i) {
            int value = numbers[i];

            auto it = lower_bound(
                tails.begin(),
                tails.end(),
                value
            );

            size_t position = distance(tails.begin(), it);

            if (position > 0) {
                previous[i] = tailIndices[position - 1];
            }

            if (it == tails.end()) {
                tails.push_back(value);
                tailIndices.push_back(static_cast<int>(i));
            } else {
                *it = value;
                tailIndices[position] = static_cast<int>(i);
            }
        }

        vector<int> result;
        int current = tailIndices.back();

        while (current != -1) {
            result.push_back(numbers[current]);
            current = previous[current];
        }

        reverse(result.begin(), result.end());
        return result;
    }
};

void printVector(const vector<int>& values) {
    cout << "[";

    for (size_t i = 0; i < values.size(); ++i) {
        if (i > 0) cout << ", ";
        cout << values[i];
    }

    cout << "]";
}

void runTests() {
    FibonacciSolver fibonacci;

    assert(fibonacci.memoized(0) == 0);
    assert(fibonacci.memoized(10) == 55);
    assert(fibonacci.tabulated(20) == 6765);
    assert(fibonacci.optimized(50) == 12586269025LL);

    assert(GridPathSolver::countPaths(3, 3) == 6);

    vector<Item> items = {
        {"Laptop", 3, 40},
        {"Camera", 2, 50},
        {"Book", 1, 20}
    };

    auto knapsack = KnapsackSolver::solve(items, 3);

    assert(knapsack.maximumValue == 70);
    assert(knapsack.totalWeight == 3);

    auto lcs = LCSSolver::solve("ABCBDAB", "BDCABA");

    assert(lcs.length == 4);
    assert(static_cast<int>(lcs.sequence.size()) == 4);

    auto coins = CoinChangeSolver::solve({1, 3, 4}, 6);

    assert(coins.minimumCoins == 2);

    auto impossible = CoinChangeSolver::solve({2}, 3);

    assert(impossible.minimumCoins == -1);

    auto lis = LISolver::solve(
        {10, 9, 2, 5, 3, 7, 101, 18}
    );

    assert((lis == vector<int>{2, 3, 7, 18}));

    cout << "\nAll tests passed.\n";
}

int main() {
    try {
        cout << "DYNAMIC PROGRAMMING ENGINE\n";
        cout << "==========================\n";

        FibonacciSolver fibonacci;

        cout << "\nFibonacci\n";
        cout << "Memoization: " << fibonacci.memoized(40) << "\n";
        cout << "Tabulation: " << fibonacci.tabulated(40) << "\n";
        cout << "Optimized: " << fibonacci.optimized(40) << "\n";

        cout << "\nGrid Path Counting\n";
        cout << "3 x 3: "
             << GridPathSolver::countPaths(3, 3) << "\n";

        cout << "\n0/1 Knapsack\n";

        vector<Item> items = {
            {"Laptop", 3, 40},
            {"Camera", 2, 50},
            {"Book", 1, 20},
            {"Tablet", 4, 70}
        };

        auto result = KnapsackSolver::solve(items, 5);

        cout << "Maximum value: " << result.maximumValue << "\n";
        cout << "Total weight: " << result.totalWeight << "\n";

        cout << "Selected items: ";

        for (const auto& name : result.selectedItems) {
            cout << name << " ";
        }

        cout << "\n";

        cout << "\nLongest Common Subsequence\n";

        auto lcs = LCSSolver::solve(
            "ABCBDAB",
            "BDCABA"
        );

        cout << "Length: " << lcs.length << "\n";
        cout << "Sequence: " << lcs.sequence << "\n";

        cout << "\nMinimum Coin Change\n";

        auto coins = CoinChangeSolver::solve(
            {1, 3, 4},
            6
        );

        cout << "Minimum coins: " << coins.minimumCoins << "\n";
        cout << "Selected denominations: ";
        printVector(coins.selectedCoins);
        cout << "\n";

        cout << "\nLongest Increasing Subsequence\n";

        vector<int> numbers = {
            10, 9, 2, 5, 3, 7, 101, 18
        };

        auto lis = LISolver::solve(numbers);

        cout << "Input: ";
        printVector(numbers);

        cout << "\nSubsequence: ";
        printVector(lis);

        cout << "\nLength: " << lis.size() << "\n";

        runTests();

        cout << "\nComplexity Reference\n";
        cout << "Fibonacci memoization: O(n) time, O(n) space\n";
        cout << "Fibonacci tabulation: O(n) time, O(n) space\n";
        cout << "Optimized Fibonacci: O(n) time, O(1) space\n";
        cout << "Grid paths: O(rows * columns) time\n";
        cout << "Knapsack: O(n * capacity) time and space\n";
        cout << "LCS: O(m * n) time and space\n";
        cout << "Coin change: O(amount * coins) time\n";
        cout << "LIS: O(n log n) time\n";

        return 0;

    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << "\n";
        return 1;
    }
}
