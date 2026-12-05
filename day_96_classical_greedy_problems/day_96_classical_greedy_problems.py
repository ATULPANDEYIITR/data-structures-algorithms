#!/usr/bin/env python3
"""
Classical Greedy Algorithms
Algorithms:
1. Activity Selection
2. Fractional Knapsack
3. Job Sequencing with Deadlines
4. Interval Scheduling
5. Minimum Railway Platforms

Python 3.10+
Standard library only.
"""

from dataclasses import dataclass
from typing import Iterable
from enum import Enum


class GreedyError(ValueError):
    """Raised when input violates algorithm constraints."""


@dataclass(frozen=True)
class Activity:
    activity_id: str
    start: float
    finish: float

    def __post_init__(self):
        if not self.activity_id:
            raise GreedyError("Activity ID cannot be empty.")
        if self.start < 0 or self.finish <= self.start:
            raise GreedyError("Activity must have valid start and finish times.")


@dataclass(frozen=True)
class Item:
    item_id: str
    weight: float
    value: float

    def __post_init__(self):
        if not self.item_id:
            raise GreedyError("Item ID cannot be empty.")
        if self.weight <= 0 or self.value < 0:
            raise GreedyError("Weight must be positive and value non-negative.")

    @property
    def ratio(self) -> float:
        return self.value / self.weight


@dataclass(frozen=True)
class Job:
    job_id: str
    deadline: int
    profit: float

    def __post_init__(self):
        if not self.job_id:
            raise GreedyError("Job ID cannot be empty.")
        if self.deadline < 1 or self.profit < 0:
            raise GreedyError("Deadline must be positive and profit non-negative.")


@dataclass(frozen=True)
class Train:
    train_id: str
    arrival: int
    departure: int

    def __post_init__(self):
        if not self.train_id:
            raise GreedyError("Train ID cannot be empty.")
        if not (0 <= self.arrival < 1440):
            raise GreedyError("Arrival must be between 0 and 1439.")
        if not (0 <= self.departure < 1440):
            raise GreedyError("Departure must be between 0 and 1439.")


@dataclass(frozen=True)
class KnapsackResult:
    selected: tuple
    total_weight: float
    total_value: float


@dataclass(frozen=True)
class JobSchedule:
    assignments: tuple
    total_profit: float


def ensure_unique_ids(records: Iterable, label: str) -> None:
    """Prevent ambiguous records and duplicate identifiers."""
    identifiers = [record.activity_id if isinstance(record, Activity)
                    else record.item_id if isinstance(record, Item)
                    else record.job_id if isinstance(record, Job)
                    else record.train_id
                    for record in records]

    if len(identifiers) != len(set(identifiers)):
        raise GreedyError(f"Duplicate {label} identifiers found.")


def activity_selection(activities: Iterable[Activity]) -> list[Activity]:
    """
    Select the maximum number of mutually compatible activities.

    Greedy choice: earliest finishing activity.
    Complexity: O(n log n).
    """
    activities = list(activities)
    ensure_unique_ids(activities, "activity")

    ordered = sorted(
        activities,
        key=lambda activity: (
            activity.finish,
            activity.start,
            activity.activity_id
        )
    )

    selected = []
    last_finish = float("-inf")

    for activity in ordered:
        if activity.start >= last_finish:
            selected.append(activity)
            last_finish = activity.finish

    return selected


def interval_scheduling(
    intervals: Iterable[Activity]
) -> list[Activity]:
    """
    Maximum-cardinality non-overlapping interval scheduling.

    Uses half-open intervals [start, finish).
    An interval may start exactly when the previous interval finishes.

    Complexity: O(n log n).
    """
    return activity_selection(intervals)


def fractional_knapsack(
    items: Iterable[Item],
    capacity: float
) -> KnapsackResult:
    """
    Maximize total value when fractions of items are permitted.

    Greedy choice: highest value-to-weight ratio.
    Complexity: O(n log n).
    """
    items = list(items)
    ensure_unique_ids(items, "item")

    if capacity < 0:
        raise GreedyError("Capacity cannot be negative.")

    ordered = sorted(
        items,
        key=lambda item: (-item.ratio, item.item_id)
    )

    remaining = capacity
    total_weight = 0.0
    total_value = 0.0
    selected = []

    for item in ordered:
        if remaining <= 0:
            break

        quantity = min(1.0, remaining / item.weight)

        if quantity > 0:
            weight_taken = item.weight * quantity
            value_taken = item.value * quantity

            selected.append({
                "item_id": item.item_id,
                "fraction": quantity,
                "weight": weight_taken,
                "value": value_taken
            })

            remaining -= weight_taken
            total_weight += weight_taken
            total_value += value_taken

    return KnapsackResult(
        tuple(selected),
        total_weight,
        total_value
    )


