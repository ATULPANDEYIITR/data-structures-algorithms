#!/usr/bin/env python3
"""Day 113: extended Euclid, general modular inverses, and the Chinese Remainder Theorem."""
def extended_gcd(a:int,b:int)->tuple[int,int,int]:
    """Return (g,x,y) such that a*x + b*y = g = gcd(a,b)."""
    old_r,r=abs(a),abs(b);old_s,s=1,0;old_t,t=0,1
    while r:
        q=old_r//r
        old_r,r=r,old_r-q*r
        old_s,s=s,old_s-q*s
        old_t,t=t,old_t-q*t
    return old_r, old_s*(1 if a>=0 else -1), old_t*(1 if b>=0 else -1)

def modular_inverse(a:int,m:int)->int:
    if m<=1: raise ValueError("modulus must exceed one")
    g,x,_=extended_gcd(a,m)
    if g!=1: raise ValueError("inverse exists only when gcd(a, modulus) is one")
    return x%m

def chinese_remainder(residues:list[int],moduli:list[int])->tuple[int,int]:
    """Solve pairwise-coprime congruences; return smallest non-negative x and product."""
    if not residues or len(residues)!=len(moduli): raise ValueError("provide equally sized non-empty lists")
    value,product=0,1
    for residue,modulus in zip(residues,moduli):
        if modulus<=1 or extended_gcd(product,modulus)[0]!=1:
            raise ValueError("moduli must be greater than one and pairwise coprime")
        step=((residue-value)*modular_inverse(product,modulus))%modulus
        value+=product*step
        product*=modulus
        value%=product
    return value,product

def main():
    g,x,y=extended_gcd(30,18)
    solution,modulus=chinese_remainder([2,3,2],[3,5,7])
    print("extended gcd(30,18):",g,"coefficients:",x,y)
    print("inverse of 3 mod 11:",modular_inverse(3,11))
    print("CRT solution:",solution,"modulo",modulus)
    assert 30*x+18*y==g==6 and solution==23 and modulus==105
if __name__=="__main__": main()
