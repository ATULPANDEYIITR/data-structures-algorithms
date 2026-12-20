#!/usr/bin/env python3
"""Day 118: Fenwick trees, range-add/range-sum queries, and coordinate compression."""
class Fenwick:
    def __init__(self,n:int):
        if n<1: raise ValueError("Fenwick size must be positive")
        self.n=n;self.bit=[0]*(n+1)
    def add(self,index:int,delta:int):
        if not 1<=index<=self.n: raise IndexError("Fenwick indices are one-based")
        while index<=self.n:
            self.bit[index]+=delta
            index+=index&-index
    def prefix_sum(self,index:int)->int:
        if not 0<=index<=self.n: raise IndexError("prefix endpoint outside tree")
        result=0
        while index:
            result+=self.bit[index];index-=index&-index
        return result
    def range_sum(self,left:int,right:int)->int:
        if left<1 or right>self.n or left>right: raise IndexError("invalid inclusive range")
        return self.prefix_sum(right)-self.prefix_sum(left-1)

class RangeFenwick:
    """Two Fenwick arrays support range addition and range-sum queries."""
    def __init__(self,n:int):
        self.n=n;self.first=Fenwick(n);self.second=Fenwick(n)
    def _add(self,index,delta):
        if index<=self.n:
            self.first.add(index,delta)
            self.second.add(index,delta*(index-1))
    def add_range(self,left,right,delta):
        if left<1 or right>self.n or left>right: raise IndexError("invalid inclusive range")
        self._add(left,delta)
        if right+1<=self.n:
            self.first.add(right+1,-delta)
            self.second.add(right+1,-delta*right)
    def prefix_sum(self,index):
        if not 0<=index<=self.n: raise IndexError("prefix endpoint outside tree")
        return self.first.prefix_sum(index)*index-self.second.prefix_sum(index)
    def range_sum(self,left,right):
        if left<1 or right>self.n or left>right: raise IndexError("invalid inclusive range")
        return self.prefix_sum(right)-self.prefix_sum(left-1)

def coordinate_compress(values:list[int])->tuple[list[int],dict[int,int]]:
    ordered=sorted(set(values))
    return ordered,{value:index+1 for index,value in enumerate(ordered)}

def main():
    tree=Fenwick(5)
    for i,value in enumerate([3,2,4,1,5],1):tree.add(i,value)
    print("Fenwick prefix sum through 3:",tree.prefix_sum(3))
    print("Fenwick range sum [2,5]:",tree.range_sum(2,5))
    ranges=RangeFenwick(5)
    for index,value in enumerate([3,2,4,1,5],1): ranges.add_range(index,index,value)
    ranges.add_range(2,4,10)
    print("range add then sum [2,5]:",ranges.range_sum(2,5))
    print("coordinate compression:",coordinate_compress([50,10,50,30,10]))
    assert tree.range_sum(2,5)==12 and ranges.range_sum(2,5)==42
if __name__=="__main__":main()
