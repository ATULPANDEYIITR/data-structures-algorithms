# Bit Manipulation Problems

## 1. Project overview
This day turns individual bitwise operators into reusable problem-solving patterns. The five implementations cover XOR cancellation, counting set bits, subset enumeration, and setting, clearing, toggling, or testing a bit.

## 2. Problems covered
- Find one value that appears once when every other value appears twice.
- Find two distinct values that appear once when all remaining values appear twice.
- Count set bits efficiently.
- Enumerate subsets using integer masks.
- Update or inspect a selected bit.

## 3. XOR cancellation
XOR has the identities x XOR 0 = x and x XOR x = 0. It is also commutative and associative. Therefore, when every repeated value occurs exactly twice, its two copies cancel. XOR of the entire collection leaves the unique value.

For two unique values, XOR of the array equals the XOR of those two values. A set bit in that result identifies a position where the two values differ. The lowest set bit, calculated as combined XOR AND negative combined XOR, partitions the input into two groups. Paired values remain in the same group and cancel, leaving one unique value in each group.

This solution assumes the frequency pattern stated in the problem. It is not a general replacement for a frequency map.

## 4. Counting set bits
The expression n AND (n - 1) clears the lowest set bit. Repeating it until n is zero counts the number of ones. If the original value has k set bits, the loop takes O(k) time and O(1) extra space.

## 5. Subset enumeration
A collection of n elements has 2^n subsets. Each integer mask in the range 0 through 2^n - 1 represents one subset. Bit i decides whether input element i is included. The empty subset corresponds to mask zero.

The programs enforce a maximum of 20 elements. This is a practical guard because the result itself grows exponentially; larger inputs should be handled with a generator or a different algorithm.

## 6. Bit update formulas
For a zero-based position p, define bit = 1 shifted left by p.
- Set: x OR bit
- Clear: x AND NOT bit
- Toggle: x XOR bit
- Test: x AND bit is non-zero

Validate the position before shifting. Integer width and signedness differ between programming languages.

## 7. Language-specific considerations
Python provides arbitrary-precision integers. JavaScript uses BigInt because Number bitwise operators coerce values to signed 32-bit integers. C++ uses unsigned 64-bit values. Java uses long and restricts example positions to its supported non-negative range. PostgreSQL uses BIGINT bitwise operators and # for XOR.

## 8. Execution
| Language | Command |
|---|---|
| Python | python day_108_bit_manipulation_problems.py |
| JavaScript | node day_108_bit_manipulation_problems.js |
| C++17 | g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_108_bit_manipulation_problems.cpp -o day108 && ./day108 |
| Java 17 | javac day_108_bit_manipulation_problems.java && java Day108BitManipulationProblems |
| PostgreSQL | psql -d your_database -f day_108_bit_manipulation_problems.sql |

## 9. Expected checks
The single-number example returns 4. The two-unique example returns 7 and 9. The integer 29 has four set bits. Three input values produce eight subsets. Setting bit 3 in 5 produces 13; toggling bit 0 in 5 produces 4.

## 10. Complexity
| Operation | Time | Extra space |
|---|---:|---:|
| One unique value | O(n) | O(1) |
| Two unique values | O(n) | O(1) |
| Set-bit counting | O(k) | O(1) |
| Subset enumeration | O(n * 2^n) | O(n * 2^n), including output |
| Bit update or test | O(1) | O(1) |

## 11. Validation and edge cases
Test zero, one, duplicates, two different unique values, and values near the supported integer limit. The two-unique-values algorithm rejects a combined XOR of zero because it cannot distinguish two different answers in that case. Avoid invalid shift positions and negative inputs when the problem definition is non-negative.

## 12. Learning outcomes
You should be able to use XOR as a cancellation operation, isolate a distinguishing bit, count set bits, encode subsets as integer states, and use masks for constant-time bit updates.
