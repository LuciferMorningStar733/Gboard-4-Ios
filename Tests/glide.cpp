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
 auto replay=[&](std::string sentence,int runs,bool isolated=false){
    int n=0,hit=0,three=0;
    for(int t=0;t<runs;t++){
      std::istringstream stream(sentence);
      std::string word,prev,prev2;
      while(stream>>word){
        if(word.size()>1){
          std::vector<Point2D> raw;
          for(char c:word){
            auto p=point(std::tolower(c));
            raw.push_back({p.x+noise()*0.046f,p.y+noise()*0.065f});
          }
          std::vector<Point2D> pts{raw.front()};
          for(size_t i=1;i<raw.size();i++){
            auto a=raw[i-1],b=raw[i];
            for(float f:{0.22f,0.5f,0.78f})pts.push_back({a.x+(b.x-a.x)*f+noise()*0.012f,a.y+(b.y-a.y)*f+noise()*0.018f});
          }
          pts.push_back(raw.back());
          auto r=e.decode_swipe(pts,350,isolated?"":prev2.empty()?prev:prev2+" "+prev,3);
          if(!r.empty() && r[0].word==word) hit++;
          else if(t==0)std::cout<<word<<" -> "<<(r.empty()?"-":r[0].word)<<"; ";
          for(auto& c:r)if(c.word==word){three++;break;}
          n++;
        }
        prev2=prev;prev=word;
      }
    }
    std::cout<<(isolated?"\nIsolated n=":"\nNoisy rounded corners with teacher-forced context n=")<<n<<" top1="<<hit<<" top3="<<three<<"\n";
    return hit*100/n;
 };
 // Chat paths include a rounded turn approximation from the reported
 // EFKey recording, normalized to its letter rows. No device samples.
 std::vector<Point2D> chatTrace;
 for(auto p:std::vector<Point2D>{{85,61},{56,56},{32,56},{31,67},{53,67},{84,60},{118,49},{145,32},{155,28},{169,39},{178,39},{187,21},{216,91}})
    chatTrace.push_back({p.x/280.f,(p.y+47.f)/222.f});
 assert(e.decode_swipe(chatTrace,1200,"").at(0).word=="dayum");
 for(auto rare:{"oogeneses","ares","sven"})assert(!e.suggest(rare).at(0).auto_apply);
 auto exact=[&](std::string word){
   std::vector<Point2D> pts;
   for(char c:word)pts.push_back(point(c));
   if(pts.size()==2)pts.insert(pts.begin()+1,{(pts.front().x+pts.back().x)/2,(pts.front().y+pts.back().y)/2});
   return e.decode_swipe(pts,103,"",3).at(0).word;
 };
 for(std::string w:{"major","breakthrough","finally","offenders","are","whole","sentence","most","common","screen","wapas","vaise","waise","apps","dayum","idk","ngl","tbh","lol","lmao","bruh","fr","wyd","wbu","yaar","bhai","to","in","of","we","the","and"})
    assert(exact(w)==w);
 assert(exact("wasnt")=="wasn't" && exact("isnt")=="isn't" && exact("youre")=="you're");
 assert(exact("shoudnt")=="shouldn't" && exact("shouldnt")=="shouldn't");
 e.record_rejection("wasnt","wasn't");
 assert(exact("wasnt")=="wasnt");
 e.clear_personal_words();
 std::cout<<"Chat and contraction paths, rejection and rounded Dayum passed"<<std::endl;
 int unseen=replay("please bring the blue bag from the car when you return tonight we should meet outside the station after dinner tomorrow could you send the address again my brother will pick up the tickets before lunch remember to charge your phone because the train leaves early in the morning can we watch another movie together next weekend thank you for helping with the project yesterday she bought fresh flowers from the market on her way home",4);
 assert(unseen>=85);
 unsigned saved=seed;
 seed=17;
 int chat=replay("dayum idk ngl lmao wtf bruh tbh smh btw omg lol fr rn wyd wbu rofl iykyk imo nvm afk yaar bhai",10,true);
 assert(chat>=90);
 seed=saved;
 // Approximate turns traced from the visible trail, not raw device touches.
 std::vector<Point2D> trace;
 for(auto p:std::vector<Point2D>{{257,576},{244,537},{236,481},{204,510},{155,552},{120,588},
     {109,486},{146,505},{246,518},{266,512},{279,490},{264,538},{262,571},
     {190,535},{131,518},{80,516},{26,530},{63,533},{89,551},{94,577}})
    trace.push_back({p.x/320.f,(p.y-405.f)/235.f});
 auto actual=e.decode_swipe(trace,4100,"",3);
 std::cout<<"Trace approximation:";
 for(const auto& c:actual) std::cout<<" "<<c.word;
 std::cout<<std::endl;
 int brands=replay("Micromax Xiaomi Redmi Samsung Motorola OnePlus Realme Huawei Nokia Asus Infinix Oppo Vivo Tecno Lenovo",10,true);
 int turns=replay("microphone multiplication multiplex microscope mistaken meanwhile overnight environment international entertainment conversation tomorrow accessibility beautiful restaurant keyboard language",10,true);
 assert(!actual.empty() && actual.front().word=="Micromax");
 assert(brands>=80 && turns>=75);
 int novel=0;
 for(std::string word:{"zplq","qmqzp","apzok","plqmx","xoqmp","zizox","pwmlq","bqpxo"}){
    std::vector<Point2D> turns;
    for(char c:word) turns.push_back(point(c));
    auto guess=e.decode_swipe(turns,500,"");
    for(auto& g:guess) if(g.word==word){novel++;break;}
 }
 std::cout<<"Unlearned raw zigzags leaked into top three "<<novel<<"/8"<<std::endl;
 assert(novel==0);
 e.add_personal_word("zunbex",true);
 std::vector<Point2D> custom;
 for(char c:std::string("zunbex")) custom.push_back(point(c));
 assert(e.decode_swipe(custom,300,"").at(0).word=="zunbex");
 std::cout<<"Custom swipe passed\n";
}
