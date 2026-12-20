"use strict";
/* Day 110: exact integer number-theory helpers. */
function gcd(a,b){
  a=BigInt(a);b=BigInt(b);if(a<0n)a=-a;if(b<0n)b=-b;
  while(b!==0n)[a,b]=[b,a%b];return a;
}
function lcm(a,b){
  a=BigInt(a);b=BigInt(b);if(a===0n||b===0n)return 0n;
  let value=(a/gcd(a,b))*b;return value<0n?-value:value;
}
function isDivisible(value,divisor){
  value=BigInt(value);divisor=BigInt(divisor);
  if(divisor===0n)throw new RangeError("divisor cannot be zero");
  return value%divisor===0n;
}
function modularPower(base,exponent,modulus){
  base=BigInt(base);exponent=BigInt(exponent);modulus=BigInt(modulus);
  if(exponent<0n||modulus<=0n)throw new RangeError("invalid exponent or modulus");
  let result=1n%modulus;base=((base%modulus)+modulus)%modulus;
  while(exponent>0n){
    if(exponent&1n)result=result*base%modulus;
    base=base*base%modulus;exponent>>=1n;
  }
  return result;
}
console.log("gcd(84,30):",String(gcd(84,30)));
console.log("lcm(21,6):",String(lcm(21,6)));
console.log("144 divisible by 12:",isDivisible(144,12));
console.log("7^128 mod 1000000007:",String(modularPower(7,128,1000000007)));
if(gcd(84,30)!==6n||lcm(21,6)!==42n||modularPower(2,10,1000)!==24n)throw new Error("self-test failed");
