#include <algorithm>
#include <cassert>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <numeric>
#include <stdexcept>
#include <string>
#include <unordered_set>
#include <utility>
#include <vector>

using namespace std;

class GreedyError : public runtime_error {
public:
    explicit GreedyError(const string& message)
        : runtime_error(message) {}
};

struct Activity {
    string id;
    double start;
    double finish;
};

struct Item {
    string id;
    double weight;
    double value;
};

struct Job {
    string id;
    int deadline;
    double profit;
};

struct Train {
    string id;
    int arrival;
    int departure;
};

struct KnapsackResult {
    vector<pair<string, double>> fractions;
    double totalWeight = 0;
    double totalValue = 0;
};

struct JobAssignment {
    string id;
    int slot;
    double profit;
};

struct JobResult {
    vector<JobAssignment> assignments;
    double totalProfit = 0;
};

struct TrainEvent {
    int time;
    int change;
    string trainId;
};

void validateId(const string& id) {
    if (id.empty()) {
        throw GreedyError("Identifier cannot be empty.");
    }
}

template <typename T, typename IdGetter>
void validateUniqueIds(const vector<T>& records, IdGetter getId) {
    unordered_set<string> ids;

    for (const auto& record : records) {
        string id = getId(record);
        validateId(id);

        if (!ids.insert(id).second) {
            throw GreedyError("Duplicate identifier: " + id);
        }
    }
}

void validateActivity(const Activity& activity) {
    validateId(activity.id);

    if (!isfinite(activity.start) ||
        !isfinite(activity.finish) ||
        activity.start < 0 ||
        activity.finish <= activity.start) {
        throw GreedyError("Invalid activity interval: " + activity.id);
    }
}

void validateItem(const Item& item) {
    validateId(item.id);

    if (!isfinite(item.weight) ||
        !isfinite(item.value) ||
        item.weight <= 0 ||
        item.value < 0) {
        throw GreedyError("Invalid knapsack item: " + item.id);
    }
}

void validateJob(const Job& job) {
    validateId(job.id);

    if (job.deadline < 1 ||
        !isfinite(job.profit) ||
        job.profit < 0) {
        throw GreedyError("Invalid job: " + job.id);
    }
}

void validateTrain(const Train& train) {
    validateId(train.id);

    if (train.arrival < 0 || train.arrival >= 1440 ||
        train.departure < 0 || train.departure >= 1440 ||
        train.arrival == train.departure) {
        throw GreedyError("Invalid train schedule: " + train.id);
    }
}

class ActivitySelector {
public:
    static vector<Activity> solve(vector<Activity> activities) {
        validateUniqueIds(
            activities,
            [](const Activity& a) { return a.id; }
        );

        for (const auto& activity : activities) {
            validateActivity(activity);
        }

        sort(
            activities.begin(),
            activities.end(),
            [](const Activity& a, const Activity& b) {
                if (a.finish != b.finish)
                    return a.finish < b.finish;

                if (a.start != b.start)
                    return a.start < b.start;

                return a.id < b.id;
            }
        );

        vector<Activity> selected;
        double lastFinish = -numeric_limits<double>::infinity();

        for (const auto& activity : activities) {
            if (activity.start >= lastFinish) {
                selected.push_back(activity);
                lastFinish = activity.finish;
            }
        }

        return selected;
    }
};

class FractionalKnapsack {
public:
    static KnapsackResult solve(
        vector<Item> items,
        double capacity
    ) {
        if (!isfinite(capacity) || capacity < 0) {
            throw GreedyError("Invalid knapsack capacity.");
        }

        validateUniqueIds(
            items,
            [](const Item& item) { return item.id; }
        );

        for (const auto& item : items) {
            validateItem(item);
        }

        sort(
            items.begin(),
            items.end(),
            [](const Item& a, const Item& b) {
                double ra = a.value / a.weight;
                double rb = b.value / b.weight;

                if (ra != rb)
                    return ra > rb;

                return a.id < b.id;
            }
        );

        KnapsackResult result;
        double remaining = capacity;

        for (const auto& item : items) {
            if (remaining <= 0)
                break;

            double fraction = min(1.0, remaining / item.weight);
            double weight = fraction * item.weight;
            double value = fraction * item.value;

            result.fractions.emplace_back(item.id, fraction);
            result.totalWeight += weight;
            result.totalValue += value;

            remaining -= weight;
        }

        return result;
    }
};

