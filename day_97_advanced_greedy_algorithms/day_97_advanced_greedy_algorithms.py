#!/usr/bin/env python3
"""
Advanced Greedy Algorithms
Implements Huffman coding, interval merging, resource allocation,
activity selection, deadline scheduling, and optimization.
"""

from __future__ import annotations

import heapq
import json
import logging
from collections import Counter
from dataclasses import dataclass, field
from enum import Enum
from itertools import count
from pathlib import Path
from typing import Optional


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)
logger = logging.getLogger("greedy_algorithms")


class AlgorithmError(Exception):
    """Base exception for algorithm failures."""


class ValidationError(AlgorithmError):
    """Invalid input or constraints."""


class HuffmanNode:
    def __init__(
        self,
        frequency: int,
        character: Optional[str] = None,
        left: Optional["HuffmanNode"] = None,
        right: Optional["HuffmanNode"] = None
    ):
        self.frequency = frequency
        self.character = character
        self.left = left
        self.right = right


class HuffmanCoding:
    """Builds deterministic Huffman prefix codes."""

    def __init__(self):
        self.codes: dict[str, str] = {}
        self.root: Optional[HuffmanNode] = None

    def build(self, text: str) -> dict[str, str]:
        if not isinstance(text, str):
            raise ValidationError("Input must be a string.")

        if not text:
            raise ValidationError("Cannot encode empty input.")

        frequencies = Counter(text)
        sequence = count()

        heap = [
            (frequency, next(sequence), HuffmanNode(frequency, char))
            for char, frequency in frequencies.items()
        ]
        heapq.heapify(heap)

        while len(heap) > 1:
            frequency_a, _, left = heapq.heappop(heap)
            frequency_b, _, right = heapq.heappop(heap)

            parent = HuffmanNode(
                frequency_a + frequency_b,
                left=left,
                right=right
            )

            heapq.heappush(
                heap,
                (parent.frequency, next(sequence), parent)
            )

        self.root = heap[0][2]
        self.codes = {}

        def generate(node: HuffmanNode, prefix: str) -> None:
            if node.character is not None:
                self.codes[node.character] = prefix or "0"
                return

            if node.left:
                generate(node.left, prefix + "0")

            if node.right:
                generate(node.right, prefix + "1")

        generate(self.root, "")
        return self.codes.copy()

    def encode(self, text: str) -> str:
        if not self.codes:
            raise AlgorithmError("Build the Huffman tree first.")

        if any(character not in self.codes for character in text):
            raise ValidationError("Input contains an unknown character.")

        return "".join(self.codes[character] for character in text)

    def decode(self, encoded: str) -> str:
        if self.root is None:
            raise AlgorithmError("Build the Huffman tree first.")

        if any(bit not in "01" for bit in encoded):
            raise ValidationError("Encoded data must contain only 0 and 1.")

        if self.root.character is not None:
            if any(bit != "0" for bit in encoded):
                raise ValidationError("Invalid single-character encoding.")
            return self.root.character * len(encoded)

        result = []
        node = self.root

        for bit in encoded:
            node = node.left if bit == "0" else node.right

            if node is None:
                raise ValidationError("Invalid encoded sequence.")

            if node.character is not None:
                result.append(node.character)
                node = self.root

        if node is not self.root:
            raise ValidationError("Incomplete encoded sequence.")

        return "".join(result)


@dataclass(frozen=True, order=True)
class Interval:
    start: int
    end: int

    def __post_init__(self):
        if self.start > self.end:
            raise ValidationError("Interval start exceeds end.")


def merge_intervals(intervals: list[Interval]) -> list[Interval]:
    """Merge overlapping or touching intervals in O(n log n)."""

    if not intervals:
        return []

    ordered = sorted(intervals)
    merged = [ordered[0]]

    for current in ordered[1:]:
        previous = merged[-1]

        if current.start <= previous.end:
            merged[-1] = Interval(
                previous.start,
                max(previous.end, current.end)
            )
        else:
            merged.append(current)

    return merged


def select_activities(intervals: list[Interval]) -> list[Interval]:
    """
    Select the maximum number of mutually compatible activities.
    Activities are compatible when the next start >= previous end.
    """

    ordered = sorted(intervals, key=lambda item: (item.end, item.start))
    selected = []
    last_end = float("-inf")

    for activity in ordered:
        if activity.start >= last_end:
            selected.append(activity)
            last_end = activity.end

    return selected


