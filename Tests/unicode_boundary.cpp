#include "GlassBoardBridge.h"
#include <cassert>
#include <cmath>
#include <cstring>
#include <iostream>
#include <fstream>
#include <string>
#include <map>
#include <array>
int main(int argc,char**argv){
 if(argc!=2)return 2;
 std::map<std::string,size_t> groups;size_t valid=0,over=0,ops=0;for(auto lex:{"Shared/lexicon_en_in.tsv",(const char*)nullptr}){
  auto* h=gb_engine_create(lex);assert(h);
  for(bool enabled:{true,false}){
   gb_engine_set_flags(h,enabled,true,false);gb_engine_set_mixed_swipe(h,true);
   std::ifstream f(argv[1]);assert(f);std::string l;
   while(std::getline(f,l)){
    auto p=l.find('\t');assert(p!=std::string::npos);auto group=l.substr(0,p),w=l.substr(p+1);assert(!w.empty());assert(gb_engine_is_protected_token(w.c_str()));
    for(auto ctx:{"","it really","sudo","abhi bhai"}){
     // UIKit never passes a protected token to language actions, but the
     // native ABI itself must retain these literals as a second defence.
     for(bool spatial:{false,true}){
      std::array<GBCandidate,3> out;std::memset(out.data(),0x5a,sizeof(out));std::array<unsigned char,sizeof(out)> prior{};std::memcpy(prior.data(),out.data(),sizeof(out));
      GBPoint pt[2]{{.14f,.42f},{.56f,.73f}};
      size_t n=spatial?gb_engine_suggest_taps(h,w.c_str(),ctx,pt,2,out.data(),3):gb_engine_suggest(h,w.c_str(),ctx,out.data(),3);++ops;
      if(w.size()<=63){if(n!=1 || std::string(out[0].word)!=w || out[0].auto_apply || !std::isfinite(out[0].score)){std::cerr<<"literal mismatch group="<<group<<" bytes="<<w.size()<<" n="<<n<<" auto="<<(n?out[0].auto_apply:0)<<"\n";return 3;}++valid;}
      else {assert(n==0&&std::memcmp(prior.data(),out.data(),sizeof(out))==0);++over;}
      std::memset(out.data(),0x5a,sizeof(out));assert(gb_engine_boundary_candidate(h,w.c_str(),ctx,spatial?pt:nullptr,spatial?2:0,out.data())==0);++ops;
      assert(std::memcmp(prior.data(),out.data(),sizeof(out))==0);
     }
    }
    ++groups[group];
   }
  }
  gb_engine_destroy(h);
 }
 for(auto& kv:groups)std::cout<<kv.first<<' '<<kv.second<<'\n';
 std::cout<<"Exact protected suggestions "<<valid<<", overwidth no-output "<<over<<", bridge calls "<<ops<<", zero auto rewrites, mapped and built-in fallback\n";
}