class DisjointSet {
private:
    vector<int> parent;

public:
    explicit DisjointSet(int size) : parent(size + 1) {
        iota(parent.begin(), parent.end(), 0);
    }

    int find(int x) {
        if (parent[x] != x) {
            parent[x] = find(parent[x]);
        }

        return parent[x];
    }

    void occupy(int slot) {
        parent[slot] = find(slot - 1);
    }
};

class JobSequencer {
public:
    static JobResult solve(vector<Job> jobs) {
        validateUniqueIds(
            jobs,
            [](const Job& job) { return job.id; }
        );

        for (const auto& job : jobs) {
            validateJob(job);
        }

        JobResult result;

        if (jobs.empty())
            return result;

        int maximumDeadline = 0;

        for (const auto& job : jobs) {
            maximumDeadline = max(
                maximumDeadline,
                min(job.deadline, static_cast<int>(jobs.size()))
            );
        }

        DisjointSet slots(maximumDeadline);

        sort(
            jobs.begin(),
            jobs.end(),
            [](const Job& a, const Job& b) {
                if (a.profit != b.profit)
                    return a.profit > b.profit;

                if (a.deadline != b.deadline)
                    return a.deadline < b.deadline;

                return a.id < b.id;
            }
        );

        for (const auto& job : jobs) {
            int slot = slots.find(
                min(job.deadline, maximumDeadline)
            );

            if (slot > 0) {
                result.assignments.push_back({
                    job.id,
                    slot,
                    job.profit
                });

                result.totalProfit += job.profit;
                slots.occupy(slot);
            }
        }

        sort(
            result.assignments.begin(),
            result.assignments.end(),
            [](const JobAssignment& a, const JobAssignment& b) {
                return a.slot < b.slot;
            }
        );

        return result;
    }
};

class IntervalScheduler {
public:
    static vector<Activity> solve(const vector<Activity>& intervals) {
        // The same maximum-cardinality interval algorithm applies
        // to activities represented as half-open intervals.
        return ActivitySelector::solve(intervals);
    }
};

class PlatformAllocator {
public:
    static pair<int, vector<TrainEvent>> solve(
        const vector<Train>& trains
    ) {
        validateUniqueIds(
            trains,
            [](const Train& train) { return train.id; }
        );

        vector<TrainEvent> events;

        for (const auto& train : trains) {
            validateTrain(train);

            int departure = train.departure;

            if (departure < train.arrival) {
                departure += 1440;
            }

            events.push_back({
                train.arrival,
                1,
                train.id
            });

            events.push_back({
                departure,
                -1,
                train.id
            });
        }

        sort(
            events.begin(),
            events.end(),
            [](const TrainEvent& a, const TrainEvent& b) {
                if (a.time != b.time)
                    return a.time < b.time;

                if (a.change != b.change)
                    return a.change > b.change;

                return a.trainId < b.trainId;
            }
        );

        int occupied = 0;
        int maximum = 0;

        for (const auto& event : events) {
            occupied += event.change;

            if (occupied < 0) {
                throw GreedyError("Invalid platform occupancy.");
            }

            maximum = max(maximum, occupied);
        }

        return {maximum, events};
    }
};

