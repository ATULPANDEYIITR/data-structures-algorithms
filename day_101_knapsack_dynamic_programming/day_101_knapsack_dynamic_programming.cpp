#include <algorithm>
#include <cassert>
#include <cstdint>
#include <iostream>
#include <limits>
#include <map>
#include <numeric>
#include <stdexcept>
#include <string>
#include <unordered_set>
#include <vector>

using namespace std;

/*
 * Knapsack Dynamic Programming
 * C++17 implementation.
 *
 * Supports:
 * 1. 0/1 Knapsack
 * 2. Unbounded Knapsack
 * 3. Subset Sum
 * 4. Equal Partition
 * 5. Minimum Coin Change
 * 6. Coin Change Combinations
 */

constexpr int MAX_CAPACITY = 1000000;

void validateCapacity(int capacity) {
    if (capacity < 0 || capacity > MAX_CAPACITY) {
        throw invalid_argument("Capacity outside supported range.");
    }
}

struct Item {
    string id;
    int weight;
    int64_t value;

    Item(string id, int weight, int64_t value)
        : id(move(id)), weight(weight), value(value) {

        if (this->id.empty()) {
            throw invalid_argument("Item ID cannot be empty.");
        }

        if (weight <= 0 || value < 0) {
            throw invalid_argument("Invalid item weight or value.");
        }
    }
};

struct KnapsackResult {
    int64_t maximumValue = 0;
    int totalWeight = 0;
    vector<string> selectedItems;
    map<string, int> itemCounts;
};

class KnapsackEngine {

private:

    static void validateItems(const vector<Item>& items) {
        unordered_set<string> identifiers;

        for (const auto& item : items) {
            if (!identifiers.insert(item.id).second) {
                throw invalid_argument("Duplicate item identifiers.");
            }
        }
    }

    static void validateNumbers(
        const vector<int>& numbers,
        bool allowZero = true
    ) {
        for (int number : numbers) {
            if (allowZero ? number < 0 : number <= 0) {
                throw invalid_argument("Invalid numeric input.");
            }
        }
    }

public:

