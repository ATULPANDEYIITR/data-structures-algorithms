"use strict";
/* Day 111: sieve of Eratosthenes, segmented sieve, and factorization. */
function sieve(limit){
  if(!Number.isSafeInteger(limit)||limit<0)throw new RangeError("limit must be a non-negative safe integer");
  const prime=new Uint8Array(limit+1);prime.fill(1);if(limit>=0)prime[0]=0;if(limit>=1)prime[1]=0;
  for(let p=2;p*p<=limit;p++)if(prime[p])for(let j=p*p;j<=limit;j+=p)prime[j]=0;
  return Array.from({length:limit+1},(_,i)=>i).filter(i=>prime[i]);
}
function segmentedSieve(left,right){
  if(!Number.isSafeInteger(left)||!Number.isSafeInteger(right)||left>right)throw new RangeError("invalid interval");
  if(right-left>2_000_000)throw new RangeError("segment too large");
  left=Math.max(left,2);if(left>right)return [];
  const base=sieve(Math.floor(Math.sqrt(right))),marked=new Uint8Array(right-left+1);marked.fill(1);
  for(const p of base){const start=Math.max(p*p,Math.ceil(left/p)*p);for(let x=start;x<=right;x+=p)marked[x-left]=0;}
  return Array.from({length:marked.length},(_,i)=>left+i).filter((x,i)=>marked[i]);
}
function primeFactorization(number){
  if(!Number.isSafeInteger(number)||number<1)throw new RangeError("factorization requires a positive safe integer");
  const factors=new Map();
  for(let d=2;d*d<=number;d+=(d===2?1:2))while(number%d===0){factors.set(d,(factors.get(d)||0)+1);number/=d;}
  if(number>1)factors.set(number,(factors.get(number)||0)+1);
  return Object.fromEntries(factors);
}
console.log("primes through 50:",sieve(50));
console.log("primes from 90 through 120:",segmentedSieve(90,120));
console.log("factorization of 756:",primeFactorization(756));
if(JSON.stringify(sieve(10))!=="[2,3,5,7]"||JSON.stringify(segmentedSieve(90,100))!=="[97]")throw new Error("self-test failed");
