#include <iostream>
#include <string>
#include <vector>
using namespace std;
vector<int> prefixFunction(const string& pattern){
    vector<int> lps(pattern.size(),0);int matched=0;
    for(int i=1;i<(int)pattern.size();++i){
        while(matched>0&&pattern[i]!=pattern[matched])matched=lps[matched-1];
        if(pattern[i]==pattern[matched])++matched;
        lps[i]=matched;
    }
    return lps;
}
vector<int> kmpSearch(const string& text,const string& pattern){
    vector<int> matches;
    if(pattern.empty()){for(int i=0;i<=(int)text.size();++i)matches.push_back(i);return matches;}
    vector<int> lps=prefixFunction(pattern);int i=0,j=0;
    while(i<(int)text.size()){
        if(text[i]==pattern[j]){++i;++j;}
        if(j==(int)pattern.size()){matches.push_back(i-j);j=lps[j-1];}
        else if(i<(int)text.size()&&text[i]!=pattern[j]){if(j)j=lps[j-1];else ++i;}
    }
    return matches;
}
int main(){
    string text="ABABDABACDABABCABAB",pattern="ABABCABAB";
    auto lps=prefixFunction(pattern),matches=kmpSearch(text,pattern);
    cout<<"LPS:";for(int v:lps)cout<<' '<<v;
    cout<<"\nmatches:";for(int v:matches)cout<<' '<<v;cout<<'\n';
    return matches==vector<int>({10})?0:1;
}