void runTests() {
    vector<Activity> activities = {
        {"A1", 1, 3},
        {"A2", 2, 5},
        {"A3", 4, 7},
        {"A4", 1, 8},
        {"A5", 8, 10},
        {"A6", 9, 11}
    };

    auto selected = ActivitySelector::solve(activities);

    assert(selected.size() == 3);
    assert(selected[0].id == "A1");
    assert(selected[1].id == "A3");
    assert(selected[2].id == "A5");

    vector<Item> items = {
        {"I1", 10, 60},
        {"I2", 20, 100},
        {"I3", 30, 120}
    };

    auto knapsack = FractionalKnapsack::solve(items, 50);

    assert(abs(knapsack.totalValue - 240.0) < 1e-9);
    assert(abs(knapsack.totalWeight - 50.0) < 1e-9);

    vector<Job> jobs = {
        {"J1", 2, 100},
        {"J2", 1, 19},
        {"J3", 2, 27},
        {"J4", 1, 25},
        {"J5", 3, 15}
    };

    auto jobResult = JobSequencer::solve(jobs);
    assert(abs(jobResult.totalProfit - 142.0) < 1e-9);

    vector<Activity> intervals = {
        {"X1", 0, 2},
        {"X2", 2, 4},
        {"X3", 1, 3},
        {"X4", 4, 6}
    };

    assert(IntervalScheduler::solve(intervals).size() == 3);

    vector<Train> trains = {
        {"T1", 900, 940},
        {"T2", 910, 1200},
        {"T3", 950, 1120},
        {"T4", 1100, 1130}
    };

    assert(PlatformAllocator::solve(trains).first == 3);

    assert(ActivitySelector::solve({}).empty());
    assert(JobSequencer::solve({}).totalProfit == 0);
    assert(PlatformAllocator::solve({}).first == 0);
    assert(FractionalKnapsack::solve({}, 0).totalValue == 0);

    bool rejected = false;

    try {
        FractionalKnapsack::solve(items, -1);
    } catch (const GreedyError&) {
        rejected = true;
    }

    assert(rejected);

    cout << "All C++17 tests passed.\n";
}

int main() {
    try {
        cout << fixed << setprecision(2);

        cout << "CLASSICAL GREEDY ALGORITHMS\n";
        cout << "===========================\n";

        vector<Activity> activities = {
            {"A1", 1, 3},
            {"A2", 2, 5},
            {"A3", 4, 7},
            {"A4", 1, 8},
            {"A5", 8, 10},
            {"A6", 9, 11}
        };

        cout << "\n1. ACTIVITY SELECTION\n";

        auto selected = ActivitySelector::solve(activities);

        for (const auto& activity : selected) {
            cout << activity.id
                 << ": [" << activity.start
                 << ", " << activity.finish << ")\n";
        }

        cout << "\n2. FRACTIONAL KNAPSACK\n";

        vector<Item> items = {
            {"I1", 10, 60},
            {"I2", 20, 100},
            {"I3", 30, 120}
        };

        auto knapsack = FractionalKnapsack::solve(items, 50);

        for (const auto& [id, fraction] : knapsack.fractions) {
            cout << id << " fraction: " << fraction << '\n';
        }

        cout << "Total weight: " << knapsack.totalWeight << '\n';
        cout << "Total value: " << knapsack.totalValue << '\n';

        cout << "\n3. JOB SEQUENCING\n";

        vector<Job> jobs = {
            {"J1", 2, 100},
            {"J2", 1, 19},
            {"J3", 2, 27},
            {"J4", 1, 25},
            {"J5", 3, 15}
        };

        auto jobResult = JobSequencer::solve(jobs);

        for (const auto& assignment : jobResult.assignments) {
            cout << "Slot " << assignment.slot
                 << ": " << assignment.id
                 << ", profit " << assignment.profit << '\n';
        }

        cout << "Total profit: " << jobResult.totalProfit << '\n';

        cout << "\n4. INTERVAL SCHEDULING\n";

        vector<Activity> intervals = {
            {"X1", 1, 4},
            {"X2", 3, 5},
            {"X3", 5, 7},
            {"X4", 6, 9},
            {"X5", 8, 10}
        };

        for (const auto& interval :
             IntervalScheduler::solve(intervals)) {
            cout << interval.id << '\n';
        }

        cout << "\n5. MINIMUM RAILWAY PLATFORMS\n";

        vector<Train> trains = {
            {"T1", 900, 940},
            {"T2", 910, 1200},
            {"T3", 950, 1120},
            {"T4", 1100, 1130},
            {"T5", 1500, 1800}
        };

        auto platformResult = PlatformAllocator::solve(trains);

        cout << "Minimum platforms: "
             << platformResult.first << '\n';

        cout << "\n6. VALIDATION\n";
        runTests();

        return 0;

    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << '\n';
        return 1;
    }
}
