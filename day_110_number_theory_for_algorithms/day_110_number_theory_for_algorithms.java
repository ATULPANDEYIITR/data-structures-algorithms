/** Day 110: number-theory primitives. */
class Day110NumberTheoryForAlgorithms {
    static long gcd(long a,long b){
        a=Math.abs(a);b=Math.abs(b);
        while(b!=0){long r=a%b;a=b;b=r;}return a;
    }
    static long lcm(long a,long b){
        if(a==0||b==0)return 0;
        return Math.multiplyExact(a/gcd(a,b),b);
    }
    static boolean isDivisible(long value,long divisor){
        if(divisor==0)throw new ArithmeticException("divisor cannot be zero");
        return value%divisor==0;
    }
    static long modularPower(long base,long exponent,long modulus){
        if(exponent<0||modulus<=0)throw new IllegalArgumentException("invalid exponent or modulus");
        long result=1%modulus;base=Math.floorMod(base,modulus);
        while(exponent>0){
            if((exponent&1)==1)result=(result*base)%modulus;
            base=(base*base)%modulus;exponent>>=1;
        }
        return result;
    }
    public static void main(String[] args){
        System.out.println("gcd(84,30): "+gcd(84,30));
        System.out.println("lcm(21,6): "+lcm(21,6));
        System.out.println("144 divisible by 12: "+isDivisible(144,12));
        System.out.println("7^128 mod 1000000007: "+modularPower(7,128,1_000_000_007));
        if(gcd(84,30)!=6||lcm(21,6)!=42||modularPower(2,10,1000)!=24)throw new AssertionError("self-test failed");
    }
}
