#include "GlassBoardEngine.hpp"
#include <iostream>
#include <fstream>
#include <sstream>
#include <vector>
#include <algorithm>
#include <random>
#include <cmath>
#include <chrono>
using namespace glassboard;using namespace std;
int main(int argc,char**argv){
 Engine e; e.set_flags(true,true,false);
 if(!e.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false))return 2;
 array<Point2D,26> centers{};int row=0;
 for(string ks:{"qwertyuiop","asdfghjkl","zxcvbnm"}){float x=row==0?.058f:row==1?.107f:.205f;for(char ch:ks){centers[ch-'a']={x,.409f+row*.162f};x+=.0982f;}row++;}
 e.set_centers(centers);
 mt19937 rng(2719026);uniform_real_distribution<float> noise(-1,1);
 string line;ifstream t(argv[1]);
 while(getline(t,line)){istringstream a(line);string k,p,w,g;getline(a,k,'\t');getline(a,p,'\t');getline(a,w,'\t');getline(a,g,'\t');
 vector<Point2D> taps; bool ascii=w.find_first_not_of("abcdefghijklmnopqrstuvwxyz")==string::npos;
 if(ascii) for(char ch:w){auto c=centers[ch-'a'];taps.push_back({c.x+noise(rng)*.033f,c.y+noise(rng)*.050f});}
 auto start=chrono::steady_clock::now(); auto v=e.suggest(w,p,3,taps);auto end=chrono::steady_clock::now();string b=v.size()&&v[0].auto_apply?v[0].word:w;
 bool top=any_of(v.begin(),v.end(),[&](auto &c){return c.word==g;});
 cout<<"tap\t"<<k<<'\t'<<w<<'\t'<<g<<'\t'<<b<<'\t'<<top<<'\t'<<chrono::duration<double,milli>(end-start).count()<<'\t'; for(auto &c:v) cout<<c.word<<":"<<c.auto_apply<<"|";cout<<'\n';
 }
 ifstream s(argv[2]);while(getline(s,line)){
  for(int style=0;style<3;style++){
   float drift=style==0?.008f:style==1?.020f:.035f,dx=.012f*noise(rng),dy=.020f*noise(rng);
   vector<Point2D> pts;double ms=0;vector<double> times;
   for(char ch:line){auto b=centers[ch-'a'];b.x+=dx+drift*noise(rng);b.y+=dy+1.5f*drift*noise(rng);
    if(!pts.empty()){auto a=pts.back();for(float f:{.18f,.39f,.69f,.89f}){pts.push_back({a.x+(b.x-a.x)*f,a.y+(b.y-a.y)*f});times.push_back(ms+f*(style==2?55:70));}ms+=(style==2?55:70);}
    pts.push_back(b);times.push_back(ms);
   }
   auto start=chrono::steady_clock::now();auto v=e.decode_swipe(pts,max(ms,240.0),"",3,times.data(),.62);auto end=chrono::steady_clock::now();
   bool top=any_of(v.begin(),v.end(),[&](auto &c){return c.word==line;});
   cout<<"swipe\t"<<style<<'\t'<<line<<'\t'<<line<<'\t'<<(v.empty()?"":v[0].word)<<'\t'<<top<<'\t'<<chrono::duration<double,milli>(end-start).count()<<'\n';
  }
 }
}
