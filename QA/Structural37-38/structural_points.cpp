#include "GlassBoardEngine.hpp"
#include <fstream>
#include <sstream>
#include <iostream>
#include <random>
#include <iomanip>
using namespace glassboard;using namespace std;
static string commit(const vector<Candidate>&a,const string&raw){return !a.empty()&&a[0].auto_apply?a[0].word:raw;}
int main(int argc,char**argv){Engine e;e.set_flags(true,true,false);if(!e.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false))return 2;
array<Point2D,26> centers{};int row=0;for(string ks:{"qwertyuiop","asdfghjkl","zxcvbnm"}){float x=row==0?.058f:row==1?.107f:.205f;for(char ch:ks){centers[ch-'a']={x,.409f+row*.162f};x+=.0982f;}row++;}e.set_centers(centers);mt19937 rng(2719026);uniform_real_distribution<float> noise(-1,1);
ifstream t(argv[1]);string l;while(getline(t,l)){istringstream in(l);string k,p,w,g;getline(in,k,'\t');getline(in,p,'\t');getline(in,w,'\t');getline(in,g,'\t');vector<Point2D> taps;for(char ch:w){auto c=centers[ch-'a'];taps.push_back({c.x+noise(rng)*.033f,c.y+noise(rng)*.050f});}
auto a=e.suggest(w,p,1,taps),b=e.suggest(w,p,3,taps);auto x=commit(a,w),y=commit(b,w);if(w=="depeding"||w=="descides"||w=="creaates"){cout<<k<<'\t'<<p<<'\t'<<w<<'\t'<<g<<'\t'<<x<<'\t'<<y;for(auto q:taps)cout<<'\t'<<setprecision(9)<<q.x<<','<<q.y;cout<<'\n';}}}
