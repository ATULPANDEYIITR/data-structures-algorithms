# Prime Algorithms

## 1. Project overview
Prime numbers are the building blocks of integer factorization and appear in hashing, cryptography, modular arithmetic, and algorithm design. This day implements the Sieve of Eratosthenes, a segmented sieve for a bounded interval, and trial-division prime factorization.

## 2. Sieve of Eratosthenes
Create a Boolean table indicating whether each integer is prime. Start at 2. When p is still marked prime, mark its multiples as composite. Begin at p squared because smaller multiples have already been marked by smaller prime factors. Continue while p squared does not exceed the limit.

The sieve takes O(n log log n) time and O(n) memory. It is effective when all primes up to a moderate upper bound are needed.

## 3. Segmented sieve
A segmented sieve finds primes in an interval [L,R] without allocating a Boolean array from zero through R. First generate base primes through floor(sqrt(R)). Create a small Boolean array for the requested segment. For each base prime p, mark multiples beginning at max(p squared, the first multiple of p that is at least L).

This method uses O(R-L+1) segment memory plus the base-prime list. It is suitable for intervals far above zero when the interval width is manageable. The examples impose a segment-size guard to control memory.

## 4. Prime factorization
Trial division tests the factor 2 and then odd candidate divisors. Whenever a divisor divides the remaining number, record its exponent and divide it out repeatedly. When the loop ends, any remaining value greater than one is prime and is the final factor.

The worst-case running time is O(sqrt(n)); repeated division avoids testing a prime factor more than necessary.

## 5. Expected examples
The primes through 10 are 2, 3, 5, and 7. The only prime in the interval 90 through 100 is 97. The factorization of 756 is 2^2 * 3^3 * 7.

## 6. Execution
| Language | Command |
|---|---|
| Python | python day_111_prime_algorithms.py |
| JavaScript | node day_111_prime_algorithms.js |
| C++17 | g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_111_prime_algorithms.cpp -o day111 && ./day111 |
| Java 17 | javac day_111_prime_algorithms.java && java Day111PrimeAlgorithms |
| PostgreSQL | psql -d your_database -f day_111_prime_algorithms.sql |

## 7. Complexity
| Algorithm | Time | Extra space |
|---|---:|---:|
| Sieve | O(n log log n) | O(n) |
| Segmented sieve | O((R-L+1) log log R) plus base sieve | O(R-L+1) |
| Trial factorization | O(sqrt(n)) | O(number of distinct factors) |

## 8. Correctness notes
The sieve marks composites only from p squared; every smaller multiple has a smaller prime divisor. The segmented sieve starts at the larger of p squared and the first multiple in the segment so that p itself is never marked composite. Factorization divides out a factor fully before advancing, leaving a final prime remainder when one exists.

## 9. Edge cases and safety
The algorithms handle limits below 2, intervals below 2, reversed intervals, and the number 1. Factorization of zero is undefined and is rejected. For very large intervals, use a streamed segmented sieve rather than allocating an oversized array. Fixed-width languages should protect multiplication in p*p and d*d from overflow when supporting near-limit values.

## 10. Learning outcomes
You should be able to generate primes efficiently, select between a global and segmented sieve, derive the first composite multiple inside an interval, and decompose a positive integer into prime powers.