    KnapsackResult zeroOne(
        const vector<Item>& items,
        int capacity
    ) const {

        validateItems(items);
        validateCapacity(capacity);

        const size_t n = items.size();

        vector<vector<int64_t>> dp(
            n + 1,
            vector<int64_t>(capacity + 1, 0)
        );

        for (size_t i = 1; i <= n; ++i) {
            const Item& item = items[i - 1];

            for (int w = 0; w <= capacity; ++w) {
                dp[i][w] = dp[i - 1][w];

                if (item.weight <= w) {
                    const int64_t candidate =
                        dp[i - 1][w - item.weight] + item.value;

                    dp[i][w] = max(dp[i][w], candidate);
                }
            }
        }

        KnapsackResult result;
        result.maximumValue = dp[n][capacity];

        int remaining = capacity;

        for (size_t i = n; i > 0; --i) {
            if (dp[i][remaining] != dp[i - 1][remaining]) {
                const Item& item = items[i - 1];

                result.selectedItems.push_back(item.id);
                result.itemCounts[item.id] = 1;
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

    KnapsackResult unbounded(
        const vector<Item>& items,
        int capacity
    ) const {

        validateItems(items);
        validateCapacity(capacity);

        vector<int64_t> dp(capacity + 1, 0);
        vector<int> choices(capacity + 1, -1);

        for (size_t i = 0; i < items.size(); ++i) {
            const Item& item = items[i];

            for (int w = item.weight; w <= capacity; ++w) {
                const int64_t candidate =
                    dp[w - item.weight] + item.value;

                if (candidate > dp[w]) {
                    dp[w] = candidate;
                    choices[w] = static_cast<int>(i);
                }
            }
        }

        KnapsackResult result;
        result.maximumValue = dp[capacity];

        int remaining = capacity;

        while (remaining > 0 && choices[remaining] != -1) {
            const Item& item = items[choices[remaining]];

            result.itemCounts[item.id]++;
            result.totalWeight += item.weight;

            remaining -= item.weight;
        }

        for (const auto& entry : result.itemCounts) {
            result.selectedItems.push_back(entry.first);
        }

        return result;
    }

    bool subsetSum(
        const vector<int>& numbers,
        int target
    ) const {

        validateNumbers(numbers);
        validateCapacity(target);

        vector<bool> dp(target + 1, false);
        dp[0] = true;

        for (int number : numbers) {
            for (int sum = target; sum >= number; --sum) {
                dp[sum] = dp[sum] || dp[sum - number];
            }
        }

        return dp[target];
    }

    bool equalPartition(const vector<int>& numbers) const {

        validateNumbers(numbers);

        int64_t total = 0;

        for (int number : numbers) {
            if (total > numeric_limits<int64_t>::max() - number) {
                throw overflow_error("Input sum overflow.");
            }

            total += number;
        }

        if (total % 2 != 0) {
            return false;
        }

        if (total / 2 > MAX_CAPACITY) {
            throw invalid_argument("Partition target exceeds limit.");
        }

        return subsetSum(numbers, static_cast<int>(total / 2));
    }

    int minimumCoins(
        const vector<int>& coins,
        int amount
    ) const {

        validateNumbers(coins, false);
        validateCapacity(amount);

        unordered_set<int> uniqueCoins;

        for (int coin : coins) {
            if (!uniqueCoins.insert(coin).second) {
                throw invalid_argument("Duplicate coin denomination.");
            }
        }

        const int infinity = amount + 1;

        vector<int> dp(amount + 1, infinity);
        dp[0] = 0;

        for (int coin : coins) {
            for (int value = coin; value <= amount; ++value) {
                dp[value] = min(
                    dp[value],
                    dp[value - coin] + 1
                );
            }
        }

        return dp[amount] == infinity ? -1 : dp[amount];
    }

    uint64_t coinCombinations(
        const vector<int>& coins,
        int amount
    ) const {

        validateNumbers(coins, false);
        validateCapacity(amount);

        unordered_set<int> uniqueCoins;

        for (int coin : coins) {
            if (!uniqueCoins.insert(coin).second) {
                throw invalid_argument("Duplicate coin denomination.");
            }
        }

        vector<uint64_t> dp(amount + 1, 0);
        dp[0] = 1;

        for (int coin : coins) {
            for (int value = coin; value <= amount; ++value) {

                if (dp[value - coin] >
                    numeric_limits<uint64_t>::max() - dp[value]) {
                    throw overflow_error(
                        "Combination count exceeds uint64_t."
                    );
                }

                dp[value] += dp[value - coin];
            }
        }

        return dp[amount];
    }
};

void displayResult(
    const string& title,
    const KnapsackResult& result
) {
    cout << "\n" << title << "\n";
    cout << "Maximum value: " << result.maximumValue << "\n";
    cout << "Total weight: " << result.totalWeight << "\n";

    cout << "Selected items: ";

    for (const string& id : result.selectedItems) {
        cout << id << " ";
    }

    cout << "\n";

    for (const auto& entry : result.itemCounts) {
        cout << entry.first << " x " << entry.second << "\n";
    }
}

void runTests(const KnapsackEngine& engine) {

    assert(
        engine.zeroOne(
            {Item("A", 2, 3), Item("B", 3, 4)},
            3
        ).maximumValue == 4
    );

    assert(
        engine.unbounded(
            {Item("A", 2, 3), Item("B", 3, 4)},
            6
        ).maximumValue == 9
    );

    assert(engine.subsetSum({3, 4, 5}, 9));
    assert(!engine.subsetSum({3, 4, 5}, 20));

    assert(engine.equalPartition({1, 5, 11, 5}));
    assert(!engine.equalPartition({1, 2, 3, 5}));

    assert(engine.minimumCoins({1, 2, 5}, 11) == 3);
    assert(engine.minimumCoins({2}, 3) == -1);

    assert(engine.coinCombinations({1, 2, 5}, 5) == 4);
    assert(engine.subsetSum({}, 0));

    bool invalidRejected = false;

    try {
        engine.minimumCoins({0, 1}, 5);
    } catch (const invalid_argument&) {
        invalidRejected = true;
    }

    assert(invalidRejected);

    cout << "All C++17 tests passed.\n";
}

int main() {

    try {

        KnapsackEngine engine;

        runTests(engine);

        vector<Item> items = {
            Item("Laptop", 3, 2000),
            Item("Camera", 2, 1500),
            Item("Tablet", 1, 1000),
            Item("Monitor", 4, 2500)
        };

        displayResult(
            "0/1 Knapsack",
            engine.zeroOne(items, 5)
        );

        displayResult(
            "Unbounded Knapsack",
            engine.unbounded(items, 5)
        );

        cout << "\nSubset Sum\n";
        cout << boolalpha
             << engine.subsetSum({3, 34, 4, 12, 5, 2}, 9)
             << "\n";

        cout << "\nEqual Partition\n";
        cout << engine.equalPartition({1, 5, 11, 5})
             << "\n";

        cout << "\nMinimum Coin Change\n";
        cout << engine.minimumCoins({1, 2, 5}, 11)
             << "\n";

        cout << "\nCoin Change Combinations\n";
        cout << engine.coinCombinations({1, 2, 5}, 5)
             << "\n";

    } catch (const exception& error) {
        cerr << "Application error: "
             << error.what() << "\n";

        return 1;
    }

    return 0;
}
