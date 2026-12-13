#include <algorithm>
#include <cassert>
#include <cstddef>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

class StringDynamicProgramming {

public:

    // Palindrome Partitioning II.
    // Returns minimum cuts required for palindrome partitioning.
    static int palindromePartitioning(const string& text) {
        const size_t n = text.size();

        if (n <= 1) {
            return 0;
        }

        vector<vector<bool>> palindrome(
            n, vector<bool>(n, false)
        );

        vector<int> cuts(n);

        for (size_t i = 0; i < n; ++i) {
            cuts[i] = static_cast<int>(i);
        }

        for (size_t end = 0; end < n; ++end) {
            for (size_t start = 0; start <= end; ++start) {

                if (
                    text[start] == text[end] &&
                    (
                        end - start <= 2 ||
                        palindrome[start + 1][end - 1]
                    )
                ) {
                    palindrome[start][end] = true;

                    if (start == 0) {
                        cuts[end] = 0;
                    } else {
                        cuts[end] = min(
                            cuts[end],
                            cuts[start - 1] + 1
                        );
                    }
                }
            }
        }

        return cuts[n - 1];
    }

    // Levenshtein Edit Distance.
    // Uses O(min(m,n)) auxiliary memory.
    static int editDistance(
        const string& source,
        const string& target
    ) {
        const string* longer = &source;
        const string* shorter = &target;

        if (source.size() < target.size()) {
            swap(longer, shorter);
        }

        const size_t m = shorter->size();

        vector<int> previous(m + 1);
        vector<int> current(m + 1);

        for (size_t j = 0; j <= m; ++j) {
            previous[j] = static_cast<int>(j);
        }

        for (size_t i = 1; i <= longer->size(); ++i) {
            current[0] = static_cast<int>(i);

            for (size_t j = 1; j <= m; ++j) {

                if ((*longer)[i - 1] == (*shorter)[j - 1]) {
                    current[j] = previous[j - 1];
                } else {
                    current[j] = 1 + min({
                        previous[j],
                        current[j - 1],
                        previous[j - 1]
                    });
                }
            }

            previous.swap(current);
        }

        return previous[m];
    }

    // Wildcard matching.
    // '?' matches one character.
    // '*' matches zero or more characters.
    static bool wildcardMatch(
        const string& text,
        const string& pattern
    ) {
        string normalized;
        normalized.reserve(pattern.size());

        for (char c : pattern) {
            if (
                c != '*' ||
                normalized.empty() ||
                normalized.back() != '*'
            ) {
                normalized.push_back(c);
            }
        }

        const size_t n = text.size();
        const size_t m = normalized.size();

        vector<unsigned char> previous(m + 1, 0);
        previous[0] = 1;

        for (size_t j = 1; j <= m; ++j) {
            previous[j] = (
                previous[j - 1] && normalized[j - 1] == '*'
            );
        }

        for (size_t i = 1; i <= n; ++i) {
            vector<unsigned char> current(m + 1, 0);

            for (size_t j = 1; j <= m; ++j) {
                const char token = normalized[j - 1];

                if (token == '*') {
                    current[j] = (
                        current[j - 1] || previous[j]
                    );
                } else if (
                    token == '?' ||
                    token == text[i - 1]
                ) {
                    current[j] = previous[j - 1];
                }
            }

            previous.swap(current);
        }

        return previous[m] != 0;
    }

    // Regex-style matching.
    // '.' matches one character.
    // '*' repeats the preceding token zero or more times.
    static bool regexMatch(
        const string& text,
        const string& pattern
    ) {
        for (size_t i = 0; i < pattern.size(); ++i) {
            if (
                pattern[i] == '*' &&
                (i == 0 || pattern[i - 1] == '*')
            ) {
                throw invalid_argument(
                    "Invalid regex: '*' requires a preceding token."
                );
            }
        }

        const size_t n = text.size();
        const size_t m = pattern.size();

        vector<unsigned char> previous(m + 1, 0);
        previous[0] = 1;

        for (size_t j = 2; j <= m; ++j) {
            if (pattern[j - 1] == '*') {
                previous[j] = previous[j - 2];
            }
        }

        for (size_t i = 1; i <= n; ++i) {
            vector<unsigned char> current(m + 1, 0);

            for (size_t j = 1; j <= m; ++j) {
                const char token = pattern[j - 1];

                if (token == '*') {
                    const char preceding = pattern[j - 2];

                    const bool matches =
                        preceding == '.' ||
                        preceding == text[i - 1];

                    current[j] = (
                        current[j - 2] ||
                        (previous[j] && matches)
                    );
                } else if (
                    token == '.' ||
                    token == text[i - 1]
                ) {
                    current[j] = previous[j - 1];
                }
            }

            previous.swap(current);
        }

        return previous[m] != 0;
    }
};

void runTests() {

    // Palindrome partitioning.
    assert(StringDynamicProgramming::palindromePartitioning("") == 0);
    assert(StringDynamicProgramming::palindromePartitioning("aab") == 1);
    assert(StringDynamicProgramming::palindromePartitioning("racecar") == 0);
    assert(StringDynamicProgramming::palindromePartitioning("abc") == 2);

    // Edit distance.
    assert(StringDynamicProgramming::editDistance("", "") == 0);
    assert(StringDynamicProgramming::editDistance("horse", "ros") == 3);
    assert(StringDynamicProgramming::editDistance("intention", "execution") == 5);

    // Wildcard matching.
    assert(StringDynamicProgramming::wildcardMatch("adceb", "*a*b"));
    assert(!StringDynamicProgramming::wildcardMatch("acdcb", "a*c?b"));
    assert(StringDynamicProgramming::wildcardMatch("", "*"));
    assert(StringDynamicProgramming::wildcardMatch("abc", "a?c"));

    // Regex matching.
    assert(!StringDynamicProgramming::regexMatch("aa", "a"));
    assert(StringDynamicProgramming::regexMatch("aa", "a*"));
    assert(StringDynamicProgramming::regexMatch("ab", ".*"));
    assert(StringDynamicProgramming::regexMatch("aab", "c*a*b"));
    assert(StringDynamicProgramming::regexMatch("", "a*b*"));

    bool rejected = false;

    try {
        StringDynamicProgramming::regexMatch("abc", "*abc");
    } catch (const invalid_argument&) {
        rejected = true;
    }

    assert(rejected);

    cout << "All tests passed.\n";
}

int main() {
    try {
        runTests();

        cout << "\nString Dynamic Programming Results\n";
        cout << "----------------------------------\n";

        cout << "Palindrome minimum cuts: "
             << StringDynamicProgramming::palindromePartitioning("aab")
             << '\n';

        cout << "Edit distance: "
             << StringDynamicProgramming::editDistance("horse", "ros")
             << '\n';

        cout << "Wildcard matching: "
             << boolalpha
             << StringDynamicProgramming::wildcardMatch("adceb", "*a*b")
             << '\n';

        cout << "Regex matching: "
             << StringDynamicProgramming::regexMatch("aab", "c*a*b")
             << '\n';

        return 0;

    } catch (const exception& error) {
        cerr << "Execution failed: " << error.what() << '\n';
        return 1;
    }
}
