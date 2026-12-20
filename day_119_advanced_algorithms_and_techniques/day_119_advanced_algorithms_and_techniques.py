#!/usr/bin/env python3
"""Day 119: meet-in-the-middle, Mo's algorithm, sqrt decomposition, and 2-approximation."""
from bisect import bisect_left
from math import ceil
import random

def subset_sum_exists(values:list[int],target:int)->bool:
    """Meet-in-the-middle: O(2^(n/2) log 2^(n/2)) time for n around 40."""
    if len(values)>40: raise ValueError("meet-in-the-middle example is limited to 40 values")
    middle=len(values)//2
    def sums(part):
        result=[0]
        for value in part: result += [old+value for old in result]
        return result
    left=sums(values[:middle]);right=sorted(sums(values[middle:]))
    return any(bisect_left(right,target-a)<len(right) and right[bisect_left(right,target-a)]==target-a for a in left)

def mo_distinct_counts(values:list[int],queries:list[tuple[int,int]])->list[int]:
    """Offline range-distinct queries, with each interval inclusive and zero-based."""
    n=len(values);block=max(1,int(n**0.5))
    ordered=sorted(enumerate(queries),key=lambda item:(item[1][0]//block,item[1][1] if (item[1][0]//block)%2==0 else -item[1][1]))
    frequency={};distinct=0;left=0;right=-1;answer=[0]*len(queries)
    def add(pos):
        nonlocal distinct
        value=values[pos];frequency[value]=frequency.get(value,0)+1
        if frequency[value]==1:distinct+=1
    def remove(pos):
        nonlocal distinct
        value=values[pos];frequency[value]-=1
        if frequency[value]==0:distinct-=1
    for index,(ql,qr) in ordered:
        if ql<0 or qr>=n or ql>qr:raise IndexError("invalid query interval")
        while left>ql:left-=1;add(left)
        while right<qr:right+=1;add(right)
        while left<ql:remove(left);left+=1
        while right>qr:remove(right);right-=1
        answer[index]=distinct
    return answer

class SqrtRangeSum:
    def __init__(self,values):
        if not values:raise ValueError("values cannot be empty")
        self.values=list(values);self.size=max(1,int(len(values)**0.5)+1)
        self.blocks=[0]*ceil(len(values)/self.size)
        for i,value in enumerate(values):self.blocks[i//self.size]+=value
    def update(self,index,value):
        if not 0<=index<len(self.values):raise IndexError("index outside array")
        block=index//self.size;self.blocks[block]+=value-self.values[index];self.values[index]=value
    def query(self,left,right):
        if left<0 or right>=len(self.values) or left>right:raise IndexError("invalid range")
        total=0
        while left<=right and left%self.size:total+=self.values[left];left+=1
        while left+self.size-1<=right:total+=self.blocks[left//self.size];left+=self.size
        while left<=right:total+=self.values[left];left+=1
        return total

def approximate_vertex_cover(edges:list[tuple[int,int]])->set[int]:
    """Greedy 2-approximation: choose both endpoints of every uncovered edge."""
    cover=set();remaining=list(edges)
    for u,v in remaining:
        if u not in cover and v not in cover:cover.update((u,v))
    return cover

def randomized_quicksort(values:list[int],seed:int=42)->list[int]:
    data=list(values);rng=random.Random(seed)
    def sort(left,right):
        if left>=right:return
        pivot=data[rng.randint(left,right)];i,j=left,right
        while i<=j:
            while data[i]<pivot:i+=1
            while data[j]>pivot:j-=1
            if i<=j:data[i],data[j]=data[j],data[i];i+=1;j-=1
        if left<j:sort(left,j)
        if i<right:sort(i,right)
    sort(0,len(data)-1);return data

def main():
    values=[3,34,4,12,5,2]
    print("subset sum 9 exists:",subset_sum_exists(values,9))
    data=[1,2,1,3,2,2,1]
    print("Mo distinct answers:",mo_distinct_counts(data,[(0,3),(1,5),(2,6)]))
    sqrt=SqrtRangeSum([2,1,5,3,4,7])
    print("sqrt range sum [1,4]:",sqrt.query(1,4))
    sqrt.update(2,10);print("after point update:",sqrt.query(1,4))
    edges=[(1,2),(2,3),(3,4),(4,1)]
    print("approximate vertex cover:",sorted(approximate_vertex_cover(edges)))
    print("randomized quicksort:",randomized_quicksort([8,3,7,4,9,2]))
    assert subset_sum_exists(values,9) and not subset_sum_exists(values,100)
    assert mo_distinct_counts(data,[(0,3),(1,5),(2,6)])==[3,3,3]
if __name__=="__main__":main()
