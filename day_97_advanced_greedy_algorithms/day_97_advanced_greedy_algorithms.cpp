#include <algorithm>
#include <cmath>
#include <functional>
#include <iostream>
#include <limits>
#include <memory>
#include <numeric>
#include <queue>
#include <set>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

using namespace std;

class ValidationError : public runtime_error {
public:
    using runtime_error::runtime_error;
};

struct Interval {
    int start;
    int end;
};

struct Job {
    string id;
    int deadline;
    long long profit;
};

struct Resource {
    string id;
    double capacity;
    double value;

    double density() const {
        return value / capacity;
    }
};

struct Allocation {
    string resourceId;
    double amount;
    double value;
};

struct AllocationResult {
    vector<Allocation> allocations;
    double usedCapacity = 0;
    double totalValue = 0;
};

struct HuffmanNode {
    char character;
    long long frequency;
    shared_ptr<HuffmanNode> left;
    shared_ptr<HuffmanNode> right;

    HuffmanNode(
        char c,
        long long f,
        shared_ptr<HuffmanNode> l = nullptr,
        shared_ptr<HuffmanNode> r = nullptr
    ) : character(c), frequency(f), left(move(l)), right(move(r)) {}

    bool isLeaf() const {
        return !left && !right;
    }
};

class HuffmanCoding {
private:
    struct Compare {
        bool operator()(
            const shared_ptr<HuffmanNode>& a,
            const shared_ptr<HuffmanNode>& b
        ) const {
            return a->frequency > b->frequency;
        }
    };

    shared_ptr<HuffmanNode> root;
    unordered_map<char, string> codes;

    void generateCodes(
        const shared_ptr<HuffmanNode>& node,
        const string& prefix
    ) {
        if (!node) return;

        if (node->isLeaf()) {
            codes[node->character] = prefix.empty() ? "0" : prefix;
            return;
        }

        generateCodes(node->left, prefix + "0");
        generateCodes(node->right, prefix + "1");
    }

public:
    unordered_map<char, string> build(const string& text) {
        if (text.empty()) {
            throw ValidationError("Cannot encode empty text.");
        }

        unordered_map<char, long long> frequency;

        for (char c : text) {
            ++frequency[c];
        }

        priority_queue<
            shared_ptr<HuffmanNode>,
            vector<shared_ptr<HuffmanNode>>,
            Compare
        > heap;

        // Ordered insertion provides deterministic tie handling.
        vector<pair<char, long long>> entries(
            frequency.begin(), frequency.end()
        );

        sort(entries.begin(), entries.end());

        for (const auto& entry : entries) {
            heap.push(make_shared<HuffmanNode>(
                entry.first, entry.second
            ));
        }

        while (heap.size() > 1) {
            auto left = heap.top();
            heap.pop();

            auto right = heap.top();
            heap.pop();

            auto parent = make_shared<HuffmanNode>(
                '\0',
                left->frequency + right->frequency,
                left,
                right
            );

            heap.push(parent);
        }

        root = heap.top();
        codes.clear();
        generateCodes(root, "");

        return codes;
    }

    string encode(const string& text) const {
        if (!root) {
            throw runtime_error("Build the tree first.");
        }

        string result;

        for (char c : text) {
            auto found = codes.find(c);

            if (found == codes.end()) {
                throw ValidationError("Unknown character.");
            }

            result += found->second;
        }

        return result;
    }

    string decode(const string& bits) const {
        if (!root) {
            throw runtime_error("Build the tree first.");
        }

        if (!all_of(bits.begin(), bits.end(), [](char c) {
            return c == '0' || c == '1';
        })) {
            throw ValidationError("Invalid binary input.");
        }

        if (root->isLeaf()) {
            if (bits.find('1') != string::npos) {
                throw ValidationError("Invalid single-character encoding.");
            }

            return string(bits.size(), root->character);
        }

        string result;
        auto current = root;

        for (char bit : bits) {
            current = bit == '0' ? current->left : current->right;

            if (!current) {
                throw ValidationError("Invalid Huffman path.");
            }

            if (current->isLeaf()) {
                result += current->character;
                current = root;
            }
        }

        if (current != root) {
            throw ValidationError("Incomplete Huffman sequence.");
        }

        return result;
    }
};

