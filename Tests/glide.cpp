#include "GlassBoardEngine.hpp"
#include <iostream>
#include <sstream>
#include <cassert>
#include <cmath>
using namespace glassboard;
int main(){
 Engine e;
 assert(e.load_lexicon_tsv("Shared/lexicon_en_in.tsv"));
 auto point=[](char c){
    std::string rows[]={"qwertyuiop","asdfghjkl","zxcvbnm"};
    for(int i=0;i<3;i++)if(auto j=rows[i].find(c);j!=std::string::npos)
      return Point2D{0.058f+(j+(i==0?0:i==1?0.5f:1.5f))*0.0982f,0.409f+i*0.162f};
    return Point2D{};
 };
 unsigned seed=17;
 auto noise=[&](){seed=1664525u*seed+1013904223u;return (int(seed>>16)-32768)/32768.f;};
 auto replay=[&](std::string sentence,int runs){
    int n=0,hit=0,three=0;
    for(int t=0;t<runs;t++){
      std::istringstream stream(sentence);
      std::string word,prev,prev2;
      while(stream>>word){
        if(word.size()>1){
          std::vector<Point2D> raw;
          for(char c:word){
            auto p=point(c);
            raw.push_back({p.x+noise()*0.046f,p.y+noise()*0.065f});
          }
          std::vector<Point2D> pts{raw.front()};
          for(size_t i=1;i<raw.size();i++){
            auto a=raw[i-1],b=raw[i];
            for(float f:{0.22f,0.5f,0.78f})pts.push_back({a.x+(b.x-a.x)*f+noise()*0.012f,a.y+(b.y-a.y)*f+noise()*0.018f});
          }
          pts.push_back(raw.back());
          auto r=e.decode_swipe(pts,350,prev2.empty()?prev:prev2+" "+prev,3);
          if(!r.empty() && r[0].word==word) hit++;
          else if(t==0)std::cout<<word<<" -> "<<(r.empty()?"-":r[0].word)<<"; ";
          for(auto& c:r)if(c.word==word){three++;break;}
          n++;
        }
        prev2=prev;prev=word;
      }
    }
    std::cout<<"\nNoisy rounded corners with teacher-forced context n="<<n<<" top1="<<hit<<" top3="<<three<<"\n";
    return hit*100/n;
 };
 int unseen=replay("please bring the blue bag from the car when you return tonight we should meet outside the station after dinner tomorrow could you send the address again my brother will pick up the tickets before lunch remember to charge your phone because the train leaves early in the morning can we watch another movie together next weekend thank you for helping with the project yesterday she bought fresh flowers from the market on her way home",4);
 assert(unseen>=85);
 e.add_personal_word("zunbex",true);
 std::vector<Point2D> custom;
 for(char c:std::string("zunbex")) custom.push_back(point(c));
 assert(e.decode_swipe(custom,300,"").at(0).word=="zunbex");
 std::cout<<"Custom swipe passed\n";
}
