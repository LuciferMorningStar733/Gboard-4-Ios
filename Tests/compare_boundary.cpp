#include "GlassBoardEngine.hpp"
#include <iostream>
#include <fstream>
#include <sstream>
#include <vector>
#include <string>
using namespace std;
using namespace glassboard;
int main(int argc,char** argv) {
 Engine e; if(!e.load_lexicon_tsv("Shared/lexicon_en_in.tsv"))return 1;
 ifstream f(argv[1]);string line;
 while(getline(f,line)){
  istringstream s(line);string p,r,w;getline(s,p,'\t');getline(s,r,'\t');getline(s,w,'\t');
  vector<Point2D> pts;
  string rows[]={"qwertyuiop","asdfghjkl","zxcvbnm"};float x[]={.058f,.107f,.205f}, y[]={.409f,.571f,.733f};
  for(char c:r)for(int k=0;k<3;k++){auto j=rows[k].find(c);if(j!=string::npos)pts.push_back({x[k]+.0982f*j,y[k]});}
  for(int mode=0;mode<2;mode++){auto a=e.suggest(r,p,3,mode?pts:vector<Point2D>{});auto b=e.boundary_candidate(r,p,mode?pts:vector<Point2D>{});string actual=(a.empty()||!a[0].auto_apply)?r:a[0].word;
    cout<<p<<"\t"<<r<<"\t"<<w<<"\t"<<mode<<"\t"<<actual<<"\t"<<(b.empty()?r:b[0].word)<<"\n";
  }
 }
}
