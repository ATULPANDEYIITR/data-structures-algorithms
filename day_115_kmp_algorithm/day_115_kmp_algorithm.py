#!/usr/bin/env python3
"""Day 115: Knuth-Morris-Pratt string matching."""
def prefix_function(pattern:str)->list[int]:
    """lps[i] is the longest proper prefix that is also a suffix of pattern[:i+1]."""
    lps=[0]*len(pattern);matched=0
    for i in range(1,len(pattern)):
        while matched and pattern[i]!=pattern[matched]: matched=lps[matched-1]
        if pattern[i]==pattern[matched]: matched+=1
        lps[i]=matched
    return lps

def kmp_search(text:str,pattern:str)->list[int]:
    if pattern=="":return list(range(len(text)+1))
    lps=prefix_function(pattern);matches=[];i=j=0
    while i<len(text):
        if text[i]==pattern[j]: i+=1;j+=1
        if j==len(pattern):
            matches.append(i-j)
            j=lps[j-1]  # keep possible overlapping matches
        elif i<len(text) and text[i]!=pattern[j]:
            if j: j=lps[j-1]
            else: i+=1
    return matches

def main():
    text="ABABDABACDABABCABAB";pattern="ABABCABAB"
    print("LPS:",prefix_function(pattern))
    print("matches:",kmp_search(text,pattern))
    assert kmp_search(text,pattern)==[10]
    assert kmp_search("aaaaa","aaa")==[0,1,2]
if __name__=="__main__":main()
