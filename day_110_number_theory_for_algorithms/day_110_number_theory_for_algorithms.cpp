#include <iostream>
#include <limits>
#include <stdexcept>
using namespace std;
using U64=unsigned long long;
U64 gcdValue(U64 a,U64 b){while(b){U64 r=a%b;a=b;b=r;}return a;}
U64 lcmValue(U64 a,U64 b){
    if(!a||!b)return 0;
    U64 reduced=a/gcdValue(a,b);
    if(reduced>numeric_limits<U64>::max()/b)throw overflow_error("LCM overflow");
    return reduced*b;
}
bool isDivisible(long long value,long long divisor){
    if(divisor==0)throw domain_error("divisor cannot be zero");
    return value%divisor==0;
}
U64 modularPower(U64 base,U64 exponent,U64 modulus){
    if(!modulus)throw domain_error("modulus must be positive");
    U64 result=1%modulus;base%=modulus;
    while(exponent){
        if(exponent&1)result=static_cast<U64>((__uint128_t)result*base%modulus);
        base=static_cast<U64>((__uint128_t)base*base%modulus);exponent>>=1;
    }
    return result;
}
int main(){
    cout<<"gcd(84,30): "<<gcdValue(84,30)<<'\n';
    cout<<"lcm(21,6): "<<lcmValue(21,6)<<'\n';
    cout<<"144 divisible by 12: "<<boolalpha<<isDivisible(144,12)<<'\n';
    cout<<"7^128 mod 1000000007: "<<modularPower(7,128,1000000007)<<'\n';
    return gcdValue(84,30)==6&&lcmValue(21,6)==42&&modularPower(2,10,1000)==24?0:1;
}
