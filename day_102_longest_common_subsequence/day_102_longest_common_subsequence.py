#!/usr/bin/env python3
"""
Sequence Comparison Algorithms
================================

Implements:
1. Longest Common Subsequence (LCS)
2. Longest Common Substring
3. Levenshtein Edit Distance
4. Edit Operation Reconstruction
5. Sequence Similarity
6. Space-Optimized LCS
7. Hirschberg's Linear-Space LCS
8. Multiple sequence comparison

Python 3.10+
Standard library only.
"""

from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
from functools import lru_cache
from typing import Any, Sequence
import json
import logging
import time


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)

logger = logging.getLogger("sequence_comparison")


class OperationType(Enum):
    MATCH = "match"
    INSERT = "insert"
    DELETE = "delete"
    REPLACE = "replace"


@dataclass(frozen=True)
class EditOperation:
    operation: OperationType
    source_index: int
    target_index: int
    source_value: Any = None
    target_value: Any = None


@dataclass
class ComparisonResult:
    source: str
    target: str
    lcs: str
    lcs_length: int
    longest_common_substring: str
    substring_length: int
    edit_distance: int
    similarity: float
    operations: list[EditOperation]

    def to_dict(self) -> dict:
        return {
            "source": self.source,
            "target": self.target,
            "lcs": self.lcs,
            "lcs_length": self.lcs_length,
            "longest_common_substring": self.longest_common_substring,
            "substring_length": self.substring_length,
            "edit_distance": self.edit_distance,
            "similarity": round(self.similarity, 4),
            "operations": [
                {
                    "operation": item.operation.value,
                    "source_index": item.source_index,
                    "target_index": item.target_index,
                    "source_value": item.source_value,
                    "target_value": item.target_value
                }
                for item in self.operations
            ]
        }


class SequenceValidationError(ValueError):
    """Raised when sequence inputs violate validation rules."""


def validate_sequence(
    sequence: Sequence[Any],
    name: str = "sequence",
    max_length: int = 10000
) -> None:
    if isinstance(sequence, (str, bytes)):
        pass
    elif not isinstance(sequence, Sequence):
        raise SequenceValidationError(
            f"{name} must be a sequence."
        )

    if len(sequence) > max_length:
        raise SequenceValidationError(
            f"{name} exceeds maximum length {max_length}."
        )

    if any(item is None for item in sequence):
        raise SequenceValidationError(
            f"{name} cannot contain None."
        )


def lcs_table(
    first: Sequence[Any],
    second: Sequence[Any]
) -> list[list[int]]:
    """Build the classical O(m*n) dynamic programming table."""

    m, n = len(first), len(second)
    dp = [[0] * (n + 1) for _ in range(m + 1)]

    for i in range(1, m + 1):
        for j in range(1, n + 1):
            if first[i - 1] == second[j - 1]:
                dp[i][j] = dp[i - 1][j - 1] + 1
            else:
                dp[i][j] = max(
                    dp[i - 1][j],
                    dp[i][j - 1]
                )

    return dp


def longest_common_subsequence(
    first: Sequence[Any],
    second: Sequence[Any]
) -> list[Any]:
    """Return one longest common subsequence."""

    dp = lcs_table(first, second)

    i, j = len(first), len(second)
    result = []

    while i > 0 and j > 0:
        if first[i - 1] == second[j - 1]:
            result.append(first[i - 1])
            i -= 1
            j -= 1
        elif dp[i - 1][j] >= dp[i][j - 1]:
            i -= 1
        else:
            j -= 1

    result.reverse()
    return result


def lcs_length_optimized(
    first: Sequence[Any],
    second: Sequence[Any]
) -> int:
    """Calculate LCS length using O(min(m,n)) auxiliary space."""

    if len(first) < len(second):
        first, second = second, first

    previous = [0] * (len(second) + 1)

    for item in first:
        current = [0] * (len(second) + 1)

        for j, other in enumerate(second, start=1):
            if item == other:
                current[j] = previous[j - 1] + 1
            else:
                current[j] = max(
                    previous[j],
                    current[j - 1]
                )

        previous = current

    return previous[-1]


def _lcs_last_row(
    first: Sequence[Any],
    second: Sequence[Any]
) -> list[int]:
    """Return the final DP row for Hirschberg reconstruction."""

    previous = [0] * (len(second) + 1)

    for item in first:
        current = [0] * (len(second) + 1)

        for j, other in enumerate(second, 1):
            if item == other:
                current[j] = previous[j - 1] + 1
            else:
                current[j] = max(
                    previous[j],
                    current[j - 1]
                )

        previous = current

    return previous


