#include <iostream>
#include <stdexcept>
#include <vector>
using namespace std;
class SegmentTree{
    int n;vector<long long> tree,lazy;
    void build(int node,int l,int r,const vector<long long>& a){
        if(l==r){tree[node]=a[l];return;}int m=(l+r)/2;
        build(node*2,l,m,a);build(node*2+1,m+1,r,a);tree[node]=tree[node*2]+tree[node*2+1];
    }
    void apply(int node,int l,int r,long long d){tree[node]+=d*(r-l+1);lazy[node]+=d;}
    void push(int node,int l,int r){
        if(lazy[node]&&l!=r){int m=(l+r)/2;apply(node*2,l,m,lazy[node]);apply(node*2+1,m+1,r,lazy[node]);lazy[node]=0;}
    }
    void add(int node,int l,int r,int ql,int qr,long long d){
        if(ql<=l&&r<=qr){apply(node,l,r,d);return;}push(node,l,r);int m=(l+r)/2;
        if(ql<=m)add(node*2,l,m,ql,qr,d);if(qr>m)add(node*2+1,m+1,r,ql,qr,d);
        tree[node]=tree[node*2]+tree[node*2+1];
    }
    long long query(int node,int l,int r,int ql,int qr){
        if(ql<=l&&r<=qr)return tree[node];push(node,l,r);int m=(l+r)/2;long long ans=0;
        if(ql<=m)ans+=query(node*2,l,m,ql,qr);if(qr>m)ans+=query(node*2+1,m+1,r,ql,qr);return ans;
    }
public:
    explicit SegmentTree(const vector<long long>& a):n(a.size()),tree(4*a.size()),lazy(4*a.size()){
        if(a.empty())throw invalid_argument("tree needs non-empty values");build(1,0,n-1,a);
    }
    void validate(int l,int r){if(l<0||r>=n||l>r)throw out_of_range("invalid inclusive range");}
    void rangeAdd(int l,int r,long long d){validate(l,r);add(1,0,n-1,l,r,d);}
    long long rangeSum(int l,int r){validate(l,r);return query(1,0,n-1,l,r);}
};
int main(){
    SegmentTree st({2,1,5,3,4,7});
    cout<<"sum[1..4] before: "<<st.rangeSum(1,4)<<'\n';
    st.rangeAdd(1,3,10);
    cout<<"sum[1..4] after: "<<st.rangeSum(1,4)<<'\n';
    cout<<"whole sum: "<<st.rangeSum(0,5)<<'\n';
    return st.rangeSum(1,4)==43&&st.rangeSum(0,5)==62?0:1;
}
