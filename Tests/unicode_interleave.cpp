#include "GlassBoardBridge.h"
#include <array>
#include <cassert>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <fstream>
#include <iostream>
#include <string>
#include <vector>
struct Row{const char* raw;const char* context;};
static const std::array<Row,20> rows{{
 {"hasnt","it really"},{"wasnt","it"},{"isnt","this"},{"dont","please"},{"teh","on"},{"mesage","send a"},{"setings","phone"},
 {"adn","this"},{"recieve","please"},{"rom","custom"},{"sudo",""},{"wasnt","sudo"},{"wapas","kal"},{"nakko","bhai"},
 {"kaiku","bhai"},{"omw","already"},{"Ameerpet","near"},{"file.txt","open"},{"hasn't","it"},{"keyboard","my"}}};
struct Value {std::string word;uint32_t score;bool automatic;bool operator==(const Value&o)const{return word==o.word&&score==o.score&&automatic==o.automatic;}};
std::vector<Value> query(GBEngineHandle*h,const Row&r){
 GBCandidate out[3]{};auto n=gb_engine_suggest(h,r.raw,r.context,out,3);assert(n<=3);std::vector<Value>v;v.reserve(n+1);
 auto add=[&](GBCandidate&c){assert(std::isfinite(c.score));uint32_t s;std::memcpy(&s,&c.score,sizeof(s));v.push_back({c.word,s,c.auto_apply});};
 for(size_t i=0;i<n;++i)add(out[i]);
 auto b=gb_engine_boundary_candidate(h,r.raw,r.context,nullptr,0,out);assert(b<=1);v.push_back({"",0,false});if(b)add(out[0]);return v;
}
int main(int argc,char**argv){
 assert(argc==2);auto*h=gb_engine_create("Shared/lexicon_en_in.tsv");assert(h);gb_engine_set_flags(h,true,true,false);gb_engine_set_mixed_swipe(h,true);
 std::array<std::vector<Value>,rows.size()> expected;for(size_t i=0;i<rows.size();++i)expected[i]=query(h,rows[i]);
 std::ifstream f(argv[1]);assert(f);std::string l;size_t count=0,trims=0;
 while(std::getline(f,l)){
  auto p=l.find('\t');assert(p!=std::string::npos);auto w=l.substr(p+1);GBCandidate output[3]{};auto n=gb_engine_suggest(h,w.c_str(),"",output,3);
  assert((w.size()<=63&&n==1&&std::string(output[0].word)==w&&!output[0].auto_apply)||(w.size()>63&&n==0));
  if(count%128==0){gb_engine_trim_memory(h);++trims;}
  auto i=count%rows.size();assert(query(h,rows[i])==expected[i]);++count;
 }
 assert(count==43600);for(size_t i=0;i<rows.size();++i)assert(query(h,rows[i])==expected[i]);
 gb_engine_destroy(h);std::cout<<count<<" interleaved protected inputs, "<<trims<<" native trims, "<<count+rows.size()<<" exact strip+boundary comparisons across "<<rows.size()<<" ordinary/CLI/contraction/Roman typing examples\n";
}
