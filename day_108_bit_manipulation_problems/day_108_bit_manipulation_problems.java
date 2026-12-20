import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/** Day 108: common bit manipulation problem patterns. */
class Day108BitManipulationProblems {
    static int countSetBits(long value) {
        if(value<0) throw new IllegalArgumentException("value must be non-negative");
        int count=0; while(value!=0){ value&=value-1; count++; } return count;
    }
    static long singleNumber(long[] values) { long answer=0; for(long x:values) answer^=x; return answer; }
    static long[] twoSingleNumbers(long[] values) {
        long combined=singleNumber(values);
        if(combined==0) throw new IllegalArgumentException("two different unique values are required");
        long bit=combined & -combined, first=0, second=0;
        for(long x:values){ if((x&bit)!=0) first^=x; else second^=x; }
        return first<=second?new long[]{first,second}:new long[]{second,first};
    }
    static List<List<Integer>> subsets(int[] values) {
        if(values.length>20) throw new IllegalArgumentException("at most 20 values are supported");
        List<List<Integer>> answer=new ArrayList<>();
        for(int mask=0;mask<(1<<values.length);mask++){
            List<Integer> subset=new ArrayList<>();
            for(int i=0;i<values.length;i++) if((mask&(1<<i))!=0) subset.add(values[i]);
            answer.add(subset);
        }
        return answer;
    }
    static long updateBit(long value,int position,String operation) {
        if(value<0||position<0||position>=63) throw new IllegalArgumentException("invalid value or position");
        long bit=1L<<position;
        return switch(operation){
            case "set" -> value|bit; case "clear" -> value&~bit;
            case "toggle" -> value^bit; case "test" -> (value&bit)!=0?1:0;
            default -> throw new IllegalArgumentException("unknown bit operation");
        };
    }
    public static void main(String[] args) {
        long[] paired={4,1,2,1,2}, unique={2,4,7,9,2,4};
        System.out.println("single number: "+singleNumber(paired));
        System.out.println("two single numbers: "+Arrays.toString(twoSingleNumbers(unique)));
        System.out.println("set bits in 29: "+countSetBits(29));
        System.out.println("subsets: "+subsets(new int[]{1,2,3}));
        System.out.println("set bit 3 in 5: "+updateBit(5,3,"set"));
        System.out.println("toggle bit 0 in 5: "+updateBit(5,0,"toggle"));
        if(singleNumber(paired)!=4||countSetBits(29)!=4) throw new AssertionError("self-test failed");
    }
}