def job_sequencing(jobs: Iterable[Job]) -> JobSchedule:
    """
    Schedule unit-duration jobs before their deadlines.

    Greedy choice: highest profit first.
    Disjoint Set Union finds the latest available slot.

    Complexity: O(n log n + n alpha(n)).
    """
    jobs = list(jobs)
    ensure_unique_ids(jobs, "job")

    if not jobs:
        return JobSchedule((), 0.0)

    max_deadline = min(
        len(jobs),
        max(job.deadline for job in jobs)
    )

    parent = list(range(max_deadline + 1))

    def find(slot: int) -> int:
        if parent[slot] != slot:
            parent[slot] = find(parent[slot])
        return parent[slot]

    def occupy(slot: int) -> None:
        parent[slot] = find(slot - 1)

    ordered = sorted(
        jobs,
        key=lambda job: (-job.profit, job.deadline, job.job_id)
    )

    assignments = []
    total_profit = 0.0

    for job in ordered:
        slot = find(min(job.deadline, max_deadline))

        if slot > 0:
            assignments.append({
                "job_id": job.job_id,
                "slot": slot,
                "profit": job.profit
            })
            total_profit += job.profit
            occupy(slot)

    assignments.sort(key=lambda assignment: assignment["slot"])

    return JobSchedule(tuple(assignments), total_profit)


def minimum_platforms(
    trains: Iterable[Train]
) -> tuple[int, list[dict]]:
    """
    Calculate minimum railway platforms required.

    Arrival and departure events are sorted chronologically.
    Arrival is processed before departure at equal times.

    This models inclusive occupancy at the exact departure minute.

    Complexity: O(n log n).
    """
    trains = list(trains)
    ensure_unique_ids(trains, "train")

    if not trains:
        return 0, []

    events = []

    for train in trains:
        if train.arrival == train.departure:
            raise GreedyError(
                f"Train {train.train_id} has zero-duration occupancy."
            )

        # Normalize overnight journeys.
        departure = train.departure
        if departure < train.arrival:
            departure += 1440

        events.append((train.arrival, 1, train.train_id))
        events.append((departure, -1, train.train_id))

    # Arrival (+1) precedes departure (-1) at identical timestamps.
    events.sort(key=lambda event: (event[0], -event[1], event[2]))

    current = 0
    maximum = 0
    timeline = []

    for time, change, train_id in events:
        current += change

        if current < 0:
            raise RuntimeError("Invalid occupancy state.")

        maximum = max(maximum, current)

        timeline.append({
            "time": f"{time // 60 % 24:02d}:{time % 60:02d}",
            "event": "arrival" if change == 1 else "departure",
            "train_id": train_id,
            "occupied_platforms": current
        })

    return maximum, timeline


class Algorithm(Enum):
    ACTIVITY_SELECTION = "activity_selection"
    FRACTIONAL_KNAPSACK = "fractional_knapsack"
    JOB_SEQUENCING = "job_sequencing"
    INTERVAL_SCHEDULING = "interval_scheduling"
    MINIMUM_PLATFORMS = "minimum_platforms"


class GreedyEngine:
    """Small execution interface for the five greedy algorithms."""

    @staticmethod
    def execute(algorithm: Algorithm, data, parameter=None):
        if algorithm == Algorithm.ACTIVITY_SELECTION:
            return activity_selection(data)

        if algorithm == Algorithm.FRACTIONAL_KNAPSACK:
            return fractional_knapsack(data, parameter)

        if algorithm == Algorithm.JOB_SEQUENCING:
            return job_sequencing(data)

        if algorithm == Algorithm.INTERVAL_SCHEDULING:
            return interval_scheduling(data)

        if algorithm == Algorithm.MINIMUM_PLATFORMS:
            return minimum_platforms(data)

        raise GreedyError("Unsupported algorithm.")


