"use strict";
/* Day 119: meet-in-the-middle, Mo ordering, square-root blocks, and approximation. */
function subsetSums(values){
  let sums=[0];for(const value of values)sums=sums.concat(sums.map(x=>x+value));return sums;
}
function subsetSumExists(values,target){
  if(values.length>40)throw new RangeError("input is limited to 40 values");
  const mid=Math.floor(values.length/2),left=subsetSums(values.slice(0,mid)),right=subsetSums(values.slice(mid)).sort((a,b)=>a-b);
  for(const a of left){let lo=0,hi=right.length;while(lo<hi){const m=(lo+hi)>>1;if(right[m]<target-a)lo=m+1;else hi=m;}if(lo<right.length&&right[lo]===target-a)return true;}
  return false;
}
function moDistinctCounts(values,queries){
  const n=values.length,block=Math.max(1,Math.floor(Math.sqrt(n)));
  const ordered=queries.map((q,i)=>({q,i})).sort((a,b)=>{
    const ba=Math.floor(a.q[0]/block),bb=Math.floor(b.q[0]/block);
    return ba-bb||((ba%2===0)?a.q[1]-b.q[1]:b.q[1]-a.q[1]);
  });
  const freq=new Map(),answer=Array(queries.length).fill(0);let distinct=0,left=0,right=-1;
  function add(i){const v=values[i],c=(freq.get(v)||0)+1;freq.set(v,c);if(c===1)distinct++;}
  function remove(i){const v=values[i],c=freq.get(v)-1;freq.set(v,c);if(c===0)distinct--;}
  for(const {q:[ql,qr],i} of ordered){
    if(ql<0||qr>=n||ql>qr)throw new RangeError("invalid query interval");
    while(left>ql)add(--left);while(right<qr)add(++right);
    while(left<ql)remove(left++);while(right>qr)remove(right--);
    answer[i]=distinct;
  }
  return answer;
}
class SqrtRangeSum{
  constructor(values){if(!values.length)throw new RangeError("empty values");this.a=[...values];this.size=Math.max(1,Math.floor(Math.sqrt(values.length))+1);this.blocks=Array(Math.ceil(values.length/this.size)).fill(0);values.forEach((v,i)=>this.blocks[Math.floor(i/this.size)]+=v);}
  update(i,value){if(i<0||i>=this.a.length)throw new RangeError("index outside array");this.blocks[Math.floor(i/this.size)]+=value-this.a[i];this.a[i]=value;}
  query(l,r){if(l<0||r>=this.a.length||l>r)throw new RangeError("invalid range");let sum=0;while(l<=r&&l%this.size)sum+=this.a[l++];while(l+this.size-1<=r){sum+=this.blocks[Math.floor(l/this.size)];l+=this.size;}while(l<=r)sum+=this.a[l++];return sum;}
}
function approximateVertexCover(edges){
  const cover=new Set();for(const [u,v] of edges)if(!cover.has(u)&&!cover.has(v)){cover.add(u);cover.add(v);}return cover;
}
function randomizedQuickSort(values,seed=42){
  const a=[...values];let state=seed>>>0;
  function randomInt(lo,hi){state=(Math.imul(1664525,state)+1013904223)>>>0;return lo+(state%(hi-lo+1));}
  function sort(lo,hi){if(lo>=hi)return;const pivot=a[randomInt(lo,hi)];let i=lo,j=hi;
    while(i<=j){while(a[i]<pivot)i++;while(a[j]>pivot)j--;if(i<=j){[a[i],a[j]]=[a[j],a[i]];i++;j--;}}
    if(lo<j)sort(lo,j);if(i<hi)sort(i,hi);
  }
  sort(0,a.length-1);return a;
}
const values=[3,34,4,12,5,2],data=[1,2,1,3,2,2,1];
const sqrt=new SqrtRangeSum([2,1,5,3,4,7]);
console.log("subset sum 9:",subsetSumExists(values,9));
console.log("Mo distinct answers:",moDistinctCounts(data,[[0,3],[1,5],[2,6]]));
console.log("sqrt range sum:",sqrt.query(1,4));sqrt.update(2,10);console.log("after update:",sqrt.query(1,4));
console.log("2-approx vertex cover:",[...approximateVertexCover([[1,2],[2,3],[3,4],[4,1]])]);
console.log("randomized quicksort:",randomizedQuickSort([8,3,7,4,9,2]));
if(!subsetSumExists(values,9)||JSON.stringify(moDistinctCounts(data,[[0,3],[1,5],[2,6]]))!=="[3,3,3]")throw new Error("self-test failed");
