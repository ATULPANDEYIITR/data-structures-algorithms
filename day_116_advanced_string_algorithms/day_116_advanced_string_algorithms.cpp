#include <algorithm>
#include <iostream>
#include <numeric>
#include <string>
#include <vector>
using namespace std;
vector<int> zAlgorithm(const string& s){
    int n=s.size();vector<int> z(n);int left=0,right=0;
    for(int i=1;i<n;i++){
        if(i<=right)z[i]=min(right-i+1,z[i-left]);
        while(i+z[i]<n&&s[z[i]]==s[i+z[i]])++z[i];
        if(i+z[i]-1>right){left=i;right=i+z[i]-1;}
    }
    if(n)z[0]=n;return z;
}
vector<int> suffixArray(const string& s){
    int n=s.size();vector<int> sa(n),rank(n),nextRank(n);iota(sa.begin(),sa.end(),0);
    for(int i=0;i<n;i++)rank[i]=(unsigned char)s[i];
    for(int width=1;width<n;width*=2){
        sort(sa.begin(),sa.end(),[&](int a,int b){
            if(rank[a]!=rank[b])return rank[a]<rank[b];
            int x=a+width<n?rank[a+width]:-1,y=b+width<n?rank[b+width]:-1;return x<y;
        });
        nextRank[sa[0]]=0;
        for(int i=1;i<n;i++){
            int a=sa[i-1],b=sa[i];
            pair<int,int> x={rank[a],a+width<n?rank[a+width]:-1};
            pair<int,int> y={rank[b],b+width<n?rank[b+width]:-1};
            nextRank[b]=nextRank[a]+(x!=y);
        }
        rank.swap(nextRank);if(rank[sa.back()]==n-1)break;
    }
    return sa;
}
vector<int> lcpArray(const string& s,const vector<int>& sa){
    int n=s.size();vector<int> rank(n),lcp(n);
    for(int i=0;i<n;i++)rank[sa[i]]=i;int matched=0;
    for(int i=0;i<n;i++){
        int order=rank[i];if(order==0)continue;int j=sa[order-1];
        while(i+matched<n&&j+matched<n&&s[i+matched]==s[j+matched])++matched;
        lcp[order]=matched;if(matched)--matched;
    }
    return lcp;
}
string longestRepeated(const string& s){
    if(s.empty())return "";auto sa=suffixArray(s);auto lcp=lcpArray(s,sa);
    int best=max_element(lcp.begin(),lcp.end())-lcp.begin();
    return s.substr(sa[best],lcp[best]);
}
int main(){
    string s="banana";auto sa=suffixArray(s);auto lcp=lcpArray(s,sa);
    cout<<"Z array:";for(int x:zAlgorithm("abacaba"))cout<<' '<<x;
    cout<<"\nsuffix array:";for(int x:sa)cout<<' '<<x;
    cout<<"\nLCP:";for(int x:lcp)cout<<' '<<x;
    cout<<"\nlongest repeated substring: "<<longestRepeated(s)<<'\n';
    return longestRepeated(s)=="ana"?0:1;
}
