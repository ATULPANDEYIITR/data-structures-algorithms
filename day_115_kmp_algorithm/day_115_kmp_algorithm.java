import java.util.ArrayList;
import java.util.List;

/** Day 115: Knuth-Morris-Pratt prefix-function matching. */
class Day115KMPAlgorithm {
    static int[] prefixFunction(String pattern){
        int[] lps=new int[pattern.length()];int matched=0;
        for(int i=1;i<pattern.length();i++){
            while(matched>0&&pattern.charAt(i)!=pattern.charAt(matched))matched=lps[matched-1];
            if(pattern.charAt(i)==pattern.charAt(matched))matched++;
            lps[i]=matched;
        }
        return lps;
    }
    static List<Integer> search(String text,String pattern){
        List<Integer> matches=new ArrayList<>();
        if(pattern.isEmpty()){for(int i=0;i<=text.length();i++)matches.add(i);return matches;}
        int[] lps=prefixFunction(pattern);int i=0,j=0;
        while(i<text.length()){
            if(text.charAt(i)==pattern.charAt(j)){i++;j++;}
            if(j==pattern.length()){matches.add(i-j);j=lps[j-1];}
            else if(i<text.length()&&text.charAt(i)!=pattern.charAt(j)){if(j>0)j=lps[j-1];else i++;}
        }
        return matches;
    }
    public static void main(String[] args){
        String text="ABABDABACDABABCABAB",pattern="ABABCABAB";
        System.out.println("LPS: "+java.util.Arrays.toString(prefixFunction(pattern)));
        System.out.println("matches: "+search(text,pattern));
        if(!search(text,pattern).equals(List.of(10)))throw new AssertionError("self-test failed");
    }
}
