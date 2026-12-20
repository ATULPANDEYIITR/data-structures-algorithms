#include <cmath>
#include <iostream>
#include <map>
#include <stdexcept>
#include <vector>
using namespace std;
vector<int> sieve(int limit){
    if(limit<0)throw invalid_argument("limit must be non-negative");
    vector<bool> prime(limit+1,true);if(limit>=0)prime[0]=false;if(limit>=1)prime[1]=false;
    for(int p=2;p*p<=limit;++p)if(prime[p])for(int j=p*p;j<=limit;j+=p)prime[j]=false;
    vector<int> result;for(int i=2;i<=limit;++i)if(prime[i])result.push_back(i);return result;
}
vector<int> segmentedSieve(int left,int right){
    if(left>right)throw invalid_argument("invalid interval");
    if(right-left>2000000)throw invalid_argument("segment too large");
    left=max(left,2);if(left>right)return {};
    vector<int> base=sieve(static_cast<int>(sqrt(right)));
    vector<bool> marked(right-left+1,true);
    for(int p:base){long long start=max(1LL*p*p,((left+p-1LL)/p)*p);for(long long x=start;x<=right;x+=p)marked[x-left]=false;}
    vector<int> result;for(int i=0;i<(int)marked.size();++i)if(marked[i])result.push_back(left+i);return result;
}
map<long long,int> factorize(long long number){
    if(number<1)throw invalid_argument("number must be positive");
    map<long long,int> factors;
    for(long long d=2;d*d<=number;d+=(d==2?1:2))while(number%d==0){factors[d]++;number/=d;}
    if(number>1)factors[number]++;return factors;
}
int main(){
    cout<<"primes through 50:";for(int p:sieve(50))cout<<' '<<p;
    cout<<"\nprimes 90..120:";for(int p:segmentedSieve(90,120))cout<<' '<<p;
    cout<<"\nfactorization of 756:";for(auto [p,e]:factorize(756))cout<<' '<<p<<'^'<<e;
    cout<<'\n';return sieve(10)==vector<int>({2,3,5,7})?0:1;
}