def hirschberg_lcs(
    first: Sequence[Any],
    second: Sequence[Any]
) -> list[Any]:
    """
    Reconstruct an LCS in linear auxiliary DP space.

    Time: O(m*n)
    Auxiliary space: O(min(m,n)) for each DP row,
    excluding recursive output and recursion stack.
    """

    if not first or not second:
        return []

    if len(second) > len(first):
        return hirschberg_lcs(second, first)

    def solve(a: Sequence[Any], b: Sequence[Any]) -> list[Any]:
        if not a or not b:
            return []

        if len(a) == 1:
            return [a[0]] if a[0] in b else []

        midpoint = len(a) // 2

        left = _lcs_last_row(a[:midpoint], b)
        right = _lcs_last_row(
            a[midpoint:][::-1],
            b[::-1]
        )

        split = max(
            range(len(b) + 1),
            key=lambda j: left[j] + right[len(b) - j]
        )

        return (
            solve(a[:midpoint], b[:split])
            + solve(a[midpoint:], b[split:])
        )

    return solve(first, second)


def longest_common_substring(
    first: Sequence[Any],
    second: Sequence[Any]
) -> list[Any]:
    """
    Find a contiguous common sequence.

    Unlike LCS, a mismatch resets the current DP state.
    """

    m, n = len(first), len(second)

    if not m or not n:
        return []

    previous = [0] * (n + 1)
    best_length = 0
    best_end = 0

    for i in range(1, m + 1):
        current = [0] * (n + 1)

        for j in range(1, n + 1):
            if first[i - 1] == second[j - 1]:
                current[j] = previous[j - 1] + 1

                if current[j] > best_length:
                    best_length = current[j]
                    best_end = i

        previous = current

    return list(first[best_end - best_length:best_end])


def edit_distance(
    first: Sequence[Any],
    second: Sequence[Any],
    insertion_cost: int = 1,
    deletion_cost: int = 1,
    replacement_cost: int = 1
) -> int:
    """Weighted Levenshtein distance."""

    costs = (insertion_cost, deletion_cost, replacement_cost)

    if any(not isinstance(c, int) or isinstance(c, bool) or c < 0
           for c in costs):
        raise ValueError("Edit costs must be non-negative integers.")

    if len(first) < len(second):
        first, second = second, first
        insertion_cost, deletion_cost = deletion_cost, insertion_cost

    previous = [
        j * insertion_cost
        for j in range(len(second) + 1)
    ]

    for i, left in enumerate(first, 1):
        current = [i * deletion_cost]

        for j, right in enumerate(second, 1):
            if left == right:
                current.append(previous[j - 1])
            else:
                current.append(min(
                    previous[j] + deletion_cost,
                    current[j - 1] + insertion_cost,
                    previous[j - 1] + replacement_cost
                ))

        previous = current

    return previous[-1]


def edit_operations(
    first: Sequence[Any],
    second: Sequence[Any]
) -> list[EditOperation]:
    """
    Reconstruct an optimal unit-cost edit sequence.

    Tie-breaking priority:
    MATCH, REPLACE, DELETE, INSERT.
    """

    m, n = len(first), len(second)

    dp = [
        [0] * (n + 1)
        for _ in range(m + 1)
    ]

    for i in range(m + 1):
        dp[i][0] = i

    for j in range(n + 1):
        dp[0][j] = j

    for i in range(1, m + 1):
        for j in range(1, n + 1):
            if first[i - 1] == second[j - 1]:
                dp[i][j] = dp[i - 1][j - 1]
            else:
                dp[i][j] = 1 + min(
                    dp[i - 1][j - 1],
                    dp[i - 1][j],
                    dp[i][j - 1]
                )

    operations = []
    i, j = m, n

    while i > 0 or j > 0:
        if (
            i > 0 and j > 0
            and first[i - 1] == second[j - 1]
            and dp[i][j] == dp[i - 1][j - 1]
        ):
            operations.append(EditOperation(
                OperationType.MATCH,
                i - 1,
                j - 1,
                first[i - 1],
                second[j - 1]
            ))
            i -= 1
            j -= 1

        elif (
            i > 0 and j > 0
            and dp[i][j] == dp[i - 1][j - 1] + 1
        ):
            operations.append(EditOperation(
                OperationType.REPLACE,
                i - 1,
                j - 1,
                first[i - 1],
                second[j - 1]
            ))
            i -= 1
            j -= 1

        elif i > 0 and dp[i][j] == dp[i - 1][j] + 1:
            operations.append(EditOperation(
                OperationType.DELETE,
                i - 1,
                j,
                first[i - 1],
                None
            ))
            i -= 1

        else:
            operations.append(EditOperation(
                OperationType.INSERT,
                i,
                j - 1,
                None,
                second[j - 1]
            ))
            j -= 1

    operations.reverse()
    return operations


def similarity_ratio(
    first: Sequence[Any],
    second: Sequence[Any]
) -> float:
    """Calculate normalized similarity using edit distance."""

    denominator = max(len(first), len(second))

    if denominator == 0:
        return 1.0

    distance = edit_distance(first, second)
    return 1.0 - distance / denominator


