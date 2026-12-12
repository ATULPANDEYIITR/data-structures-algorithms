#include <algorithm>
#include <cstdint>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

/*
 * Longest Increasing Subsequence (LIS)
 *
 * Algorithm:
 *   Dynamic Programming + Binary Search + Reconstruction
 *
 * Time Complexity: O(n log n)
 * Space Complexity: O(n)
 *
 * Input:
 *   n
 *   n space-separated integers
 */

struct LISResult {
    int length;
    vector<int> sequence;
};

LISResult longestIncreasingSubsequence(const vector<int>& nums) {
    const int n = static_cast<int>(nums.size());

    if (n == 0) {
        return {0, {}};
    }

    // Smallest tail for every subsequence length.
    vector<int> tails;

    // Original indices of the tail elements.
    vector<int> tailIndices;

    // Predecessor index for sequence reconstruction.
    vector<int> previous(n, -1);

    tails.reserve(n);
    tailIndices.reserve(n);

    for (int i = 0; i < n; ++i) {
        const int value = nums[i];

        // First position where tails[position] >= value.
        auto it = lower_bound(tails.begin(), tails.end(), value);

        int position = static_cast<int>(it - tails.begin());

        if (position > 0) {
            previous[i] = tailIndices[position - 1];
        }

        if (position == static_cast<int>(tails.size())) {
            tails.push_back(value);
            tailIndices.push_back(i);
        } else {
            tails[position] = value;
            tailIndices[position] = i;
        }
    }

    // Reconstruct the actual increasing subsequence.
    vector<int> sequence;

    int current = tailIndices.back();

    while (current != -1) {
        sequence.push_back(nums[current]);
        current = previous[current];
    }

    reverse(sequence.begin(), sequence.end());

    return {
        static_cast<int>(tails.size()),
        move(sequence)
    };
}

bool parseInteger(const string& token, int& result) {
    try {
        size_t position = 0;

        long long value = stoll(token, &position);

        if (position != token.size()) {
            return false;
        }

        if (value < numeric_limits<int>::min() ||
            value > numeric_limits<int>::max()) {
            return false;
        }

        result = static_cast<int>(value);
        return true;

    } catch (const exception&) {
        return false;
    }
}

int main() {
    ios::sync_with_stdio(false);
    cin.tie(nullptr);

    try {
        string token;

        if (!(cin >> token)) {
            throw runtime_error("Input cannot be empty.");
        }

        int n;

        if (!parseInteger(token, n) || n < 0) {
            throw runtime_error(
                "Array size must be a non-negative integer."
            );
        }

        vector<int> nums;
        nums.reserve(static_cast<size_t>(n));

        for (int i = 0; i < n; ++i) {
            if (!(cin >> token)) {
                throw runtime_error(
                    "Insufficient array elements."
                );
            }

            int value;

            if (!parseInteger(token, value)) {
                throw runtime_error(
                    "Invalid or out-of-range array element."
                );
            }

            nums.push_back(value);
        }

        if (cin >> token) {
            throw runtime_error(
                "Unexpected extra input after array elements."
            );
        }

        if (cin.bad()) {
            throw runtime_error("Input stream failure.");
        }

        LISResult result = longestIncreasingSubsequence(nums);

        cout << "LIS Length: " << result.length << '\n';

        cout << "LIS Sequence:";

        for (int value : result.sequence) {
            cout << ' ' << value;
        }

        cout << '\n';

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
