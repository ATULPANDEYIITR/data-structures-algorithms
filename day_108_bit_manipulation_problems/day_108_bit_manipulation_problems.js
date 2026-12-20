"use strict";
/* Day 108: BigInt keeps bitwise operations outside JavaScript's signed 32-bit Number range. */
function countSetBits(value) {
  if (typeof value !== "bigint" || value < 0n) throw new RangeError("value must be a non-negative BigInt");
  let count = 0;
  while (value !== 0n) { value &= value - 1n; count++; }
  return count;
}
function singleNumber(values) { return values.reduce((answer, value) => answer ^ value, 0n); }
function twoSingleNumbers(values) {
  const combined = singleNumber(values);
  if (combined === 0n) throw new Error("two different unique values are required");
  const bit = combined & -combined;
  let first = 0n, second = 0n;
  for (const value of values) { if (value & bit) first ^= value; else second ^= value; }
  return [first, second].sort((a,b) => a < b ? -1 : 1);
}
function enumerateSubsets(values, limit = 20) {
  if (values.length > limit) throw new RangeError("subset input exceeds configured limit");
  const answer = [];
  for (let mask = 0; mask < (1 << values.length); mask++) {
    const subset = [];
    values.forEach((value, i) => { if (mask & (1 << i)) subset.push(value); });
    answer.push(subset);
  }
  return answer;
}
function updateBit(value, position, operation) {
  if (value < 0n || !Number.isInteger(position) || position < 0) throw new RangeError("invalid value or bit position");
  const bit = 1n << BigInt(position);
  if (operation === "set") return value | bit;
  if (operation === "clear") return value & ~bit;
  if (operation === "toggle") return value ^ bit;
  if (operation === "test") return (value & bit) !== 0n;
  throw new Error("unknown bit operation");
}
const paired=[4n,1n,2n,1n,2n], unique=[2n,4n,7n,9n,2n,4n];
console.log("single number:",String(singleNumber(paired)));
console.log("two single numbers:",twoSingleNumbers(unique).map(String));
console.log("set bits in 29:",countSetBits(29n));
console.log("subsets:",enumerateSubsets([1,2,3]));
console.log("set bit 3 in 5:",String(updateBit(5n,3,"set")));
console.log("toggle bit 0 in 5:",String(updateBit(5n,0,"toggle")));
if (singleNumber(paired)!==4n || countSetBits(29n)!==4 || enumerateSubsets([1,2,3]).length!==8) throw new Error("self-test failed");
