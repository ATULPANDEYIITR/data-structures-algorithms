import java.util.Arrays;
import java.util.TreeSet;

/** Day 118: point-update Fenwick tree and two-tree range updates. */
class Day118FenwickTreeAndAdvancedRangeQueries {
    static class Fenwick{
        final int n;final long[] bit;
        Fenwick(int n){if(n<1)throw new IllegalArgumentException("size must be positive");this.n=n;bit=new long[n+1];}
        void add(int index,long delta){if(index<1||index>n)throw new IndexOutOfBoundsException("index outside tree");for(int i=index;i<=n;i+=i&-i)bit[i]+=delta;}
        long prefixSum(int index){if(index<0||index>n)throw new IndexOutOfBoundsException("prefix endpoint outside tree");long sum=0;for(int i=index;i>0;i-=i&-i)sum+=bit[i];return sum;}
        long rangeSum(int l,int r){if(l<1||r>n||l>r)throw new IndexOutOfBoundsException("invalid range");return prefixSum(r)-prefixSum(l-1);}
    }
    static class RangeFenwick{
        final int n;final Fenwick one,two;
        RangeFenwick(int n){this.n=n;one=new Fenwick(n);two=new Fenwick(n);}
        void internalAdd(int i,long d){if(i<=n){one.add(i,d);two.add(i,d*(i-1));}}
        void addRange(int l,int r,long d){if(l<1||r>n||l>r)throw new IndexOutOfBoundsException("invalid range");internalAdd(l,d);if(r+1<=n){one.add(r+1,-d);two.add(r+1,-d*r);}}
        long prefixSum(int i){return one.prefixSum(i)*i-two.prefixSum(i);}
        long rangeSum(int l,int r){if(l<1||r>n||l>r)throw new IndexOutOfBoundsException("invalid range");return prefixSum(r)-prefixSum(l-1);}
    }
    public static void main(String[] args){
        Fenwick bit=new Fenwick(5);int[] a={3,2,4,1,5};for(int i=0;i<a.length;i++)bit.add(i+1,a[i]);
        RangeFenwick range=new RangeFenwick(5);int[] initial={3,2,4,1,5};for(int i=0;i<initial.length;i++)range.addRange(i+1,i+1,initial[i]);range.addRange(2,4,10);
        System.out.println("prefix through 3: "+bit.prefixSum(3));
        System.out.println("range sum [2,5]: "+bit.rangeSum(2,5));
        System.out.println("range add then sum [2,5]: "+range.rangeSum(2,5));
        TreeSet<Integer> compressed=new TreeSet<>(Arrays.asList(50,10,50,30,10));
        System.out.println("compressed coordinates: "+compressed);
        if(bit.rangeSum(2,5)!=12||range.rangeSum(2,5)!=42)throw new AssertionError("self-test failed");
    }
}
