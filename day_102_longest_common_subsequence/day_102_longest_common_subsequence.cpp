#include <algorithm>
#include <chrono>
#include <cstdint>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <limits>
#include <map>
#include <numeric>
#include <optional>
#include <sstream>
#include <stdexcept>
#include <string>
#include <tuple>
#include <unordered_map>
#include <utility>
#include <vector>

/*
 * Sequence Comparison and Analysis Engine
 *
 * C++17 implementation:
 * 1. Longest Common Subsequence
 * 2. Longest Common Substring
 * 3. Levenshtein Edit Distance
 * 4. Edit Script Reconstruction
 * 5. Hirschberg LCS
 * 6. Similarity Scoring
 * 7. Batch Comparison
 *
 * Input sequences are represented as vectors of Unicode-independent
 * tokens. The demonstration uses ASCII strings.
 */

using Sequence = std::vector<char>;

enum class EditType {
    Match,
    Insert,
    Delete,
    Replace
};

struct EditOperation {
    EditType type;
    std::size_t sourceIndex;
    std::size_t targetIndex;
    std::optional<char> sourceValue;
    std::optional<char> targetValue;
};

struct EditCosts {
    std::size_t insertion = 1;
    std::size_t deletion = 1;
    std::size_t replacement = 1;
};

struct ComparisonResult {
    std::string source;
    std::string target;
    std::string lcs;
    std::string substring;
    std::size_t lcsLength = 0;
    std::size_t substringLength = 0;
    std::size_t distance = 0;
    double similarity = 1.0;
    std::vector<EditOperation> operations;
    double elapsedMilliseconds = 0.0;
};

class ValidationError : public std::invalid_argument {
public:
    explicit ValidationError(const std::string& message)
        : std::invalid_argument(message) {}
};

class SequenceEngine {
private:
    static constexpr std::size_t MAX_LENGTH = 10000;

    static void validate(const Sequence& sequence) {
        if (sequence.size() > MAX_LENGTH) {
            throw ValidationError("Sequence exceeds maximum length.");
        }
    }

    static std::vector<std::vector<std::size_t>>
    buildLcsTable(const Sequence& a, const Sequence& b) {
        const std::size_t m = a.size();
        const std::size_t n = b.size();

        std::vector<std::vector<std::size_t>> dp(
            m + 1,
            std::vector<std::size_t>(n + 1, 0)
        );

        for (std::size_t i = 1; i <= m; ++i) {
            for (std::size_t j = 1; j <= n; ++j) {
                if (a[i - 1] == b[j - 1]) {
                    dp[i][j] = dp[i - 1][j - 1] + 1;
                } else {
                    dp[i][j] = std::max(
                        dp[i - 1][j],
                        dp[i][j - 1]
                    );
                }
            }
        }

        return dp;
    }

    static std::vector<std::size_t>
    lastRow(const Sequence& a, const Sequence& b) {
        std::vector<std::size_t> previous(b.size() + 1, 0);

        for (char item : a) {
            std::vector<std::size_t> current(b.size() + 1, 0);

            for (std::size_t j = 1; j <= b.size(); ++j) {
                if (item == b[j - 1]) {
                    current[j] = previous[j - 1] + 1;
                } else {
                    current[j] = std::max(
                        previous[j],
                        current[j - 1]
                    );
                }
            }

            previous.swap(current);
        }

        return previous;
    }

    static Sequence reverseSequence(Sequence sequence) {
        std::reverse(sequence.begin(), sequence.end());
        return sequence;
    }

    static Sequence hirschberg(
        const Sequence& a,
        const Sequence& b
    ) {
        if (a.empty() || b.empty()) {
            return {};
        }

        if (a.size() == 1) {
            if (std::find(b.begin(), b.end(), a[0]) != b.end()) {
                return {a[0]};
            }
            return {};
        }

        const std::size_t midpoint = a.size() / 2;

        Sequence leftA(a.begin(), a.begin() + midpoint);
        Sequence rightA(a.begin() + midpoint, a.end());

        auto left = lastRow(leftA, b);

        auto reversedA = reverseSequence(rightA);
        auto reversedB = reverseSequence(b);

        auto right = lastRow(reversedA, reversedB);

        std::size_t split = 0;
        std::size_t best = 0;

        for (std::size_t j = 0; j <= b.size(); ++j) {
            const std::size_t score =
                left[j] + right[b.size() - j];

            if (score > best) {
                best = score;
                split = j;
            }
        }

        Sequence leftB(b.begin(), b.begin() + split);
        Sequence rightB(b.begin() + split, b.end());

        Sequence first = hirschberg(leftA, leftB);
        Sequence second = hirschberg(rightA, rightB);

        first.insert(
            first.end(),
            second.begin(),
            second.end()
        );

        return first;
    }

public:
    static Sequence lcs(
        const Sequence& a,
        const Sequence& b
    ) {
        validate(a);
        validate(b);

        auto dp = buildLcsTable(a, b);

        std::size_t i = a.size();
        std::size_t j = b.size();

        Sequence result;

        while (i > 0 && j > 0) {
            if (a[i - 1] == b[j - 1]) {
                result.push_back(a[i - 1]);
                --i;
                --j;
            } else if (dp[i - 1][j] >= dp[i][j - 1]) {
                --i;
            } else {
                --j;
            }
        }

        std::reverse(result.begin(), result.end());
        return result;
    }

