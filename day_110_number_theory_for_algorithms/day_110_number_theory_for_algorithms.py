#!/usr/bin/env python3
"""Day 110: Euclidean GCD, LCM, divisibility, and modular exponentiation."""
def gcd(a:int,b:int)->int:
    a,b=abs(a),abs(b)
    while b: a,b=b,a%b
    return a

def lcm(a:int,b:int)->int:
    return 0 if a==0 or b==0 else abs((a//gcd(a,b))*b)

def is_divisible(value:int,divisor:int)->bool:
    if divisor==0: raise ZeroDivisionError("divisor cannot be zero")
    return value%divisor==0

def modular_power(base:int,exponent:int,modulus:int)->int:
    if exponent<0 or modulus<=0: raise ValueError("exponent must be non-negative and modulus positive")
    result=1%modulus; base%=modulus
    while exponent:
        if exponent&1: result=result*base%modulus
        base=base*base%modulus; exponent>>=1
    return result

def main():
    print("gcd(84,30):",gcd(84,30))
    print("lcm(21,6):",lcm(21,6))
    print("144 divisible by 12:",is_divisible(144,12))
    print("7^128 mod 1000000007:",modular_power(7,128,1_000_000_007))
    assert gcd(84,30)==6 and lcm(21,6)==42 and modular_power(2,10,1000)==24
if __name__=="__main__": main()
