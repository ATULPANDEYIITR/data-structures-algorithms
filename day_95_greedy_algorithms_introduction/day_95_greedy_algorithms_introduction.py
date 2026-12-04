from __future__ import annotations

from dataclasses import dataclass
from typing import Callable, Iterable, TypeVar
from enum import Enum
import heapq
import unittest


T = TypeVar("T")


class GreedyError(ValueError):
    """Raised when greedy algorithm input is invalid."""


class Strategy(Enum):
    EARLIEST_FINISH = "earliest_finish"
    HIGHEST_VALUE = "highest_value"
    LOWEST_COST = "lowest_cost"
    BEST_RATIO = "best_ratio"


@dataclass(frozen=True)
class Activity:
    name: str
    start: int
    finish: int

    def __post_init__(self):
        if not self.name:
            raise GreedyError("Activity name cannot be empty.")
        if self.start < 0 or self.finish <= self.start:
            raise GreedyError("Invalid activity interval.")


@dataclass(frozen=True)
class Item:
    name: str
    value: float
    weight: float

    def __post_init__(self):
        if not self.name:
            raise GreedyError("Item name cannot be empty.")
        if self.value < 0 or self.weight <= 0:
            raise GreedyError("Value must be nonnegative and weight positive.")


@dataclass
class KnapsackResult:
    selected: list[tuple[str, float]]
    total_value: float
    total_weight: float


def select_activities(activities: Iterable[Activity]) -> list[Activity]:
    """
    Activity selection:
    Select the maximum number of mutually compatible activities.

    Greedy choice: choose the activity that finishes earliest.
    Time complexity: O(n log n).
    """
    ordered = sorted(
        activities,
        key=lambda activity: (
            activity.finish,
            activity.start,
            activity.name
        )
    )

    selected = []
    last_finish = -1

    for activity in ordered:
        if activity.start >= last_finish:
            selected.append(activity)
            last_finish = activity.finish

    return selected


def fractional_knapsack(
    items: Iterable[Item],
    capacity: float
) -> KnapsackResult:
    """
    Fractional knapsack:
    Maximize total value when fractions of items are permitted.

    Greedy choice: select the highest value-to-weight ratio.
    Time complexity: O(n log n).
    """
    if capacity < 0:
        raise GreedyError("Capacity cannot be negative.")

    ordered = sorted(
        items,
        key=lambda item: item.value / item.weight,
        reverse=True
    )

    remaining = capacity
    selected = []
    total_value = 0.0
    total_weight = 0.0

    for item in ordered:
        if remaining <= 0:
            break

        fraction = min(1.0, remaining / item.weight)

        if fraction > 0:
            weight_taken = item.weight * fraction
            value_taken = item.value * fraction

            selected.append((item.name, fraction))
            total_weight += weight_taken
            total_value += value_taken
            remaining -= weight_taken

    return KnapsackResult(
        selected=selected,
        total_value=total_value,
        total_weight=total_weight
    )


def greedy_coin_change(
    denominations: Iterable[int],
    amount: int
) -> list[int]:
    """
    Greedy coin change.

    This strategy is not optimal for every denomination system.
    It is optimal for certain systems, but requires proof for each system.
    """
    if amount < 0:
        raise GreedyError("Amount cannot be negative.")

    coins = list(denominations)

    if not coins or any(
        not isinstance(coin, int) or isinstance(coin, bool) or coin <= 0
        for coin in coins
    ):
        raise GreedyError("Denominations must be positive integers.")

    if len(set(coins)) != len(coins):
        raise GreedyError("Duplicate denominations are not allowed.")

    remaining = amount
    result = []

    for coin in sorted(coins, reverse=True):
        count, remaining = divmod(remaining, coin)
        result.extend([coin] * count)

    if remaining:
        raise GreedyError(
            f"Amount {amount} cannot be represented by these denominations."
        )

    return result


def optimal_coin_change(
    denominations: Iterable[int],
    amount: int
) -> list[int] | None:
    """
    Dynamic programming reference implementation.

    Used to compare greedy coin change against an optimal solution.
    Time complexity: O(amount * number_of_denominations).
    Space complexity: O(amount).
    """
    if amount < 0:
        raise GreedyError("Amount cannot be negative.")

    coins = list(denominations)

    if not coins or any(
        not isinstance(coin, int) or isinstance(coin, bool) or coin <= 0
        for coin in coins
    ):
        raise GreedyError("Invalid denominations.")

    if len(set(coins)) != len(coins):
        raise GreedyError("Duplicate denominations.")

    dp = [float("inf")] * (amount + 1)
    previous = [-1] * (amount + 1)
    dp[0] = 0

    for current in range(1, amount + 1):
        for coin in coins:
            if coin <= current and dp[current - coin] + 1 < dp[current]:
                dp[current] = dp[current - coin] + 1
                previous[current] = coin

    if dp[amount] == float("inf"):
        return None

    result = []
    current = amount

    while current > 0:
        coin = previous[current]
        if coin == -1:
            raise RuntimeError("Invalid dynamic programming state.")
        result.append(coin)
        current -= coin

    return result


