#!/usr/bin/env python3
"""Day 112: modular powers, Fermat inverses, Euler's theorem, and combinations."""
def mod_power(base:int,exponent:int,modulus:int)->int:
    if exponent<0 or modulus<=0: raise ValueError("invalid exponent or modulus")
    result=1%modulus;base%=modulus
    while exponent:
        if exponent&1: result=result*base%modulus
        base=base*base%modulus;exponent>>=1
    return result

def inverse_prime(value:int,prime:int)->int:
    """Fermat: a^(-1) = a^(p-2) mod p; requires p prime and a not 0 mod p."""
    if prime<2 or value%prime==0: raise ValueError("inverse does not exist under these inputs")
    return mod_power(value,prime-2,prime)

def euler_phi(number:int)->int:
    if number<1: raise ValueError("phi is defined here for positive integers")
    result=number;factor=2;remaining=number
    while factor*factor<=remaining:
        if remaining%factor==0:
            while remaining%factor==0: remaining//=factor
            result-=result//factor
        factor=3 if factor==2 else factor+2
    if remaining>1: result-=result//remaining
    return result

def combination_mod_prime(n:int,r:int,prime:int)->int:
    if n<0 or r<0 or r>n or n>=prime: raise ValueError("require 0 <= r <= n < prime")
    r=min(r,n-r);numerator=denominator=1
    for i in range(1,r+1):
        numerator=numerator*(n-r+i)%prime
        denominator=denominator*i%prime
    return numerator*inverse_prime(denominator,prime)%prime

def main():
    p=1_000_000_007
    print("5^117 mod p:",mod_power(5,117,p))
    print("inverse of 3 mod p:",inverse_prime(3,p))
    print("phi(36):",euler_phi(36))
    print("C(10,3) mod p:",combination_mod_prime(10,3,p))
    assert mod_power(2,10,1000)==24 and (3*inverse_prime(3,p))%p==1
    assert euler_phi(36)==12 and combination_mod_prime(10,3,p)==120
if __name__=="__main__": main()
