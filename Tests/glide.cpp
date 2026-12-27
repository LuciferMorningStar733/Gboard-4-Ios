#include "GlassBoardEngine.hpp"
#include <iostream>
#include <sstream>
#include <cassert>
#include <cmath>
#include <limits>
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

 // Regression from a fixed actual-layout synthetic fixture. The timed,
 // distinguishable path may rescue an attested unranked literal, but never
 // force repeated-letter ambiguity or a previously rejected correction.
 Engine precise;
 assert(precise.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
 const std::array<Point2D,26> measuredCenters={{
  Point2D{0.1067f,0.571f},
  Point2D{0.5998f,0.733f},
  Point2D{0.4002f,0.733f},
  Point2D{0.3033f,0.571f},
  Point2D{0.2543f,0.409f},
  Point2D{0.4017f,0.571f},
  Point2D{0.5f,0.571f},
  Point2D{0.5983f,0.571f},
  Point2D{0.7457f,0.409f},
  Point2D{0.6967f,0.571f},
  Point2D{0.795f,0.571f},
  Point2D{0.8933f,0.571f},
  Point2D{0.7993f,0.733f},
  Point2D{0.6995f,0.733f},
  Point2D{0.844f,0.409f},
  Point2D{0.9424f,0.409f},
  Point2D{0.0576f,0.409f},
  Point2D{0.3526f,0.409f},
  Point2D{0.205f,0.571f},
  Point2D{0.4509f,0.409f},
  Point2D{0.6474f,0.409f},
  Point2D{0.5f,0.733f},
  Point2D{0.156f,0.409f},
  Point2D{0.3005f,0.733f},
  Point2D{0.5491f,0.409f},
  Point2D{0.2007f,0.733f},
 }};
 precise.set_centers(measuredCenters);
 auto timedPath=[&](const std::vector<Point2D>& route,double duration){
  std::vector<Point2D> points{route.front()};
  for(size_t i=1;i<route.size();++i)for(float f:{.15f,.38f,.82f,1.f})
   points.push_back({route[i-1].x+(route[i].x-route[i-1].x)*f,
                     route[i-1].y+(route[i].y-route[i-1].y)*f});
  std::vector<double> times;
  for(size_t i=0;i<points.size();++i)times.push_back(duration*std::pow(double(i)/double(points.size()-1),1.31));
  return precise.decode_swipe(points,duration,"",3,times.data(),.62f).at(0).word;
 };
 { const std::vector<Point2D> route={{0.9004586f,0.5745880f}, {0.1131602f,0.5723800f}, {0.6080584f,0.7353460f}, {0.2596253f,0.3964420f}, {0.9018554f,0.5621680f}, {0.8955698f,0.5875600f}, {0.2502842f,0.4101040f}, {0.3081888f,0.5632720f}};
  assert(timedPath(route,480)=="labeled");
 }
 { const std::vector<Point2D> route={{0.8409445f,0.4052740f}, {0.9413524f,0.4207300f}, {0.4513365f,0.4143820f}, {0.7423826f,0.3928540f}, {0.8008096f,0.7205800f}, {0.7330415f,0.4081720f}, {0.2176585f,0.5788660f}, {0.2572682f,0.4045840f}, {0.3096729f,0.5682400f}};
  assert(timedPath(route,540)=="optimised");
  precise.record_rejection("optimised","reject_fixture");
  assert(timedPath(route,540)!="optimised");
  precise.clear_personal_words();
 }
 { const std::vector<Point2D> route={{0.7389779f,0.3947860f}, {0.7072256f,0.7501120f}, {0.7433429f,0.4165900f}, {0.4614633f,0.4065160f}, {0.7363589f,0.4141060f}, {0.1139459f,0.5750020f}, {0.8898080f,0.5594080f}, {0.7496285f,0.4223860f}, {0.2071825f,0.5806600f}, {0.2580539f,0.4150720f}, {0.3041730f,0.5868700f}};
  assert(timedPath(route,660)=="initialised");
  precise.record_rejection("initialised","reject_fixture");
  assert(timedPath(route,660)!="initialised");
  precise.clear_personal_words();
 }
 { const std::vector<Point2D> route={{0.8005432f,0.7248580f}, {0.1167395f,0.5849380f}, {0.7001216f,0.7283080f}, {0.8364922f,0.4101040f}, {0.2573555f,0.4287340f}, {0.6403287f,0.4187980f}, {0.5079920f,0.7342420f}, {0.3518143f,0.4001680f}, {0.2594507f,0.4240420f}};
  assert(timedPath(route,540)=="manoeuvre");
  precise.record_rejection("manoeuvre","reject_fixture");
  assert(timedPath(route,540)!="manoeuvre");
  precise.clear_personal_words();
 }
 { const std::vector<Point2D> route={{0.8444365f,0.3914740f}, {0.9536617f,0.4065160f}, {0.4634712f,0.4087240f}, {0.7443032f,0.4105180f}, {0.7972576f,0.7281700f}, {0.7572236f,0.4078960f}, {0.1988352f,0.7274800f}, {0.2429510f,0.4135540f}, {0.2986731f,0.5708620f}};
  assert(timedPath(route,540)=="optimized");
  precise.record_rejection("optimized","reject_fixture");
  assert(timedPath(route,540)!="optimized");
  precise.clear_personal_words();
 }
 // The exact-identifier table shares the same high-precision rescue
 // lane as the existing attributed literal tables. Near-exact API name
 // paths should not silently become a different ranked product name.
 Engine identifiers;
 assert(identifiers.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
 std::array<Point2D,26> identifierCenters{};
 int row=0;
 for(std::string keys:{"qwertyuiop","asdfghjkl","zxcvbnm"}){
  float x=row==0?.058f:row==1?.107f:.205f;
  for(char c:keys){identifierCenters[c-'a']={x,.409f+row*.162f};x+=.0982f;}
  ++row;
 }
 identifiers.set_centers(identifierCenters);
 auto identifierSwipe=[&](const std::string& word){
  std::vector<Point2D> pts;
  std::vector<double> times;
  double t=0;
  for(char c:word){
   auto q=identifierCenters[c-'a'];
   if(!pts.empty()){
    const auto a=pts.back();
    for(float f:{.1f,.25f,.45f,.65f,.83f}){
     pts.push_back({a.x+(q.x-a.x)*f,a.y+(q.y-a.y)*f});times.push_back(t+90*f);
    }
    t+=90;
   }
   pts.push_back(q);times.push_back(t);
  }
  return identifiers.decode_swipe(pts,t,"please check",3,times.data(),.62f).at(0).word;
 };
 assert(identifierSwipe("openapi")=="openapi");
 assert(identifierSwipe("openai")=="openai");
 identifiers.record_rejection("openapi","reject_fixture");
 assert(identifierSwipe("openapi")!="openapi");
 identifiers.clear_personal_words();
 std::cout<<"Source-backed exact identifier timed swipe and rejection passed\n";
 // Finite corrupt coordinates can still overflow length accumulation.
 // Reject the gesture before it produces non-finite candidate scores.
 const float tooLarge=std::numeric_limits<float>::max();
 const std::vector<Point2D> corrupt={{.2f,.4f},{tooLarge,tooLarge},{-tooLarge,-tooLarge},{.7f,.6f}};
 const double clock[]={0,90,180,270};
 assert(precise.decode_swipe(corrupt,360,"",3,clock,.62f).empty());
 const std::vector<Point2D> corruptOne={{.2f,.4f},{tooLarge,tooLarge},{.7f,.6f}};
 assert(precise.decode_swipe(corruptOne,360,"",3,nullptr,.62f).empty());
 const std::vector<Point2D> outside={{.2f,.4f},{-.18f,.42f},{.7f,.6f}};
 for(const auto& candidate:precise.decode_swipe(outside,360,"",3))
   assert(std::isfinite(candidate.score));
 std::cout<<"Corrupt finite swipe coordinates rejected, ordinary off-key drag allowed\n";
 std::cout<<"Unique timed swipe and rejection regressions passed\n";
}