@dataclass(frozen=True)
class Job:
    name: str
    deadline: int
    profit: int

    def __post_init__(self):
        if not self.name or self.deadline <= 0 or self.profit < 0:
            raise GreedyError("Invalid job definition.")


def schedule_jobs(jobs: Iterable[Job]) -> tuple[list[Job], int]:
    """
    Job sequencing with deadlines.

    Each job takes exactly one time slot.
    Greedy choice: consider highest-profit jobs first and
    assign each to its latest available slot.

    Time complexity: O(n log n + nD), where D is the
    maximum deadline.
    """
    ordered = sorted(
        jobs,
        key=lambda job: (-job.profit, job.name)
    )

    max_deadline = max(
        (job.deadline for job in ordered),
        default=0
    )

    slots = [None] * (max_deadline + 1)
    total_profit = 0

    for job in ordered:
        for slot in range(min(job.deadline, max_deadline), 0, -1):
            if slots[slot] is None:
                slots[slot] = job
                total_profit += job.profit
                break

    return [job for job in slots[1:] if job is not None], total_profit


def demonstrate_greedy_choice():
    """Demonstrate how a local decision builds a global solution."""
    activities = [
        Activity("A", 1, 4),
        Activity("B", 3, 5),
        Activity("C", 0, 6),
        Activity("D", 5, 7),
        Activity("E", 8, 9),
        Activity("F", 5, 9),
        Activity("G", 6, 10),
        Activity("H", 8, 11),
        Activity("I", 2, 14),
        Activity("J", 12, 16),
    ]

    selected = select_activities(activities)

    print("\nACTIVITY SELECTION")
    for activity in selected:
        print(f"{activity.name}: {activity.start}-{activity.finish}")
    print("Maximum compatible activities:", len(selected))

    items = [
        Item("Laptop", 600, 10),
        Item("Camera", 500, 20),
        Item("Tablet", 300, 15),
        Item("Phone", 200, 5),
    ]

    result = fractional_knapsack(items, 30)

    print("\nFRACTIONAL KNAPSACK")
    for name, fraction in result.selected:
        print(f"{name}: {fraction:.2%}")

    print(f"Total value: {result.total_value:.2f}")
    print(f"Total weight: {result.total_weight:.2f}")

    print("\nGREEDY COIN CHANGE")
    denominations = [25, 10, 5, 1]
    coins = greedy_coin_change(denominations, 63)
    print("Selected coins:", coins)
    print("Number of coins:", len(coins))

    print("\nGREEDY COIN CHANGE COUNTEREXAMPLE")
    denominations = [1, 3, 4]
    amount = 6

    greedy = greedy_coin_change(denominations, amount)
    optimal = optimal_coin_change(denominations, amount)

    print("Denominations:", denominations)
    print("Amount:", amount)
    print("Greedy solution:", greedy)
    print("Optimal solution:", optimal)

    print("\nJOB SEQUENCING")
    jobs = [
        Job("J1", 2, 100),
        Job("J2", 1, 19),
        Job("J3", 2, 27),
        Job("J4", 1, 25),
        Job("J5", 3, 15),
    ]

    scheduled, profit = schedule_jobs(jobs)
    print("Scheduled:", [job.name for job in scheduled])
    print("Total profit:", profit)


class GreedyTests(unittest.TestCase):

    def test_activity_selection(self):
        activities = [
            Activity("A", 1, 3),
            Activity("B", 2, 5),
            Activity("C", 3, 4),
            Activity("D", 4, 6),
        ]
        result = select_activities(activities)
        self.assertEqual([a.name for a in result], ["A", "C", "D"])

    def test_fractional_knapsack(self):
        items = [
            Item("A", 60, 10),
            Item("B", 100, 20),
            Item("C", 120, 30),
        ]
        result = fractional_knapsack(items, 50)
        self.assertAlmostEqual(result.total_value, 240)
        self.assertAlmostEqual(result.total_weight, 50)

    def test_greedy_coin_change_counterexample(self):
        greedy = greedy_coin_change([1, 3, 4], 6)
        optimal = optimal_coin_change([1, 3, 4], 6)
        self.assertEqual(len(greedy), 3)
        self.assertEqual(len(optimal), 2)

    def test_unrepresentable_amount(self):
        with self.assertRaises(GreedyError):
            greedy_coin_change([4, 6], 5)

    def test_zero_capacity(self):
        result = fractional_knapsack([Item("A", 10, 2)], 0)
        self.assertEqual(result.total_value, 0)

    def test_job_scheduling(self):
        jobs = [
            Job("A", 2, 100),
            Job("B", 1, 19),
            Job("C", 2, 27),
        ]
        scheduled, profit = schedule_jobs(jobs)
        self.assertEqual(profit, 127)
        self.assertEqual(len(scheduled), 2)


def main():
    demonstrate_greedy_choice()

    print("\nRUNNING VALIDATION TESTS")
    suite = unittest.defaultTestLoader.loadTestsFromTestCase(GreedyTests)
    result = unittest.TextTestRunner(verbosity=2).run(suite)

    if not result.wasSuccessful():
        raise SystemExit(1)

    print("\nAll tests passed.")


if __name__ == "__main__":
    main()
