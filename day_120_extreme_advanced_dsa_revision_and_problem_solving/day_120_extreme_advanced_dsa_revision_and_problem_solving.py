#!/usr/bin/env python3
"""Day 120: mixed DSA revision - binary search, Dijkstra, knapsack, and LIS."""
from heapq import heappush,heappop
from bisect import bisect_left

def lower_bound(values:list[int],target:int)->int:
    """First index whose value is >= target, or len(values) if absent."""
    left,right=0,len(values)
    while left<right:
        mid=(left+right)//2
        if values[mid]<target:left=mid+1
        else:right=mid
    return left

def dijkstra(graph:list[list[tuple[int,int]]],source:int)->list[float]:
    """Shortest distances for a graph with non-negative edge weights."""
    n=len(graph)
    if not 0<=source<n:raise IndexError("source outside graph")
    for edges in graph:
        for neighbor,weight in edges:
            if not 0<=neighbor<n or weight<0:raise ValueError("invalid edge or negative weight")
    distance=[float("inf")]*n;distance[source]=0
    heap=[(0,source)]
    while heap:
        current,node=heappop(heap)
        if current!=distance[node]:continue
        for neighbor,weight in graph[node]:
            candidate=current+weight
            if candidate<distance[neighbor]:
                distance[neighbor]=candidate;heappush(heap,(candidate,neighbor))
    return distance

def knapsack_01(weights:list[int],values:list[int],capacity:int)->int:
    """One-dimensional 0/1 knapsack; descend capacity to avoid reusing an item."""
    if len(weights)!=len(values) or capacity<0 or any(w<0 for w in weights):raise ValueError("invalid knapsack input")
    dp=[0]*(capacity+1)
    for weight,value in zip(weights,values):
        for room in range(capacity,weight-1,-1):
            dp[room]=max(dp[room],dp[room-weight]+value)
    return dp[capacity]

def lis_length(values:list[int])->int:
    """Strictly increasing LIS in O(n log n), using patience-sorting tails."""
    tails=[]
    for value in values:
        position=bisect_left(tails,value)
        if position==len(tails):tails.append(value)
        else:tails[position]=value
    return len(tails)

def main():
    print("lower_bound([1,3,3,5,8],3):",lower_bound([1,3,3,5,8],3))
    graph=[[(1,4),(2,1)],[(3,1),(4,7)],[(1,2),(3,5)],[(4,3)],[]]
    print("Dijkstra from vertex 0:",dijkstra(graph,0))
    print("0/1 knapsack optimum:",knapsack_01([2,3,4,5],[3,4,5,6],5))
    print("LIS length:",lis_length([10,9,2,5,3,7,101,18]))
    assert lower_bound([1,3,3,5,8],3)==1
    assert dijkstra(graph,0)==[0,3,1,4,7]
    assert knapsack_01([2,3,4,5],[3,4,5,6],5)==7
    assert lis_length([10,9,2,5,3,7,101,18])==4
if __name__=="__main__":main()
