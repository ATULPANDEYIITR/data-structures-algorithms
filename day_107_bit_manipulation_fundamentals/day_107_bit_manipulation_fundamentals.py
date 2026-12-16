#!/usr/bin/env python3
"""
Bit Manipulation Fundamentals
Python 3 implementation.

Demonstrates:
- Binary representation
- AND, OR, XOR, NOT
- Left and right shifts
- Bit masks
- Bitwise identities
"""

import argparse
import sys


MAX_SAFE_INTEGER = (1 << 53) - 1


def validate_inputs(a: int, b: int, width: int, shift: int) -> None:
    if not 1 <= width <= 53:
        raise ValueError("Bit width must be between 1 and 53.")

    if not 0 <= a <= MAX_SAFE_INTEGER:
        raise ValueError("First operand must be a non-negative safe integer.")

    if not 0 <= b <= MAX_SAFE_INTEGER:
        raise ValueError("Second operand must be a non-negative safe integer.")

    if a >= (1 << width) or b >= (1 << width):
        raise ValueError("Operands must fit within the selected bit width.")

    if not 0 <= shift < width:
        raise ValueError("Shift must be between 0 and width - 1.")


def binary(value: int, width: int) -> str:
    return format(value, f"0{width}b")


def analyze_bits(a: int, b: int, width: int, shift: int) -> dict:
    validate_inputs(a, b, width, shift)

    mask = (1 << width) - 1

    results = {
        "AND": a & b,
        "OR": a | b,
        "XOR": a ^ b,
        "NOT A": (~a) & mask,
        "NOT B": (~b) & mask,
        "LEFT SHIFT A": (a << shift) & mask,
        "RIGHT SHIFT A": a >> shift,
        "MASK": mask,
        "SET BITS A": a.bit_count(),
        "SET BITS B": b.bit_count(),
        "IS A POWER OF TWO": a > 0 and (a & (a - 1)) == 0,
        "IS B POWER OF TWO": b > 0 and (b & (b - 1)) == 0,
        "LOWEST SET BIT A": a & -a,
    }

    identities = {
        "a AND a = a": (a & a) == a,
        "a OR a = a": (a | a) == a,
        "a XOR a = 0": (a ^ a) == 0,
        "a XOR 0 = a": (a ^ 0) == a,
        "a AND 0 = 0": (a & 0) == 0,
        "a OR 0 = a": (a | 0) == a,
        "a AND NOT a = 0": (a & (~a & mask)) == 0,
        "a OR NOT a = mask": (a | (~a & mask)) == mask,
        "XOR is commutative": (a ^ b) == (b ^ a),
        "XOR is associative": ((a ^ b) ^ 1) == (a ^ (b ^ 1)),
    }

    return {
        "results": results,
        "identities": identities,
        "mask": mask,
    }


def display(a: int, b: int, width: int, shift: int) -> None:
    analysis = analyze_bits(a, b, width, shift)

    print("\nBIT MANIPULATION FUNDAMENTALS")
    print("=" * 48)
    print(f"Operand A : {a:>15}  {binary(a, width)}")
    print(f"Operand B : {b:>15}  {binary(b, width)}")
    print(f"Bit width : {width}")
    print(f"Shift     : {shift}")

    print("\nBITWISE OPERATIONS")
    print("-" * 48)

    for operation, value in analysis["results"].items():
        if isinstance(value, bool):
            print(f"{operation:<24}: {value}")
        else:
            print(
                f"{operation:<24}: "
                f"{value:>15}  {binary(value, width)}"
            )

    print("\nBITWISE IDENTITIES")
    print("-" * 48)

    for identity, passed in analysis["identities"].items():
        print(f"{identity:<30}: {'PASS' if passed else 'FAIL'}")

    print("\nALL IDENTITIES:",
          "PASS" if all(analysis["identities"].values()) else "FAIL")


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Explore fundamental bitwise operations."
    )

    parser.add_argument("a", nargs="?", type=int, default=13)
    parser.add_argument("b", nargs="?", type=int, default=7)
    parser.add_argument("width", nargs="?", type=int, default=8)
    parser.add_argument("shift", nargs="?", type=int, default=2)

    args = parser.parse_args()

    try:
        display(args.a, args.b, args.width, args.shift)
    except ValueError as error:
        print(f"Input error: {error}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
