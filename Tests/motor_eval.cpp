#include "GlassBoardEngine.hpp"
#include <iostream>
#include <fstream>
#include <sstream>
#include <algorithm>
#include <chrono>
using namespace std;using namespace glassboard;
int main(int argc,char**argv){
 Engine e;if(!e.load_lexicon_tsv("Shared/lexicon_en_in.tsv")||!e.mapped_index())return 1;
 ifstream f(argv[1]);string line;
 while(getline(f,line)){istringstream s(line);string group,p,r,w,trace;
  getline(s,group,'\t');getline(s,p,'\t');getline(s,r,'\t');getline(s,w,'\t');getline(s,trace);
  replace(trace.begin(),trace.end(),';',' ');replace(trace.begin(),trace.end(),',',' ');istringstream t(trace);
  vector<Point2D> pts;float x,y;while(t>>x>>y)pts.push_back({x,y});
  auto start=chrono::steady_clock::now();auto out=e.boundary_candidate(r,p,pts);auto us=chrono::duration<double,micro>(chrono::steady_clock::now()-start).count();
  auto a=e.suggest(r,p,3,pts);
  string b=out.empty()?r:out[0].word;string v=a.empty()||!a[0].auto_apply?r:a[0].word;
  string top=a.empty()?"":a[0].word;
  cout<<group<<'\t'<<p<<'\t'<<r<<'\t'<<w<<'\t'<<b<<'\t'<<v<<'\t'<<top<<'\t'<<us<<'\n';
 }
}
