#include "GlassBoardEngine.hpp"
#include <iostream>
#include <sstream>
#include <cassert>
#include <algorithm>
#include <cmath>
#include <limits>
using namespace glassboard;
int main(){
 Engine e;
 assert(e.load_lexicon_tsv("Shared/lexicon_en_in.tsv"));
 // Mixed-vocabulary paths from frozen #72, without touching tap rank.
 struct MixedSwipeRow{std::string word,context;double duration;std::vector<Point2D> points;std::vector<double> times;};
 Engine mixedEngine;assert(mixedEngine.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
 mixedEngine.set_flags(true,true,false);
 for(const auto& row:std::vector<MixedSwipeRow>{
    {"dostoon","mujhe",432, {{0.317542344f,0.557267845f},{0.41869235f,0.532858074f},{0.528437555f,0.505808115f},{0.64712131f,0.47404927f},{0.758597553f,0.443560719f},{0.803861618f,0.432709217f},{0.736995697f,0.451870024f},{0.608267248f,0.484768152f},{0.470638812f,0.520303845f},{0.340169549f,0.554571748f},{0.261679113f,0.569472313f},{0.265768409f,0.555077553f},{0.31251958f,0.522270441f},{0.365157157f,0.483196795f},{0.414979994f,0.447909057f},{0.466884732f,0.4273853f},{0.53276068f,0.420772433f},{0.60988307f,0.418503523f},{0.694331884f,0.418123126f},{0.774999797f,0.416778922f},{0.828723848f,0.414545536f},{0.847040236f,0.415846676f},{0.849399447f,0.415921271f},{0.849788785f,0.41324985f},{0.851131737f,0.41412425f},{0.847117066f,0.433180302f},{0.82872647f,0.48016873f},{0.801179111f,0.546193004f},{0.770867169f,0.618947208f},{0.742323577f,0.685583651f},{0.717571914f,0.743686914f}}, {0,13.6800003,27.3600006,44.6399994,59.0400009,72,85.6800003,99.3600006,116.639999,131.040001,144,157.68,171.360001,188.639999,203.040001,216,229.68,243.360001,260.639999,275.040001,288,301.68,315.360001,332.639999,347.040001,360,373.68,387.360001,404.639999,419.040001,432}},
    {"bagunnara","haan",576, {{0.604383469f,0.722136617f},{0.512723207f,0.684873044f},{0.415160358f,0.649481356f},{0.310102403f,0.614864469f},{0.210705861f,0.580182374f},{0.161282212f,0.55549705f},{0.194899321f,0.54886657f},{0.274099886f,0.551712155f},{0.361102343f,0.558620453f},{0.44255513f,0.563714802f},{0.5042274f,0.556630492f},{0.541401863f,0.53324455f},{0.567079186f,0.498283207f},{0.595814228f,0.457575083f},{0.623626471f,0.418020934f},{0.642839432f,0.407137573f},{0.654336691f,0.444283843f},{0.662803233f,0.510016441f},{0.670167983f,0.580294132f},{0.677963853f,0.644217908f},{0.685103297f,0.688227057f},{0.689994991f,0.702316523f},{0.694548905f,0.702195823f},{0.698884726f,0.704198003f},{0.702024758f,0.706703424f},{0.677306533f,0.699776411f},{0.595750093f,0.677512407f},{0.475768626f,0.644927979f},{0.345471233f,0.606404662f},{0.22416234f,0.571551204f},{0.154699221f,0.541754067f},{0.163162217f,0.510356963f},{0.211153626f,0.476449132f},{0.262845039f,0.438874334f},{0.311742604f,0.402607501f},{0.333735913f,0.38692528f},{0.309525669f,0.404611498f},{0.261043668f,0.442878127f},{0.209049597f,0.483581454f},{0.158282071f,0.519019246f},{0.11308229f,0.554049551f}}, {0,13.6800003,27.3600006,44.6399994,59.0400009,72,85.6800003,99.3600006,116.639999,131.040001,144,157.68,171.360001,188.639999,203.040001,216,229.68,243.360001,260.639999,275.040001,288,301.68,315.360001,332.639999,347.040001,360,373.68,387.360001,404.639999,419.040001,432,445.68,459.360001,476.639999,491.040001,504,517.68,531.360001,548.639999,563.040001,576}},
    {"cheppu","yaar",360, {{0.409887463f,0.74620223f},{0.443455935f,0.714733541f},{0.479701638f,0.678380489f},{0.520211816f,0.643423378f},{0.557867289f,0.609212875f},{0.566399097f,0.573625743f},{0.525609016f,0.538655877f},{0.456475496f,0.50411576f},{0.382844508f,0.469346344f},{0.313429415f,0.434827238f},{0.298263252f,0.407760441f},{0.381990075f,0.398166537f},{0.52575779f,0.39798668f},{0.680704236f,0.39466089f},{0.824289739f,0.391211361f},{0.920872569f,0.391474366f},{0.952412367f,0.393558562f},{0.954786837f,0.393187523f},{0.956578732f,0.389785767f},{0.95689261f,0.389047325f},{0.941406786f,0.392559826f},{0.896387815f,0.396390676f},{0.833680153f,0.397506535f},{0.76744318f,0.398411691f},{0.706097126f,0.402217776f},{0.649372578f,0.405377001f}}, {0,13.6800003,27.3600006,44.6399994,59.0400009,72,85.6800003,99.3600006,116.639999,131.040001,144,157.68,171.360001,188.639999,203.040001,216,229.68,243.360001,260.639999,275.040001,288,301.68,315.360001,332.639999,347.040001,360}},
    {"pahunch","haan",432, {{0.933913052f,0.405528337f},{0.773349404f,0.43340683f},{0.606109798f,0.461095273f},{0.426445365f,0.492177248f},{0.25453645f,0.522273302f},{0.161872461f,0.542535722f},{0.197023302f,0.549592137f},{0.301305115f,0.551169753f},{0.415278494f,0.555185735f},{0.521135867f,0.559305906f},{0.593744338f,0.553043127f},{0.619650602f,0.528371572f},{0.624002218f,0.494756609f},{0.629070997f,0.462791234f},{0.632770538f,0.430360973f},{0.640113354f,0.42173323f},{0.652309775f,0.461807609f},{0.665453136f,0.529988408f},{0.681852698f,0.602067769f},{0.699101269f,0.668137074f},{0.6945225f,0.71441102f},{0.653527856f,0.727536082f},{0.593537033f,0.720997393f},{0.529191434f,0.714871526f},{0.467919409f,0.712098002f},{0.435845912f,0.704152644f},{0.449996471f,0.682064772f},{0.491077423f,0.649791896f},{0.538104653f,0.61643219f},{0.58021003f,0.587296367f},{0.614412248f,0.557100117f}}, {0,13.6800003,27.3600006,44.6399994,59.0400009,72,85.6800003,99.3600006,116.639999,131.040001,144,157.68,171.360001,188.639999,203.040001,216,229.68,243.360001,260.639999,275.040001,288,301.68,315.360001,332.639999,347.040001,360,373.68,387.360001,404.639999,419.040001,432}}
 }){
   auto candidates=mixedEngine.decode_swipe(row.points,row.duration,row.context,3,row.times.data(),.62f);
   assert(!candidates.empty()&&candidates.front().word==row.word);
   if(row.word=="dostoon"){
     mixedEngine.set_mixed_swipe(false);
     auto disabled=mixedEngine.decode_swipe(row.points,row.duration,row.context,3,row.times.data(),.62f);
     assert(std::none_of(disabled.begin(),disabled.end(),[&](auto& c){return c.word==row.word;}));
     mixedEngine.set_mixed_swipe(true);
     auto enabled=mixedEngine.decode_swipe(row.points,row.duration,row.context,3,row.times.data(),.62f);
     assert(!enabled.empty()&&enabled.front().word==row.word);
   }
 }
 std::cout<<"Existing Urdu/Hindi/Telugu swipe-only mixed vocabulary passed"<<std::endl;
 // Additional vetted Roman Hindi vocabulary is contextual and swipe-only.
 for(const auto& row:std::vector<MixedSwipeRow>{
    {"bhaijaan","liya",504, {{0.589184284f,0.755955815f},{0.591375589f,0.718562007f},{0.595079124f,0.682829738f},{0.59915185f,0.643422842f},{0.601752758f,0.60329026f},{0.580781996f,0.578688204f},{0.511364937f,0.573285341f},{0.40952751f,0.574115932f},{0.298123002f,0.576621532f},{0.19320628f,0.580610216f},{0.15282999f,0.574873626f},{0.221501306f,0.551850915f},{0.352251023f,0.51638478f},{0.491489828f,0.476163268f},{0.621977448f,0.440944612f},{0.709779203f,0.428993672f},{0.732752979f,0.447336882f},{0.725077927f,0.478808969f},{0.714498222f,0.514421523f},{0.702414513f,0.550043046f},{0.667375147f,0.57226932f},{0.581317842f,0.579472721f},{0.459856927f,0.585287452f},{0.328684032f,0.59459877f},{0.206273273f,0.600802541f},{0.121789381f,0.601894319f},{0.0947036594f,0.598901808f},{0.0975016207f,0.596182883f},{0.101079591f,0.595860541f},{0.103809319f,0.592696846f},{0.131859019f,0.596738458f},{0.213498473f,0.621268451f},{0.330228925f,0.657558322f},{0.456656814f,0.696316004f},{0.576564074f,0.733419418f},{0.685874522f,0.767083049f}}, {0,13.6800003,27.3600006,44.6399994,59.0400009,72,85.6800003,99.3600006,116.639999,131.040001,144,157.68,171.360001,188.639999,203.040001,216,229.68,243.360001,260.639999,275.040001,288,301.68,315.360001,332.639999,347.040001,360,373.68,387.360001,404.639999,419.040001,432,445.68,459.360001,476.639999,491.040001,504}},
    {"zaroorat","tumhe",504, {{0.218395531f,0.732107162f},{0.197302908f,0.699555278f},{0.174379542f,0.665438533f},{0.15108192f,0.630426288f},{0.129144341f,0.594998717f},{0.126570269f,0.562185884f},{0.157331169f,0.53464973f},{0.206375316f,0.50828582f},{0.259106874f,0.478188455f},{0.308003753f,0.449112982f},{0.365564227f,0.428772897f},{0.447989553f,0.420033813f},{0.547145188f,0.417162389f},{0.651234627f,0.41658476f},{0.74913615f,0.417742223f},{0.816503227f,0.417701602f},{0.837649763f,0.415373862f},{0.836319923f,0.412998587f},{0.834965765f,0.414283514f},{0.834989488f,0.413830817f},{0.81250447f,0.41020143f},{0.742811203f,0.409514993f},{0.644051313f,0.410404354f},{0.540072143f,0.411374867f},{0.442574561f,0.41343978f},{0.365082145f,0.423151195f},{0.310891777f,0.447732389f},{0.262667298f,0.478356242f},{0.211340085f,0.507926464f},{0.163448751f,0.539048493f},{0.145293146f,0.555524111f},{0.182190105f,0.541033983f},{0.251211494f,0.510131836f},{0.32429117f,0.475380987f},{0.393172652f,0.440280139f},{0.456049681f,0.410072953f}}, {0,13.6800003,27.3600006,44.6399994,59.0400009,72,85.6800003,99.3600006,116.639999,131.040001,144,157.68,171.360001,188.639999,203.040001,216,229.68,243.360001,260.639999,275.040001,288,301.68,315.360001,332.639999,347.040001,360,373.68,387.360001,404.639999,419.040001,432,445.68,459.360001,476.639999,491.040001,504}},
    {"dimaag","zyada",360, {{0.295210779f,0.553847849f},{0.375821173f,0.527149379f},{0.465437591f,0.499592185f},{0.561111033f,0.471612394f},{0.64873451f,0.443553776f},{0.711612403f,0.436614037f},{0.739977777f,0.469248772f},{0.752987683f,0.523315251f},{0.768090725f,0.583346546f},{0.781512976f,0.642806888f},{0.757798612f,0.677775919f},{0.664233923f,0.673115373f},{0.527339995f,0.646506906f},{0.378342211f,0.61563307f},{0.236198306f,0.588514686f},{0.138133883f,0.570223451f},{0.103480555f,0.561527669f},{0.100303665f,0.558260798f},{0.0984459445f,0.556369603f},{0.0947905108f,0.556420624f},{0.111012794f,0.558319569f},{0.169801995f,0.561121047f},{0.254480362f,0.564240813f},{0.344008684f,0.569279253f},{0.427197754f,0.574472725f},{0.501909912f,0.580457747f}}, {0,13.6800003,27.3600006,44.6399994,59.0400009,72,85.6800003,99.3600006,116.639999,131.040001,144,157.68,171.360001,188.639999,203.040001,216,229.68,243.360001,260.639999,275.040001,288,301.68,315.360001,332.639999,347.040001,360}},
    {"kabhi","hain",288, {{0.796816051f,0.544319868f},{0.669694304f,0.549769521f},{0.531166375f,0.552784026f},{0.381280154f,0.554680288f},{0.242024332f,0.556986034f},{0.167925f,0.56505549f},{0.202365965f,0.587066293f},{0.297474563f,0.617226958f},{0.398714751f,0.64785409f},{0.49232915f,0.677649081f},{0.55619055f,0.691783786f},{0.579814494f,0.675951362f},{0.585934997f,0.643025875f},{0.591027915f,0.60826093f},{0.595176697f,0.574987233f},{0.606239438f,0.544346452f},{0.628772676f,0.517400861f},{0.657578528f,0.490472853f},{0.688045979f,0.460060984f},{0.717095912f,0.430972099f},{0.74262929f,0.404485554f}}, {0,13.6800003,27.3600006,44.6399994,59.0400009,72,85.6800003,99.3600006,116.639999,131.040001,144,157.68,171.360001,188.639999,203.040001,216,229.68,243.360001,260.639999,275.040001,288}}
 }){
   auto candidates=mixedEngine.decode_swipe(row.points,row.duration,row.context,3,row.times.data(),.62f);
   assert(!candidates.empty()&&candidates.front().word==row.word);
   mixedEngine.set_mixed_swipe(false);
   auto disabled=mixedEngine.decode_swipe(row.points,row.duration,row.context,3,row.times.data(),.62f);
   assert(std::none_of(disabled.begin(),disabled.end(),[&](auto& c){return c.word==row.word;}));
   mixedEngine.set_mixed_swipe(true);
 }
 std::cout<<"Contextual corpus Roman-Hindi swipe vocabulary and preference passed"<<std::endl;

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
 // Free-running long fast-swipe sentence: feed actual decoder output into prev_word.
 // Single-letter "i" is excluded from swipe denominator and never auto-counted or substituted.
 {
   const std::vector<std::string> sentence={"also","the","swipe","type","works","sometimes","but","when","i","swipe","type","fast","like","this","it","keeps","on","messing","up","and","the","problem","keeps","increasing"};
   auto keyCenter=[](char c){
     const std::string rows[]={"qwertyuiop","asdfghjkl","zxcvbnm"};
     for(int r=0;r<3;++r)if(auto j=rows[r].find(c);j!=std::string::npos)
       return Point2D{.058f+(j+(r==0?0:r==1?.5f:1.5f))*.0982f,.409f+r*.162f};
     return Point2D{.5f,.5f};
   };
   std::string prev1,prev2;
   size_t matched=0,tested=0;
   for(const auto& w:sentence){
     if(w.size()<2){prev2=prev1;prev1=w;continue;}
     tested++;
     std::vector<Point2D> pts;std::vector<double> times;
     const int N=22;
     for(int i=0;i<N;++i){
       double t=i*(w.size()-1.)/(N-1.);auto j=size_t(t);
       auto a=keyCenter(w[j]),b=keyCenter(w[std::min(j+1,w.size()-1)]);
       float f=float(t-j);
       float jx=((i%3==0)?0.008f:-0.006f),jy=((i%2==0)?0.009f:-0.007f);
       pts.push_back({a.x+f*(b.x-a.x)+jx,a.y+f*(b.y-a.y)+jy});
       times.push_back(240.0*i/(N-1.));
     }
     auto cands=precise.decode_swipe(pts,240.0,prev2.empty()?prev1:prev2+" "+prev1,3,times.data(),.62f);
     std::string got=cands.empty()?"":Engine::to_lower_ascii(cands.front().word);
     if(got==w)matched++;
     prev2=prev1;prev1=got;
   }
   std::cout<<"Free-running fast-swipe long sentence: "<<matched<<"/"<<tested<<"\n";
   assert(matched>=21);
 }
 std::cout<<"Unique timed swipe and rejection regressions passed\n";
}
