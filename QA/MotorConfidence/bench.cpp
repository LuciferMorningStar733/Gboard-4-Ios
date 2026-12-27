#include "GlassBoardEngine.hpp"
#include <algorithm>
#include <chrono>
#include <ctime>
#include <fstream>
#include <iostream>
#include <sstream>
#include <vector>
#include <sys/resource.h>
using namespace glassboard;using namespace std;
struct Row{string raw,prev;vector<Point2D> pts;};
static double cpu(){timespec t;clock_gettime(CLOCK_THREAD_CPUTIME_ID,&t);return t.tv_sec*1e6+t.tv_nsec*1e-3;}
int main(int argc,char**argv){Engine e;if(!e.load_lexicon_tsv("Shared/lexicon_en_in.tsv")||!e.mapped_index())return 1;ifstream f(argv[1]);string line;vector<Row> rows;while(getline(f,line)){istringstream s(line);Row r;string tag,word,trace;getline(s,tag,'\t');getline(s,r.prev,'\t');getline(s,r.raw,'\t');getline(s,word,'\t');getline(s,trace);replace(trace.begin(),trace.end(),';',' ');replace(trace.begin(),trace.end(),',',' ');istringstream t(trace);float x,y;while(t>>x>>y)r.pts.push_back({x,y});rows.push_back(std::move(r));}size_t accepted=0;for(size_t i=0;i<min(rows.size(),size_t(128));++i)e.boundary_candidate(rows[i].raw,rows[i].prev,rows[i].pts);vector<double> c,w;for(auto& r:rows){auto t=chrono::steady_clock::now();double start=cpu();auto x=e.boundary_candidate(r.raw,r.prev,r.pts);c.push_back(cpu()-start);w.push_back(chrono::duration<double,micro>(chrono::steady_clock::now()-t).count());accepted+=!x.empty();}std::sort(c.begin(),c.end());std::sort(w.begin(),w.end());auto pct=[](auto& a,double p){return a[min(a.size()-1,size_t(p*a.size()))];};struct rusage usage{};getrusage(RUSAGE_SELF,&usage);cout<<"n="<<rows.size()<<" accepted="<<accepted<<" cpu_p50="<<pct(c,.5)<<" cpu_p95="<<pct(c,.95)<<" cpu_p99="<<pct(c,.99)<<" wall_p50="<<pct(w,.5)<<" wall_p95="<<pct(w,.95)<<" wall_p99="<<pct(w,.99)<<" peak_RSS_KiB="<<usage.ru_maxrss<<'\n';}
