#include <algorithm>
#include <cstdint>
#include <iostream>
#include <stdexcept>
using namespace std;using U64=uint64_t;
U64 modPower(U64 a,U64 e,U64 mod){
    if(!mod)throw invalid_argument("modulus must be positive");
    U64 result=1%mod;a%=mod;
    while(e){if(e&1)result=static_cast<U64>((__uint128_t)result*a%mod);a=static_cast<U64>((__uint128_t)a*a%mod);e>>=1;}
    return result;
}
U64 inversePrime(U64 a,U64 p){
    if(p<2||a%p==0)throw invalid_argument("inverse does not exist");
    return modPower(a,p-2,p);
}
U64 phi(U64 n){
    if(!n)throw invalid_argument("phi requires a positive integer");
    U64 result=n,remaining=n;
    for(U64 f=2;f<=remaining/f;f+=(f==2?1:2)){
        if(remaining%f==0){while(remaining%f==0)remaining/=f;result-=result/f;}
    }
    if(remaining>1)result-=result/remaining;return result;
}
U64 combinationModPrime(U64 n,U64 r,U64 p){
    if(r>n||n>=p||p<2)throw invalid_argument("require 0 <= r <= n < prime");
    r=min(r,n-r);U64 numerator=1,denominator=1;
    for(U64 i=1;i<=r;i++){numerator=static_cast<U64>((__uint128_t)numerator*(n-r+i)%p);denominator=static_cast<U64>((__uint128_t)denominator*i%p);}
    return static_cast<U64>((__uint128_t)numerator*inversePrime(denominator,p)%p);
}
int main(){
    constexpr U64 p=1000000007;
    cout<<"5^117 mod p: "<<modPower(5,117,p)<<'\n';
    cout<<"inverse of 3: "<<inversePrime(3,p)<<'\n';
    cout<<"phi(36): "<<phi(36)<<'\n';
    cout<<"C(10,3): "<<combinationModPrime(10,3,p)<<'\n';
    return phi(36)==12&&combinationModPrime(10,3,p)==120?0:1;
}
