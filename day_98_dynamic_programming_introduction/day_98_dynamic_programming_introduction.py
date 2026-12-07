"""
Dynamic Programming: Introduction to Advanced Problem Solving

Topics:
- Overlapping subproblems
- Optimal substructure
- Recursion and brute force
- Memoization (top-down)
- Tabulation (bottom-up)
- Fibonacci sequence
- Grid path counting
- 0/1 Knapsack
- Longest Common Subsequence
- Minimum coin change
- Longest Increasing Subsequence
- Complexity analysis and validation

Run:
    python dynamic_programming.py
"""

from dataclasses import dataclass
from functools import lru_cache
from typing import Callable
import time


class DynamicProgrammingError(Exception):
    """Raised when a dynamic programming input is invalid."""


def validate_non_negative(value: int, name: str) -> None:
    if isinstance(value, bool) or not isinstance(value, int) or value < 0:
        raise DynamicProgrammingError(
            f"{name} must be a non-negative integer."
        )


def fibonacci_recursive(n: int) -> int:
    """Basic recursion without caching. Exponential time."""
    validate_non_negative(n, "n")

    if n <= 1:
        return n

    return fibonacci_recursive(n - 1) + fibonacci_recursive(n - 2)


def fibonacci_memoized(n: int) -> int:
    """
    Top-down dynamic programming.

    Each subproblem is calculated once and stored in a cache.
    Time: O(n)
    Space: O(n)
    """
    validate_non_negative(n, "n")

    @lru_cache(maxsize=None)
    def solve(k: int) -> int:
        if k <= 1:
            return k
        return solve(k - 1) + solve(k - 2)

    return solve(n)


def fibonacci_tabulated(n: int) -> int:
    """
    Bottom-up dynamic programming.

    Builds solutions from smaller states to larger states.
    Time: O(n)
    Space: O(n)
    """
    validate_non_negative(n, "n")

    if n <= 1:
        return n

    dp = [0] * (n + 1)
    dp[1] = 1

    for i in range(2, n + 1):
        dp[i] = dp[i - 1] + dp[i - 2]

    return dp[n]


def fibonacci_optimized(n: int) -> int:
    """
    Space-optimized tabulation.

    Only the previous two states are necessary.
    Time: O(n)
    Space: O(1)
    """
    validate_non_negative(n, "n")

    previous, current = 0, 1

    for _ in range(n):
        previous, current = current, previous + current

    return previous


def count_grid_paths(rows: int, columns: int) -> int:
    """
    Count paths from the top-left to bottom-right.

    Allowed movements:
    - Right
    - Down

    Recurrence:
    dp[i][j] = dp[i-1][j] + dp[i][j-1]

    Time: O(rows * columns)
    Space: O(columns)
    """
    if rows <= 0 or columns <= 0:
        raise DynamicProgrammingError(
            "Grid dimensions must be positive."
        )

    dp = [0] * columns
    dp[0] = 1

    for _ in range(rows):
        for j in range(1, columns):
            dp[j] += dp[j - 1]

    return dp[-1]


@dataclass(frozen=True)
class KnapsackItem:
    name: str
    weight: int
    value: int

    def __post_init__(self):
        if not self.name.strip():
            raise DynamicProgrammingError("Item name cannot be empty.")

        if self.weight <= 0:
            raise DynamicProgrammingError("Weight must be positive.")

        if self.value < 0:
            raise DynamicProgrammingError("Value cannot be negative.")


@dataclass
class KnapsackResult:
    maximum_value: int
    selected_items: list[str]
    total_weight: int


def solve_knapsack(
    items: list[KnapsackItem],
    capacity: int
) -> KnapsackResult:
    """
    Solve the 0/1 Knapsack problem.

    Each item can be selected at most once.

    State:
        dp[i][w] = maximum value using first i items
                   with capacity w.

    Time: O(n * capacity)
    Space: O(n * capacity)
    """
    validate_non_negative(capacity, "capacity")

    n = len(items)

    dp = [[0] * (capacity + 1) for _ in range(n + 1)]

    for i in range(1, n + 1):
        item = items[i - 1]

        for w in range(capacity + 1):
            dp[i][w] = dp[i - 1][w]

            if item.weight <= w:
                candidate = (
                    dp[i - 1][w - item.weight] + item.value
                )
                dp[i][w] = max(dp[i][w], candidate)

    selected = []
    remaining_capacity = capacity

    for i in range(n, 0, -1):
        if dp[i][remaining_capacity] != dp[i - 1][remaining_capacity]:
            item = items[i - 1]
            selected.append(item.name)
            remaining_capacity -= item.weight

    selected.reverse()

    total_weight = sum(
        item.weight for item in items
        if item.name in selected
    )

    return KnapsackResult(
        maximum_value=dp[n][capacity],
        selected_items=selected,
        total_weight=total_weight
    )


