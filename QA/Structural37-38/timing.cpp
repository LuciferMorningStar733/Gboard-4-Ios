#include "GlassBoardEngine.hpp"
#include <iostream>
#include <fstream>
#include <sstream>
#include <chrono>
#include <random>
#include <algorithm>
using namespace glassboard;using namespace std;
int main(int argc,char**argv){Engine e;e.set_flags(true,true,false);if(!e.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false))return 2;
array<Point2D,26> centers{};int row=0;for(string ks:{"qwertyuiop","asdfghjkl","zxcvbnm"}){float x=row==0?.058f:row==1?.107f:.205f;for(char ch:ks){centers[ch-'a']={x,.409f+row*.162f};x+=.0982f;}row++;}e.set_centers(centers);mt19937 rng(2719026);uniform_real_distribution<float> noise(-1,1);
ifstream t(argv[1]);string l;vector<double> a,b;int n=0;for(int rep=0;rep<3;++rep){t.clear();t.seekg(0);while(getline(t,l)){istringstream in(l);string k,p,w,g;getline(in,k,'\t');getline(in,p,'\t');getline(in,w,'\t');getline(in,g,'\t');vector<Point2D> taps;if(w.find_first_not_of("abcdefghijklmnopqrstuvwxyz")==string::npos)for(char ch:w){auto c=centers[ch-'a'];taps.push_back({c.x+noise(rng)*.033f,c.y+noise(rng)*.050f});}
for(int i=0;i<2;i++){int width=(i+n)%2==0?1:3;auto start=chrono::steady_clock::now();auto res=e.suggest(w,p,width,taps);double us=chrono::duration<double,micro>(chrono::steady_clock::now()-start).count();(width==1?a:b).push_back(us);}++n;}}
for(auto v:{a,b}){sort(v.begin(),v.end());cout<<v.size()<<" p50(us)="<<v[v.size()/2]<<" p95="<<v[v.size()*95/100]<<" p99="<<v[v.size()*99/100]<<endl;}
}
