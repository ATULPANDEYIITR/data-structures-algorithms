"use strict";
/* Day 116: Z values, prefix-doubling suffix array, and Kasai LCP. */
function zAlgorithm(text){
  const n=text.length,z=Array(n).fill(0);let left=0,right=0;
  for(let i=1;i<n;i++){
    if(i<=right)z[i]=Math.min(right-i+1,z[i-left]);
    while(i+z[i]<n&&text[z[i]]===text[i+z[i]])z[i]++;
    if(i+z[i]-1>right){left=i;right=i+z[i]-1;}
  }
  if(n)z[0]=n;return z;
}
function suffixArray(text){
  const n=text.length,sa=Array.from({length:n},(_,i)=>i);
  let rank=Array.from(text,c=>c.codePointAt(0)),width=1;
  while(width<n){
    sa.sort((a,b)=>rank[a]-rank[b]||((a+width<n?rank[a+width]:-1)-(b+width<n?rank[b+width]:-1)));
    const next=Array(n).fill(0);
    for(let i=1;i<n;i++){
      const a=sa[i-1],b=sa[i];
      const old1=rank[a],old2=a+width<n?rank[a+width]:-1;
      const new1=rank[b],new2=b+width<n?rank[b+width]:-1;
      next[b]=next[a]+(old1!==new1||old2!==new2?1:0);
    }
    rank=next;if(n===0||rank[sa[n-1]]===n-1)break;width*=2;
  }
  return sa;
}
function lcpArray(text,sa){
  const n=text.length,rank=Array(n).fill(0),lcp=Array(n).fill(0);
  sa.forEach((pos,i)=>rank[pos]=i);let matched=0;
  for(let i=0;i<n;i++){
    const order=rank[i];if(order===0)continue;
    const j=sa[order-1];
    while(i+matched<n&&j+matched<n&&text[i+matched]===text[j+matched])matched++;
    lcp[order]=matched;if(matched)matched--;
  }
  return lcp;
}
function longestRepeated(text){
  if(!text.length)return "";
  const sa=suffixArray(text),lcp=lcpArray(text,sa);let best=0;
  for(let i=1;i<lcp.length;i++)if(lcp[i]>lcp[best])best=i;
  return text.slice(sa[best],sa[best]+lcp[best]);
}
const text="banana",sa=suffixArray(text);
console.log("Z array:",zAlgorithm("abacaba"));
console.log("suffix array:",sa);
console.log("LCP:",lcpArray(text,sa));
console.log("longest repeated substring:",longestRepeated(text));
if(longestRepeated(text)!=="ana")throw new Error("self-test failed");