def longest_common_subsequence(
    first: str,
    second: str
) -> tuple[int, str]:
    """
    Find the longest common subsequence.

    Characters need not be consecutive.

    Recurrence:
        If characters match:
            dp[i][j] = 1 + dp[i-1][j-1]
        Otherwise:
            dp[i][j] = max(dp[i-1][j], dp[i][j-1])

    Time: O(m*n)
    Space: O(m*n)
    """
    if not isinstance(first, str) or not isinstance(second, str):
        raise DynamicProgrammingError("Inputs must be strings.")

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

    # Reconstruct the actual subsequence.
    i, j = m, n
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

    return dp[m][n], "".join(result)


def minimum_coin_change(
    coins: list[int],
    amount: int
) -> tuple[int, list[int]]:
    """
    Find the minimum number of coins needed for an amount.

    Each denomination can be used unlimited times.

    Time: O(amount * number_of_coins)
    Space: O(amount)
    """
    validate_non_negative(amount, "amount")

    if not coins:
        if amount == 0:
            return 0, []
        raise DynamicProgrammingError("Coin list cannot be empty.")

    if any(
        isinstance(coin, bool)
        or not isinstance(coin, int)
        or coin <= 0
        for coin in coins
    ):
        raise DynamicProgrammingError(
            "All coin denominations must be positive integers."
        )

    dp = [float("inf")] * (amount + 1)
    parent = [-1] * (amount + 1)

    dp[0] = 0

    for current in range(1, amount + 1):
        for coin in coins:
            if coin <= current and dp[current - coin] + 1 < dp[current]:
                dp[current] = dp[current - coin] + 1
                parent[current] = coin

    if dp[amount] == float("inf"):
        return -1, []

    selected = []
    remaining = amount

    while remaining > 0:
        coin = parent[remaining]

        if coin == -1:
            raise RuntimeError("Invalid reconstruction state.")

        selected.append(coin)
        remaining -= coin

    return int(dp[amount]), selected


def longest_increasing_subsequence(numbers: list[int]) -> list[int]:
    """
    Find one longest strictly increasing subsequence.

    Uses binary search for efficient state management.

    Time: O(n log n)
    Space: O(n)
    """
    from bisect import bisect_left

    if not all(
        isinstance(x, int) and not isinstance(x, bool)
        for x in numbers
    ):
        raise DynamicProgrammingError(
            "Sequence must contain integers."
        )

    if not numbers:
        return []

    tails = []
    tail_indices = []
    previous = [-1] * len(numbers)

    for i, value in enumerate(numbers):
        position = bisect_left(tails, value)

        if position > 0:
            previous[i] = tail_indices[position - 1]

        if position == len(tails):
            tails.append(value)
            tail_indices.append(i)
        else:
            tails[position] = value
            tail_indices[position] = i

    result = []
    current = tail_indices[-1]

    while current != -1:
        result.append(numbers[current])
        current = previous[current]

    return result[::-1]


def demonstrate_overlapping_subproblems() -> None:
    """
    Demonstrate repeated calculations in ordinary recursion.
    """
    calls = {}

    def counted_fibonacci(n: int) -> int:
        calls[n] = calls.get(n, 0) + 1

        if n <= 1:
            return n

        return (
            counted_fibonacci(n - 1)
            + counted_fibonacci(n - 2)
        )

    result = counted_fibonacci(8)

    print("\nOverlapping Subproblems")
    print("-----------------------")
    print("Fibonacci(8):", result)
    print("Repeated state calculations:")

    for state in sorted(calls):
        if calls[state] > 1:
            print(f"State {state}: {calls[state]} calls")


