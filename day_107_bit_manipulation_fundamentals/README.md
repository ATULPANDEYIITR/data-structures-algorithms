# Bit Manipulation Fundamentals

## 1. Project overview

This project demonstrates fundamental bit manipulation techniques using five programming languages:

1. Python 3
2. JavaScript (Node.js)
3. C++17
4. Java 17
5. PostgreSQL

The objective is to understand how computers represent integers in binary and how individual bits can be examined, modified, combined, and shifted using bitwise operators.

All five implementations solve the same underlying problem: given two non-negative integers, a bit width, and a shift amount, calculate common bitwise operations and validate important bitwise identities.

## 2. Problem definition

Given:

- Integer A
- Integer B
- Bit width W
- Shift amount S

Calculate:

- Binary representations of A and B.
- Bitwise AND.
- Bitwise OR.
- Bitwise XOR.
- Width-limited bitwise NOT.
- Left shift.
- Logical right shift.
- Bit mask.
- Number of set bits.
- Power-of-two detection.
- Lowest set bit.
- Bitwise identity verification.

### Input constraints

| Parameter | Constraint |
|---|---|
| A | 0 to 2^53 - 1 |
| B | 0 to 2^53 - 1 |
| Width | 1 to 53 |
| Shift | 0 to Width - 1 |

Both operands must fit within the selected bit width.

Default example:

- A = 13
- B = 7
- Width = 8
- Shift = 2

## 3. Binary representation

Computers represent integers using binary digits, also called bits.

A bit can contain either 0 or 1.

Each binary position represents a power of two.

Example:

13 in decimal:

1101 in binary.

Calculation:

13 = (1 × 8) + (1 × 4) + (0 × 2) + (1 × 1)

Similarly:

7 = 0111 in an eight-bit representation.

Understanding binary representation is essential for understanding bitwise operations.

## 4. Bitwise operators

### AND (&)

AND returns 1 only when both corresponding bits are 1.

Example:

    1101
    0111
    ----
    0101

Result: 5.

### OR (|)

OR returns 1 when at least one corresponding bit is 1.

Example:

    1101
    0111
    ----
    1111

Result: 15.

### XOR (^)

XOR returns 1 when corresponding bits are different.

Example:

    1101
    0111
    ----
    1010

Result: 10.

XOR is particularly useful for toggling bits, checking differences, and certain algorithmic problems.

### NOT (~)

NOT reverses each bit.

A 1 becomes 0, and a 0 becomes 1.

NOT depends on the integer representation and bit width. These implementations use a width-limited complement:

    (~A) & mask

For an eight-bit representation:

    A      = 00001101
    NOT A  = 11110010

Result: 242.

### Left shift (<<)

Left shift moves bits towards higher-order positions.

Example:

    00001101 << 2

Result:

    00110100

For unsigned non-negative values, a left shift by S positions is equivalent to multiplication by 2^S when no significant bits are discarded.

The implementation applies a width mask to retain only the selected number of bits.

### Right shift (>>)

Right shift moves bits towards lower-order positions.

Example:

    00001101 >> 2

Result:

    00000011

For non-negative integers, this is equivalent to integer division by 2^S.

## 5. Bit masks

A bit mask is an integer used to select, enable, disable, or modify particular bits.

A width-limited mask is calculated using:

    mask = (1 << width) - 1

For width 8:

    00000001 << 8 = 100000000

Subtracting one:

    11111111

The resulting mask is 255.

Common mask operations:

- Set a bit: `x | (1 << position)`
- Clear a bit: `x & ~(1 << position)`
- Toggle a bit: `x ^ (1 << position)`
- Check a bit: `(x & (1 << position)) != 0`
- Extract lower bits: `x & mask`

## 6. Important bitwise identities

The implementations validate the following identities.

| Identity | Result |
|---|---|
| A & A = A | A |
| A \| A = A | A |
| A ^ A = 0 | 0 |
| A ^ 0 = A | A |
| A & 0 = 0 | 0 |
| A \| 0 = A | A |
| A & ~A = 0 | 0 |
| A \| ~A = mask | All selected bits set |
| A ^ B = B ^ A | Commutativity |
| (A ^ B) ^ C = A ^ (B ^ C) | Associativity |

The complement identities use the selected width rather than an unlimited mathematical complement.

## 7. Additional bit manipulation techniques

### Count set bits

A set bit is a bit whose value is 1.

One efficient technique repeatedly applies:

    n = n & (n - 1)

Each operation removes the lowest set bit.

The number of iterations equals the number of set bits.

### Check whether a number is a power of two

A positive power of two contains exactly one set bit.

The following expression identifies such values:

    n > 0 AND (n & (n - 1)) == 0

Examples:

| Number | Binary | Power of two |
|---|---|---|
| 1 | 00000001 | Yes |
| 2 | 00000010 | Yes |
| 4 | 00000100 | Yes |
| 8 | 00001000 | Yes |
| 10 | 00001010 | No |
| 12 | 00001100 | No |

Zero is not a power of two.

### Isolate the lowest set bit