vector<Interval> mergeIntervals(vector<Interval> intervals) {
    for (const auto& interval : intervals) {
        if (interval.start > interval.end) {
            throw ValidationError("Invalid interval.");
        }
    }

    sort(intervals.begin(), intervals.end(),
        [](const Interval& a, const Interval& b) {
            if (a.start != b.start) return a.start < b.start;
            return a.end < b.end;
        }
    );

    vector<Interval> result;

    for (const auto& current : intervals) {
        if (result.empty() || current.start > result.back().end) {
            result.push_back(current);
        } else {
            result.back().end = max(
                result.back().end,
                current.end
            );
        }
    }

    return result;
}

vector<Interval> selectActivities(vector<Interval> activities) {
    for (const auto& activity : activities) {
        if (activity.start > activity.end) {
            throw ValidationError("Invalid activity.");
        }
    }

    sort(activities.begin(), activities.end(),
        [](const Interval& a, const Interval& b) {
            if (a.end != b.end) return a.end < b.end;
            return a.start < b.start;
        }
    );

    vector<Interval> selected;
    int lastEnd = numeric_limits<int>::min();

    for (const auto& activity : activities) {
        if (activity.start >= lastEnd) {
            selected.push_back(activity);
            lastEnd = activity.end;
        }
    }

    return selected;
}

class JobScheduler {
private:
    vector<int> parent;

    int find(int slot) {
        if (parent[slot] != slot) {
            parent[slot] = find(parent[slot]);
        }

        return parent[slot];
    }

public:
    struct Result {
        vector<Job> slots;
        vector<bool> occupied;
        long long totalProfit = 0;
    };

    Result schedule(vector<Job> jobs) {
        set<string> identifiers;

        for (const auto& job : jobs) {
            if (
                job.id.empty() ||
                job.deadline < 1 ||
                job.profit < 0 ||
                !identifiers.insert(job.id).second
            ) {
                throw ValidationError("Invalid or duplicate job.");
            }
        }

        if (jobs.empty()) return {};

        int maxDeadline = min(
            static_cast<int>(jobs.size()),
            max_element(
                jobs.begin(), jobs.end(),
                [](const Job& a, const Job& b) {
                    return a.deadline < b.deadline;
                }
            )->deadline
        );

        parent.resize(maxDeadline + 1);
        iota(parent.begin(), parent.end(), 0);

        sort(jobs.begin(), jobs.end(),
            [](const Job& a, const Job& b) {
                if (a.profit != b.profit) {
                    return a.profit > b.profit;
                }
                if (a.deadline != b.deadline) {
                    return a.deadline < b.deadline;
                }
                return a.id < b.id;
            }
        );

        Result result;
        result.slots.resize(maxDeadline);
        result.occupied.resize(maxDeadline, false);

        for (const auto& job : jobs) {
            int slot = find(min(job.deadline, maxDeadline));

            if (slot > 0) {
                result.slots[slot - 1] = job;
                result.occupied[slot - 1] = true;
                result.totalProfit += job.profit;

                parent[slot] = find(slot - 1);
            }
        }

        return result;
    }
};

class ResourceAllocator {
public:
    AllocationResult allocate(
        vector<Resource> resources,
        double capacity
    ) const {
        if (!isfinite(capacity) || capacity < 0) {
            throw ValidationError("Invalid allocation capacity.");
        }

        set<string> identifiers;

        for (const auto& resource : resources) {
            if (
                resource.id.empty() ||
                !isfinite(resource.capacity) ||
                !isfinite(resource.value) ||
                resource.capacity <= 0 ||
                resource.value < 0 ||
                !identifiers.insert(resource.id).second
            ) {
                throw ValidationError("Invalid resource.");
            }
        }

        sort(resources.begin(), resources.end(),
            [](const Resource& a, const Resource& b) {
                if (a.density() != b.density()) {
                    return a.density() > b.density();
                }
                return a.id < b.id;
            }
        );

        AllocationResult result;
        double remaining = capacity;

        for (const auto& resource : resources) {
            if (remaining <= 0) break;

            double amount = min(remaining, resource.capacity);
            double value = amount * resource.density();

            result.allocations.push_back({
                resource.id,
                amount,
                value
            });

            result.usedCapacity += amount;
            result.totalValue += value;
            remaining -= amount;
        }

        return result;
    }
};

