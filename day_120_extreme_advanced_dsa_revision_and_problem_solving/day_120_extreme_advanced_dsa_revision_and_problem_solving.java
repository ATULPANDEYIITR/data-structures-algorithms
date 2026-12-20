import java.util.*;

/** Day 120: integrated DSA revision with binary search, Dijkstra, knapsack, and LIS. */
class Day120ExtremeAdvancedDSARevisionAndProblemSolving {
    static int lowerBound(int[] a,int target){int l=0,r=a.length;while(l<r){int m=l+(r-l)/2;if(a[m]<target)l=m+1;else r=m;}return l;}
    record Edge(int to,int weight){}
    static long[] dijkstra(List<List<Edge>> graph,int source){
        int n=graph.size();if(source<0||source>=n)throw new IllegalArgumentException("source outside graph");
        for(List<Edge> edges:graph)for(Edge e:edges)if(e.to()<0||e.to()>=n||e.weight()<0)throw new IllegalArgumentException("invalid edge or negative weight");
        long[] dist=new long[n];Arrays.fill(dist,Long.MAX_VALUE/4);
        PriorityQueue<long[]> pq=new PriorityQueue<>(Comparator.comparingLong(a->a[0]));dist[source]=0;pq.add(new long[]{0,source});
        while(!pq.isEmpty()){long[] state=pq.remove();long d=state[0];int u=(int)state[1];if(d!=dist[u])continue;
            for(Edge e:graph.get(u))if(d+e.weight()<dist[e.to()]){dist[e.to()]=d+e.weight();pq.add(new long[]{dist[e.to()],e.to()});}}
        return dist;
    }
    static long knapsack01(int[] weights,int[] values,int capacity){
        if(weights.length!=values.length||capacity<0)throw new IllegalArgumentException("invalid knapsack input");
        long[] dp=new long[capacity+1];
        for(int i=0;i<weights.length;i++){if(weights[i]<0)throw new IllegalArgumentException("negative item weight");
            for(int room=capacity;room>=weights[i];room--)dp[room]=Math.max(dp[room],dp[room-weights[i]]+values[i]);}
        return dp[capacity];
    }
    static int lisLength(int[] values){
        int[] tails=new int[values.length];int length=0;
        for(int value:values){int l=0,r=length;while(l<r){int m=(l+r)/2;if(tails[m]<value)l=m+1;else r=m;}
            tails[l]=value;if(l==length)length++;}
        return length;
    }
    public static void main(String[] args){
        int[] sorted={1,3,3,5,8};List<List<Edge>> graph=List.of(
            List.of(new Edge(1,4),new Edge(2,1)),List.of(new Edge(3,1),new Edge(4,7)),
            List.of(new Edge(1,2),new Edge(3,5)),List.of(new Edge(4,3)),List.of());
        System.out.println("lower_bound: "+lowerBound(sorted,3));
        System.out.println("Dijkstra: "+Arrays.toString(dijkstra(graph,0)));
        System.out.println("0/1 knapsack: "+knapsack01(new int[]{2,3,4,5},new int[]{3,4,5,6},5));
        System.out.println("LIS length: "+lisLength(new int[]{10,9,2,5,3,7,101,18}));
        if(knapsack01(new int[]{2,3,4,5},new int[]{3,4,5,6},5)!=7||lisLength(new int[]{10,9,2,5,3,7,101,18})!=4)throw new AssertionError("self-test failed");
    }
}
