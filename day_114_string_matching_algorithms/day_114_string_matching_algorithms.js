"use strict";
/* Day 114: Rabin-Karp uses a rolling polynomial hash and verifies candidate matches. */
function naiveSearch(text,pattern){
  if(pattern.length===0)return Array.from({length:text.length+1},(_,i)=>i);
  const out=[];for(let i=0;i+pattern.length<=text.length;i++)if(text.startsWith(pattern,i))out.push(i);return out;
}
function rabinKarp(text,pattern,base=256,mod=1000000007){
  const n=text.length,m=pattern.length;if(m===0)return Array.from({length:n+1},(_,i)=>i);if(m>n)return [];
  let high=1,ph=0,th=0;
  for(let i=1;i<m;i++)high=high*base%mod;
  for(let i=0;i<m;i++){ph=(ph*base+pattern.charCodeAt(i))%mod;th=(th*base+text.charCodeAt(i))%mod;}
  const result=[];
  for(let i=0;i<=n-m;i++){
    if(ph===th&&text.slice(i,i+m)===pattern)result.push(i);
    if(i<n-m){const outgoing=text.charCodeAt(i)*high%mod;th=(base*(th-outgoing)+text.charCodeAt(i+m))%mod;if(th<0)th+=mod;}
  }
  return result;
}
const text="abracadabra",pattern="abra";
console.log("naive:",naiveSearch(text,pattern));
console.log("Rabin-Karp:",rabinKarp(text,pattern));
if(JSON.stringify(rabinKarp(text,pattern))!=="[0,7]")throw new Error("self-test failed");
