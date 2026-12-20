import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Day 111: prime sieves and factorization. */
class Day111PrimeAlgorithms {
    static List<Integer> sieve(int limit){
        if(limit<0)throw new IllegalArgumentException("limit must be non-negative");
        boolean[] prime=new boolean[limit+1];java.util.Arrays.fill(prime,true);
        prime[0]=false;if(limit>=1)prime[1]=false;
        for(int p=2;p*p<=limit;p++)if(prime[p])for(int j=p*p;j<=limit;j+=p)prime[j]=false;
        List<Integer> result=new ArrayList<>();for(int i=2;i<=limit;i++)if(prime[i])result.add(i);return result;
    }
    static List<Integer> segmentedSieve(int left,int right){
        if(left>right||right-left>2_000_000)throw new IllegalArgumentException("invalid or oversized interval");
        left=Math.max(left,2);if(left>right)return List.of();
        List<Integer> base=sieve((int)Math.sqrt(right));boolean[] marked=new boolean[right-left+1];java.util.Arrays.fill(marked,true);
        for(int p:base){long start=Math.max(1L*p*p,((left+p-1L)/p)*p);for(long x=start;x<=right;x+=p)marked[(int)(x-left)]=false;}
        List<Integer> result=new ArrayList<>();for(int i=0;i<marked.length;i++)if(marked[i])result.add(left+i);return result;
    }
    static Map<Long,Integer> factorize(long number){
        if(number<1)throw new IllegalArgumentException("number must be positive");
        Map<Long,Integer> factors=new LinkedHashMap<>();
        for(long d=2;d*d<=number;d+=(d==2?1:2))while(number%d==0){factors.merge(d,1,Integer::sum);number/=d;}
        if(number>1)factors.merge(number,1,Integer::sum);return factors;
    }
    public static void main(String[] args){
        System.out.println("primes through 50: "+sieve(50));
        System.out.println("primes 90..120: "+segmentedSieve(90,120));
        System.out.println("factorization of 756: "+factorize(756));
        if(!sieve(10).equals(List.of(2,3,5,7)))throw new AssertionError("self-test failed");
    }
}