    static std::size_t optimizedLcsLength(
        const Sequence& a,
        const Sequence& b
    ) {
        validate(a);
        validate(b);

        const Sequence* longer = &a;
        const Sequence* shorter = &b;

        if (a.size() < b.size()) {
            std::swap(longer, shorter);
        }

        std::vector<std::size_t> previous(
            shorter->size() + 1, 0
        );

        for (char item : *longer) {
            std::vector<std::size_t> current(
                shorter->size() + 1, 0
            );

            for (std::size_t j = 1; j <= shorter->size(); ++j) {
                if (item == (*shorter)[j - 1]) {
                    current[j] = previous[j - 1] + 1;
                } else {
                    current[j] = std::max(
                        previous[j],
                        current[j - 1]
                    );
                }
            }

            previous.swap(current);
        }

        return previous.back();
    }

    static Sequence longestCommonSubstring(
        const Sequence& a,
        const Sequence& b
    ) {
        validate(a);
        validate(b);

        std::vector<std::size_t> previous(b.size() + 1, 0);

        std::size_t bestLength = 0;
        std::size_t bestEnd = 0;

        for (std::size_t i = 1; i <= a.size(); ++i) {
            std::vector<std::size_t> current(b.size() + 1, 0);

            for (std::size_t j = 1; j <= b.size(); ++j) {
                if (a[i - 1] == b[j - 1]) {
                    current[j] = previous[j - 1] + 1;

                    if (current[j] > bestLength) {
                        bestLength = current[j];
                        bestEnd = i;
                    }
                }
            }

            previous.swap(current);
        }

        return Sequence(
            a.begin() + bestEnd - bestLength,
            a.begin() + bestEnd
        );
    }

    static std::size_t editDistance(
        const Sequence& a,
        const Sequence& b,
        EditCosts costs = {}
    ) {
        validate(a);
        validate(b);

        const std::size_t maximum =
            std::numeric_limits<std::size_t>::max();

        if (costs.insertion == maximum ||
            costs.deletion == maximum ||
            costs.replacement == maximum) {
            throw ValidationError("Edit cost is too large.");
        }

        const Sequence* longer = &a;
        const Sequence* shorter = &b;

        std::size_t insertion = costs.insertion;
        std::size_t deletion = costs.deletion;

        if (a.size() < b.size()) {
            std::swap(longer, shorter);
            std::swap(insertion, deletion);
        }

        if (insertion != 0 &&
            shorter->size() > maximum / insertion) {
            throw std::overflow_error("Edit cost overflow.");
        }

        std::vector<std::size_t> previous(
            shorter->size() + 1
        );

        for (std::size_t j = 0; j <= shorter->size(); ++j) {
            previous[j] = j * insertion;
        }

        for (std::size_t i = 1; i <= longer->size(); ++i) {
            std::vector<std::size_t> current(
                shorter->size() + 1
            );

            current[0] = i * deletion;

            for (std::size_t j = 1; j <= shorter->size(); ++j) {
                if ((*longer)[i - 1] == (*shorter)[j - 1]) {
                    current[j] = previous[j - 1];
                } else {
                    current[j] = std::min({
                        previous[j] + deletion,
                        current[j - 1] + insertion,
                        previous[j - 1] + costs.replacement
                    });
                }
            }

            previous.swap(current);
        }

        return previous.back();
    }

