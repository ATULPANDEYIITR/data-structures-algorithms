#include <algorithm>
#include <iostream>
#include <limits>
#include <queue>
#include <stdexcept>
#include <utility>
#include <vector>
using namespace std;using ll=long long;
int lowerBound(const vector<int>&a,int target){int l=0,r=a.size();while(l<r){int m=l+(r-l)/2;if(a[m]<target)l=m+1;else r=m;}return l;}
vector<ll> dijkstra(const vector<vector<pair<int,int>>>&g,int source){
    int n=g.size();if(source<0||source>=n)throw out_of_range("source outside graph");
    for(auto& edges:g)for(auto [v,w]:edges)if(v<0||v>=n||w<0)throw invalid_argument("invalid edge or negative weight");
    const ll INF=numeric_limits<ll>::max()/4;vector<ll>d(n,INF);using State=pair<ll,int>;
    priority_queue<State,vector<State>,greater<State>>pq;d[source]=0;pq.push({0,source});
    while(!pq.empty()){auto [dist,u]=pq.top();pq.pop();if(dist!=d[u])continue;
        for(auto [v,w]:g[u])if(dist+w<d[v]){d[v]=dist+w;pq.push({d[v],v});}}
    return d;
}
ll knapsack01(const vector<int>&weights,const vector<int>&values,int capacity){
    if(weights.size()!=values.size()||capacity<0)throw invalid_argument("invalid knapsack input");
    vector<ll>dp(capacity+1,0);
    for(size_t i=0;i<weights.size();i++){if(weights[i]<0)throw invalid_argument("negative item weight");
        for(int room=capacity;room>=weights[i];--room)dp[room]=max(dp[room],dp[room-weights[i]]+values[i]);}
    return dp[capacity];
}
int lisLength(const vector<int>&a){vector<int>tails;for(int x:a){auto it=lower_bound(tails.begin(),tails.end(),x);if(it==tails.end())tails.push_back(x);else *it=x;}return tails.size();}
int main(){
    vector<int>sorted{1,3,3,5,8};vector<vector<pair<int,int>>>g{{{1,4},{2,1}},{{3,1},{4,7}},{{1,2},{3,5}},{{4,3}},{}};
    auto d=dijkstra(g,0);
    cout<<"lower_bound: "<<lowerBound(sorted,3)<<"\nDijkstra:";for(ll x:d)cout<<' '<<x;
    cout<<"\n0/1 knapsack: "<<knapsack01({2,3,4,5},{3,4,5,6},5);
    cout<<"\nLIS length: "<<lisLength({10,9,2,5,3,7,101,18})<<'\n';
    return lowerBound(sorted,3)==1&&d==vector<ll>({0,3,1,4,7})&&knapsack01({2,3,4,5},{3,4,5,6},5)==7?0:1;
}
