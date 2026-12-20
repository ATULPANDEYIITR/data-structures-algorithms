"use strict";
/* Day 113: BigInt implementation of extended Euclid and CRT. */
function extendedGcd(a,b){
  a=BigInt(a);b=BigInt(b);let oldR=a<0n?-a:a,r=b<0n?-b:b,oldS=1n,s=0n,oldT=0n,t=1n;
  while(r!==0n){const q=oldR/r;[oldR,r]=[r,oldR-q*r];[oldS,s]=[s,oldS-q*s];[oldT,t]=[t,oldT-q*t];}
  if(a<0n)oldS=-oldS;if(b<0n)oldT=-oldT;
  return {g:oldR,x:oldS,y:oldT};
}
function inverse(a,m){
  a=BigInt(a);m=BigInt(m);if(m<=1n)throw new RangeError("modulus must exceed one");
  const result=extendedGcd(a,m);if(result.g!==1n)throw new Error("modular inverse does not exist");
  return ((result.x%m)+m)%m;
}
function chineseRemainder(residues,moduli){
  if(!residues.length||residues.length!==moduli.length)throw new Error("supply equally sized non-empty arrays");
  let value=0n,product=1n;
  for(let i=0;i<residues.length;i++){
    const r=BigInt(residues[i]),m=BigInt(moduli[i]);
    if(m<=1n||extendedGcd(product,m).g!==1n)throw new Error("moduli must be greater than one and pairwise coprime");
    const step=(((r-value)*inverse(product,m))%m+m)%m;
    value+=product*step;product*=m;value=((value%product)+product)%product;
  }
  return {value,modulus:product};
}
const eg=extendedGcd(30,18),crt=chineseRemainder([2,3,2],[3,5,7]);
console.log("extended gcd:",eg);
console.log("inverse of 3 mod 11:",String(inverse(3,11)));
console.log("CRT:",String(crt.value),"modulo",String(crt.modulus));
if(30n*eg.x+18n*eg.y!==eg.g||crt.value!==23n||crt.modulus!==105n)throw new Error("self-test failed");
