"use strict";
/* Day 112: use BigInt for exact modular products and Fermat inverses. */
function modPower(base,exponent,modulus){
  base=BigInt(base);exponent=BigInt(exponent);modulus=BigInt(modulus);
  if(exponent<0n||modulus<=0n)throw new RangeError("invalid exponent or modulus");
  let result=1n%modulus;base=((base%modulus)+modulus)%modulus;
  while(exponent>0n){if(exponent&1n)result=result*base%modulus;base=base*base%modulus;exponent>>=1n;}
  return result;
}
function inversePrime(value,prime){
  value=BigInt(value);prime=BigInt(prime);
  if(prime<2n||value%prime===0n)throw new RangeError("inverse does not exist");
  return modPower(value,prime-2n,prime);
}
function eulerPhi(number){
  let n=BigInt(number);if(n<1n)throw new RangeError("input must be positive");
  let result=n,remaining=n;
  for(let factor=2n;factor*factor<=remaining;factor+=(factor===2n?1n:2n)){
    if(remaining%factor===0n){while(remaining%factor===0n)remaining/=factor;result-=result/factor;}
  }
  if(remaining>1n)result-=result/remaining;return result;
}
function combinationModPrime(n,r,prime){
  n=BigInt(n);r=BigInt(r);prime=BigInt(prime);
  if(n<0n||r<0n||r>n||n>=prime)throw new RangeError("require 0 <= r <= n < prime");
  if(r>n-r)r=n-r;
  let numerator=1n,denominator=1n;
  for(let i=1n;i<=r;i++){numerator=numerator*(n-r+i)%prime;denominator=denominator*i%prime;}
  return numerator*inversePrime(denominator,prime)%prime;
}
const p=1000000007n;
console.log("5^117 mod p:",String(modPower(5,117,p)));
console.log("inverse of 3:",String(inversePrime(3,p)));
console.log("phi(36):",String(eulerPhi(36)));
console.log("C(10,3):",String(combinationModPrime(10,3,p)));
if(eulerPhi(36)!==12n||combinationModPrime(10,3,p)!==120n)throw new Error("self-test failed");
