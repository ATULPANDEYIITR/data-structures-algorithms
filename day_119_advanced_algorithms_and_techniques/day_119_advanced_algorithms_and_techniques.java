import java.util.*;

/** Day 119: meet-in-the-middle, Mo's offline queries, square-root blocks, and 2-approximation. */
class Day119AdvancedAlgorithmsAndTechniques {
    static List<Long> subsetSums(int[] a,int l,int r){List<Long>s=new ArrayList<>();s.add(0L);for(int i=l;i<r;i++){int n=s.size();for(int j=0;j<n;j++)s.add(s.get(j)+a[i]);}return s;}
    static boolean subsetSumExists(int[] a,long target){
        if(a.length>40)throw new IllegalArgumentException("input limited to 40 values");int mid=a.length/2;
        List<Long> left=subsetSums(a,0,mid),right=subsetSums(a,mid,a.length);Collections.sort(right);
        for(long x:left)if(Collections.binarySearch(right,target-x)>=0)return true;return false;
    }
    static int[] moDistinct(int[] a,int[][] queries){
        int block=Math.max(1,(int)Math.sqrt(a.length));Integer[] order=new Integer[queries.length];for(int i=0;i<order.length;i++)order[i]=i;
        Arrays.sort(order,(x,y)->{int bx=queries[x][0]/block,by=queries[y][0]/block;if(bx!=by)return bx-by;return bx%2==0?queries[x][1]-queries[y][1]:queries[y][1]-queries[x][1];});
        Map<Integer,Integer> freq=new HashMap<>();int[] answer=new int[queries.length];int distinct=0,left=0,right=-1;
        for(int id:order){int l=queries[id][0],r=queries[id][1];if(l<0||r>=a.length||l>r)throw new IndexOutOfBoundsException("invalid query");
            while(left>l){int v=a[--left],c=freq.getOrDefault(v,0)+1;freq.put(v,c);if(c==1)distinct++;}
            while(right<r){int v=a[++right],c=freq.getOrDefault(v,0)+1;freq.put(v,c);if(c==1)distinct++;}
            while(left<l){int v=a[left++],c=freq.get(v)-1;freq.put(v,c);if(c==0)distinct--;}
            while(right>r){int v=a[right--],c=freq.get(v)-1;freq.put(v,c);if(c==0)distinct--;}
            answer[id]=distinct;
        }return answer;
    }
    static class SqrtRangeSum{
        int n,width;long[] a,blocks;
        SqrtRangeSum(long[] values){if(values.length==0)throw new IllegalArgumentException("empty data");a=values.clone();n=a.length;width=Math.max(1,(int)Math.sqrt(n)+1);blocks=new long[(n+width-1)/width];for(int i=0;i<n;i++)blocks[i/width]+=a[i];}
        void update(int i,long value){if(i<0||i>=n)throw new IndexOutOfBoundsException();blocks[i/width]+=value-a[i];a[i]=value;}
        long query(int l,int r){if(l<0||r>=n||l>r)throw new IndexOutOfBoundsException();long sum=0;while(l<=r&&l%width!=0)sum+=a[l++];while(l+width-1<=r){sum+=blocks[l/width];l+=width;}while(l<=r)sum+=a[l++];return sum;}
    }
    static Set<Integer> approximateVertexCover(int[][] edges){Set<Integer> cover=new TreeSet<>();for(int[] e:edges)if(!cover.contains(e[0])&&!cover.contains(e[1])){cover.add(e[0]);cover.add(e[1]);}return cover;}
    static void quicksort(int[] a,int l,int r,Random random){
        if(l>=r)return;int pivot=a[l+random.nextInt(r-l+1)],i=l,j=r;
        while(i<=j){while(a[i]<pivot)i++;while(a[j]>pivot)j--;if(i<=j){int t=a[i];a[i++]=a[j];a[j--]=t;}}
        if(l<j)quicksort(a,l,j,random);if(i<r)quicksort(a,i,r,random);
    }
    public static void main(String[] args){
        int[] values={3,34,4,12,5,2},data={1,2,1,3,2,2,1};int[][] queries={{0,3},{1,5},{2,6}};
        System.out.println("subset sum 9: "+subsetSumExists(values,9));
        System.out.println("Mo distinct answers: "+Arrays.toString(moDistinct(data,queries)));
        SqrtRangeSum sq=new SqrtRangeSum(new long[]{2,1,5,3,4,7});System.out.println("sqrt sum: "+sq.query(1,4));sq.update(2,10);System.out.println("after update: "+sq.query(1,4));
        System.out.println("2-approx cover: "+approximateVertexCover(new int[][]{{1,2},{2,3},{3,4},{4,1}}));
        int[] a={8,3,7,4,9,2};quicksort(a,0,a.length-1,new Random(42));System.out.println("randomized quicksort: "+Arrays.toString(a));
        if(!subsetSumExists(values,9)||!Arrays.equals(moDistinct(data,queries),new int[]{3,3,3}))throw new AssertionError("self-test failed");
    }
}
