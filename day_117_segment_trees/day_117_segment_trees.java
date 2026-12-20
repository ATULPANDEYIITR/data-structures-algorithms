/** Day 117: segment tree with lazy range-add propagation. */
class Day117SegmentTrees {
    private final int n;private final long[] tree,lazy;
    Day117SegmentTrees(long[] values){
        if(values.length==0)throw new IllegalArgumentException("tree needs non-empty values");
        n=values.length;tree=new long[4*n];lazy=new long[4*n];build(1,0,n-1,values);
    }
    private void build(int node,int left,int right,long[] a){
        if(left==right){tree[node]=a[left];return;}int mid=(left+right)/2;
        build(node*2,left,mid,a);build(node*2+1,mid+1,right,a);tree[node]=tree[node*2]+tree[node*2+1];
    }
    private void apply(int node,int left,int right,long d){tree[node]+=d*(right-left+1);lazy[node]+=d;}
    private void push(int node,int left,int right){
        if(lazy[node]!=0&&left!=right){int mid=(left+right)/2;apply(node*2,left,mid,lazy[node]);apply(node*2+1,mid+1,right,lazy[node]);lazy[node]=0;}
    }
    private void validate(int l,int r){if(l<0||r>=n||l>r)throw new IndexOutOfBoundsException("invalid inclusive range");}
    private void add(int node,int left,int right,int ql,int qr,long d){
        if(ql<=left&&right<=qr){apply(node,left,right,d);return;}push(node,left,right);int mid=(left+right)/2;
        if(ql<=mid)add(node*2,left,mid,ql,qr,d);if(qr>mid)add(node*2+1,mid+1,right,ql,qr,d);
        tree[node]=tree[node*2]+tree[node*2+1];
    }
    private long query(int node,int left,int right,int ql,int qr){
        if(ql<=left&&right<=qr)return tree[node];push(node,left,right);int mid=(left+right)/2;long answer=0;
        if(ql<=mid)answer+=query(node*2,left,mid,ql,qr);if(qr>mid)answer+=query(node*2+1,mid+1,right,ql,qr);return answer;
    }
    void rangeAdd(int l,int r,long d){validate(l,r);add(1,0,n-1,l,r,d);}
    long rangeSum(int l,int r){validate(l,r);return query(1,0,n-1,l,r);}
    public static void main(String[] args){
        Day117SegmentTrees st=new Day117SegmentTrees(new long[]{2,1,5,3,4,7});
        System.out.println("sum[1..4] before: "+st.rangeSum(1,4));
        st.rangeAdd(1,3,10);
        System.out.println("sum[1..4] after: "+st.rangeSum(1,4));
        System.out.println("whole sum: "+st.rangeSum(0,5));
        if(st.rangeSum(1,4)!=43||st.rangeSum(0,5)!=52)throw new AssertionError("self-test failed");
    }
}
