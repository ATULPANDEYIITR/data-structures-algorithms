"use strict";
/* Day 118: Fenwick trees with one-based indices. */
class Fenwick{
  constructor(n){if(!Number.isInteger(n)||n<1)throw new RangeError("size must be positive");this.n=n;this.bit=Array(n+1).fill(0);}
  add(index,delta){if(index<1||index>this.n)throw new RangeError("index outside tree");for(let i=index;i<=this.n;i+=i&-i)this.bit[i]+=delta;}
  prefixSum(index){if(index<0||index>this.n)throw new RangeError("prefix endpoint outside tree");let sum=0;for(let i=index;i>0;i-=i&-i)sum+=this.bit[i];return sum;}
  rangeSum(left,right){if(left<1||right>this.n||left>right)throw new RangeError("invalid range");return this.prefixSum(right)-this.prefixSum(left-1);}
}
class RangeFenwick{
  constructor(n){this.n=n;this.one=new Fenwick(n);this.two=new Fenwick(n);}
  _add(index,delta){if(index<=this.n){this.one.add(index,delta);this.two.add(index,delta*(index-1));}}
  addRange(left,right,delta){
    if(left<1||right>this.n||left>right)throw new RangeError("invalid range");
    this._add(left,delta);
    if(right+1<=this.n){this.one.add(right+1,-delta);this.two.add(right+1,-delta*right);}
  }
  prefixSum(index){return this.one.prefixSum(index)*index-this.two.prefixSum(index);}
  rangeSum(left,right){if(left<1||right>this.n||left>right)throw new RangeError("invalid range");return this.prefixSum(right)-this.prefixSum(left-1);}
}
function coordinateCompress(values){
  const sorted=[...new Set(values)].sort((a,b)=>a-b);
  return {values:sorted,rank:new Map(sorted.map((value,i)=>[value,i+1]))};
}
const bit=new Fenwick(5);[3,2,4,1,5].forEach((v,i)=>bit.add(i+1,v));
const range=new RangeFenwick(5);[3,2,4,1,5].forEach((v,i)=>range.addRange(i+1,i+1,v));range.addRange(2,4,10);
console.log("prefix through 3:",bit.prefixSum(3));
console.log("range sum [2,5]:",bit.rangeSum(2,5));
console.log("range add then sum [2,5]:",range.rangeSum(2,5));
console.log("coordinate compression:",coordinateCompress([50,10,50,30,10]));
if(bit.rangeSum(2,5)!==12||range.rangeSum(2,5)!==42)throw new Error("self-test failed");
