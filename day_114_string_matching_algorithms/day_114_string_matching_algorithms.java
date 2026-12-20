import java.util.ArrayList;
import java.util.List;

/** Day 114: naive pattern matching and Rabin-Karp rolling hash. */
class Day114StringMatchingAlgorithms {
    static List<Integer> naiveSearch(String text,String pattern){
        List<Integer> answer=new ArrayList<>();
        if(pattern.isEmpty()){for(int i=0;i<=text.length();i++)answer.add(i);return answer;}
        for(int i=0;i+pattern.length()<=text.length();i++)if(text.startsWith(pattern,i))answer.add(i);
        return answer;
    }
    static List<Integer> rabinKarp(String text,String pattern){
        final long base=256,mod=1_000_000_007L;
        int n=text.length(),m=pattern.length();List<Integer> answer=new ArrayList<>();
        if(m==0){for(int i=0;i<=n;i++)answer.add(i);return answer;}if(m>n)return answer;
        long high=1,ph=0,th=0;
        for(int i=1;i<m;i++)high=high*base%mod;
        for(int i=0;i<m;i++){ph=(ph*base+pattern.charAt(i))%mod;th=(th*base+text.charAt(i))%mod;}
        for(int i=0;i<=n-m;i++){
            if(ph==th&&text.regionMatches(i,pattern,0,m))answer.add(i);
            if(i<n-m){long outgoing=text.charAt(i)*high%mod;th=(base*(th-outgoing)+text.charAt(i+m))%mod;if(th<0)th+=mod;}
        }
        return answer;
    }
    public static void main(String[] args){
        String text="abracadabra",pattern="abra";
        System.out.println("naive matches: "+naiveSearch(text,pattern));
        System.out.println("Rabin-Karp matches: "+rabinKarp(text,pattern));
        if(!rabinKarp(text,pattern).equals(List.of(0,7)))throw new AssertionError("self-test failed");
    }
}
