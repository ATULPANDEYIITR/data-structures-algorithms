#!/usr/bin/env python3
"""Day 111: classical and segmented prime sieves plus prime factorization."""
from math import isqrt

def sieve(limit:int)->list[int]:
    if limit<0: raise ValueError("limit must be non-negative")
    prime=bytearray(b"\x01")*(limit+1)
    if limit>=0: prime[0]=0
    if limit>=1: prime[1]=0
    for value in range(2,isqrt(limit)+1):
        if prime[value]: prime[value*value:limit+1:value]=b"\x00"*(((limit-value*value)//value)+1)
    return [i for i,is_prime in enumerate(prime) if is_prime]

def segmented_sieve(left:int,right:int)->list[int]:
    """Return primes in the inclusive interval [left,right]."""
    if left>right or right<2: return []
    if right-left>2_000_000: raise ValueError("segment too large for this demonstration")
    left=max(left,2)
    base=sieve(isqrt(right))
    marked=bytearray(b"\x01")*(right-left+1)
    for prime in base:
        start=max(prime*prime,((left+prime-1)//prime)*prime)
        for multiple in range(start,right+1,prime): marked[multiple-left]=0
    return [left+i for i,ok in enumerate(marked) if ok]

def prime_factorization(number:int)->dict[int,int]:
    if number<1: raise ValueError("factorization requires a positive integer")
    factors={}
    divisor=2
    while divisor*divisor<=number:
        while number%divisor==0:
            factors[divisor]=factors.get(divisor,0)+1
            number//=divisor
        divisor=3 if divisor==2 else divisor+2
    if number>1: factors[number]=factors.get(number,0)+1
    return factors

def main():
    print("primes through 50:",sieve(50))
    print("primes from 90 through 120:",segmented_sieve(90,120))
    print("prime factorization of 756:",prime_factorization(756))
    assert sieve(10)==[2,3,5,7]
    assert segmented_sieve(90,100)==[97]
    assert prime_factorization(756)=={2:2,3:3,7:1}
if __name__=="__main__": main()