    static std::vector<EditOperation> editScript(
        const Sequence& a,
        const Sequence& b
    ) {
        validate(a);
        validate(b);

        const std::size_t m = a.size();
        const std::size_t n = b.size();

        std::vector<std::vector<std::size_t>> dp(
            m + 1,
            std::vector<std::size_t>(n + 1)
        );

        for (std::size_t i = 0; i <= m; ++i) {
            dp[i][0] = i;
        }

        for (std::size_t j = 0; j <= n; ++j) {
            dp[0][j] = j;
        }

        for (std::size_t i = 1; i <= m; ++i) {
            for (std::size_t j = 1; j <= n; ++j) {
                if (a[i - 1] == b[j - 1]) {
                    dp[i][j] = dp[i - 1][j - 1];
                } else {
                    dp[i][j] = 1 + std::min({
                        dp[i - 1][j - 1],
                        dp[i - 1][j],
                        dp[i][j - 1]
                    });
                }
            }
        }

        std::vector<EditOperation> operations;
        std::size_t i = m;
        std::size_t j = n;

        while (i > 0 || j > 0) {
            if (
                i > 0 && j > 0 &&
                a[i - 1] == b[j - 1] &&
                dp[i][j] == dp[i - 1][j - 1]
            ) {
                operations.push_back({
                    EditType::Match,
                    i - 1,
                    j - 1,
                    a[i - 1],
                    b[j - 1]
                });

                --i;
                --j;
            } else if (
                i > 0 && j > 0 &&
                dp[i][j] == dp[i - 1][j - 1] + 1
            ) {
                operations.push_back({
                    EditType::Replace,
                    i - 1,
                    j - 1,
                    a[i - 1],
                    b[j - 1]
                });

                --i;
                --j;
            } else if (
                i > 0 &&
                dp[i][j] == dp[i - 1][j] + 1
            ) {
                operations.push_back({
                    EditType::Delete,
                    i - 1,
                    j,
                    a[i - 1],
                    std::nullopt
                });

                --i;
            } else {
                operations.push_back({
                    EditType::Insert,
                    i,
                    j - 1,
                    std::nullopt,
                    b[j - 1]
                });

                --j;
            }
        }

        std::reverse(operations.begin(), operations.end());
        return operations;
    }

    static Sequence linearSpaceLcs(
        const Sequence& a,
        const Sequence& b
    ) {
        validate(a);
        validate(b);

        if (a.size() < b.size()) {
            return hirschberg(b, a);
        }

        return hirschberg(a, b);
    }

    static double similarity(
        const Sequence& a,
        const Sequence& b
    ) {
        const std::size_t denominator =
            std::max(a.size(), b.size());

        if (denominator == 0) {
            return 1.0;
        }

        return 1.0 -
            static_cast<double>(editDistance(a, b)) /
            static_cast<double>(denominator);
    }

    static ComparisonResult compare(
        const std::string& first,
        const std::string& second
    ) {
        const auto started = std::chrono::steady_clock::now();

        Sequence a(first.begin(), first.end());
        Sequence b(second.begin(), second.end());

        ComparisonResult result;

        result.source = first;
        result.target = second;

        auto common = lcs(a, b);
        auto substring = longestCommonSubstring(a, b);

        result.lcs.assign(common.begin(), common.end());
        result.substring.assign(
            substring.begin(),
            substring.end()
        );

        result.lcsLength = common.size();
        result.substringLength = substring.size();
        result.distance = editDistance(a, b);
        result.similarity = similarity(a, b);
        result.operations = editScript(a, b);

        const auto finished = std::chrono::steady_clock::now();

        result.elapsedMilliseconds =
            std::chrono::duration<double, std::milli>(
                finished - started
            ).count();

        return result;
    }
};

class ComparisonRepository {
private:
    std::map<std::string, ComparisonResult> records;

public:
    void add(
        const std::string& identifier,
        const ComparisonResult& result
    ) {
        if (identifier.empty()) {
            throw ValidationError("Identifier cannot be empty.");
        }

        if (records.count(identifier)) {
            throw ValidationError("Duplicate comparison identifier.");
        }

        records.emplace(identifier, result);
    }

    const ComparisonResult& get(
        const std::string& identifier
    ) const {
        auto iterator = records.find(identifier);

        if (iterator == records.end()) {
            throw std::out_of_range("Comparison not found.");
        }

        return iterator->second;
    }

    std::size_t size() const {
        return records.size();
    }

    void printSummary() const {
        for (const auto& [identifier, result] : records) {
            std::cout
                << identifier
                << " | LCS=" << result.lcs
                << " | substring=" << result.substring
                << " | distance=" << result.distance
                << " | similarity="
                << std::fixed << std::setprecision(3)
                << result.similarity
                << '\n';
        }
    }
};

std::string operationName(EditType type) {
    switch (type) {
        case EditType::Match: return "MATCH";
        case EditType::Insert: return "INSERT";
        case EditType::Delete: return "DELETE";
        case EditType::Replace: return "REPLACE";
    }

    return "UNKNOWN";
}