The expression:

    n & -n

isolates the rightmost set bit.

For example:

    n       = 00001100
    -n      = 11110100
    n & -n  = 00000100

The result is 4.

## 8. Implementation details

### Python

Uses native arbitrary-precision integers, formatted binary strings, `int.bit_count()`, argument parsing, and exception handling.

Execution:

    python bitwise.py

Custom input:

    python bitwise.py 13 7 8 2

### JavaScript

Uses BigInt to perform integer bitwise operations without JavaScript's signed 32-bit bitwise coercion.

Execution:

    node bitwise.js

Custom input:

    node bitwise.js 13 7 8 2

### C++17

Uses `uint64_t` for unsigned bitwise operations and standard C++ input validation.

Execution:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic bitwise.cpp -o bitwise

    ./bitwise

Custom input:

    ./bitwise 13 7 8 2

### Java 17

Uses primitive long values, bitwise operators, `Long.bitCount()`, records, and ordered maps.

Execution:

    javac BitManipulation.java

    java BitManipulation

Custom input:

    java BitManipulation 13 7 8 2

### PostgreSQL

Uses PostgreSQL BIGINT bitwise operators, PL/pgSQL procedural logic, bit-string casting, and JSONB identity results.

Execution:

    psql -U postgres -d your_database -f bitwise.sql

The SQL script includes a transaction and validates input before performing calculations.

## 9. Expected results

For the default inputs:

| Operation | Decimal result | Binary result |
|---|---:|---|
| A | 13 | 00001101 |
| B | 7 | 00000111 |
| AND | 5 | 00000101 |
| OR | 15 | 00001111 |
| XOR | 10 | 00001010 |
| NOT A | 242 | 11110010 |
| NOT B | 248 | 11111000 |
| Left shift A | 52 | 00110100 |
| Right shift A | 3 | 00000011 |
| Mask | 255 | 11111111 |
| Lowest set bit A | 1 | 00000001 |

Set-bit counts:

- A contains 3 set bits.
- B contains 3 set bits.
- A is not a power of two.
- B is not a power of two.

All ten identity checks should pass.

## 10. Complexity analysis

Let W represent the selected bit width and K represent the number of set bits.

| Operation | Time complexity | Auxiliary space |
|---|---|---|
| Binary conversion | O(W) | O(W) |
| AND | O(1) | O(1) |
| OR | O(1) | O(1) |
| XOR | O(1) | O(1) |
| NOT | O(1) | O(1) |
| Left shift | O(1) | O(1) |
| Right shift | O(1) | O(1) |
| Mask creation | O(1) | O(1) |
| Set-bit counting | O(K + 1) | O(1) |
| Power-of-two detection | O(1) | O(1) |
| Lowest set bit | O(1) | O(1) |

For the supported fixed-width integer types, bitwise arithmetic operations execute in constant time.

Python integers use arbitrary-precision arithmetic, so their actual cost depends on the number of machine words required.

## 11. Input validation and security

All implementations enforce:

- Non-negative integer operands.
- Maximum supported operand values.
- Valid bit widths.
- Valid shift amounts.
- Operands fitting within the selected width.
- Rejection of malformed command-line arguments.
- Protection against invalid shift operations.
- Consistent width-limited NOT behavior.

The implementations avoid unrestricted input evaluation and do not execute user-provided expressions.

## 12. Important technical considerations

1. Bitwise NOT behaves differently across programming languages because integer widths and signed representations differ.
2. JavaScript Number bitwise operators normally use signed 32-bit conversion. BigInt is used here to avoid that limitation.
3. C++ unsigned arithmetic is used to avoid signed-overflow problems.
4. Java uses long values and explicitly limits the supported width.
5. PostgreSQL BIGINT provides 64-bit integer operations.
6. The common 53-bit input limit keeps the supported numerical range consistent across all implementations.
7. Left shifts discard bits outside the selected width after masking.
8. Right shifts are applied only to non-negative operands, avoiding differences in negative-number shift behavior.
9. Zero must be handled separately when detecting powers of two.
10. A width-limited NOT operation must use a mask to produce consistent results across languages.

## 13. Learning outcomes

After completing this project, learners should be able to:

- Convert decimal integers into binary.
- Understand the AND, OR, XOR, and NOT operators.
- Perform left and right shifts.
- Create and apply bit masks.
- Set, clear, toggle, and inspect individual bits.
- Count set bits efficiently.
- Detect powers of two.
- Isolate the lowest set bit.
- Apply mathematical identities to programming problems.
- Recognize language-specific bitwise behavior.
- Use bit manipulation in algorithms, optimization, cryptography fundamentals, and systems programming.

## 14. Practical applications

Bit manipulation is useful in:

- Cryptographic algorithms.
- Network protocol implementation.
- Operating systems.
- Hardware programming.
- Permission management.
- Compression algorithms.
- Competitive programming.
- Memory optimization.
- Data structures.
- Embedded systems.

This project provides a foundation for advanced topics such as bitmask dynamic programming, subset enumeration, XOR-based algorithms, and efficient state representation.
