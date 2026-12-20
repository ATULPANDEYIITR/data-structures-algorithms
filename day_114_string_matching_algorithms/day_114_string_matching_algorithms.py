#!/usr/bin/env python3
"""Day 114: naive matching and Rabin-Karp rolling-hash search."""
def naive_search(text:str,pattern:str)->list[int]:
    if pattern=="": return list(range(len(text)+1))
    return [i for i in range(len(text)-len(pattern)+1) if text[i:i+len(pattern)]==pattern]

def rabin_karp(text:str,pattern:str,base:int=256,modulus:int=1_000_000_007)->list[int]:
    """Rolling hash is a filter; exact substring comparison handles collisions."""
    n,m=len(text),len(pattern)
    if m==0:return list(range(n+1))
    if m>n:return []
    high=pow(base,m-1,modulus)
    pattern_hash=text_hash=0
    for i in range(m):
        pattern_hash=(pattern_hash*base+ord(pattern[i]))%modulus
        text_hash=(text_hash*base+ord(text[i]))%modulus
    matches=[]
    for start in range(n-m+1):
        if pattern_hash==text_hash and text[start:start+m]==pattern: matches.append(start)
        if start<n-m:
            outgoing=ord(text[start])*high%modulus
            text_hash=(base*(text_hash-outgoing)+ord(text[start+m]))%modulus
    return matches

def main():
    text="abracadabra";pattern="abra"
    print("naive matches:",naive_search(text,pattern))
    print("Rabin-Karp matches:",rabin_karp(text,pattern))
    assert naive_search(text,pattern)==[0,7]
    assert rabin_karp(text,pattern)==[0,7]
if __name__=="__main__": main()
