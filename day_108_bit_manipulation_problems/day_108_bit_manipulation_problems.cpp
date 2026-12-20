#include <algorithm>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
using namespace std;
using U64=uint64_t;
unsigned countSetBits(U64 value) { unsigned count=0; while(value){ value&=value-1; ++count; } return count; }
U64 singleNumber(const vector<U64>& values) { U64 answer=0; for(U64 x:values) answer^=x; return answer; }
pair<U64,U64> twoSingleNumbers(const vector<U64>& values) {
    U64 combined=singleNumber(values);
    if(!combined) throw invalid_argument("two different unique values are required");
    U64 bit=combined & (~combined+1), first=0, second=0;
    for(U64 x:values) (x&bit ? first : second)^=x;
    if(first>second) swap(first,second);
    return {first,second};
}
vector<vector<int>> enumerateSubsets(const vector<int>& values) {
    if(values.size()>20) throw invalid_argument("at most 20 values are supported");
    vector<vector<int>> answer;
    for(uint32_t mask=0;mask<(1U<<values.size());++mask) {
        vector<int> subset;
        for(size_t i=0;i<values.size();++i) if(mask&(1U<<i)) subset.push_back(values[i]);
        answer.push_back(move(subset));
    }
    return answer;
}
U64 updateBit(U64 value,unsigned position,const string& operation) {
    if(position>=64) throw out_of_range("bit position must be below 64");
    U64 bit=U64{1}<<position;
    if(operation=="set") return value|bit;
    if(operation=="clear") return value&~bit;
    if(operation=="toggle") return value^bit;
    if(operation=="test") return (value&bit)!=0;
    throw invalid_argument("unknown bit operation");
}
int main() {
    vector<U64> paired{4,1,2,1,2}, unique{2,4,7,9,2,4};
    auto [a,b]=twoSingleNumbers(unique);
    cout<<"single number: "<<singleNumber(paired)<<'\n';
    cout<<"two single numbers: "<<a<<", "<<b<<'\n';
    cout<<"set bits in 29: "<<countSetBits(29)<<'\n';
    cout<<"subset count: "<<enumerateSubsets({1,2,3}).size()<<'\n';
    cout<<"set bit 3 in 5: "<<updateBit(5,3,"set")<<'\n';
    cout<<"toggle bit 0 in 5: "<<updateBit(5,0,"toggle")<<'\n';
    return (singleNumber(paired)==4 && a==7 && b==9 && countSetBits(29)==4)?0:1;
}
