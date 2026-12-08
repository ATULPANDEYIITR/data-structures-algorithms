
#include <algorithm>
#include <cassert>
#include <cstdint>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <vector>

using namespace std;

using Integer = long long;

class DynamicProgrammingEngine {
private:
    unordered_map<int, Integer> fibonacciCache;

    static void validateNonNegative(int value, const string& name) {
        if (value < 0) {
            throw invalid_argument(name + " cannot be negative.");
        }
    }

    static Integer checkedAdd(Integer a, Integer b) {
        if (b > 0 && a > numeric_limits<Integer>::max() - b) {
            throw overflow_error("Integer overflow.");
        }

        if (b < 0 && a < numeric_limits<Integer>::min() - b) {
            throw overflow_error("Integer underflow.");
        }

        return a + b;
    }

public:
    Integer fibonacci(int n) {
        validateNonNegative(n, "n");

        if (n > 92) {
            throw overflow_error("Fibonacci exceeds signed 64-bit range.");
        }

        Integer previous = 0;
        Integer current = 1;

        for (int i = 0; i < n; ++i) {
            Integer next = checkedAdd(previous, current);
            previous = current;
            current = next;
        }

        return previous;
    }

    Integer fibonacciMemoized(int n) {
        validateNonNegative(n, "n");

        if (n > 92) {
            throw overflow_error("Fibonacci exceeds signed 64-bit range.");
        }

        if (fibonacciCache.count(n)) {
            return fibonacciCache.at(n);
        }

        if (n <= 1) {
            return n;
        }

        Integer result = checkedAdd(
            fibonacciMemoized(n - 1),
            fibonacciMemoized(n - 2)
        );

        fibonacciCache[n] = result;
        return result;
    }

    Integer climbingStairs(int n) {
        validateNonNegative(n, "n");

        if (n > 91) {
            throw overflow_error("Stair count exceeds signed 64-bit range.");
        }

        Integer previous = 1;
        Integer current = 1;

        for (int i = 2; i <= n; ++i) {
            Integer next = checkedAdd(previous, current);
            previous = current;
            current = next;
        }

        return current;
    }

    Integer houseRobber(const vector<Integer>& houses) {
        Integer previousTwo = 0;
        Integer previousOne = 0;

        for (Integer value : houses) {
            if (value < 0) {
                throw invalid_argument("House values cannot be negative.");
            }

            Integer take = checkedAdd(previousTwo, value);
            Integer current = max(previousOne, take);

            previousTwo = previousOne;
            previousOne = current;
        }

        return previousOne;
    }

    vector<int> selectedHouses(const vector<Integer>& houses) {
        for (Integer value : houses) {
            if (value < 0) {
                throw invalid_argument("House values cannot be negative.");
            }
        }

        const size_t n = houses.size();
        vector<Integer> dp(n + 1, 0);

        for (size_t i = 1; i <= n; ++i) {
            Integer take = checkedAdd(
                houses[i - 1],
                i >= 2 ? dp[i - 2] : 0
            );

            dp[i] = max(dp[i - 1], take);
        }

        vector<int> selected;

        size_t i = n;

        while (i > 0) {
            Integer take = checkedAdd(
                houses[i - 1],
                i >= 2 ? dp[i - 2] : 0
            );

            if (take > dp[i - 1]) {
                selected.push_back(static_cast<int>(i - 1));
                i = i >= 2 ? i - 2 : 0;
            } else {
                --i;
            }
        }

        reverse(selected.begin(), selected.end());
        return selected;
    }

    Integer maximumNonAdjacentSum(const vector<Integer>& values) {
        Integer previousTwo = 0;
        Integer previousOne = 0;

        for (Integer value : values) {
            Integer take = checkedAdd(previousTwo, value);
            Integer current = max(previousOne, take);

            previousTwo = previousOne;
            previousOne = current;
        }

        return previousOne;
    }

