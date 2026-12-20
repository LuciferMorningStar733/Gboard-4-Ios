// Standalone generator. Only synthetic traces and edits of bundled words.
#include "GlassBoardEngine.hpp"
#include <iostream>
#include <fstream>
#include <random>
#include <algorithm>
#include <cmath>
using namespace std;
using namespace glassboard;
string target;
void trainingRow(char kind,const string& candidate,const array<float,8>& features){
 cout<<kind<<" "<<(target==Engine::to_lower_ascii(candidate));
 for(float f:features)cout<<" "<<f;
 cout<<"\n";
}
int main(){
 Engine e; e.load_lexicon_tsv("Shared/lexicon_en_in.tsv");
 mt19937 rng(852);
 ifstream f("Shared/lexicon_en_in.tsv");
 string line; vector<string> words;
 while(getline(f,line)){
  auto s=line.substr(0,line.find('\t'));
  if(s.size()>=3 && s.size()<=12 && s.find_first_not_of("abcdefghijklmnopqrstuvwxyz")==string::npos)words.push_back(s);
 }
 Point2D p[26]; int row=0;
 for(string keys:{"qwertyuiop","asdfghjkl","zxcvbnm"}){
  float x=row==0?.058f:row==1?.107f:.205f;
  for(char ch:keys){p[ch-'a']={x,.409f+row*.162f}; x+=.0982f;}row++;
 }
 normal_distribution<float> noise;
 for(int n=0;n<33000;n++){
  target=words[rng()%(n%3?min<size_t>(5000,words.size()):words.size())];
  auto t=target;
  for(int k=0;k<1+(n%4==0);k++){
   int i=rng()%t.size();char c='a'+rng()%26;
   switch(rng()%5){
    case 0:t.erase(i,1);break;
    case 1:swap(t[i],t[(i+1)%t.size()]);break;
    case 2:t.insert(i,1,c);break;
    default:while(hypot(p[c-'a'].x-p[t[i]-'a'].x,p[c-'a'].y-p[t[i]-'a'].y)>.21f||c==t[i])c='a'+rng()%26;
     t[i]=c;
   }
  }
  if(t!=target)e.suggest(t);
  if(n>=3200)continue;
  vector<Point2D> path;
  float dx=.014f*noise(rng),dy=.021f*noise(rng);
  for(char ch:target){
   auto b=p[ch-'a'];b.x+=dx+noise(rng)*.027f;b.y+=dy+noise(rng)*.043f;
   if(!path.empty()){
    auto a=path.back();
    for(int j=1;j<5;j++)path.push_back({a.x+(b.x-a.x)*j/5,a.y+(b.y-a.y)*j/5});
   }
   path.push_back(b);
  }
  for(int k=0;k<n%5;k++){
   auto copy=path;
   for(size_t j=1;j+1<path.size();j++)path[j]={(copy[j-1].x+2*copy[j].x+copy[j+1].x)/4,(copy[j-1].y+2*copy[j].y+copy[j+1].y)/4};
  }
  e.decode_swipe(path,350);
 }
}
