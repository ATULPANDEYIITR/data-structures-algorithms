#!/usr/bin/env python3
"""
Interval Dynamic Programming Toolkit

Implements:
1. Matrix Chain Multiplication
2. Burst Balloons
3. Optimal Binary Search Tree
4. Interval Partitioning

Python 3.10+
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from typing import Any


def matrix_chain_multiplication(dimensions: list[int]) -> dict[str, Any]:
    """Find minimum scalar multiplications and optimal parenthesization."""
    if len(dimensions) < 2:
        raise ValueError("At least two dimensions are required.")

    if any(not isinstance(x, int) or isinstance(x, bool) or x <= 0
           for x in dimensions):
        raise ValueError("Matrix dimensions must be positive integers.")

    n = len(dimensions) - 1
    dp = [[0] * n for _ in range(n)]
    split = [[-1] * n for _ in range(n)]

    for length in range(2, n + 1):
        for i in range(n - length + 1):
            j = i + length - 1
            dp[i][j] = math.inf

            for k in range(i, j):
                cost = (
                    dp[i][k]
                    + dp[k + 1][j]
                    + dimensions[i] * dimensions[k + 1] * dimensions[j + 1]
                )

                if cost < dp[i][j]:
                    dp[i][j] = cost
                    split[i][j] = k

    def reconstruct(i: int, j: int) -> str:
        if i == j:
            return f"A{i + 1}"
        k = split[i][j]
        return f"({reconstruct(i, k)} × {reconstruct(k + 1, j)})"

    return {
        "minimum_cost": dp[0][n - 1],
        "parenthesization": reconstruct(0, n - 1),
    }


def burst_balloons(values: list[int]) -> dict[str, Any]:
    """Maximize coins by choosing the last balloon in every interval."""
    if any(not isinstance(x, int) or isinstance(x, bool) or x < 0
           for x in values):
        raise ValueError("Balloon values must be non-negative integers.")

    nums = [1] + values + [1]
    n = len(values)

    if n == 0:
        return {"maximum_coins": 0, "last_balloons": []}

    dp = [[0] * (n + 2) for _ in range(n + 2)]
    choice = [[-1] * (n + 2) for _ in range(n + 2)]

    for length in range(1, n + 1):
        for left in range(1, n - length + 2):
            right = left + length - 1

            for k in range(left, right + 1):
                coins = (
                    dp[left][k - 1]
                    + dp[k + 1][right]
                    + nums[left - 1] * nums[k] * nums[right + 1]
                )

                if coins > dp[left][right]:
                    dp[left][right] = coins
                    choice[left][right] = k

    order = []

    def reconstruct(left: int, right: int) -> None:
        if left > right:
            return
        k = choice[left][right]
        reconstruct(left, k - 1)
        reconstruct(k + 1, right)
        order.append(k - 1)

    reconstruct(1, n)

    return {
        "maximum_coins": dp[1][n],
        "last_balloons": order,
    }


def optimal_bst(
    keys: list[int],
    probabilities: list[float]
) -> dict[str, Any]:
    """
    Construct an optimal BST using successful-search probabilities.
    Keys must be sorted and probabilities must sum to one.
    """
    n = len(keys)

    if n == 0 or len(probabilities) != n:
        raise ValueError("Keys and probabilities must have equal nonzero lengths.")

    if any(not isinstance(k, int) or isinstance(k, bool) for k in keys):
        raise ValueError("Keys must be integers.")

    if keys != sorted(keys) or len(set(keys)) != n:
        raise ValueError("Keys must be strictly increasing.")

    if any(not isinstance(p, (int, float)) or isinstance(p, bool)
           or not math.isfinite(p) or p < 0 for p in probabilities):
        raise ValueError("Probabilities must be finite and non-negative.")

    if not math.isclose(sum(probabilities), 1.0, rel_tol=1e-9, abs_tol=1e-9):
        raise ValueError("Probabilities must sum to 1.")

    dp = [[0.0] * n for _ in range(n)]
    root = [[-1] * n for _ in range(n)]

    prefix = [0.0]
    for p in probabilities:
        prefix.append(prefix[-1] + p)

    for length in range(1, n + 1):
        for i in range(n - length + 1):
            j = i + length - 1
            interval_probability = prefix[j + 1] - prefix[i]
            best = math.inf

            for r in range(i, j + 1):
                left = dp[i][r - 1] if r > i else 0.0
                right = dp[r + 1][j] if r < j else 0.0

                cost = left + right + interval_probability

                if cost < best:
                    best = cost
                    root[i][j] = r

            dp[i][j] = best

    def reconstruct(i: int, j: int) -> Any:
        if i > j:
            return None

        r = root[i][j]

        return {
            "key": keys[r],
            "left": reconstruct(i, r - 1),
            "right": reconstruct(r + 1, j),
        }

    return {
        "minimum_expected_cost": round(dp[0][n - 1], 10),
        "tree": reconstruct(0, n - 1),
        "cost_model": "Successful searches only; expected comparisons.",
    }


def interval_partitioning(
    intervals: list[tuple[int, int]]
) -> dict[str, Any]:
    """
    Assign intervals to the minimum number of non-overlapping resources.
    Intervals are half-open: [start, end).
    """
    import heapq

    normalized = []

    for index, interval in enumerate(intervals):
        if not isinstance(interval, (list, tuple)) or len(interval) != 2:
            raise ValueError("Each interval must contain start and end.")

        start, end = interval

        if (
            not isinstance(start, (int, float))
            or isinstance(start, bool)
            or not isinstance(end, (int, float))
            or isinstance(end, bool)
            or not math.isfinite(start)
            or not math.isfinite(end)
        ):
            raise ValueError("Interval boundaries must be finite numbers.")

        if start >= end:
            raise ValueError("Every interval must have start < end.")

        normalized.append((start, end, index))

    normalized.sort()

    # Heap entries: (resource availability time, resource ID).
    heap = []
    assignments = [-1] * len(intervals)
    resource_count = 0

    for start, end, original_index in normalized:
        if heap and heap[0][0] <= start:
            _, resource_id = heapq.heappop(heap)
        else:
            resource_id = resource_count
            resource_count += 1

        assignments[original_index] = resource_id
        heapq.heappush(heap, (end, resource_id))

    return {
        "minimum_resources": resource_count,
        "assignments": assignments,
        "interval_convention": "[start, end)",
    }


def run_demo() -> dict[str, Any]:
    return {
        "matrix_chain": matrix_chain_multiplication([40, 20, 30, 10, 30]),
        "burst_balloons": burst_balloons([3, 1, 5, 8]),
        "optimal_bst": optimal_bst(
            [10, 20, 30],
            [0.3, 0.2, 0.5],
        ),
        "interval_partitioning": interval_partitioning([
            (1, 4),
            (2, 5),
            (7, 9),
            (3, 6),
            (5, 8),
        ]),
    }


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Interval Dynamic Programming Toolkit"
    )
    parser.add_argument(
        "--input",
        type=str,
        help="JSON input file. Omit to execute the demonstration.",
    )
    args = parser.parse_args()

    try:
        if args.input:
            with open(args.input, "r", encoding="utf-8") as file:
                data = json.load(file)

            if not isinstance(data, dict):
                raise ValueError("Input JSON must be an object.")

            results = {}

            if "matrix_dimensions" in data:
                results["matrix_chain"] = matrix_chain_multiplication(
                    data["matrix_dimensions"]
                )

            if "balloons" in data:
                results["burst_balloons"] = burst_balloons(data["balloons"])

            if "keys" in data or "probabilities" in data:
                if "keys" not in data or "probabilities" not in data:
                    raise ValueError("Both keys and probabilities are required.")

                results["optimal_bst"] = optimal_bst(
                    data["keys"], data["probabilities"]
                )

            if "intervals" in data:
                results["interval_partitioning"] = interval_partitioning(
                    data["intervals"]
                )

            if not results:
                raise ValueError("No supported problem was supplied.")

        else:
            results = run_demo()

        print(json.dumps(results, indent=2, allow_nan=False))

    except (OSError, json.JSONDecodeError, ValueError, TypeError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