def compare_sequences(
    first: str,
    second: str,
    max_length: int = 10000
) -> ComparisonResult:

    validate_sequence(first, "first", max_length)
    validate_sequence(second, "second", max_length)

    lcs = longest_common_subsequence(first, second)
    substring = longest_common_substring(first, second)
    distance = edit_distance(first, second)

    return ComparisonResult(
        source=first,
        target=second,
        lcs="".join(lcs),
        lcs_length=len(lcs),
        longest_common_substring="".join(substring),
        substring_length=len(substring),
        edit_distance=distance,
        similarity=similarity_ratio(first, second),
        operations=edit_operations(first, second)
    )


def compare_many(
    sequences: dict[str, str]
) -> dict[str, dict[str, Any]]:
    """Perform pairwise comparisons across named sequences."""

    names = list(sequences)
    results = {}

    for i, first_name in enumerate(names):
        for second_name in names[i + 1:]:
            key = f"{first_name}__{second_name}"

            results[key] = compare_sequences(
                sequences[first_name],
                sequences[second_name]
            ).to_dict()

    return results


def longest_repeated_subsequence(sequence: str) -> str:
    """Find a repeated subsequence without matching an index to itself."""

    n = len(sequence)
    dp = [[0] * (n + 1) for _ in range(n + 1)]

    for i in range(1, n + 1):
        for j in range(1, n + 1):
            if sequence[i - 1] == sequence[j - 1] and i != j:
                dp[i][j] = dp[i - 1][j - 1] + 1
            else:
                dp[i][j] = max(
                    dp[i - 1][j],
                    dp[i][j - 1]
                )

    result = []
    i, j = n, n

    while i > 0 and j > 0:
        if (
            sequence[i - 1] == sequence[j - 1]
            and i != j
            and dp[i][j] == dp[i - 1][j - 1] + 1
        ):
            result.append(sequence[i - 1])
            i -= 1
            j -= 1
        elif dp[i - 1][j] >= dp[i][j - 1]:
            i -= 1
        else:
            j -= 1

    return "".join(reversed(result))


def save_report(
    result: ComparisonResult,
    filename: str = "sequence_comparison.json"
) -> None:
    """Persist a JSON report using UTF-8 encoding."""

    import os
    import tempfile

    destination = os.path.abspath(filename)
    directory = os.path.dirname(destination)

    temporary_path = None

    try:
        with tempfile.NamedTemporaryFile(
            mode="w",
            encoding="utf-8",
            dir=directory,
            suffix=".tmp",
            delete=False
        ) as file:
            temporary_path = file.name
            json.dump(
                result.to_dict(),
                file,
                ensure_ascii=False,
                indent=2
            )
            file.flush()
            import os
            os.fsync(file.fileno())

        os.replace(temporary_path, destination)

    except OSError:
        if temporary_path and os.path.exists(temporary_path):
            os.unlink(temporary_path)
        raise


def run_tests() -> None:
    assert longest_common_subsequence("ABCBDAB", "BDCABA") in (
        list("BCBA"),
        list("BDAB"),
        list("BCAB")
    )

    assert lcs_length_optimized("ABCBDAB", "BDCABA") == 4

    assert longest_common_substring(
        "ABABC", "BABCA"
    ) == list("BABC")

    assert edit_distance("kitten", "sitting") == 3
    assert edit_distance("", "abc") == 3
    assert edit_distance("", "") == 0
    assert edit_distance("abc", "abc") == 0

    assert similarity_ratio("", "") == 1.0
    assert similarity_ratio("abc", "abc") == 1.0

    assert longest_repeated_subsequence("AABEBCDD") == "ABD"

    operations = edit_operations("kitten", "sitting")
    assert sum(
        op.operation != OperationType.MATCH
        for op in operations
    ) == 3

    assert len(hirschberg_lcs(
        "ABCBDAB", "BDCABA"
    )) == 4

    assert lcs_length_optimized("", "abc") == 0

    try:
        validate_sequence("abc" + "\x00", max_length=100)
    except SequenceValidationError:
        raise AssertionError("Unexpected validation failure")

    try:
        edit_distance("a", "b", insertion_cost=-1)
        raise AssertionError("Negative costs were accepted")
    except ValueError:
        pass

    logger.info("All tests passed.")


def main() -> None:
    run_tests()

    examples = [
        ("ABCBDAB", "BDCABA"),
        ("kitten", "sitting"),
        ("PROGRAMMING", "ALGORITHM"),
        ("SEQUENCE", "CONSEQUENCE")
    ]

    reports = []

    for first, second in examples:
        start = time.perf_counter()
        result = compare_sequences(first, second)
        elapsed = time.perf_counter() - start

        report = result.to_dict()
        report["execution_time_ms"] = round(
            elapsed * 1000, 4
        )

        reports.append(report)

    print(json.dumps(reports, indent=2, ensure_ascii=False))

    sample = compare_sequences("kitten", "sitting")
    save_report(sample)

    logger.info("Report saved to sequence_comparison.json")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RecursionError) as error:
        logger.error("Execution failed: %s", error)
        raise SystemExit(1)
