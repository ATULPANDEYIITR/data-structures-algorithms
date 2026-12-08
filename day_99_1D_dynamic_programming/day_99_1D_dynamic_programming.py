
from __future__ import annotations

from dataclasses import dataclass
from functools import lru_cache
from typing import Sequence


@dataclass(frozen=True)
class DPResult:
    problem: str
    value: int
    decisions: tuple[int, ...] = ()


def validate_nonnegative(n: int) -> None:
    if isinstance(n, bool) or not isinstance(n, int) or n < 0:
        raise ValueError("Input must be a non-negative integer.")


def fibonacci(n: int) -> int:
    """Calculate Fibonacci using O(1) auxiliary space."""
    validate_nonnegative(n)
    previous, current = 0, 1

    for _ in range(n):
        previous, current = current, previous + current

    return previous


def fibonacci_memoized(n: int) -> int:
    validate_nonnegative(n)

    @lru_cache(maxsize=None)
    def solve(index: int) -> int:
        if index <= 1:
            return index
        return solve(index - 1) + solve(index - 2)

    return solve(n)


def climbing_stairs(n: int) -> int:
    """Number of ways to climb n stairs using steps of 1 or 2."""
    validate_nonnegative(n)

    if n <= 1:
        return 1

    previous, current = 1, 1

    for _ in range(2, n + 1):
        previous, current = current, previous + current

    return current


def house_robber(houses: Sequence[int]) -> DPResult:
    """Maximum amount without selecting adjacent houses."""
    if any(
        isinstance(value, bool) or not isinstance(value, int) or value < 0
        for value in houses
    ):
        raise ValueError("House values must be non-negative integers.")

    count = len(houses)
    dp = [0] * (count + 1)

    for index in range(1, count + 1):
        take = houses[index - 1] + (
            dp[index - 2] if index >= 2 else 0
        )
        skip = dp[index - 1]
        dp[index] = max(take, skip)

    # Reconstruct the selected houses.
    selected = []
    index = count

    while index > 0:
        take = houses[index - 1] + (
            dp[index - 2] if index >= 2 else 0
        )

        if take > dp[index - 1]:
            selected.append(index - 1)
            index -= 2
        else:
            index -= 1

    selected.reverse()

    return DPResult(
        problem="House Robber",
        value=dp[count],
        decisions=tuple(selected),
    )


def maximum_non_adjacent_sum(values: Sequence[int]) -> int:
    """Maximum non-adjacent sum, allowing an empty selection."""
    previous_two = 0
    previous_one = 0

    for value in values:
        if isinstance(value, bool) or not isinstance(value, int):
            raise ValueError("Values must be integers.")

        current = max(previous_one, previous_two + value)
        previous_two, previous_one = previous_one, current

    return previous_one


def minimum_coins(amount: int, coins: Sequence[int]) -> int:
    """Minimum coins required to form an amount."""
    validate_nonnegative(amount)

    if not coins:
        if amount == 0:
            return 0
        raise ValueError("At least one coin denomination is required.")

    if any(
        isinstance(coin, bool)
        or not isinstance(coin, int)
        or coin <= 0
        for coin in coins
    ):
        raise ValueError("Coin denominations must be positive integers.")

    infinity = amount + 1
    dp = [infinity] * (amount + 1)
    dp[0] = 0

    for current in range(1, amount + 1):
        for coin in coins:
            if coin <= current:
                dp[current] = min(
                    dp[current],
                    dp[current - coin] + 1,
                )

    return -1 if dp[amount] == infinity else dp[amount]


def maximum_rod_revenue(prices: Sequence[int], length: int) -> int:
    """Unbounded rod cutting using bottom-up dynamic programming."""
    validate_nonnegative(length)

    if length == 0:
        return 0

    if len(prices) < length:
        raise ValueError("Price list must cover every required rod length.")

    if any(isinstance(price, bool) or not isinstance(price, int)
           for price in prices):
        raise ValueError("Prices must be integers.")

    dp = [0] * (length + 1)

    for current_length in range(1, length + 1):
        dp[current_length] = max(
            prices[cut - 1] + dp[current_length - cut]
            for cut in range(1, current_length + 1)
        )

    return dp[length]


def fibonacci_sequence(count: int) -> list[int]:
    validate_nonnegative(count)

    result = []
    previous, current = 0, 1

    for _ in range(count):
        result.append(previous)
        previous, current = current, previous + current

    return result


def run_tests() -> None:
    assert fibonacci(0) == 0
    assert fibonacci(1) == 1
    assert fibonacci(10) == 55
    assert fibonacci_memoized(20) == 6765

    assert climbing_stairs(0) == 1
    assert climbing_stairs(5) == 8

    result = house_robber([2, 7, 9, 3, 1])
    assert result.value == 12
    assert sum([2, 7, 9, 3, 1][i] for i in result.decisions) == 12

    assert house_robber([]).value == 0
    assert house_robber([5]).value == 5
    assert maximum_non_adjacent_sum([-5, -2, -8]) == 0
    assert maximum_non_adjacent_sum([3, 2, 7, 10]) == 13

    assert minimum_coins(11, [1, 2, 5]) == 3
    assert minimum_coins(3, [2]) == -1
    assert minimum_coins(0, [1, 2]) == 0

    assert maximum_rod_revenue([1, 5, 8, 9], 4) == 10
    assert fibonacci_sequence(6) == [0, 1, 1, 2, 3, 5]

    try:
        fibonacci(-1)
        raise AssertionError("Negative input was accepted.")
    except ValueError:
        pass

    try:
        minimum_coins(10, [0, 1])
        raise AssertionError("Invalid denomination was accepted.")
    except ValueError:
        pass

    print("All tests passed.")


def main() -> None:
    run_tests()

    print("\n1D Dynamic Programming Demonstration")
    print("------------------------------------")

    print("Fibonacci(15):", fibonacci(15))
    print("Fibonacci sequence:", fibonacci_sequence(10))
    print("Climbing stairs(6):", climbing_stairs(6))

    houses = [2, 7, 9, 3, 1]
    result = house_robber(houses)

    print("House values:", houses)
    print("Maximum robbery:", result.value)
    print("Selected house indexes:", result.decisions)

    print("Maximum non-adjacent sum:",
          maximum_non_adjacent_sum([4, 1, 8, 3, 6]))

    print("Minimum coins:",
          minimum_coins(27, [1, 5, 10, 25]))

    print("Maximum rod revenue:",
          maximum_rod_revenue([1, 5, 8, 9, 10], 5))


if __name__ == "__main__":
    main()
