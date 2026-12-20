#!/usr/bin/env python3
"""Day 117: segment tree with lazy propagation for range-add and range-sum."""
class SegmentTree:
    def __init__(self, values:list[int]):
        if not values: raise ValueError("segment tree requires at least one value")
        self.n=len(values);self.tree=[0]*(4*self.n);self.lazy=[0]*(4*self.n)
        self._build(1,0,self.n-1,values)
    def _build(self,node,left,right,values):
        if left==right:self.tree[node]=values[left];return
        mid=(left+right)//2
        self._build(node*2,left,mid,values);self._build(node*2+1,mid+1,right,values)
        self.tree[node]=self.tree[node*2]+self.tree[node*2+1]
    def _apply(self,node,left,right,delta):
        self.tree[node]+=delta*(right-left+1);self.lazy[node]+=delta
    def _push(self,node,left,right):
        if self.lazy[node] and left!=right:
            mid=(left+right)//2;delta=self.lazy[node]
            self._apply(node*2,left,mid,delta);self._apply(node*2+1,mid+1,right,delta)
            self.lazy[node]=0
    def range_add(self,query_left,query_right,delta):
        self._validate(query_left,query_right)
        self._add(1,0,self.n-1,query_left,query_right,delta)
    def _add(self,node,left,right,ql,qr,delta):
        if ql<=left and right<=qr:self._apply(node,left,right,delta);return
        self._push(node,left,right);mid=(left+right)//2
        if ql<=mid:self._add(node*2,left,mid,ql,qr,delta)
        if qr>mid:self._add(node*2+1,mid+1,right,ql,qr,delta)
        self.tree[node]=self.tree[node*2]+self.tree[node*2+1]
    def range_sum(self,query_left,query_right):
        self._validate(query_left,query_right)
        return self._sum(1,0,self.n-1,query_left,query_right)
    def _sum(self,node,left,right,ql,qr):
        if ql<=left and right<=qr:return self.tree[node]
        self._push(node,left,right);mid=(left+right)//2;answer=0
        if ql<=mid:answer+=self._sum(node*2,left,mid,ql,qr)
        if qr>mid:answer+=self._sum(node*2+1,mid+1,right,ql,qr)
        return answer
    def _validate(self,left,right):
        if left<0 or right>=self.n or left>right:raise IndexError("query must be a valid inclusive range")

def main():
    st=SegmentTree([2,1,5,3,4,7])
    print("sum[1..4] before update:",st.range_sum(1,4))
    st.range_add(1,3,10)
    print("sum[1..4] after adding 10 to [1..3]:",st.range_sum(1,4))
    print("whole-array sum:",st.range_sum(0,5))
    assert st.range_sum(1,4)==43 and st.range_sum(0,5)==52
if __name__=="__main__":main()
