#include "GlassBoardEngine.hpp"
#include <cmath>
#include <limits>
#include <vector>
#include <random>
#include <iostream>
#include <cassert>
using namespace glassboard;using namespace std;
int main(){
 Engine e;e.set_flags(true,true,false);
 assert(e.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false)&&e.mapped_index());
 const float F=numeric_limits<float>::max(),N=numeric_limits<float>::quiet_NaN(),I=numeric_limits<float>::infinity();
 vector<vector<Point2D>> malformed={
  {{.2f,.4f},{F,F},{-F,-F},{.7f,.6f}},
  {{.2f,.4f},{F,F},{.7f,.6f}},
  {{.2f,.4f},{N,.5f},{.7f,.6f}},
  {{.2f,.4f},{I,.5f},{.7f,.6f}},
  {{.2f,.4f},{.2f,.4f},{.2f,.4f}},
 };
 for(size_t i=0;i<malformed.size();++i){
  vector<double> ts;for(size_t k=0;k<malformed[i].size();++k)ts.push_back(k*90.);
  cerr<<"malformed "<<i<<flush;
  auto r=e.decode_swipe(malformed[i],360.,"",3,ts.data(),.62);
  cerr<<" candidates="<<r.size();
#ifdef EXPECT_SAFE
  assert(r.empty());
#endif
  for(const auto& x:r)cerr<<" "<<x.word<<":"<<x.score;
  cerr<<endl;
 }
 #ifdef EXPECT_SAFE
 mt19937 corrupt(301060);
 for(int n=0;n<64;n++){
  float v=std::ldexp(1.f,5+corrupt()%115);
  const vector<Point2D> bad={{.12f,.51f},{v,-v},{.61f,.68f}};
  assert(e.decode_swipe(bad,360.,"",3,nullptr,.62).empty());
 }
#endif
 const vector<Point2D> p={{.2f,.4f},{.32f,.42f},{.47f,.51f},{.61f,.57f},{.7f,.6f}};
 for(double d:{-10.,0.,59.,60.,360.,numeric_limits<double>::infinity(),numeric_limits<double>::quiet_NaN()}){
  auto r=e.decode_swipe(p,d,"",3,nullptr,.62);
  for(auto& x:r)assert(isfinite(x.score));
 }
 // Valid-sized noisy input outside rectangular key rows, timestamps that
 // are non-monotonic or non-finite, context switches and learning resets.
 mt19937 rng(301059);uniform_real_distribution<float> xy(-.2f,1.2f);
 unsigned calls=0;
 for(unsigned i=0;i<150;++i){
  vector<Point2D> points;vector<double> ts;
  unsigned n=3+rng()%90;
  for(unsigned j=0;j<n;++j){points.push_back({xy(rng),xy(rng)});ts.push_back(j*17.);}
  if(i%7==0)ts[n/2]=-5;
  if(i%11==0)ts[n/2]=numeric_limits<double>::quiet_NaN();
  const auto v=e.decode_swipe(points,350.,"kal bhai",3,ts.data(),.62);
  assert(v.size()<=3);
  for(auto& x:v)assert(isfinite(x.score));
  const auto typed=e.suggest(i%2?"frfrfr":"pendding","kal bhai",3);
  for(auto& x:typed)assert(isfinite(x.score));
  if(i%5==0){e.add_personal_word("nawabi",true);e.record_rejection("pendding","pending");}
  if(i%9==0)e.clear_personal_words();
  ++calls;
 }
 cerr<<"valid-sized mixed fuzz calls "<<calls<<endl;
}
