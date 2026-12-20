import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/** Day 109: Held-Karp bitmask dynamic programming. */
class Day109AdvancedBitmasking {
    record Tour(long cost,List<Integer> route) {}
    static Tour minimumTour(long[][] cost) {
        int n=cost.length;
        if(n<2||n>15) throw new IllegalArgumentException("vertex count must be 2..15");
        for(long[] row:cost) if(row.length!=n) throw new IllegalArgumentException("matrix must be square");
        int states=1<<n; long inf=Long.MAX_VALUE/4;
        long[][] dp=new long[states][n]; int[][] parent=new int[states][n];
        for(int m=0;m<states;m++){ java.util.Arrays.fill(dp[m],inf); java.util.Arrays.fill(parent[m],-1); }
        dp[1][0]=0;
        for(int mask=1;mask<states;mask++) if((mask&1)!=0)
            for(int last=0;last<n;last++) if(dp[mask][last]!=inf)
                for(int next=1;next<n;next++){
                    int bit=1<<next; if((mask&bit)!=0) continue;
                    int nextMask=mask|bit; long candidate=dp[mask][last]+cost[last][next];
                    if(candidate<dp[nextMask][next]){dp[nextMask][next]=candidate;parent[nextMask][next]=last;}
                }
        int full=states-1,last=-1; long best=inf;
        for(int j=1;j<n;j++) if(dp[full][j]!=inf&&dp[full][j]+cost[j][0]<best){best=dp[full][j]+cost[j][0];last=j;}
        if(last<0) throw new IllegalStateException("no Hamiltonian tour exists");
        List<Integer> route=new ArrayList<>(); route.add(last); int mask=full;
        while(last!=0){int previous=parent[mask][last];mask^=1<<last;last=previous;route.add(last);}
        Collections.reverse(route);route.add(0);return new Tour(best,route);
    }
    static List<Integer> properSubmasks(int mask){
        List<Integer> result=new ArrayList<>();
        for(int sub=(mask-1)&mask;sub!=0;sub=(sub-1)&mask)result.add(sub);
        return result;
    }
    public static void main(String[] args){
        long[][] cost={{0,10,15,20},{10,0,35,25},{15,35,0,30},{20,25,30,0}};
        Tour tour=minimumTour(cost);
        System.out.println("minimum tour: "+tour);
        System.out.println("proper submasks: "+properSubmasks(14));
        if(tour.cost()!=80)throw new AssertionError("self-test failed");
    }
}
