/** Day 112: modular arithmetic and combinatorics. */
class Day112ModularArithmetic {
    static long modPower(long base,long exponent,long mod){
        if(exponent<0||mod<=0)throw new IllegalArgumentException("invalid exponent or modulus");
        long result=1%mod;base=Math.floorMod(base,mod);
        while(exponent>0){if((exponent&1)==1)result=result*base%mod;base=base*base%mod;exponent>>=1;}
        return result;
    }
    static long inversePrime(long value,long prime){
        if(prime<2||value%prime==0)throw new IllegalArgumentException("inverse does not exist");
        return modPower(value,prime-2,prime);
    }
    static long phi(long number){
        if(number<1)throw new IllegalArgumentException("input must be positive");
        long result=number,remaining=number;
        for(long f=2;f<=remaining/f;f+=(f==2?1:2)){
            if(remaining%f==0){while(remaining%f==0)remaining/=f;result-=result/f;}
        }
        if(remaining>1)result-=result/remaining;return result;
    }
    static long combination(long n,long r,long prime){
        if(r<0||r>n||n>=prime)throw new IllegalArgumentException("require 0 <= r <= n < prime");
        r=Math.min(r,n-r);long numerator=1,denominator=1;
        for(long i=1;i<=r;i++){numerator=numerator*(n-r+i)%prime;denominator=denominator*i%prime;}
        return numerator*inversePrime(denominator,prime)%prime;
    }
    public static void main(String[] args){
        long p=1_000_000_007L;
        System.out.println("5^117 mod p: "+modPower(5,117,p));
        System.out.println("inverse of 3: "+inversePrime(3,p));
        System.out.println("phi(36): "+phi(36));
        System.out.println("C(10,3): "+combination(10,3,p));
        if(phi(36)!=12||combination(10,3,p)!=120)throw new AssertionError("self-test failed");
    }
}
