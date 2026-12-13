#!/usr/bin/env python3
"""
String Dynamic Programming Toolkit

Implements:
1. Palindrome Partitioning II - Minimum cuts.
2. Edit Distance - Levenshtein distance.
3. Wildcard Matching - Supports '?' and '*'.
4. Regex Matching - Supports '.' and '*' (zero or more repetitions).

All algorithms use Python standard library only.
"""

from typing import List


def validate_string(value: str, name: str) -> None:
    if not isinstance(value, str):
        raise TypeError(f"{name} must be a string.")


def palindrome_partitioning(text: str) -> int:
    """Return the minimum cuts needed to partition text into palindromes."""
    validate_string(text, "text")

    n = len(text)
    if n <= 1:
        return 0

    palindrome = [[False] * n for _ in range(n)]
    cuts = list(range(n))

    for end in range(n):
        for start in range(end + 1):
            if text[start] == text[end] and (
                end - start <= 2 or palindrome[start + 1][end - 1]
            ):
                palindrome[start][end] = True

                if start == 0:
                    cuts[end] = 0
                else:
                    cuts[end] = min(cuts[end], cuts[start - 1] + 1)

    return cuts[-1]


def edit_distance(source: str, target: str) -> int:
    """Calculate Levenshtein distance using O(min(m,n)) space."""
    validate_string(source, "source")
    validate_string(target, "target")

    if len(source) < len(target):
        source, target = target, source

    previous = list(range(len(target) + 1))

    for i, source_char in enumerate(source, start=1):
        current = [i] + [0] * len(target)

        for j, target_char in enumerate(target, start=1):
            if source_char == target_char:
                current[j] = previous[j - 1]
            else:
                current[j] = 1 + min(
                    previous[j],
                    current[j - 1],
                    previous[j - 1]
                )

        previous = current

    return previous[-1]


def wildcard_match(text: str, pattern: str) -> bool:
    """
    Wildcard matching:
    '?' matches exactly one character.
    '*' matches zero or more characters.
    """
    validate_string(text, "text")
    validate_string(pattern, "pattern")

    # Collapse consecutive stars.
    normalized = []
    for char in pattern:
        if char != "*" or not normalized or normalized[-1] != "*":
            normalized.append(char)

    pattern = "".join(normalized)

    n = len(text)
    m = len(pattern)

    previous = [False] * (m + 1)
    previous[0] = True

    for j in range(1, m + 1):
        previous[j] = previous[j - 1] and pattern[j - 1] == "*"

    for i in range(1, n + 1):
        current = [False] * (m + 1)

        for j in range(1, m + 1):
            char = pattern[j - 1]

            if char == "*":
                current[j] = current[j - 1] or previous[j]
            elif char == "?" or char == text[i - 1]:
                current[j] = previous[j - 1]

        previous = current

    return previous[m]


def regex_match(text: str, pattern: str) -> bool:
    """
    Full-string regex matching.

    Supported syntax:
    '.' matches any single character.
    '*' repeats the preceding token zero or more times.

    Other regex features are intentionally unsupported.
    """
    validate_string(text, "text")
    validate_string(pattern, "pattern")

    # A star cannot be the first character or follow another star.
    for i, char in enumerate(pattern):
        if char == "*" and (
            i == 0 or pattern[i - 1] == "*"
        ):
            raise ValueError("Invalid regex pattern: '*' requires a preceding token.")

    n = len(text)
    m = len(pattern)

    previous = [False] * (m + 1)
    previous[0] = True

    # Empty text can match patterns such as a*b*c*.
    for j in range(2, m + 1):
        if pattern[j - 1] == "*":
            previous[j] = previous[j - 2]

    for i in range(1, n + 1):
        current = [False] * (m + 1)

        for j in range(1, m + 1):
            token = pattern[j - 1]

            if token == "*":
                preceding = pattern[j - 2]

                # Zero occurrences or one additional occurrence.
                current[j] = current[j - 2] or (
                    previous[j] and (
                        preceding == "." or preceding == text[i - 1]
                    )
                )

            elif token == "." or token == text[i - 1]:
                current[j] = previous[j - 1]

        previous = current

    return previous[m]


def run_tests() -> None:
    """Run deterministic correctness and edge-case tests."""

    # Palindrome partitioning.
    assert palindrome_partitioning("") == 0
    assert palindrome_partitioning("a") == 0
    assert palindrome_partitioning("aab") == 1
    assert palindrome_partitioning("racecar") == 0
    assert palindrome_partitioning("abc") == 2
    assert palindrome_partitioning("abccbc") == 2

    # Edit distance.
    assert edit_distance("", "") == 0
    assert edit_distance("horse", "ros") == 3
    assert edit_distance("intention", "execution") == 5
    assert edit_distance("abc", "abc") == 0
    assert edit_distance("", "abc") == 3

    # Wildcard matching.
    assert wildcard_match("adceb", "*a*b") is True
    assert wildcard_match("acdcb", "a*c?b") is False
    assert wildcard_match("", "*") is True
    assert wildcard_match("", "?") is False
    assert wildcard_match("abc", "a?c") is True
    assert wildcard_match("abc", "a**c") is True

    # Regex matching.
    assert regex_match("aa", "a") is False
    assert regex_match("aa", "a*") is True
    assert regex_match("ab", ".*") is True
    assert regex_match("aab", "c*a*b") is True
    assert regex_match("mississippi", "mis*is*p*.") is False
    assert regex_match("", "a*b*") is True
    assert regex_match("abc", ".*") is True

    # Invalid regex patterns.
    try:
        regex_match("abc", "*abc")
        raise AssertionError("Expected ValueError.")
    except ValueError:
        pass

    print("All tests passed.")


def main() -> None:
    run_tests()

    examples = [
        ("Palindrome minimum cuts", palindrome_partitioning("aab")),
        ("Edit distance", edit_distance("horse", "ros")),
        ("Wildcard matching", wildcard_match("adceb", "*a*b")),
        ("Regex matching", regex_match("aab", "c*a*b")),
    ]

    print("\nString Dynamic Programming Results")
    print("----------------------------------")

    for name, result in examples:
        print(f"{name}: {result}")


if __name__ == "__main__":
    main()