def benchmark(
    name: str,
    function: Callable[[int], int],
    n: int
) -> None:
    start = time.perf_counter()
    result = function(n)
    elapsed = time.perf_counter() - start

    print(
        f"{name:<25} Result: {result:<25} "
        f"Time: {elapsed:.8f} seconds"
    )


def run_tests() -> None:
    """Verify core correctness and edge cases."""

    assert fibonacci_memoized(0) == 0
    assert fibonacci_tabulated(1) == 1
    assert fibonacci_optimized(10) == 55
    assert fibonacci_memoized(20) == 6765

    assert count_grid_paths(1, 1) == 1
    assert count_grid_paths(3, 3) == 6

    items = [
        KnapsackItem("Laptop", 3, 40),
        KnapsackItem("Camera", 2, 50),
        KnapsackItem("Book", 1, 20),
    ]

    result = solve_knapsack(items, 3)
    assert result.maximum_value == 70
    assert result.total_weight == 3

    length, sequence = longest_common_subsequence(
        "ABCBDAB", "BDCABA"
    )
    assert length == 4
    assert len(sequence) == 4

    count, selected = minimum_coin_change(
        [1, 3, 4], 6
    )
    assert count == 2
    assert sum(selected) == 6

    assert minimum_coin_change([2], 3) == (-1, [])
    assert longest_increasing_subsequence(
        [10, 9, 2, 5, 3, 7, 101, 18]
    ) == [2, 3, 7, 18]

    assert longest_increasing_subsequence([]) == []

    try:
        fibonacci_memoized(-1)
        raise AssertionError("Negative input was accepted.")
    except DynamicProgrammingError:
        pass

    print("\nAll tests passed.")


def main() -> None:
    print("=" * 65)
    print("DYNAMIC PROGRAMMING: INTRODUCTION")
    print("=" * 65)

    demonstrate_overlapping_subproblems()

    print("\nFibonacci Implementations")
    print("------------------------")

    n = 35

    benchmark("Memoization", fibonacci_memoized, n)
    benchmark("Tabulation", fibonacci_tabulated, n)
    benchmark("Space Optimized", fibonacci_optimized, n)

    print("\nGrid Path Counting")
    print("------------------")
    print("3 x 3 grid:", count_grid_paths(3, 3))
    print("5 x 7 grid:", count_grid_paths(5, 7))

    print("\n0/1 Knapsack")
    print("------------")

    items = [
        KnapsackItem("Laptop", 3, 40),
        KnapsackItem("Camera", 2, 50),
        KnapsackItem("Book", 1, 20),
        KnapsackItem("Tablet", 4, 70),
    ]

    result = solve_knapsack(items, 5)

    print("Capacity:", 5)
    print("Maximum value:", result.maximum_value)
    print("Selected items:", result.selected_items)
    print("Total weight:", result.total_weight)

    print("\nLongest Common Subsequence")
    print("--------------------------")

    length, sequence = longest_common_subsequence(
        "ABCBDAB", "BDCABA"
    )

    print("First string: ABCBDAB")
    print("Second string: BDCABA")
    print("LCS length:", length)
    print("LCS:", sequence)

    print("\nMinimum Coin Change")
    print("-------------------")

    count, selected = minimum_coin_change(
        [1, 3, 4], 6
    )

    print("Amount: 6")
    print("Denominations: [1, 3, 4]")
    print("Minimum coins:", count)
    print("Selected coins:", selected)

    print("\nLongest Increasing Subsequence")
    print("------------------------------")

    numbers = [10, 9, 2, 5, 3, 7, 101, 18]
    lis = longest_increasing_subsequence(numbers)

    print("Input:", numbers)
    print("Subsequence:", lis)
    print("Length:", len(lis))

    print("\nComplexity Reference")
    print("--------------------")
    print("Fibonacci recursion:       O(2^n) time")
    print("Fibonacci memoization:     O(n) time, O(n) space")
    print("Fibonacci tabulation:      O(n) time, O(n) space")
    print("Optimized Fibonacci:       O(n) time, O(1) space")
    print("Grid paths:                O(r*c) time, O(c) space")
    print("0/1 Knapsack:              O(n*W) time, O(n*W) space")
    print("Longest common subsequence:O(m*n) time, O(m*n) space")
    print("Minimum coin change:       O(amount*coins) time")
    print("Longest increasing subsequence: O(n log n) time")

    run_tests()


if __name__ == "__main__":
    main()