    int minimumCoins(int amount, vector<int> coins) {
        validateNonNegative(amount, "amount");

        if (coins.empty()) {
            throw invalid_argument("Coin denominations cannot be empty.");
        }

        for (int coin : coins) {
            if (coin <= 0) {
                throw invalid_argument("Coin values must be positive.");
            }
        }

        sort(coins.begin(), coins.end());
        coins.erase(unique(coins.begin(), coins.end()), coins.end());

        const int unreachable = amount + 1;
        vector<int> dp(amount + 1, unreachable);
        dp[0] = 0;

        for (int current = 1; current <= amount; ++current) {
            for (int coin : coins) {
                if (coin > current) {
                    break;
                }

                dp[current] = min(
                    dp[current],
                    dp[current - coin] + 1
                );
            }
        }

        return dp[amount] == unreachable ? -1 : dp[amount];
    }

    Integer rodCutting(const vector<Integer>& prices, int length) {
        validateNonNegative(length, "length");

        if (length == 0) {
            return 0;
        }

        if (prices.size() < static_cast<size_t>(length)) {
            throw invalid_argument("Insufficient price entries.");
        }

        vector<Integer> dp(length + 1, 0);

        for (int current = 1; current <= length; ++current) {
            Integer best = numeric_limits<Integer>::min();

            for (int cut = 1; cut <= current; ++cut) {
                Integer revenue = checkedAdd(
                    prices[cut - 1],
                    dp[current - cut]
                );

                best = max(best, revenue);
            }

            dp[current] = best;
        }

        return dp[length];
    }
};

void runTests() {
    DynamicProgrammingEngine engine;

    assert(engine.fibonacci(0) == 0);
    assert(engine.fibonacci(10) == 55);
    assert(engine.fibonacciMemoized(20) == 6765);

    assert(engine.climbingStairs(5) == 8);

    assert(engine.houseRobber({2, 7, 9, 3, 1}) == 12);
    assert(engine.houseRobber({}) == 0);

    assert(engine.maximumNonAdjacentSum({3, 2, 7, 10}) == 13);

    assert(engine.minimumCoins(11, {1, 2, 5}) == 3);
    assert(engine.minimumCoins(3, {2}) == -1);

    assert(engine.rodCutting({1, 5, 8, 9}, 4) == 10);

    vector<int> selected = engine.selectedHouses({2, 7, 9, 3, 1});
    assert(selected == vector<int>({0, 2, 4}));

    bool rejected = false;

    try {
        engine.fibonacci(-1);
    } catch (const invalid_argument&) {
        rejected = true;
    }

    assert(rejected);

    rejected = false;

    try {
        engine.fibonacci(93);
    } catch (const overflow_error&) {
        rejected = true;
    }

    assert(rejected);

    cout << "All C++17 tests passed.\n";
}

int main() {
    try {
        runTests();

        DynamicProgrammingEngine engine;

        cout << "\n1D Dynamic Programming Engine\n";
        cout << "-----------------------------\n";

        cout << "Fibonacci(15): "
             << engine.fibonacci(15) << '\n';

        cout << "Climbing stairs(6): "
             << engine.climbingStairs(6) << '\n';

        vector<Integer> houses = {2, 7, 9, 3, 1};

        cout << "House robbery maximum: "
             << engine.houseRobber(houses) << '\n';

        vector<int> selected = engine.selectedHouses(houses);

        cout << "Selected house indexes: ";

        for (int index : selected) {
            cout << index << ' ';
        }

        cout << '\n';

        cout << "Maximum non-adjacent sum: "
             << engine.maximumNonAdjacentSum({4, 1, 8, 3, 6})
             << '\n';

        cout << "Minimum coins for 27: "
             << engine.minimumCoins(27, {1, 5, 10, 25})
             << '\n';

        cout << "Maximum rod revenue: "
             << engine.rodCutting({1, 5, 8, 9, 10}, 5)
             << '\n';

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