void printOperations(
    const std::vector<EditOperation>& operations
) {
    for (const auto& operation : operations) {
        std::cout
            << operationName(operation.type)
            << " source[" << operation.sourceIndex
            << "] target[" << operation.targetIndex << "]";

        if (operation.sourceValue) {
            std::cout << " from=" << *operation.sourceValue;
        }

        if (operation.targetValue) {
            std::cout << " to=" << *operation.targetValue;
        }

        std::cout << '\n';
    }
}

void runTests() {
    Sequence a = {'A', 'B', 'C', 'B', 'D', 'A', 'B'};
    Sequence b = {'B', 'D', 'C', 'A', 'B', 'A'};

    if (SequenceEngine::optimizedLcsLength(a, b) != 4) {
        throw std::runtime_error("LCS test failed.");
    }

    if (SequenceEngine::linearSpaceLcs(a, b).size() != 4) {
        throw std::runtime_error("Hirschberg test failed.");
    }

    Sequence x = {'A', 'B', 'A', 'B', 'C'};
    Sequence y = {'B', 'A', 'B', 'C', 'A'};

    if (SequenceEngine::longestCommonSubstring(x, y)
        != Sequence({'B', 'A', 'B', 'C'})) {
        throw std::runtime_error("Substring test failed.");
    }

    if (
        SequenceEngine::editDistance(
            Sequence({'k', 'i', 't', 't', 'e', 'n'}),
            Sequence({'s', 'i', 't', 't', 'i', 'n', 'g'})
        ) != 3
    ) {
        throw std::runtime_error("Edit distance test failed.");
    }

    if (
        SequenceEngine::editDistance({}, {}) != 0 ||
        SequenceEngine::similarity({}, {}) != 1.0
    ) {
        throw std::runtime_error("Empty sequence test failed.");
    }

    auto operations = SequenceEngine::editScript(
        Sequence({'k', 'i', 't', 't', 'e', 'n'}),
        Sequence({'s', 'i', 't', 't', 'i', 'n', 'g'})
    );

    const auto changes = std::count_if(
        operations.begin(),
        operations.end(),
        [](const EditOperation& op) {
            return op.type != EditType::Match;
        }
    );

    if (changes != 3) {
        throw std::runtime_error("Edit script test failed.");
    }

    std::cout << "All C++17 tests passed.\n";
}

int main() {
    try {
        runTests();

        const std::vector<std::pair<std::string, std::string>> examples = {
            {"ABCBDAB", "BDCABA"},
            {"kitten", "sitting"},
            {"PROGRAMMING", "ALGORITHM"},
            {"SEQUENCE", "CONSEQUENCE"}
        };

        ComparisonRepository repository;

        std::size_t index = 1;

        for (const auto& [first, second] : examples) {
            auto result = SequenceEngine::compare(first, second);

            repository.add(
                "comparison_" + std::to_string(index++),
                result
            );

            std::cout << "\nSource: " << first << '\n';
            std::cout << "Target: " << second << '\n';
            std::cout << "LCS: " << result.lcs << '\n';
            std::cout << "Longest common substring: "
                      << result.substring << '\n';
            std::cout << "LCS length: " << result.lcsLength << '\n';
            std::cout << "Edit distance: " << result.distance << '\n';
            std::cout << "Similarity: "
                      << result.similarity << '\n';
            std::cout << "Execution time: "
                      << result.elapsedMilliseconds << " ms\n";

            std::cout << "Edit operations:\n";
            printOperations(result.operations);
        }

        std::cout << "\nRepository records: "
                  << repository.size() << '\n';

        repository.printSummary();

        std::ofstream report(
            "sequence_comparison_cpp.csv",
            std::ios::out | std::ios::trunc
        );

        if (!report) {
            throw std::runtime_error("Unable to create report.");
        }

        report << "source,target,lcs,substring,distance,similarity\n";

        for (const auto& [first, second] : examples) {
            auto result = SequenceEngine::compare(first, second);

            report
                << result.source << ','
                << result.target << ','
                << result.lcs << ','
                << result.substring << ','
                << result.distance << ','
                << result.similarity << '\n';
        }

        report.close();

        if (!report) {
            throw std::runtime_error("Report write failed.");
        }

        std::cout << "\nCSV report created successfully.\n";

        return 0;

    } catch (const std::exception& error) {
        std::cerr << "Execution error: "
                  << error.what() << '\n';

        return 1;
    }
}
