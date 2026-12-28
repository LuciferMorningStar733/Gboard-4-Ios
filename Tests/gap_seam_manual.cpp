#include "GlassBoardBridge.h"
#include <array>
#include <vector>
#include <string>
#include <cassert>
#include <cmath>
#include <limits>
#include <iostream>
#include <algorithm>
#include <cstring>

// Original authored synthetic contract, not the TSI research examples.
// This API is deliberately independent of ordinary rank/boundary entry points.
int main(){
 const std::array<GBPoint,26> centers{{{0.1067f,0.571f},{0.5998f,0.733f},{0.4002f,0.733f},{0.3033f,0.571f},{0.2543f,0.409f},{0.4017f,0.571f},{0.5f,0.571f},{0.5983f,0.571f},{0.7457f,0.409f},{0.6967f,0.571f},{0.795f,0.571f},{0.8933f,0.571f},{0.7993f,0.733f},{0.6995f,0.733f},{0.844f,0.409f},{0.9424f,0.409f},{0.0576f,0.409f},{0.3526f,0.409f},{0.205f,0.571f},{0.4509f,0.409f},{0.6474f,0.409f},{0.5f,0.733f},{0.156f,0.409f},{0.3005f,0.733f},{0.5491f,0.409f},{0.2007f,0.733f}}};
 auto* e=gb_engine_create("Shared/lexicon_en_in.tsv");assert(e);gb_engine_set_centers(e,centers.data(),centers.size());gb_engine_set_flags(e,true,true,false);
 auto points=[&](const std::string& w){std::vector<GBPoint> v;for(char c:w)v.push_back(c>='a'&&c<='z'?centers[c-'a']:GBPoint{.5f,.5f});return v;};
 auto same=[](const GBCandidate& a,const GBCandidate& b){return std::strcmp(a.word,b.word)==0 && a.score==b.score && a.auto_apply==b.auto_apply;};
 int attempts=0,offers=0,unchanged=0;std::string sample;uint32_t sampleMask=0;
 for(const auto* phrase:{"in the","on the","to the","of the","for the","and the","at the","thank you","how are","are you","see you","good morning"}){
  std::string expected=phrase;size_t i=expected.find(' ');
  for(char c:std::string("zxcvbnm")){
   auto raw=expected;raw[i]=c;auto p=points(raw);p[i].y=.812f;uint32_t mask=uint32_t(1)<<i;
   GBCandidate before[3]{},after[3]{},b0{},b1{},out{};
   auto a=gb_engine_suggest_taps(e,raw.c_str(),"",p.data(),p.size(),before,3);
   auto n0=gb_engine_boundary_candidate(e,raw.c_str(),"",p.data(),p.size(),&b0);
   auto got=gb_engine_gap_seam_suggestion(e,raw.c_str(),"",p.data(),p.size(),mask,&out);
   auto b=gb_engine_suggest_taps(e,raw.c_str(),"",p.data(),p.size(),after,3);
   auto n1=gb_engine_boundary_candidate(e,raw.c_str(),"",p.data(),p.size(),&b1);
   assert(a==b&&n0==n1);for(size_t j=0;j<a;++j)assert(same(before[j],after[j]));
   if(n0)assert(same(b0,b1));
   unchanged++;
   if(got){assert(got==1&&!out.auto_apply&&!n0&&expected==out.word);
    for(size_t j=0;j<a;++j)assert(expected!=before[j].word);
    if(sample.empty()){sample=raw;sampleMask=mask;}offers++;
   }
   GBCandidate sent{};std::strcpy(sent.word,"sentinel");sent.auto_apply=true;
   assert(!gb_engine_gap_seam_suggestion(e,raw.c_str(),"",p.data(),p.size(),0,&sent));
   assert(std::strcmp(sent.word,"sentinel")==0&&sent.auto_apply);
   assert(!gb_engine_gap_seam_suggestion(e,raw.c_str(),"",p.data(),p.size(),uint32_t(1)<<p.size(),&sent));
   assert(!gb_engine_gap_seam_suggestion(e,raw.c_str(),"",p.data(),p.size(),7,&sent));
   assert(!gb_engine_gap_seam_suggestion(e,raw.c_str(),"",p.data(),p.size()-1,mask,&sent));
   attempts++;
  }
 }
 assert(offers>0&&!sample.empty());
 auto p=points(sample);for(size_t i=0;i<p.size();++i)if(sampleMask&(uint32_t(1)<<i))p[i].y=.812f;GBCandidate out{};
 assert(gb_engine_gap_seam_suggestion(e,sample.c_str(),"",p.data(),p.size(),sampleMask,&out)==1&&!out.auto_apply);
 assert(!gb_engine_gap_seam_suggestion(nullptr,sample.c_str(),"",p.data(),p.size(),sampleMask,&out));
 assert(!gb_engine_gap_seam_suggestion(e,sample.c_str(),"",nullptr,p.size(),sampleMask,&out));
 assert(!gb_engine_gap_seam_suggestion(e,sample.c_str(),"",p.data(),p.size(),sampleMask,nullptr));
 auto bad=p;bad[0].x=std::numeric_limits<float>::quiet_NaN();
 assert(!gb_engine_gap_seam_suggestion(e,sample.c_str(),"",bad.data(),bad.size(),sampleMask,&out));
 bad=p;bad[0].y=1.01f;assert(!gb_engine_gap_seam_suggestion(e,sample.c_str(),"",bad.data(),bad.size(),sampleMask,&out));
 for(auto raw:{std::string("benchmark"),std::string("abcdef.com"),std::string("ABCDEF"),std::string("someone"),std::string("github")}) {
  auto q=points(raw);assert(!gb_engine_gap_seam_suggestion(e,raw.c_str(),"",q.data(),q.size(),4,&out));
 }
 assert(!gb_engine_gap_seam_suggestion(e,sample.c_str(),"$ sudo apt",p.data(),p.size(),sampleMask,&out));
 gb_engine_set_flags(e,false,true,false);assert(!gb_engine_gap_seam_suggestion(e,sample.c_str(),"",p.data(),p.size(),sampleMask,&out));gb_engine_set_flags(e,true,true,false);
 const char rejected[]="some rejected phrase";gb_engine_replace_rejections(e,sample.c_str(),rejected,sizeof(rejected));
 assert(!gb_engine_gap_seam_suggestion(e,sample.c_str(),"",p.data(),p.size(),sampleMask,&out));
 gb_engine_replace_rejections(e,sample.c_str(),nullptr,0);
 gb_engine_add_personal_word(e,sample.c_str(),true);
 assert(!gb_engine_gap_seam_suggestion(e,sample.c_str(),"",p.data(),p.size(),sampleMask,&out));
 std::cout<<"synthetic contract candidates "<<attempts<<" manual offers "<<offers<<" existing ranks/boundaries exact "<<unchanged<<" invalid/protected/rejected/learned checks pass\n";
 gb_engine_destroy(e);return 0;
}
