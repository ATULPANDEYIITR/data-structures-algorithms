# Modular Arithmetic

## 1. Project overview
This day studies modular exponentiation, modular inverses, Fermat's little theorem, Euler's totient function, and binomial coefficients modulo a prime. These techniques are common in counting problems where exact integer answers become very large.

## 2. Modular exponentiation
For positive modulus m, the program returns the least non-negative residue of a^e. Binary exponentiation processes the exponent from its least significant bit. When a bit is set, the current base contributes to the result. Every iteration squares the base modulo m and halves the exponent. The number of iterations is logarithmic in e.

## 3. Modular inverse
An inverse of a modulo m is a value x satisfying a*x equivalent to 1 modulo m. An inverse exists exactly when gcd(a,m)=1. When m is prime and a is not divisible by m, Fermat's little theorem gives a inverse equivalent to a^(m-2) modulo m.

The Fermat formula depends on the primality of m. It must not be applied blindly to a composite modulus.

## 4. Euler's theorem and totient
Euler's totient phi(n) counts the positive integers up to n that are relatively prime to n. If gcd(a,n)=1, Euler's theorem states a^phi(n) equivalent to 1 modulo n. For prime p, phi(p)=p-1, giving Fermat's theorem as a special case.

The implementation of phi removes each distinct prime factor q and applies result = result - result/q.

## 5. Binomial coefficient modulo a prime
The binomial coefficient C(n,r) equals n! divided by r!(n-r)!. Under a prime modulus p with n < p, every denominator factor is invertible modulo p. The code multiplies numerator factors and denominator factors modulo p, then multiplies by the Fermat inverse of the denominator. It uses r = min(r,n-r) to reduce the loop.

For many queries, precomputed factorial and inverse-factorial arrays are faster. When n is at least p, Lucas's theorem or another method is required.

## 6. Example results
With p = 1,000,000,007, the inverse of 3 multiplied by 3 has remainder 1. Euler phi(36) is 12. C(10,3) is 120.

## 7. Execution
| Language | Command |
|---|---|
| Python | python day_112_modular_arithmetic.py |
| JavaScript | node day_112_modular_arithmetic.js |
| C++17 | g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_112_modular_arithmetic.cpp -o day112 && ./day112 |
| Java 17 | javac day_112_modular_arithmetic.java && java Day112ModularArithmetic |
| PostgreSQL | psql -d your_database -f day_112_modular_arithmetic.sql |

## 8. Complexity
| Algorithm | Time | Extra space |
|---|---:|---:|
| Modular exponentiation | O(log e) | O(1) |
| Prime modular inverse | O(log p) | O(1) |
| Euler totient by trial factors | O(sqrt(n)) | O(1) |
| One binomial query | O(min(r,n-r) + log p) | O(1) |

## 9. Implementation notes
JavaScript uses BigInt, C++ uses a 128-bit intermediate for modular products, and PostgreSQL uses NUMERIC. The Java long example is safe for the displayed modulus because products of residues below 1,000,000,007 fit in signed long. Use a safe multiplication routine for larger moduli.

## 10. Validation and edge cases
Reject non-positive moduli, negative exponents, values with no modular inverse, non-prime moduli passed to Fermat routines, and combinations where n is not below p. Test exponent zero, modulus one, and r equal to zero or n.

## 11. Learning outcomes
You should be able to implement modular exponentiation, explain when an inverse exists, apply Fermat and Euler theorems under their conditions, compute phi(n), and calculate small binomial coefficients modulo a prime.
