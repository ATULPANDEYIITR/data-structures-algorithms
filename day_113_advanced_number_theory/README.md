# Advanced Number Theory

## 1. Project overview
This day extends basic GCD into the Extended Euclidean Algorithm, modular inverses for composite moduli, and the Chinese Remainder Theorem (CRT). These tools appear in congruence systems, cryptographic protocols, modular scheduling, and competitive-programming mathematics.

## 2. Extended Euclidean Algorithm
The ordinary Euclidean algorithm calculates gcd(a,b). The extended version also finds integers x and y such that a*x + b*y = gcd(a,b). It maintains remainders and two coefficient sequences. Each division step updates all three pairs using the same quotient.

The coefficients are called Bezout coefficients. The implementation handles negative input signs by restoring the appropriate coefficient sign after the non-negative Euclidean calculation.

## 3. Modular inverse for a general modulus
A modular inverse of a modulo m exists exactly when gcd(a,m)=1. If extended Euclid returns coefficients satisfying a*x + m*y = 1, then x is the inverse of a modulo m. Normalize x into the range zero through m-1.

Unlike the Fermat method, this method does not require a prime modulus. It requires coprimality.

## 4. Chinese Remainder Theorem
For pairwise-coprime moduli m1,...,mk, the CRT guarantees one solution modulo their product. This implementation combines congruences incrementally.

Assume the current combined result is x modulo M. To incorporate x = r modulo m, find t such that x + M*t is congruent to r modulo m. Therefore t is congruent to (r-x) multiplied by inverse(M) modulo m. Update the result and multiply the accumulated modulus by m.

The algorithm rejects non-coprime moduli. Generalized CRT can support compatible non-coprime moduli, but it needs a different merge condition and is not silently substituted here.

## 5. Worked example
The system x=2 modulo 3, x=3 modulo 5, and x=2 modulo 7 has solution x=23 modulo 105. Check each remainder directly: 23 leaves remainders 2, 3, and 2.

## 6. Execution
| Language | Command |
|---|---|
| Python | python day_113_advanced_number_theory.py |
| JavaScript | node day_113_advanced_number_theory.js |
| C++17 | g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_113_advanced_number_theory.cpp -o day113 && ./day113 |
| Java 17 | javac day_113_advanced_number_theory.java && java Day113AdvancedNumberTheory |
| PostgreSQL | psql -d your_database -f day_113_advanced_number_theory.sql |

## 7. Complexity
| Algorithm | Time | Extra space |
|---|---:|---:|
| Extended Euclid | O(log(min(|a|,|b|))) | O(1) iterative |
| Modular inverse | O(log m) | O(1) |
| Incremental CRT | O(k log M) arithmetic steps | O(1) working state |

## 8. Implementation notes
Python and JavaScript BigInt preserve large integer arithmetic. C++ uses a 128-bit intermediate for one modular product but the final accumulated CRT product must still fit in the selected integer type. Java uses exact arithmetic helpers so overflow is reported. PostgreSQL uses NUMERIC for the accumulated result.

## 9. Validation and edge cases
A modulus must exceed one. An inverse must be rejected when gcd(a,m) is not one. CRT inputs must have equal non-empty lengths, every modulus must exceed one, and the chosen moduli must be pairwise coprime. Also test negative residues and normalize them to the standard non-negative range in production implementations.

## 10. Learning outcomes
You should be able to derive Bezout coefficients, compute inverses without assuming a prime modulus, merge congruences incrementally, and verify a CRT result by evaluating each original congruence.
