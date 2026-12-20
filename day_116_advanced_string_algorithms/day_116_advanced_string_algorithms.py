#!/usr/bin/env python3
"""Day 116: Z algorithm, suffix array by rank doubling, and Kasai LCP."""
def z_algorithm(text:str)->list[int]:
    n=len(text)
    if not n:return []
    z=[0]*n;left=right=0
    for i in range(1,n):
        if i<=right:z[i]=min(right-i+1,z[i-left])
        while i+z[i]<n and text[z[i]]==text[i+z[i]]:z[i]+=1
        if i+z[i]-1>right:left,right=i,i+z[i]-1
    z[0]=n
    return z

def suffix_array(text:str)->list[int]:
    """Prefix-doubling suffix array; O(n log^2 n) with comparison sorting."""
    n=len(text);sa=list(range(n));rank=[ord(c) for c in text];length=1
    while length<n:
        sa.sort(key=lambda i:(rank[i],rank[i+length] if i+length<n else -1))
        new_rank=[0]*n
        for j in range(1,n):
            prev,cur=sa[j-1],sa[j]
            old=(rank[prev],rank[prev+length] if prev+length<n else -1)
            now=(rank[cur],rank[cur+length] if cur+length<n else -1)
            new_rank[cur]=new_rank[prev]+(old!=now)
        rank=new_rank
        if rank[sa[-1]]==n-1:break
        length*=2
    return sa

def lcp_array(text:str,sa:list[int])->list[int]:
    n=len(text);rank=[0]*n
    for i,pos in enumerate(sa):rank[pos]=i
    lcp=[0]*n;matched=0
    for i in range(n):
        order=rank[i]
        if order==0:continue
        j=sa[order-1]
        while i+matched<n and j+matched<n and text[i+matched]==text[j+matched]:matched+=1
        lcp[order]=matched
        if matched:matched-=1
    return lcp

def longest_repeated_substring(text:str)->str:
    if not text:return ""
    sa=suffix_array(text);lcp=lcp_array(text,sa);best=max(range(len(text)),key=lambda i:lcp[i])
    return text[sa[best]:sa[best]+lcp[best]]

def main():
    text="banana"
    sa=suffix_array(text)
    print("Z array for abacaba:",z_algorithm("abacaba"))
    print("suffix array for banana:",sa)
    print("LCP array:",lcp_array(text,sa))
    print("longest repeated substring:",longest_repeated_substring(text))
    assert longest_repeated_substring(text)=="ana"
if __name__=="__main__":main()
