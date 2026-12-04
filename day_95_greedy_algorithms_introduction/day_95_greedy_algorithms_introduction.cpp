#include <algorithm>
#include <cassert>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <limits>
#include <numeric>
#include <queue>
#include <stdexcept>
#include <string>
#include <unordered_set>
#include <utility>
#include <vector>

using namespace std;

enum class Strategy {
    EarliestFinish,
    HighestValue,
    BestRatio,
    HighestProfit
};

struct Activity {
    string name;
    int start;
    int finish;
};

struct Item {
    string name;
    double value;
    double weight;
};

struct Job {
    string name;
    int deadline;
    int profit;
};

struct SelectionResult {
    vector<Activity> activities;
    int count() const {
        return static_cast<int>(activities.size());
    }
};

struct KnapsackResult {
    vector<pair<string, double>> selections;
    double value = 0.0;
    double weight = 0.0;
};

class GreedyGovernanceEngine {
private:
    vector<string> auditLog;

    void record(const string& message) {
        auditLog.push_back(message);
    }

public:
    static void validateActivity(const Activity& activity) {
        if (activity.name.empty()) {
            throw invalid_argument("Activity name is required.");
        }

        if (activity.start < 0 || activity.finish <= activity.start) {
            throw invalid_argument("Invalid activity interval.");
        }
    }

    SelectionResult selectActivities(
        vector<Activity> activities
    ) {
        for (const auto& activity : activities) {
            validateActivity(activity);
        }

        // Earliest finishing time maximizes the remaining
        // time available for compatible activities.
        sort(
            activities.begin(),
            activities.end(),
            [](const Activity& a, const Activity& b) {
                if (a.finish != b.finish) {
                    return a.finish < b.finish;
                }
                if (a.start != b.start) {
                    return a.start < b.start;
                }
                return a.name < b.name;
            }
        );

        SelectionResult result;
        int lastFinish = -1;

        for (const auto& activity : activities) {
            if (activity.start >= lastFinish) {
                result.activities.push_back(activity);
                lastFinish = activity.finish;
                record("Selected activity: " + activity.name);
            }
        }

        return result;
    }

    KnapsackResult fractionalKnapsack(
        vector<Item> items,
        double capacity
    ) {
        if (!isfinite(capacity) || capacity < 0) {
            throw invalid_argument("Invalid capacity.");
        }

        for (const auto& item : items) {
            if (
                item.name.empty() ||
                !isfinite(item.value) ||
                !isfinite(item.weight) ||
                item.value < 0 ||
                item.weight <= 0
            ) {
                throw invalid_argument("Invalid knapsack item.");
            }
        }

        sort(
            items.begin(),
            items.end(),
            [](const Item& a, const Item& b) {
                return a.value / a.weight > b.value / b.weight;
            }
        );

        KnapsackResult result;
        double remaining = capacity;

        for (const auto& item : items) {
            if (remaining <= 0) break;

            double fraction = min(1.0, remaining / item.weight);
            double takenWeight = item.weight * fraction;
            double takenValue = item.value * fraction;

            result.selections.push_back({item.name, fraction});
            result.weight += takenWeight;
            result.value += takenValue;
            remaining -= takenWeight;

            record("Allocated item: " + item.name);
        }

        return result;
    }

    pair<vector<Job>, int> sequenceJobs(
        vector<Job> jobs
    ) {
        for (const auto& job : jobs) {
            if (
                job.name.empty() ||
                job.deadline <= 0 ||
                job.profit < 0
            ) {
                throw invalid_argument("Invalid job.");
            }
        }

        sort(
            jobs.begin(),
            jobs.end(),
            [](const Job& a, const Job& b) {
                if (a.profit != b.profit) {
                    return a.profit > b.profit;
                }
                return a.name < b.name;
            }
        );

        int maximumDeadline = 0;

        for (const auto& job : jobs) {
            maximumDeadline = max(maximumDeadline, job.deadline);
        }

        vector<Job> slots(maximumDeadline + 1);
        vector<bool> occupied(maximumDeadline + 1, false);

        int totalProfit = 0;

        for (const auto& job : jobs) {
            for (
                int slot = min(job.deadline, maximumDeadline);
                slot >= 1;
                --slot
            ) {
                if (!occupied[slot]) {
                    slots[slot] = job;
                    occupied[slot] = true;
                    totalProfit += job.profit;

                    record("Scheduled job: " + job.name);
                    break;
                }
            }
        }

        vector<Job> scheduled;

        for (int i = 1; i <= maximumDeadline; ++i) {
            if (occupied[i]) {
                scheduled.push_back(slots[i]);
            }
        }

        return {scheduled, totalProfit};
    }

