#include "GlassBoardEngine.hpp"
#include <iostream>
#include <iomanip>
#include <fstream>
#include <random>
#include <chrono>
#include <algorithm>
#include <sstream>
using namespace glassboard;using namespace std;
int main(int argc,char**argv){
 Engine e;e.set_flags(true,true,false);
 if(!e.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false)||!e.mapped_index())return 2;
 array<Point2D,26> centers{};int row=0;
 for(string ks:{"qwertyuiop","asdfghjkl","zxcvbnm"}){float x=row==0?.058f:row==1?.107f:.205f;for(char ch:ks){centers[ch-'a']={x,.409f+row*.162f};x+=.0982f;}row++;}
 e.set_centers(centers);
 mt19937 rng(291060);uniform_real_distribution<float> noise(-1,1);
 string line;ifstream f(argv[1]);cout<<setprecision(9);
 while(getline(f,line)){
  istringstream q(line);string group,w;getline(q,group,'\t');getline(q,w,'\t');if(w.empty())continue;
  for(int style=0;style<4;++style){
   const float drift=style==0?0.f:style==1?.014f:style==2?.027f:.038f;
   const float dx=style==0?0.f:.009f*noise(rng),dy=style==0?0.f:.012f*noise(rng);
   const double step=style==2?45:style==3?90:65;
   vector<Point2D> p;vector<double> t;double ms=0;
   for(char c:w){
    auto end=centers[c-'a'];end.x+=dx+drift*noise(rng);end.y+=dy+drift*1.3f*noise(rng);
    if(!p.empty()){
     auto start=p.back();const float bend=style==3?.009f*noise(rng):0;
     for(float a:{.16f,.32f,.5f,.67f,.83f}){p.push_back({start.x+(end.x-start.x)*a+bend*a*(1-a),start.y+(end.y-start.y)*a-bend*a*(1-a)});t.push_back(ms+step*a);}
     ms+=step;
    }
    p.push_back(end);t.push_back(ms);
   }
   auto a=chrono::steady_clock::now();auto v=e.decode_swipe(p,max(ms,240.),"",3,t.data(),.62);auto b=chrono::steady_clock::now();
   cout<<group<<'\t'<<style<<'\t'<<w<<'\t'<<chrono::duration<double,milli>(b-a).count()<<'\t';
   for(auto& c:v)cout<<c.word<<':'<<c.score<<':'<<c.auto_apply<<'|';
   cout<<'\n';
  }
 }
}
