import java.util.Arrays;

/** Day 116: Z algorithm, suffix-array doubling, and LCP construction. */
class Day116AdvancedStringAlgorithms {
    static int[] zAlgorithm(String s){
        int n=s.length();int[] z=new int[n];int left=0,right=0;
        for(int i=1;i<n;i++){
            if(i<=right)z[i]=Math.min(right-i+1,z[i-left]);
            while(i+z[i]<n&&s.charAt(z[i])==s.charAt(i+z[i]))z[i]++;
            if(i+z[i]-1>right){left=i;right=i+z[i]-1;}
        }
        if(n>0)z[0]=n;return z;
    }
    static int[] suffixArray(String s){
        int n=s.length();Integer[] boxed=new Integer[n];int[] rank=new int[n],next=new int[n];
        for(int i=0;i<n;i++){boxed[i]=i;rank[i]=s.charAt(i);}
        for(int width=1;width<n;width*=2){
            final int w=width;final int[] current=rank;
            Arrays.sort(boxed,(a,b)->{int first=Integer.compare(current[a],current[b]);if(first!=0)return first;
                return Integer.compare(a+w<n?current[a+w]:-1,b+w<n?current[b+w]:-1);});
            next[boxed[0]]=0;
            for(int i=1;i<n;i++){
                int a=boxed[i-1],b=boxed[i];
                boolean different=rank[a]!=rank[b]||(a+width<n?rank[a+width]:-1)!=(b+width<n?rank[b+width]:-1);
                next[b]=next[a]+(different?1:0);
            }
            rank=next.clone();if(rank[boxed[n-1]]==n-1)break;
        }
        return Arrays.stream(boxed).mapToInt(Integer::intValue).toArray();
    }
    static int[] lcpArray(String s,int[] sa){
        int n=s.length();int[] rank=new int[n],lcp=new int[n];for(int i=0;i<n;i++)rank[sa[i]]=i;int matched=0;
        for(int i=0;i<n;i++){int order=rank[i];if(order==0)continue;int j=sa[order-1];
            while(i+matched<n&&j+matched<n&&s.charAt(i+matched)==s.charAt(j+matched))matched++;
            lcp[order]=matched;if(matched>0)matched--;
        }return lcp;
    }
    static String longestRepeated(String s){
        if(s.isEmpty())return "";int[] sa=suffixArray(s),lcp=lcpArray(s,sa);int best=0;
        for(int i=1;i<lcp.length;i++)if(lcp[i]>lcp[best])best=i;
        return s.substring(sa[best],sa[best]+lcp[best]);
    }
    public static void main(String[] args){
        String s="banana";int[] sa=suffixArray(s);
        System.out.println("Z array: "+Arrays.toString(zAlgorithm("abacaba")));
        System.out.println("suffix array: "+Arrays.toString(sa));
        System.out.println("LCP: "+Arrays.toString(lcpArray(s,sa)));
        System.out.println("longest repeated: "+longestRepeated(s));
        if(!longestRepeated(s).equals("ana"))throw new AssertionError("self-test failed");
    }
}
