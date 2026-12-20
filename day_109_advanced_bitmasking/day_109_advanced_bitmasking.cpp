#include <algorithm>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <vector>
using namespace std; using ll=long long;
pair<ll,vector<int>> minimumTour(const vector<vector<ll>>& cost) {
    int n=static_cast<int>(cost.size());
    if(n<2||n>15) throw invalid_argument("vertex count must be 2..15");
    for(const auto& row:cost) if(static_cast<int>(row.size())!=n) throw invalid_argument("matrix must be square");
    const int states=1<<n; const ll INF=numeric_limits<ll>::max()/4;
    vector<vector<ll>> dp(states,vector<ll>(n,INF));
    vector<vector<int>> parent(states,vector<int>(n,-1)); dp[1][0]=0;
    for(int mask=1;mask<states;mask++) if(mask&1)
        for(int last=0;last<n;last++) if(dp[mask][last]!=INF)
            for(int next=1;next<n;next++) {
                int bit=1<<next; if(mask&bit) continue;
                int nextMask=mask|bit; ll candidate=dp[mask][last]+cost[last][next];
                if(candidate<dp[nextMask][next]) { dp[nextMask][next]=candidate; parent[nextMask][next]=last; }
            }
    int full=states-1,last=-1; ll best=INF;
    for(int j=1;j<n;j++) if(dp[full][j]!=INF&&dp[full][j]+cost[j][0]<best) { best=dp[full][j]+cost[j][0]; last=j; }
    if(last<0) throw runtime_error("no Hamiltonian tour exists");
    vector<int> route{last}; int mask=full;
    while(last!=0) { int previous=parent[mask][last]; mask^=1<<last; last=previous; route.push_back(last); }
    reverse(route.begin(),route.end()); route.push_back(0); return {best,route};
}
vector<int> properSubmasks(int mask) {
    vector<int> result;
    for(int sub=(mask-1)&mask;sub;sub=(sub-1)&mask) result.push_back(sub);
    return result;
}
int main() {
    vector<vector<ll>> cost{{0,10,15,20},{10,0,35,25},{15,35,0,30},{20,25,30,0}};
    auto [best,route]=minimumTour(cost);
    cout<<"minimum tour cost: "<<best<<" route:";
    for(int v:route) cout<<' '<<v;
    cout<<"\nproper submask count: "<<properSubmasks(14).size()<<'\n';
    return best==80?0:1;
}
