#!/usr/bin/env python3
"""
Knapsack Dynamic Programming
Algorithms:
1. 0/1 Knapsack
2. Unbounded Knapsack
3. Subset Sum
4. Equal Sum Partition
5. Minimum Coin Change
6. Number of Coin Change Combinations

Python 3.10+
Standard library only.
"""

from dataclasses import dataclass
from typing import Sequence
from enum import Enum


class ProblemType(Enum):
    ZERO_ONE = "0/1 Knapsack"
    UNBOUNDED = "Unbounded Knapsack"
    SUBSET_SUM = "Subset Sum"
    PARTITION = "Equal Sum Partition"
    COIN_CHANGE = "Minimum Coin Change"


@dataclass(frozen=True)
class Item:
    name: str
    weight: int
    value: int

    def __post_init__(self):
        if not self.name.strip():
            raise ValueError("Item name cannot be empty.")
        if isinstance(self.weight, bool) or self.weight <= 0:
            raise ValueError("Item weight must be positive.")
        if isinstance(self.value, bool) or self.value < 0:
            raise ValueError("Item value cannot be negative.")


@dataclass
class KnapsackResult:
    maximum_value: int
    total_weight: int
    selected_items: list[str]
    item_counts: dict[str, int]


def validate_capacity(capacity: int) -> None:
    if isinstance(capacity, bool) or not isinstance(capacity, int):
        raise TypeError("Capacity must be an integer.")
    if capacity < 0:
        raise ValueError("Capacity cannot be negative.")
    if capacity > 1_000_000:
        raise ValueError("Capacity exceeds the configured safety limit.")


def validate_items(items: Sequence[Item]) -> None:
    if not isinstance(items, (list, tuple)):
        raise TypeError("Items must be a list or tuple.")
    if not all(isinstance(item, Item) for item in items):
        raise TypeError("Every entry must be an Item.")
    names = [item.name for item in items]
    if len(names) != len(set(names)):
        raise ValueError("Item names must be unique.")


