/** Day 113: extended Euclid and the Chinese Remainder Theorem. */
class Day113AdvancedNumberTheory {
    record Bezout(long gcd,long x,long y) {}
    record Congruence(long value,long modulus) {}
    static Bezout extendedGcd(long a,long b){
        long oldR=Math.abs(a),r=Math.abs(b),oldS=1,s=0,oldT=0,t=1;
        while(r!=0){long q=oldR/r;long nr=oldR-q*r;oldR=r;r=nr;long ns=oldS-q*s;oldS=s;s=ns;long nt=oldT-q*t;oldT=t;t=nt;}
        return new Bezout(oldR,a<0?-oldS:oldS,b<0?-oldT:oldT);
    }
    static long inverse(long a,long modulus){
        if(modulus<=1)throw new IllegalArgumentException("modulus must exceed one");
        Bezout e=extendedGcd(a,modulus);if(e.gcd()!=1)throw new IllegalArgumentException("inverse does not exist");
        return Math.floorMod(e.x(),modulus);
    }
    static Congruence crt(long[] residues,long[] moduli){
        if(residues.length==0||residues.length!=moduli.length)throw new IllegalArgumentException("invalid congruence lists");
        long value=0,product=1;
        for(int i=0;i<residues.length;i++){
            long m=moduli[i];if(m<=1||extendedGcd(product,m).gcd()!=1)throw new IllegalArgumentException("moduli must be pairwise coprime");
            long step=Math.floorMod((residues[i]-value)*inverse(product,m),m);
            value=Math.addExact(value,Math.multiplyExact(product,step));
            product=Math.multiplyExact(product,m);value=Math.floorMod(value,product);
        }
        return new Congruence(value,product);
    }
    public static void main(String[] args){
        Bezout e=extendedGcd(30,18);Congruence c=crt(new long[]{2,3,2},new long[]{3,5,7});
        System.out.println("extended gcd: "+e);
        System.out.println("inverse of 3 mod 11: "+inverse(3,11));
        System.out.println("CRT solution: "+c);
        if(30*e.x()+18*e.y()!=e.gcd()||c.value()!=23||c.modulus()!=105)throw new AssertionError("self-test failed");
    }
}