@dataclass(frozen=True)
class Job:
    job_id: str
    deadline: int
    profit: int

    def __post_init__(self):
        if not self.job_id.strip():
            raise ValidationError("Job ID cannot be empty.")
        if self.deadline < 1:
            raise ValidationError("Deadline must be positive.")
        if self.profit < 0:
            raise ValidationError("Profit cannot be negative.")


@dataclass
class JobSchedule:
    jobs: list[Optional[Job]]
    total_profit: int

    @property
    def selected_jobs(self) -> list[Job]:
        return [job for job in self.jobs if job is not None]


def schedule_jobs(jobs: list[Job]) -> JobSchedule:
    """
    Unit-duration job scheduling.
    Greedy rule: consider higher-profit jobs first and place each
    in the latest available slot before its deadline.

    Uses a disjoint-set structure for efficient slot discovery.
    """

    if not jobs:
        return JobSchedule([], 0)

    if len({job.job_id for job in jobs}) != len(jobs):
        raise ValidationError("Job IDs must be unique.")

    max_deadline = min(
        max(job.deadline for job in jobs),
        len(jobs)
    )

    parent = list(range(max_deadline + 1))

    def find(slot: int) -> int:
        if parent[slot] != slot:
            parent[slot] = find(parent[slot])
        return parent[slot]

    slots: list[Optional[Job]] = [None] * max_deadline

    for job in sorted(
        jobs,
        key=lambda item: (-item.profit, item.deadline, item.job_id)
    ):
        slot = find(min(job.deadline, max_deadline))

        if slot > 0:
            slots[slot - 1] = job
            parent[slot] = find(slot - 1)

    selected = [job for job in slots if job is not None]

    return JobSchedule(
        slots,
        sum(job.profit for job in selected)
    )


@dataclass(frozen=True)
class Resource:
    resource_id: str
    capacity: float
    value: float

    def __post_init__(self):
        if not self.resource_id.strip():
            raise ValidationError("Resource ID cannot be empty.")
        if self.capacity <= 0:
            raise ValidationError("Capacity must be positive.")
        if self.value < 0:
            raise ValidationError("Value cannot be negative.")

    @property
    def value_density(self) -> float:
        return self.value / self.capacity


@dataclass
class Allocation:
    resource_id: str
    allocated_capacity: float
    allocated_value: float


@dataclass
class AllocationResult:
    allocations: list[Allocation]
    used_capacity: float
    total_value: float


def fractional_resource_allocation(
    resources: list[Resource],
    capacity_limit: float
) -> AllocationResult:
    """
    Fractional knapsack allocation.
    Resources can be partially allocated.
    """

    if capacity_limit < 0:
        raise ValidationError("Capacity limit cannot be negative.")

    if len({r.resource_id for r in resources}) != len(resources):
        raise ValidationError("Resource IDs must be unique.")

    remaining = capacity_limit
    allocations = []

    for resource in sorted(
        resources,
        key=lambda r: (-r.value_density, r.resource_id)
    ):
        if remaining <= 0:
            break

        amount = min(resource.capacity, remaining)

        if amount <= 0:
            continue

        value = amount * resource.value_density

        allocations.append(
            Allocation(resource.resource_id, amount, value)
        )
        remaining -= amount

    used = capacity_limit - remaining

    return AllocationResult(
        allocations,
        used,
        sum(item.allocated_value for item in allocations)
    )


@dataclass
class OptimizationReport:
    algorithm: str
    input_count: int
    output_count: int
    objective_value: float
    details: dict = field(default_factory=dict)


class GreedyEngine:
    """Coordinates independent greedy optimization operations."""

    @staticmethod
    def run_huffman(text: str) -> dict:
        encoder = HuffmanCoding()
        codes = encoder.build(text)
        encoded = encoder.encode(text)
        decoded = encoder.decode(encoded)

        return {
            "codes": codes,
            "encoded": encoded,
            "original_bits": len(text) * 8,
            "encoded_bits": len(encoded),
            "compression_ratio": len(encoded) / (len(text) * 8),
            "decoded": decoded
        }

    @staticmethod
    def run_intervals(intervals: list[Interval]) -> dict:
        return {
            "merged": merge_intervals(intervals),
            "selected": select_activities(intervals)
        }

    @staticmethod
    def run_scheduling(jobs: list[Job]) -> JobSchedule:
        return schedule_jobs(jobs)

    @staticmethod
    def run_allocation(
        resources: list[Resource],
        capacity: float
    ) -> AllocationResult:
        return fractional_resource_allocation(resources, capacity)


