#include <algorithm>
#include <cmath>
#include <iostream>
#include <map>
#include <numeric>
#include <random>
#include <set>
#include <stdexcept>
#include <vector>
using namespace std;
vector<long long> subsetSums(const vector<int>& a,int l,int r){vector<long long>s{0};for(int i=l;i<r;i++){int n=s.size();for(int j=0;j<n;j++)s.push_back(s[j]+a[i]);}return s;}
bool subsetSumExists(const vector<int>& a,long long target){
    if(a.size()>40)throw invalid_argument("input limited to 40 values");int mid=a.size()/2;
    auto left=subsetSums(a,0,mid),right=subsetSums(a,mid,a.size());sort(right.begin(),right.end());
    for(long long x:left)if(binary_search(right.begin(),right.end(),target-x))return true;return false;
}
vector<int> moDistinct(const vector<int>& a,const vector<pair<int,int>>& queries){
    int n=a.size(),block=max(1,(int)sqrt(n));vector<int> order(queries.size()),answer(queries.size());iota(order.begin(),order.end(),0);
    sort(order.begin(),order.end(),[&](int x,int y){int bx=queries[x].first/block,by=queries[y].first/block;if(bx!=by)return bx<by;return bx%2?queries[x].second>queries[y].second:queries[x].second<queries[y].second;});
    map<int,int> freq;int distinct=0,L=0,R=-1;
    auto add=[&](int i){if(++freq[a[i]]==1)++distinct;};
    auto remove=[&](int i){if(--freq[a[i]]==0)--distinct;};
    for(int id:order){auto [l,r]=queries[id];if(l<0||r>=n||l>r)throw out_of_range("invalid query");
        while(L>l)add(--L);while(R<r)add(++R);while(L<l)remove(L++);while(R>r)remove(R--);answer[id]=distinct;}
    return answer;
}
class SqrtRangeSum{
    vector<long long>a,blocks;int width;
public:
    explicit SqrtRangeSum(vector<long long> v):a(move(v)),width(max(1,(int)sqrt(a.size())+1)),blocks((a.size()+width-1)/width){
        if(a.empty())throw invalid_argument("empty data");for(int i=0;i<(int)a.size();i++)blocks[i/width]+=a[i];
    }
    void update(int i,long long value){if(i<0||i>=(int)a.size())throw out_of_range("bad index");blocks[i/width]+=value-a[i];a[i]=value;}
    long long query(int l,int r)const{if(l<0||r>=(int)a.size()||l>r)throw out_of_range("bad range");long long sum=0;
        while(l<=r&&l%width)sum+=a[l++];while(l+width-1<=r){sum+=blocks[l/width];l+=width;}while(l<=r)sum+=a[l++];return sum;}
};
set<int> approximateVertexCover(const vector<pair<int,int>>& edges){
    set<int> cover;for(auto [u,v]:edges)if(!cover.count(u)&&!cover.count(v)){cover.insert(u);cover.insert(v);}return cover;
}
void quicksort(vector<int>&a,int l,int r,mt19937&gen){
    if(l>=r)return;uniform_int_distribution<int>pick(l,r);int pivot=a[pick(gen)],i=l,j=r;
    while(i<=j){while(a[i]<pivot)i++;while(a[j]>pivot)j--;if(i<=j)swap(a[i++],a[j--]);}
    if(l<j)quicksort(a,l,j,gen);if(i<r)quicksort(a,i,r,gen);
}
int main(){
    vector<int> values{3,34,4,12,5,2},data{1,2,1,3,2,2,1};
    cout<<"subset sum 9: "<<boolalpha<<subsetSumExists(values,9)<<'\n';
    auto counts=moDistinct(data,{{0,3},{1,5},{2,6}});cout<<"Mo distinct answers:";for(int x:counts)cout<<' '<<x;
    SqrtRangeSum sq({2,1,5,3,4,7});cout<<"\nsqrt range sum: "<<sq.query(1,4);sq.update(2,10);cout<<" after update: "<<sq.query(1,4);
    auto cover=approximateVertexCover({{1,2},{2,3},{3,4},{4,1}});cout<<"\n2-approx cover:";for(int x:cover)cout<<' '<<x;
    vector<int>a{8,3,7,4,9,2};mt19937 gen(42);quicksort(a,0,a.size()-1,gen);cout<<"\nrandomized quicksort:";for(int x:a)cout<<' '<<x;cout<<'\n';
    return counts==vector<int>({3,3,3})&&subsetSumExists(values,9)?0:1;
}
