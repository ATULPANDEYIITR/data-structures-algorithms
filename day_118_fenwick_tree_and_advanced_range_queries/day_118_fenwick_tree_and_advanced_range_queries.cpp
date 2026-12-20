#include <algorithm>
#include <iostream>
#include <map>
#include <stdexcept>
#include <vector>
using namespace std;
class Fenwick{
    int n;vector<long long> bit;
public:
    explicit Fenwick(int size):n(size),bit(size+1,0){if(size<1)throw invalid_argument("size must be positive");}
    void add(int index,long long delta){if(index<1||index>n)throw out_of_range("index outside tree");for(int i=index;i<=n;i+=i&-i)bit[i]+=delta;}
    long long prefixSum(int index)const{if(index<0||index>n)throw out_of_range("prefix endpoint outside tree");long long sum=0;for(int i=index;i>0;i-=i&-i)sum+=bit[i];return sum;}
    long long rangeSum(int l,int r)const{if(l<1||r>n||l>r)throw out_of_range("invalid range");return prefixSum(r)-prefixSum(l-1);}
};
class RangeFenwick{
    int n;Fenwick one,two;
    void addInternal(int i,long long d){if(i<=n){one.add(i,d);two.add(i,d*(i-1));}}
public:
    explicit RangeFenwick(int size):n(size),one(size),two(size){}
    void addRange(int l,int r,long long d){if(l<1||r>n||l>r)throw out_of_range("invalid range");addInternal(l,d);if(r+1<=n){one.add(r+1,-d);two.add(r+1,-d*r);}}
    long long prefixSum(int i)const{return one.prefixSum(i)*i-two.prefixSum(i);}
    long long rangeSum(int l,int r)const{if(l<1||r>n||l>r)throw out_of_range("invalid range");return prefixSum(r)-prefixSum(l-1);}
};
int main(){
    Fenwick bit(5);vector<int> a{3,2,4,1,5};for(int i=0;i<5;i++)bit.add(i+1,a[i]);
    RangeFenwick range(5);vector<int> initial{3,2,4,1,5};for(int i=0;i<5;i++)range.addRange(i+1,i+1,initial[i]);range.addRange(2,4,10);
    cout<<"prefix through 3: "<<bit.prefixSum(3)<<'\n';
    cout<<"range sum [2,5]: "<<bit.rangeSum(2,5)<<'\n';
    cout<<"range add then sum [2,5]: "<<range.rangeSum(2,5)<<'\n';
    vector<int> values{50,10,50,30,10};sort(values.begin(),values.end());values.erase(unique(values.begin(),values.end()),values.end());
    cout<<"compressed coordinates:";for(int v:values)cout<<' '<<v;cout<<'\n';
    return bit.rangeSum(2,5)==12&&range.rangeSum(2,5)==42?0:1;
}
