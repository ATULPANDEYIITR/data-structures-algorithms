#include <cstdlib>
#include <iostream>
#include <numeric>
#include <stdexcept>
#include <vector>
using namespace std;using ll=long long;
struct Bezout{ll g,x,y;};
Bezout extendedGcd(ll a,ll b){
    ll oldR=llabs(a),r=llabs(b),oldS=1,s=0,oldT=0,t=1;
    while(r){ll q=oldR/r;ll nr=oldR-q*r;oldR=r;r=nr;ll ns=oldS-q*s;oldS=s;s=ns;ll nt=oldT-q*t;oldT=t;t=nt;}
    return {oldR,a<0?-oldS:oldS,b<0?-oldT:oldT};
}
ll inverseMod(ll a,ll m){
    if(m<=1)throw invalid_argument("modulus must exceed one");
    auto e=extendedGcd(a,m);if(e.g!=1)throw invalid_argument("inverse does not exist");
    return (e.x%m+m)%m;
}
pair<ll,ll> crt(const vector<ll>& residues,const vector<ll>& moduli){
    if(residues.empty()||residues.size()!=moduli.size())throw invalid_argument("invalid congruence lists");
    ll value=0,product=1;
    for(size_t i=0;i<residues.size();++i){
        ll m=moduli[i];if(m<=1||extendedGcd(product,m).g!=1)throw invalid_argument("moduli must be pairwise coprime");
        ll step=((residues[i]-value)%m+m)%m;step=(__int128)step*inverseMod(product,m)%m;
        value+=product*step;product*=m;value=(value%product+product)%product;
    }
    return {value,product};
}
int main(){
    auto e=extendedGcd(30,18);auto answer=crt({2,3,2},{3,5,7});
    cout<<"gcd: "<<e.g<<" coefficients: "<<e.x<<", "<<e.y<<'\n';
    cout<<"inverse of 3 mod 11: "<<inverseMod(3,11)<<'\n';
    cout<<"CRT solution: "<<answer.first<<" modulo "<<answer.second<<'\n';
    return 30*e.x+18*e.y==e.g&&answer.first==23&&answer.second==105?0:1;
}
