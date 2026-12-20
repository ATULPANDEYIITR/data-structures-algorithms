"use strict";
/* Day 117: lazy segment tree supporting inclusive range addition and range sum. */
class SegmentTree {
  constructor(values){
    if(!Array.isArray(values)||values.length===0)throw new RangeError("tree needs non-empty values");
    this.n=values.length;this.sum=Array(4*this.n).fill(0);this.lazy=Array(4*this.n).fill(0);
    this.build(1,0,this.n-1,values);
  }
  build(node,left,right,a){
    if(left===right){this.sum[node]=a[left];return;}
    const mid=(left+right)>>1;this.build(node*2,left,mid,a);this.build(node*2+1,mid+1,right,a);
    this.sum[node]=this.sum[node*2]+this.sum[node*2+1];
  }
  apply(node,left,right,delta){this.sum[node]+=delta*(right-left+1);this.lazy[node]+=delta;}
  push(node,left,right){
    if(this.lazy[node]!==0&&left!==right){const mid=(left+right)>>1,d=this.lazy[node];
      this.apply(node*2,left,mid,d);this.apply(node*2+1,mid+1,right,d);this.lazy[node]=0;}
  }
  validate(l,r){if(!Number.isInteger(l)||!Number.isInteger(r)||l<0||r>=this.n||l>r)throw new RangeError("invalid inclusive range");}
  add(l,r,d){this.validate(l,r);this._add(1,0,this.n-1,l,r,d);}
  _add(node,left,right,ql,qr,d){
    if(ql<=left&&right<=qr){this.apply(node,left,right,d);return;}
    this.push(node,left,right);const mid=(left+right)>>1;
    if(ql<=mid)this._add(node*2,left,mid,ql,qr,d);
    if(qr>mid)this._add(node*2+1,mid+1,right,ql,qr,d);
    this.sum[node]=this.sum[node*2]+this.sum[node*2+1];
  }
  query(l,r){this.validate(l,r);return this._query(1,0,this.n-1,l,r);}
  _query(node,left,right,ql,qr){
    if(ql<=left&&right<=qr)return this.sum[node];
    this.push(node,left,right);const mid=(left+right)>>1;let answer=0;
    if(ql<=mid)answer+=this._query(node*2,left,mid,ql,qr);
    if(qr>mid)answer+=this._query(node*2+1,mid+1,right,ql,qr);
    return answer;
  }
}
const st=new SegmentTree([2,1,5,3,4,7]);
console.log("sum[1..4] before:",st.query(1,4));
st.add(1,3,10);
console.log("sum[1..4] after:",st.query(1,4));
console.log("whole sum:",st.query(0,5));
if(st.query(1,4)!==43||st.query(0,5)!==52)throw new Error("self-test failed");
