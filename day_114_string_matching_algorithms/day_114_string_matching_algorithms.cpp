#include <iostream>
#include <string>
#include <vector>
using namespace std;
vector<int> naiveSearch(const string& text,const string& pattern){
    vector<int> answer;int n=text.size(),m=pattern.size();
    if(m==0){for(int i=0;i<=n;i++)answer.push_back(i);return answer;}
    for(int i=0;i+m<=n;i++)if(text.compare(i,m,pattern)==0)answer.push_back(i);
    return answer;
}
vector<int> rabinKarp(const string& text,const string& pattern,long long base=256,long long mod=1000000007){
    int n=text.size(),m=pattern.size();vector<int> answer;
    if(m==0){for(int i=0;i<=n;i++)answer.push_back(i);return answer;}if(m>n)return answer;
    long long high=1,ph=0,th=0;
    for(int i=1;i<m;i++)high=high*base%mod;
    for(int i=0;i<m;i++){ph=(ph*base+(unsigned char)pattern[i])%mod;th=(th*base+(unsigned char)text[i])%mod;}
    for(int i=0;i<=n-m;i++){
        if(ph==th&&text.compare(i,m,pattern)==0)answer.push_back(i);
        if(i<n-m){long long outgoing=(unsigned char)text[i]*high%mod;th=(base*(th-outgoing)+(unsigned char)text[i+m])%mod;if(th<0)th+=mod;}
    }
    return answer;
}
int main(){
    string text="abracadabra",pattern="abra";
    auto naive=naiveSearch(text,pattern),rolling=rabinKarp(text,pattern);
    cout<<"naive matches:";for(int i:naive)cout<<' '<<i;
    cout<<"\nRabin-Karp matches:";for(int i:rolling)cout<<' '<<i;cout<<'\n';
    return naive==vector<int>({0,7})&&rolling==naive?0:1;
}
