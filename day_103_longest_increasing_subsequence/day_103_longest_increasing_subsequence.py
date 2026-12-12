#!/usr/bin/env python3
"""
Longest Increasing Subsequence (LIS)
Algorithm: Dynamic Programming + Binary Search + Sequence Reconstruction
Time Complexity: O(n log n)
Space Complexity: O(n)

Input:
    First line: n (number of elements)
    Second line: n space-separated integers

Output:
    Length of LIS
    Reconstructed LIS
"""

import sys
from bisect import bisect_left


INT_MIN = -(2**31)
INT_MAX = 2**31 - 1


def longest_increasing_subsequence(nums):
    """
    Find the longest strictly increasing subsequence.

    Returns:
        tuple: (LIS length, reconstructed LIS)
    """
    n = len(nums)

    if n == 0:
        return 0, []

    # Stores the smallest possible tail for each subsequence length.
    tails = []

    # Stores the original indices of the corresponding tail elements.
    tail_indices = []

    # Stores the predecessor index of each element.
    previous = [-1] * n

    for i, value in enumerate(nums):

        # Find the first tail greater than or equal to value.
        position = bisect_left(tails, value)

        if position > 0:
            previous[i] = tail_indices[position - 1]

        if position == len(tails):
            tails.append(value)
            tail_indices.append(i)
        else:
            tails[position] = value
            tail_indices[position] = i

    # Reconstruct the actual subsequence.
    result = []
    current = tail_indices[-1]

    while current != -1:
        result.append(nums[current])
        current = previous[current]

    result.reverse()

    return len(tails), result


def parse_input():
    """Read and validate input."""
    tokens = sys.stdin.read().split()

    if not tokens:
        raise ValueError("Input cannot be empty.")

    try:
        values = [int(token) for token in tokens]
    except ValueError as exc:
        raise ValueError("All inputs must be integers.") from exc

    n = values[0]

    if n < 0:
        raise ValueError("Array size cannot be negative.")

    if len(values) != n + 1:
        raise ValueError(
            f"Expected {n} array elements, received {len(values) - 1}."
        )

    nums = values[1:]

    if any(value < INT_MIN or value > INT_MAX for value in nums):
        raise ValueError("Array elements must be signed 32-bit integers.")

    return nums


def main():
    try:
        nums = parse_input()

        length, subsequence = longest_increasing_subsequence(nums)

        print("LIS Length:", length)
        print("LIS Sequence:", *subsequence)

    except (ValueError, OverflowError) as error:
        print(f"Error: {error}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
