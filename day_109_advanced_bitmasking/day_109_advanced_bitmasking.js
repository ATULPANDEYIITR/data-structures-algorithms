"use strict";
/* Day 109: Held-Karp dynamic programming with a bit mask for visited vertices. */
function minimumTour(cost) {
  const n=cost.length;
  if(n<2||n>15||cost.some(row=>row.length!==n)) throw new RangeError("matrix must be square with 2..15 vertices");
  for(let i=0;i<n;i++) for(let j=0;j<n;j++)
    if(i!==j&&(!Number.isFinite(cost[i][j])||cost[i][j]<0)) throw new RangeError("edge costs must be finite and non-negative");
  const states=1<<n, dp=Array.from({length:states},()=>Array(n).fill(Infinity));
  const parent=Array.from({length:states},()=>Array(n).fill(-1));
  dp[1][0]=0;
  for(let mask=1;mask<states;mask++) if(mask&1) {
    for(let last=0;last<n;last++) if(Number.isFinite(dp[mask][last])) {
      for(let next=1;next<n;next++) {
        const bit=1<<next;
        if(mask&bit) continue;
        const nextMask=mask|bit, candidate=dp[mask][last]+cost[last][next];
        if(candidate<dp[nextMask][next]) { dp[nextMask][next]=candidate; parent[nextMask][next]=last; }
      }
    }
  }
  const full=states-1; let last=-1,best=Infinity;
  for(let j=1;j<n;j++) if(dp[full][j]+cost[j][0]<best) { best=dp[full][j]+cost[j][0]; last=j; }
  if(last<0||!Number.isFinite(best)) throw new Error("no Hamiltonian tour exists");
  const route=[last]; let mask=full;
  while(last!==0) { const previous=parent[mask][last]; mask^=1<<last; last=previous; route.push(last); }
  route.reverse(); route.push(0);
  return {cost:best,route};
}
function properSubmasks(mask) {
  const result=[];
  for(let sub=(mask-1)&mask;sub!==0;sub=(sub-1)&mask) result.push(sub);
  return result;
}
const cost=[[0,10,15,20],[10,0,35,25],[15,35,0,30],[20,25,30,0]];
const answer=minimumTour(cost);
console.log("minimum tour:",answer);
console.log("proper submasks of 14:",properSubmasks(14));
if(answer.cost!==80||answer.route[0]!==0||answer.route.at(-1)!==0) throw new Error("self-test failed");
