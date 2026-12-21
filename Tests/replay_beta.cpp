#include "GlassBoardEngine.hpp"
#include <iostream>
#include <fstream>
#include <sstream>
#include <algorithm>
using namespace std;
int main(int argc,char** argv){
 glassboard::Engine e;
 if(!e.load_lexicon_tsv("Shared/lexicon_en_in.tsv"))return 1;
 for(int k=1;k<argc;k++){
  ifstream f(argv[k]); if(!f)return 2;
  string line;int n=0,first=0,top3=0,errors=0,changed=0,clean=0;
  bool swipe=string(argv[k]).find("swipe")!=string::npos;
  while(getline(f,line)){
   istringstream r(line);string t,p,w,b;
   getline(r,t,'\t');getline(r,p,'\t');getline(r,w,'\t');getline(r,b,'\t');
   vector<glassboard::Candidate> a;
   if(swipe){
    vector<glassboard::Point2D> pts;
    replace(b.begin(),b.end(),',',' ');replace(b.begin(),b.end(),';',' ');
    istringstream path(b);float x,y;
    while(path>>x>>y)pts.push_back({x,y});
    a=e.decode_swipe(pts,stod(w),p);w=t;
   }else a=e.suggest(t,p);
   w=e.to_lower_ascii(w);
   if(!swipe&&w==e.to_lower_ascii(t))clean++;
   bool ok=false;
   for(auto& c:a)if(e.to_lower_ascii(c.word)==w)ok=true;
   top3+=ok;
   string best=a.empty()?(swipe ? string{} : t):e.to_lower_ascii(a[0].word);
   if(!swipe){
    if(a.empty()||!a[0].auto_apply)best=t;
    if(best!=t){changed++;if(e.to_lower_ascii(t)==w)errors++;}
   }
   first+=e.to_lower_ascii(best)==w;n++;
  }
  cout<<argv[k]<<" top1/committed "<<first<<"/"<<n<<" top3 "<<top3<<" edits "<<changed<<" cleanErrors "<<errors<<"/"<<clean<<endl;
 }
}
