# Number Theory for Algorithms

## 1. Project overview
Number theory provides exact arithmetic tools used by hashing, cryptography, combinatorics, modular dynamic programming, and competitive programming. This project implements the Euclidean algorithm, least common multiple, divisibility checks, and modular exponentiation.

## 2. Greatest common divisor
The greatest common divisor (GCD) is the largest positive integer that divides both operands. The Euclidean identity is gcd(a,b) = gcd(b, a mod b). Replacing the pair with (b, a mod b) reduces the second operand until it becomes zero. The remaining first operand is the GCD. The algorithm takes O(log(min(a,b))) time and O(1) auxiliary space.

## 3. Least common multiple
The LCM is the smallest positive integer divisible by both operands. The identity is lcm(a,b) = |a / gcd(a,b) * b|. Dividing before multiplying reduces intermediate growth. If either operand is zero, the LCM is zero. Fixed-width implementations should check for overflow.

## 4. Divisibility
An integer a is divisible by a non-zero integer b when a modulo b equals zero. A zero divisor is invalid and is rejected explicitly.

## 5. Modular arithmetic
A congruence a equivalent to b modulo m means both values have the same remainder when divided by positive m. Modular arithmetic keeps intermediate values bounded and is widely used when exact answers grow too large for machine integers.

## 6. Binary modular exponentiation
To calculate a^e modulo m, repeatedly inspect the lowest bit of exponent e. Multiply the answer by the current base when that bit is one, square the base modulo m, and shift the exponent right. This requires O(log e) modular multiplications instead of O(e). The modulus must be positive and the exponent must be non-negative.

## 7. Expected examples
gcd(84, 30) = 6; lcm(21, 6) = 42; 144 is divisible by 12; and 2^10 modulo 1000 = 24.

## 8. Execution
| Language | Command |
|---|---|
| Python | python day_110_number_theory_for_algorithms.py |
| JavaScript | node day_110_number_theory_for_algorithms.js |
| C++17 | g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_110_number_theory_for_algorithms.cpp -o day110 && ./day110 |
| Java 17 | javac day_110_number_theory_for_algorithms.java && java Day110NumberTheoryForAlgorithms |
| PostgreSQL | psql -d your_database -f day_110_number_theory_for_algorithms.sql |

## 9. Complexity
| Algorithm | Time | Extra space |
|---|---:|---:|
| Euclidean GCD | O(log min(a,b)) | O(1) |
| LCM after GCD | O(log min(a,b)) | O(1) |
| Divisibility check | O(1) | O(1) |
| Modular exponentiation | O(log e) | O(1) |

## 10. Implementation considerations
Python integers grow as needed. JavaScript uses BigInt to avoid precision loss. C++ uses a wide intermediate for modular products. Java long multiplication can overflow for large moduli; this example is intended for values whose products fit in long, and BigInteger or a safe multiplication routine is needed for larger inputs. PostgreSQL uses NUMERIC for modular products.

## 11. Validation and edge cases
Test zero operands, equal values, negative inputs to GCD and LCM, a zero divisor, modulus one, exponent zero, and a base larger than the modulus. Avoid taking the absolute value of the minimum signed integer in fixed-width languages without a safe strategy.

## 12. Learning outcomes
You should be able to derive the Euclidean recurrence, calculate LCM without unnecessary intermediate growth, test divisibility safely, and implement modular exponentiation by repeated squaring.