def run_tests() -> None:
    """Executable assertions covering normal and boundary conditions."""

    # Huffman coding.
    encoder = HuffmanCoding()
    encoder.build("AAAAABBBBCCCDDE")
    encoded = encoder.encode("AAAAABBBBCCCDDE")
    assert encoder.decode(encoded) == "AAAAABBBBCCCDDE"

    single = HuffmanCoding()
    single.build("XXXXX")
    assert single.decode(single.encode("XXXXX")) == "XXXXX"

    # Interval merging.
    intervals = [
        Interval(1, 4),
        Interval(2, 6),
        Interval(8, 10),
        Interval(10, 12)
    ]

    assert merge_intervals(intervals) == [
        Interval(1, 6),
        Interval(8, 12)
    ]

    # Activity selection.
    activities = [
        Interval(1, 3),
        Interval(2, 5),
        Interval(4, 7),
        Interval(6, 9)
    ]

    assert len(select_activities(activities)) == 3

    # Job scheduling.
    jobs = [
        Job("J1", 2, 100),
        Job("J2", 1, 19),
        Job("J3", 2, 27),
        Job("J4", 1, 25),
        Job("J5", 3, 15)
    ]

    schedule = schedule_jobs(jobs)
    assert schedule.total_profit == 142

    # Fractional resource allocation.
    resources = [
        Resource("CPU", 10, 60),
        Resource("MEMORY", 20, 100),
        Resource("STORAGE", 30, 120)
    ]

    allocation = fractional_resource_allocation(resources, 50)
    assert abs(allocation.total_value - 240) < 1e-9
    assert abs(allocation.used_capacity - 50) < 1e-9

    # Empty interval collection.
    assert merge_intervals([]) == []
    assert select_activities([]) == []

    # Invalid input.
    try:
        Interval(10, 2)
        raise AssertionError("Invalid interval accepted.")
    except ValidationError:
        pass

    try:
        fractional_resource_allocation(resources, -1)
        raise AssertionError("Negative capacity accepted.")
    except ValidationError:
        pass

    print("All tests passed.")


def main() -> None:
    run_tests()

    engine = GreedyEngine()

    print("\n=== HUFFMAN CODING ===")
    print(json.dumps(
        engine.run_huffman("GREEDY ALGORITHMS"),
        indent=2
    ))

    print("\n=== INTERVAL OPTIMIZATION ===")
    intervals = [
        Interval(1, 4),
        Interval(2, 5),
        Interval(7, 9),
        Interval(8, 12)
    ]

    interval_result = engine.run_intervals(intervals)

    print("Merged:", interval_result["merged"])
    print("Selected:", interval_result["selected"])

    print("\n=== DEADLINE SCHEDULING ===")
    jobs = [
        Job("DATABASE", 2, 100),
        Job("SECURITY", 1, 80),
        Job("BACKUP", 3, 60),
        Job("MONITORING", 2, 50),
        Job("AUDIT", 4, 90)
    ]

    schedule = engine.run_scheduling(jobs)

    for slot, job in enumerate(schedule.jobs, start=1):
        print(f"Slot {slot}: {job.job_id if job else 'EMPTY'}")

    print("Total profit:", schedule.total_profit)

    print("\n=== RESOURCE ALLOCATION ===")
    resources = [
        Resource("COMPUTE", 20, 160),
        Resource("MEMORY", 30, 180),
        Resource("NETWORK", 10, 100),
        Resource("STORAGE", 40, 120)
    ]

    result = engine.run_allocation(resources, 50)

    for allocation in result.allocations:
        print(
            allocation.resource_id,
            allocation.allocated_capacity,
            allocation.allocated_value
        )

    print("Total allocated value:", result.total_value)
    print("Used capacity:", result.used_capacity)


if __name__ == "__main__":
    try:
        main()
    except (AlgorithmError, OSError, ValueError) as error:
        logger.exception("Execution failed: %s", error)
        raise
