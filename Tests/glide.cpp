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
 // These frozen high-precision/rounded ranked-word paths were withheld or
 // replaced by unrelated ranked words before the ranked rescue change.
 { const std::vector<Point2D> route={{0.473003894f,0.413438499f},{0.499100566f,0.443130851f},{0.528161466f,0.473996758f},{0.560223222f,0.510336637f},{0.589006066f,0.543512106f},{0.590878010f,0.556339264f},{0.547615886f,0.537874877f},{0.477229416f,0.501842499f},{0.400927454f,0.462569535f},{0.330157459f,0.423416257f},{0.273486197f,0.406194240f},{0.234662458f,0.424852788f},{0.202692240f,0.457960933f},{0.166488722f,0.490044832f},{0.133449793f,0.523042500f},{0.128418222f,0.541019261f},{0.169749096f,0.527499855f},{0.238528267f,0.498781383f},{0.314253777f,0.469611526f},{0.387264848f,0.438742846f},{0.433046877f,0.417443633f},{0.435876399f,0.413639307f},{0.415605962f,0.417185426f},{0.393795133f,0.423248351f},{0.375227928f,0.429644376f},{0.359229416f,0.431074470f},{0.342139781f,0.429982901f},{0.321901143f,0.432713926f},{0.301360905f,0.436192542f},{0.283115506f,0.435347378f},{0.264192283f,0.434856534f}};
  const double times[]={0.000000000,13.680000300,27.360000600,44.639999400,59.040000900,72.000000000,85.680000300,99.360000600,116.639999000,131.040001000,144.000000000,157.680000000,171.360001000,188.639999000,203.040001000,216.000000000,229.680000000,243.360001000,260.639999000,275.040001000,288.000000000,301.680000000,315.360001000,332.639999000,347.040001000,360.000000000,373.680000000,387.360001000,404.639999000,419.040001000,432.000000000};
  const auto commit=[&](){return identifiers.decode_swipe(route,432.0,"after the",3,times,.62f).at(0).word;};
  assert(Engine::to_lower_ascii(commit())=="theatre");
  identifiers.record_rejection("theatre","rejected_fixture");
  assert(Engine::to_lower_ascii(commit())!="theatre");
  identifiers.clear_personal_words();
 }
 { const std::vector<Point2D> route={{0.585439444f,0.741595209f},{0.596432030f,0.679549694f},{0.602638066f,0.613383710f},{0.618897557f,0.541545630f},{0.627501011f,0.467839003f},{0.636455297f,0.411672890f},{0.601807952f,0.411985725f},{0.559338868f,0.409233540f},{0.514146268f,0.410932004f},{0.471716672f,0.414270908f},{0.436209261f,0.416676968f},{0.433804423f,0.413966179f},{0.438194931f,0.419187903f},{0.436990708f,0.419230223f},{0.442156136f,0.426506341f},{0.439099520f,0.422093749f},{0.405656815f,0.424375683f},{0.367386252f,0.418735802f},{0.316380024f,0.411826015f},{0.275579900f,0.407674015f},{0.242535546f,0.408556312f},{0.263391823f,0.404867351f},{0.277419388f,0.406443775f},{0.300724626f,0.409627140f},{0.327245921f,0.412621051f},{0.341802239f,0.411589324f},{0.427518278f,0.473311573f},{0.509048760f,0.532857955f},{0.619341195f,0.614877462f},{0.705691218f,0.681102037f},{0.786046803f,0.743563652f},{0.777173221f,0.674221098f},{0.765273988f,0.612403989f},{0.759731531f,0.540823162f},{0.748022676f,0.466092288f},{0.737649560f,0.409546137f},{0.768229246f,0.446823120f},{0.795405805f,0.469721854f},{0.825588286f,0.513043821f},{0.855468035f,0.546946049f},{0.885395646f,0.578398645f},{0.869405746f,0.575883925f},{0.851218283f,0.573464990f},{0.820115566f,0.577957690f},{0.803240836f,0.573237360f},{0.786092818f,0.572250605f}};
  const double times[]={0.000000000,17.100000400,34.200000800,55.799999200,73.800003100,90.000000000,107.100000000,124.200001000,145.799999000,163.800003000,180.000000000,197.100000000,214.200001000,235.799999000,253.800003000,270.000000000,287.100000000,304.200001000,325.799999000,343.800003000,360.000000000,377.100000000,394.200001000,415.799999000,433.800003000,450.000000000,467.100000000,484.200001000,505.799999000,523.800003000,540.000000000,557.100000000,574.200001000,595.799999000,613.800003000,630.000000000,647.100000000,664.200001000,685.799999000,703.800003000,720.000000000,737.100000000,754.200001000,775.799999000,793.800003000,810.000000000};
  const auto commit=[&](){return identifiers.decode_swipe(route,810.0,"",3,times,.62f).at(0).word;};
  assert(Engine::to_lower_ascii(commit())=="buttermilk");
  identifiers.record_rejection("buttermilk","rejected_fixture");
  assert(Engine::to_lower_ascii(commit())!="buttermilk");
  identifiers.clear_personal_words();
 }
 std::cout<<"Unique ranked swipe recovery and rejection passed\n";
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