void runTests() {
    HuffmanCoding codec;
    codec.build("GREEDY ALGORITHMS");

    string original = "GREEDY ALGORITHMS";
    string encoded = codec.encode(original);

    if (codec.decode(encoded) != original) {
        throw runtime_error("Huffman test failed.");
    }

    auto merged = mergeIntervals({
        {1, 4}, {2, 6}, {8, 10}, {10, 12}
    });

    if (merged.size() != 2) {
        throw runtime_error("Interval test failed.");
    }

    auto activities = selectActivities({
        {1, 3}, {2, 5}, {4, 7}, {6, 9}
    });

    if (activities.size() != 3) {
        throw runtime_error("Activity test failed.");
    }

    JobScheduler scheduler;

    auto schedule = scheduler.schedule({
        {"J1", 2, 100},
        {"J2", 1, 19},
        {"J3", 2, 27},
        {"J4", 1, 25},
        {"J5", 3, 15}
    });

    if (schedule.totalProfit != 142) {
        throw runtime_error("Job scheduling test failed.");
    }

    ResourceAllocator allocator;

    auto allocation = allocator.allocate({
        {"CPU", 10, 60},
        {"RAM", 20, 100},
        {"DISK", 30, 120}
    }, 50);

    if (abs(allocation.totalValue - 240.0) > 1e-9) {
        throw runtime_error("Resource allocation test failed.");
    }

    cout << "All C++17 tests passed.\n";
}

int main() {
    try {
        runTests();

        cout << "\n=== HUFFMAN CODING ===\n";

        HuffmanCoding codec;
        auto codes = codec.build("GREEDY ALGORITHMS");

        for (const auto& entry : codes) {
            cout << entry.first << " : " << entry.second << '\n';
        }

        string message = "GREEDY ALGORITHMS";
        string encoded = codec.encode(message);

        cout << "Encoded length: " << encoded.size() << '\n';
        cout << "Decoded: " << codec.decode(encoded) << '\n';

        cout << "\n=== INTERVAL MERGING ===\n";

        auto merged = mergeIntervals({
            {1, 4}, {3, 7}, {9, 12}, {11, 15}
        });

        for (const auto& interval : merged) {
            cout << "[" << interval.start
                 << ", " << interval.end << "]\n";
        }

        cout << "\n=== ACTIVITY SELECTION ===\n";

        auto selected = selectActivities({
            {1, 3}, {2, 5}, {4, 7}, {6, 9}
        });

        cout << "Selected activities: " << selected.size() << '\n';

        cout << "\n=== DEADLINE SCHEDULING ===\n";

        JobScheduler scheduler;

        auto result = scheduler.schedule({
            {"DATABASE", 2, 100},
            {"SECURITY", 1, 80},
            {"BACKUP", 3, 60},
            {"MONITORING", 2, 50},
            {"AUDIT", 4, 90}
        });

        for (size_t i = 0; i < result.slots.size(); ++i) {
            cout << "Slot " << i + 1 << ": ";

            if (result.occupied[i]) {
                cout << result.slots[i].id;
            } else {
                cout << "EMPTY";
            }

            cout << '\n';
        }

        cout << "Total profit: " << result.totalProfit << '\n';

        cout << "\n=== RESOURCE ALLOCATION ===\n";

        ResourceAllocator allocator;

        auto allocation = allocator.allocate({
            {"COMPUTE", 20, 160},
            {"NETWORK", 10, 100},
            {"MEMORY", 30, 180},
            {"STORAGE", 40, 120}
        }, 50);

        for (const auto& item : allocation.allocations) {
            cout << item.resourceId
                 << " | capacity=" << item.amount
                 << " | value=" << item.value << '\n';
        }

        cout << "Used capacity: " << allocation.usedCapacity << '\n';
        cout << "Total value: " << allocation.totalValue << '\n';

    } catch (const exception& error) {
        cerr << "Execution failed: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
