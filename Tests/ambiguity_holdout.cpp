#include "../CoreEngine/GlassBoardEngine.hpp"
#include <iostream>
#include <fstream>
#include <sstream>
#include <vector>
#include <algorithm>
#include <unordered_set>
using namespace glassboard;
using namespace std;
static uint64_t h(string s){uint64_t v=1469598103934665603ull;for(char c:s){v^=uint8_t(c);v*=1099511628211ull;}return v;}
int main(int argc,char**argv){
 Engine e; bool fallback=argc>1&&string(argv[1])=="fallback";
 const bool low=argc>1&&string(argv[1])=="low";
 if(fallback) { if(e.load_lexicon_tsv("/tmp/not-there/lexicon_en_in.tsv",false))return 3; }
 else if(!e.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false))return 2;
 for(auto [prev,token]:vector<pair<string,string>>{{"the","form"},{"the","then"},{"and","then"},{"","huse"},{"","maket"},{"","pacel"},{"","sevice"},{"","bahi"},{"over","thetes"},{"please","tyoinh"},{"this is","suoer"},{"","manully"},{"","cant"},{"","shes"}}){
   for(auto count:{1,3}){ auto items=e.suggest(token,prev,count); cerr<<prev<<"|"<<token<<" count="<<count;for(auto c:items)cerr<<" ["<<c.word<<","<<c.auto_apply<<","<<c.score<<"]";cerr<<"\n"; }
 }
 if(fallback)return 0;
 // Independent deterministic sample of 1200 ordinary dictionary words, not
 // chosen by candidate output. Include omission, insertion, swap and adjacency.
 ifstream f("Shared/lexicon_en_in.tsv");
 vector<pair<uint64_t,string>> sampled;unordered_set<string> lex;
 string line,word; int freq,proper;
 while(getline(f,line)){istringstream in(line);if(!(in>>word>>freq>>proper))continue;
  lex.insert(Engine::to_lower_ascii(word));
  if(!proper&&(low ? (freq>=1500 && freq<3000) : freq>=3000)&&word.size()>=4&&word.size()<=12&&word.find_first_not_of("abcdefghijklmnopqrstuvwxyz")==string::npos)sampled.emplace_back(h(word),word);
 }
 sort(sampled.begin(),sampled.end());if(sampled.size()>1200)sampled.resize(1200);
 for(auto [hash,gold]:sampled){
  const vector<string> rows{"qwertyuiop","asdfghjkl","zxcvbnm"};
  auto test=[&](int kind,string raw){
   if(raw==gold||lex.count(raw))return;
   auto a=e.suggest(raw);
   bool applied=!a.empty()&&a.front().auto_apply;
   cout<<kind<<"\t"<<gold<<"\t"<<raw<<"\t"<<(a.empty()?"":a.front().word)<<"\t"<<applied<<"\n";
  };
  for(int i=0;i<3;i++){
   auto k=1+(hash+i*19)%(gold.size()-2);string t=gold;t.erase(k,1);test(0,t);
   t=gold;t.insert(t.begin()+(i==0?0:i==1?t.size():k),'a'+(hash+i*7)%26);test(1,t);
   t=gold;swap(t[k-1],t[k]);test(2,t);
   t=gold;for(auto r:rows){auto p=r.find(t[k]);if(p!=string::npos){t[k]=r[p==0?1:p-1];break;}}test(3,t);
  }
  auto a=e.suggest(gold);cout<<"4\t"<<gold<<"\t"<<gold<<"\t"<<(a.empty()?"":a.front().word)<<"\t"<<(!a.empty()&&a.front().auto_apply)<<"\n";
 }
}