def run_tests() -> None:
    """Validate correctness and important boundary conditions."""

    activities = [
        Activity("A1", 1, 3),
        Activity("A2", 2, 5),
        Activity("A3", 4, 7),
        Activity("A4", 1, 8),
        Activity("A5", 8, 10),
        Activity("A6", 9, 11),
    ]

    selected = activity_selection(activities)
    assert [a.activity_id for a in selected] == ["A1", "A3", "A5"]

    items = [
        Item("I1", 10, 60),
        Item("I2", 20, 100),
        Item("I3", 30, 120)
    ]

    knapsack = fractional_knapsack(items, 50)
    assert abs(knapsack.total_value - 240.0) < 1e-9
    assert abs(knapsack.total_weight - 50.0) < 1e-9

    jobs = [
        Job("J1", 2, 100),
        Job("J2", 1, 19),
        Job("J3", 2, 27),
        Job("J4", 1, 25),
        Job("J5", 3, 15)
    ]

    schedule = job_sequencing(jobs)
    assert abs(schedule.total_profit - 142.0) < 1e-9

    intervals = [
        Activity("X1", 0, 2),
        Activity("X2", 2, 4),
        Activity("X3", 1, 3),
        Activity("X4", 4, 6)
    ]

    scheduled = interval_scheduling(intervals)
    assert len(scheduled) == 3

    trains = [
        Train("T1", 900, 940),
        Train("T2", 910, 1200),
        Train("T3", 950, 1120),
        Train("T4", 1100, 1130),
        Train("T5", 1500 % 1440, 1800 % 1440)
    ]

    platforms, _ = minimum_platforms(trains)
    assert platforms == 3

    assert activity_selection([]) == []
    assert fractional_knapsack([], 0).total_value == 0
    assert job_sequencing([]).total_profit == 0
    assert minimum_platforms([])[0] == 0

    try:
        fractional_knapsack(items, -1)
        raise AssertionError("Negative capacity was not rejected.")
    except GreedyError:
        pass

    try:
        activity_selection([
            Activity("D1", 1, 3),
            Activity("D1", 4, 6)
        ])
        raise AssertionError("Duplicate IDs were not rejected.")
    except GreedyError:
        pass

    print("All tests passed.")


def main() -> None:
    print("=" * 65)
    print("CLASSICAL GREEDY ALGORITHM EXECUTION")
    print("=" * 65)

    activities = [
        Activity("A1", 1, 3),
        Activity("A2", 2, 5),
        Activity("A3", 4, 7),
        Activity("A4", 1, 8),
        Activity("A5", 8, 10),
        Activity("A6", 9, 11)
    ]

    print("\n1. ACTIVITY SELECTION")
    for activity in activity_selection(activities):
        print(activity)

    print("\n2. FRACTIONAL KNAPSACK")
    items = [
        Item("I1", 10, 60),
        Item("I2", 20, 100),
        Item("I3", 30, 120)
    ]

    result = fractional_knapsack(items, 50)

    for item in result.selected:
        print(item)

    print(f"Total weight: {result.total_weight:.2f}")
    print(f"Maximum value: {result.total_value:.2f}")

    print("\n3. JOB SEQUENCING")
    jobs = [
        Job("J1", 2, 100),
        Job("J2", 1, 19),
        Job("J3", 2, 27),
        Job("J4", 1, 25),
        Job("J5", 3, 15)
    ]

    job_result = job_sequencing(jobs)

    for assignment in job_result.assignments:
        print(assignment)

    print(f"Total profit: {job_result.total_profit:.2f}")

    print("\n4. INTERVAL SCHEDULING")
    intervals = [
        Activity("I1", 1, 4),
        Activity("I2", 3, 5),
        Activity("I3", 5, 7),
        Activity("I4", 6, 9),
        Activity("I5", 8, 10)
    ]

    for interval in interval_scheduling(intervals):
        print(interval)

    print("\n5. MINIMUM RAILWAY PLATFORMS")
    trains = [
        Train("T1", 900, 940),
        Train("T2", 910, 1200),
        Train("T3", 950, 1120),
        Train("T4", 1100, 1130),
        Train("T5", 1500, 1800)
    ]

    count, timeline = minimum_platforms(trains)

    print(f"Minimum platforms required: {count}")

    for event in timeline:
        print(event)

    print("\n6. VALIDATION")
    run_tests()


if __name__ == "__main__":
    main()
