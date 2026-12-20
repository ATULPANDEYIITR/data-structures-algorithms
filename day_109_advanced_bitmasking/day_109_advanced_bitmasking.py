#!/usr/bin/env python3
"""Day 109: Held-Karp bitmask DP for a small travelling-salesperson problem."""
from math import inf

def minimum_tour(cost: list[list[int]]) -> tuple[int,list[int]]:
    n=len(cost)
    if n<2 or n>15 or any(len(row)!=n for row in cost):
        raise ValueError("cost matrix must be square with 2..15 vertices")
    if any(cost[i][j]<0 for i in range(n) for j in range(n) if i!=j):
        raise ValueError("edge costs must be non-negative")
    states=1<<n
    dp=[[inf]*n for _ in range(states)]
    parent=[[-1]*n for _ in range(states)]
    dp[1][0]=0
    for mask in range(states):
        if not mask&1: continue
        for last in range(n):
            if dp[mask][last]==inf: continue
            for nxt in range(1,n):
                bit=1<<nxt
                if mask&bit: continue
                new_mask=mask|bit
                candidate=dp[mask][last]+cost[last][nxt]
                if candidate<dp[new_mask][nxt]:
                    dp[new_mask][nxt]=candidate
                    parent[new_mask][nxt]=last
    full=states-1
    last=min(range(1,n),key=lambda v:dp[full][v]+cost[v][0])
    best=dp[full][last]+cost[last][0]
    if dp[full][last]==inf: raise ValueError("no Hamiltonian tour exists")
    route=[last]; mask=full
    while last!=0:
        previous=parent[mask][last]
        mask^=1<<last
        last=previous
        route.append(last)
    route.reverse(); route.append(0)
    return int(best),route

def proper_submasks(mask:int):
    sub=(mask-1)&mask
    while sub:
        yield sub
        sub=(sub-1)&mask

def main():
    matrix=[[0,10,15,20],[10,0,35,25],[15,35,0,30],[20,25,30,0]]
    cost,route=minimum_tour(matrix)
    print("minimum tour cost:",cost,"route:",route)
    print("proper submasks of 14:",list(proper_submasks(14)))
    assert cost==80 and route[0]==route[-1]==0
if __name__=="__main__": main()
