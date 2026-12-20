"use strict";
/* Day 115: KMP reuses prefix information instead of restarting comparisons. */
function prefixFunction(pattern){
  const lps=Array(pattern.length).fill(0);let matched=0;
  for(let i=1;i<pattern.length;i++){
    while(matched>0&&pattern[i]!==pattern[matched])matched=lps[matched-1];
    if(pattern[i]===pattern[matched])matched++;
    lps[i]=matched;
  }
  return lps;
}
function kmpSearch(text,pattern){
  if(pattern.length===0)return Array.from({length:text.length+1},(_,i)=>i);
  const lps=prefixFunction(pattern),matches=[];let i=0,j=0;
  while(i<text.length){
    if(text[i]===pattern[j]){i++;j++;}
    if(j===pattern.length){matches.push(i-j);j=lps[j-1];}
    else if(i<text.length&&text[i]!==pattern[j]){if(j>0)j=lps[j-1];else i++;}
  }
  return matches;
}
const text="ABABDABACDABABCABAB",pattern="ABABCABAB";
console.log("LPS:",prefixFunction(pattern));
console.log("matches:",kmpSearch(text,pattern));
if(JSON.stringify(kmpSearch(text,pattern))!=="[10]"||JSON.stringify(kmpSearch("aaaaa","aaa"))!=="[0,1,2]")throw new Error("self-test failed");
