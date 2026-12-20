"use strict";
/* Day 120: integrated revision of four frequently used DSA patterns. */
function lowerBound(a,target){
  let left=0,right=a.length;
  while(left<right){const mid=Math.floor((left+right)/2);if(a[mid]<target)left=mid+1;else right=mid;}
  return left;
}
class MinHeap {
  constructor(){this.items=[];}
  push(item){
    let i=this.items.length;this.items.push(item);
    while(i>0){const p=Math.floor((i-1)/2);if(this.items[p][0]<=item[0])break;this.items[i]=this.items[p];i=p;}
    this.items[i]=item;
  }
  pop(){
    if(!this.items.length)return null;
    const root=this.items[0],last=this.items.pop();
    if(this.items.length){
      let i=0;
      while(true){let child=i*2+1;if(child>=this.items.length)break;
        if(child+1<this.items.length&&this.items[child+1][0]<this.items[child][0])child++;
        if(last[0]<=this.items[child][0])break;
        this.items[i]=this.items[child];i=child;
      }
      this.items[i]=last;
    }
    return root;
  }
  get size(){return this.items.length;}
}
function dijkstra(graph,source){
  if(source<0||source>=graph.length)throw new RangeError("source outside graph");
  for(const edges of graph)for(const [v,w] of edges)if(v<0||v>=graph.length||w<0)throw new RangeError("invalid edge or negative weight");
  const distance=Array(graph.length).fill(Infinity),heap=new MinHeap();distance[source]=0;heap.push([0,source]);
  while(heap.size){
    const [current,u]=heap.pop();
    if(current!==distance[u])continue;
    for(const [v,w] of graph[u]){
      const candidate=current+w;
      if(candidate<distance[v]){distance[v]=candidate;heap.push([candidate,v]);}
    }
  }
  return distance;
}
function knapsack01(weights,values,capacity){
  if(weights.length!==values.length||capacity<0||weights.some(w=>w<0))throw new RangeError("invalid knapsack input");
  const dp=Array(capacity+1).fill(0);
  for(let i=0;i<weights.length;i++)for(let room=capacity;room>=weights[i];room--)
    dp[room]=Math.max(dp[room],dp[room-weights[i]]+values[i]);
  return dp[capacity];
}
function lisLength(values){
  const tails=[];
  for(const value of values){let l=0,r=tails.length;while(l<r){const m=(l+r)>>1;if(tails[m]<value)l=m+1;else r=m;}
    if(l===tails.length)tails.push(value);else tails[l]=value;}
  return tails.length;
}
const graph=[[[1,4],[2,1]],[[3,1],[4,7]],[[1,2],[3,5]],[[4,3]],[]];
console.log("lower_bound:",lowerBound([1,3,3,5,8],3));
console.log("Dijkstra:",dijkstra(graph,0));
console.log("0/1 knapsack:",knapsack01([2,3,4,5],[3,4,5,6],5));
console.log("LIS length:",lisLength([10,9,2,5,3,7,101,18]));
if(lowerBound([1,3,3,5,8],3)!==1||knapsack01([2,3,4,5],[3,4,5,6],5)!==7||lisLength([10,9,2,5,3,7,101,18])!==4)throw new Error("self-test failed");
