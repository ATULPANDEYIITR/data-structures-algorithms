#!/usr/bin/env python3
"""Day 108: XOR patterns, set-bit counting, subset masks, and bit updates."""
from typing import Iterable

def count_set_bits(value: int) -> int:
    if value < 0: raise ValueError("value must be non-negative")
    count = 0
    while value:
        value &= value - 1
        count += 1
    return count

def single_number(values: Iterable[int]) -> int:
    """One value occurs once; every other value occurs twice."""
    values = list(values)
    answer = 0
    for value in values: answer ^= value
    return answer

def two_single_numbers(values: Iterable[int]) -> tuple[int, int]:
    """Two distinct values occur once; every other value occurs twice."""
    values = list(values)
    answer = 0
    for value in values: answer ^= value
    if answer == 0: raise ValueError("two different unique values are required")
    separating_bit = answer & -answer
    first = second = 0
    for value in values:
        if value & separating_bit: first ^= value
        else: second ^= value
    return tuple(sorted((first, second)))

def enumerate_subsets(values: list[int], limit: int = 20) -> list[list[int]]:
    if len(values) > limit: raise ValueError(f"at most {limit} values are supported")
    result = []
    for mask in range(1 << len(values)):
        result.append([value for i, value in enumerate(values) if mask & (1 << i)])
    return result

def update_bit(value: int, position: int, operation: str):
    if value < 0 or position < 0: raise ValueError("value and position must be non-negative")
    bit = 1 << position
    if operation == "set": return value | bit
    if operation == "clear": return value & ~bit
    if operation == "toggle": return value ^ bit
    if operation == "test": return bool(value & bit)
    raise ValueError("operation must be set, clear, toggle, or test")

def main():
    paired = [4, 1, 2, 1, 2]
    two_unique = [2, 4, 7, 9, 2, 4]
    print("single number:", single_number(paired))
    print("two single numbers:", two_single_numbers(two_unique))
    print("set bits in 29:", count_set_bits(29))
    print("subsets of [1, 2, 3]:", enumerate_subsets([1, 2, 3]))
    print("set bit 3 in 5:", update_bit(5, 3, "set"))
    print("toggle bit 0 in 5:", update_bit(5, 0, "toggle"))
    assert single_number(paired) == 4
    assert two_single_numbers(two_unique) == (7, 9)
    assert count_set_bits(29) == 4 and len(enumerate_subsets([1,2,3])) == 8

if __name__ == "__main__": main()