class KnapsackSolver:

    @staticmethod
    def zero_one(items: Sequence[Item], capacity: int) -> KnapsackResult:
        """
        Each item can be selected at most once.
        Time: O(nW)
        Space: O(nW), including reconstruction.
        """
        validate_items(items)
        validate_capacity(capacity)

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
        counts = {}
        total_weight = 0
        remaining = capacity

        for i in range(n, 0, -1):
            if dp[i][remaining] != dp[i - 1][remaining]:
                item = items[i - 1]
                selected.append(item.name)
                counts[item.name] = 1
                total_weight += item.weight
                remaining -= item.weight

        selected.reverse()

        return KnapsackResult(
            dp[n][capacity],
            total_weight,
            selected,
            counts
        )

    @staticmethod
    def unbounded(items: Sequence[Item], capacity: int) -> KnapsackResult:
        """
        Each item can be selected unlimited times.
        Time: O(nW)
        Space: O(W)
        """
        validate_items(items)
        validate_capacity(capacity)

        dp = [0] * (capacity + 1)
        choices = [-1] * (capacity + 1)

        for item_index, item in enumerate(items):
            for w in range(item.weight, capacity + 1):
                candidate = dp[w - item.weight] + item.value

                if candidate > dp[w]:
                    dp[w] = candidate
                    choices[w] = item_index

        counts = {}
        selected = []
        total_weight = 0
        remaining = capacity

        while remaining > 0 and choices[remaining] != -1:
            index = choices[remaining]
            item = items[index]

            counts[item.name] = counts.get(item.name, 0) + 1
            selected.append(item.name)
            total_weight += item.weight
            remaining -= item.weight

        return KnapsackResult(
            dp[capacity],
            total_weight,
            selected,
            counts
        )

    @staticmethod
    def subset_sum(numbers: Sequence[int], target: int) -> bool:
        """
        Determine whether a subset has the requested sum.
        Each number is used at most once.
        Time: O(nT)
        Space: O(T)
        """
        if not isinstance(numbers, (list, tuple)):
            raise TypeError("Numbers must be a list or tuple.")
        if any(
            isinstance(x, bool) or not isinstance(x, int) or x < 0
            for x in numbers
        ):
            raise ValueError("Numbers must be non-negative integers.")

        validate_capacity(target)

        dp = [False] * (target + 1)
        dp[0] = True

        for number in numbers:
            for total in range(target, number - 1, -1):
                dp[total] = dp[total] or dp[total - number]

        return dp[target]

    @staticmethod
    def partition_equal(numbers: Sequence[int]) -> bool:
        """
        Determine whether an array can be divided into
        two subsets having equal sums.
        """
        if not isinstance(numbers, (list, tuple)):
            raise TypeError("Numbers must be a list or tuple.")
        if any(
            isinstance(x, bool) or not isinstance(x, int) or x < 0
            for x in numbers
        ):
            raise ValueError("Numbers must be non-negative integers.")

        total = sum(numbers)

        if total % 2:
            return False

        return KnapsackSolver.subset_sum(numbers, total // 2)

    @staticmethod
    def minimum_coins(coins: Sequence[int], amount: int) -> int:
        """
        Unlimited coin usage.
        Return -1 when the amount cannot be formed.
        Time: O(nA)
        Space: O(A)
        """
        if not isinstance(coins, (list, tuple)):
            raise TypeError("Coins must be a list or tuple.")

        if any(
            isinstance(c, bool) or not isinstance(c, int) or c <= 0
            for c in coins
        ):
            raise ValueError("Coin denominations must be positive integers.")

        validate_capacity(amount)

        if len(coins) != len(set(coins)):
            raise ValueError("Coin denominations must be unique.")

        infinity = amount + 1
        dp = [infinity] * (amount + 1)
        dp[0] = 0

        for coin in coins:
            for value in range(coin, amount + 1):
                dp[value] = min(
                    dp[value],
                    dp[value - coin] + 1
                )

        return -1 if dp[amount] == infinity else dp[amount]

    @staticmethod
    def coin_combinations(coins: Sequence[int], amount: int) -> int:
        """
        Count unordered combinations using unlimited coins.
        Each combination is counted once.
        """
        if not isinstance(coins, (list, tuple)):
            raise TypeError("Coins must be a list or tuple.")

        if any(
            isinstance(c, bool) or not isinstance(c, int) or c <= 0
            for c in coins
        ):
            raise ValueError("Coins must be positive integers.")

        validate_capacity(amount)

        if len(coins) != len(set(coins)):
            raise ValueError("Coin denominations must be unique.")

        dp = [0] * (amount + 1)
        dp[0] = 1

        for coin in coins:
            for value in range(coin, amount + 1):
                dp[value] += dp[value - coin]

        return dp[amount]


class DynamicProgrammingApplication:

    def __init__(self):
        self.solver = KnapsackSolver()

    def execute(self):
        items = [
            Item("Laptop", 3, 2000),
            Item("Camera", 2, 1500),
            Item("Tablet", 1, 1000),
            Item("Monitor", 4, 2500),
        ]

        capacity = 5

        print("\n=== 0/1 KNAPSACK ===")
        result = self.solver.zero_one(items, capacity)
        print(f"Maximum value: {result.maximum_value}")
        print(f"Total weight: {result.total_weight}")
        print(f"Selected items: {result.selected_items}")

        print("\n=== UNBOUNDED KNAPSACK ===")
        result = self.solver.unbounded(items, capacity)
        print(f"Maximum value: {result.maximum_value}")
        print(f"Total weight: {result.total_weight}")
        print(f"Item counts: {result.item_counts}")

        print("\n=== SUBSET SUM ===")
        numbers = [3, 34, 4, 12, 5, 2]
        print("Numbers:", numbers)
        print("Target 9:", self.solver.subset_sum(numbers, 9))
        print("Target 30:", self.solver.subset_sum(numbers, 30))

        print("\n=== EQUAL PARTITION ===")
        print("[1, 5, 11, 5]:",
              self.solver.partition_equal([1, 5, 11, 5]))
        print("[1, 2, 3, 5]:",
              self.solver.partition_equal([1, 2, 3, 5]))

        print("\n=== MINIMUM COIN CHANGE ===")
        coins = [1, 2, 5]
        amount = 11
        print("Coins:", coins)
        print("Amount:", amount)
        print("Minimum coins:",
              self.solver.minimum_coins(coins, amount))

        print("\n=== COIN CHANGE COMBINATIONS ===")
        print("Combinations for 5:",
              self.solver.coin_combinations(coins, 5))

    def run_tests(self):
        assert self.solver.zero_one(
            [Item("A", 2, 3), Item("B", 3, 4)], 3
        ).maximum_value == 4

        assert self.solver.unbounded(
            [Item("A", 2, 3), Item("B", 3, 4)], 6
        ).maximum_value == 9

        assert self.solver.subset_sum([3, 4, 5], 9)
        assert not self.solver.subset_sum([3, 4, 5], 20)

        assert self.solver.partition_equal([1, 5, 11, 5])
        assert not self.solver.partition_equal([1, 2, 3, 5])

        assert self.solver.minimum_coins([1, 2, 5], 11) == 3
        assert self.solver.minimum_coins([2], 3) == -1

        assert self.solver.coin_combinations([1, 2, 5], 5) == 4
        assert self.solver.coin_combinations([], 0) == 1

        assert self.solver.subset_sum([0, 0, 1], 0)

        try:
            self.solver.minimum_coins([0, 1], 5)
            raise AssertionError("Invalid coin was accepted.")
        except ValueError:
            pass

        try:
            self.solver.zero_one(
                [Item("A", 2, 3), Item("A", 3, 4)], 5
            )
            raise AssertionError("Duplicate item names were accepted.")
        except ValueError:
            pass

        print("\nAll tests passed.")


def main():
    application = DynamicProgrammingApplication()
    application.run_tests()
    application.execute()


if __name__ == "__main__":
    main()