    // Dynamic programming is used as an optimality benchmark.
    vector<int> optimalCoinChange(
        const vector<int>& coins,
        int amount
    ) {
        if (amount < 0 || coins.empty()) {
            throw invalid_argument("Invalid coin change input.");
        }

        unordered_set<int> uniqueCoins;

        for (int coin : coins) {
            if (coin <= 0 || !uniqueCoins.insert(coin).second) {
                throw invalid_argument("Invalid or duplicate coin.");
            }
        }

        const int INF = numeric_limits<int>::max() / 2;

        vector<int> dp(amount + 1, INF);
        vector<int> previous(amount + 1, -1);

        dp[0] = 0;

        for (int current = 1; current <= amount; ++current) {
            for (int coin : coins) {
                if (
                    coin <= current &&
                    dp[current - coin] + 1 < dp[current]
                ) {
                    dp[current] = dp[current - coin] + 1;
                    previous[current] = coin;
                }
            }
        }

        if (dp[amount] == INF) {
            return {};
        }

        vector<int> result;
        int current = amount;

        while (current > 0) {
            int coin = previous[current];

            if (coin == -1) {
                throw runtime_error("Invalid reconstruction state.");
            }

            result.push_back(coin);
            current -= coin;
        }

        return result;
    }

    vector<int> greedyCoinChange(
        vector<int> coins,
        int amount
    ) {
        if (amount < 0 || coins.empty()) {
            throw invalid_argument("Invalid coin change input.");
        }

        unordered_set<int> uniqueCoins;

        for (int coin : coins) {
            if (coin <= 0 || !uniqueCoins.insert(coin).second) {
                throw invalid_argument("Invalid denomination.");
            }
        }

        sort(coins.rbegin(), coins.rend());

        vector<int> result;
        int remaining = amount;

        for (int coin : coins) {
            int count = remaining / coin;

            for (int i = 0; i < count; ++i) {
                result.push_back(coin);
            }

            remaining %= coin;
        }

        if (remaining != 0) {
            throw runtime_error("Amount cannot be represented.");
        }

        return result;
    }

    void printAudit() const {
        cout << "\nEXECUTION AUDIT\n";

        for (const auto& entry : auditLog) {
            cout << "- " << entry << '\n';
        }
    }
};

void printActivities(const SelectionResult& result) {
    cout << "\nACTIVITY SELECTION\n";

    for (const auto& activity : result.activities) {
        cout << activity.name << " ["
             << activity.start << ", "
             << activity.finish << "]\n";
    }

    cout << "Selected activities: " << result.count() << '\n';
}

void printKnapsack(const KnapsackResult& result) {
    cout << "\nFRACTIONAL KNAPSACK\n";

    for (const auto& selection : result.selections) {
        cout << selection.first << ": "
             << fixed << setprecision(2)
             << selection.second * 100 << "%\n";
    }

    cout << "Total value: " << result.value << '\n';
    cout << "Total weight: " << result.weight << '\n';
}

void runTests(GreedyGovernanceEngine& engine) {
    auto activities = engine.selectActivities({
        {"A", 1, 3},
        {"B", 2, 5},
        {"C", 3, 4}
    });

    assert(activities.count() == 2);

    auto knapsack = engine.fractionalKnapsack({
        {"A", 60, 10},
        {"B", 100, 20},
        {"C", 120, 30}
    }, 50);

    assert(abs(knapsack.value - 240.0) < 1e-9);

    auto greedy = engine.greedyCoinChange({1, 3, 4}, 6);
    auto optimal = engine.optimalCoinChange({1, 3, 4}, 6);

    assert(greedy.size() == 3);
    assert(optimal.size() == 2);

    auto jobs = engine.sequenceJobs({
        {"J1", 2, 100},
        {"J2", 1, 19},
        {"J3", 2, 27}
    });

    assert(jobs.second == 127);

    bool rejected = false;

    try {
        engine.fractionalKnapsack({{"Invalid", 10, 0}}, 5);
    } catch (const invalid_argument&) {
        rejected = true;
    }

    assert(rejected);

    cout << "\nAll C++17 tests passed.\n";
}

int main() {
    try {
        GreedyGovernanceEngine engine;

        vector<Activity> activities = {
            {"A", 1, 4},
            {"B", 3, 5},
            {"C", 0, 6},
            {"D", 5, 7},
            {"E", 8, 9},
            {"F", 5, 9},
            {"G", 6, 10},
            {"H", 8, 11},
            {"I", 2, 14},
            {"J", 12, 16}
        };

        printActivities(engine.selectActivities(activities));

        vector<Item> items = {
            {"Laptop", 600, 10},
            {"Camera", 500, 20},
            {"Tablet", 300, 15},
            {"Phone", 200, 5}
        };

        printKnapsack(engine.fractionalKnapsack(items, 30));

        cout << "\nCOIN CHANGE COMPARISON\n";

        auto greedy = engine.greedyCoinChange({25, 10, 5, 1}, 63);
        auto optimal = engine.optimalCoinChange({1, 3, 4}, 6);
        auto counterexample = engine.greedyCoinChange({1, 3, 4}, 6);

        cout << "Standard greedy: ";

        for (int coin : greedy) cout << coin << ' ';

        cout << "\nCounterexample greedy count: "
             << counterexample.size();

        cout << "\nCounterexample optimal count: "
             << optimal.size() << '\n';

        cout << "\nJOB SEQUENCING\n";

        auto scheduled = engine.sequenceJobs({
            {"J1", 2, 100},
            {"J2", 1, 19},
            {"J3", 2, 27},
            {"J4", 1, 25},
            {"J5", 3, 15}
        });

        for (const auto& job : scheduled.first) {
            cout << job.name << " profit=" << job.profit << '\n';
        }

        cout << "Total profit: " << scheduled.second << '\n';

        runTests(engine);
        engine.printAudit();

    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
