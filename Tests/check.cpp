#include "../CoreEngine/GlassBoardEngine.hpp"
#include "../CoreEngine/GlassBoardBridge.h"
#include <fstream>
#include <iostream>
#include <cassert>
#include <chrono>
#include <algorithm>
using namespace glassboard;
using namespace std;
int main(){
 Engine e;
 assert(e.load_lexicon_tsv("Shared/lexicon_en_in.tsv") && e.vocabulary_size()>=75000);
 for(auto sample:vector<vector<string>>{{"while","tssting","testing"},{"apk","anf","and"},
       {"no","lah","lag"},{"the","tweam","team"},{"pipeline","isny","isn't"},
       {"you","ahoudnt","shouldn't"},{"a","itnadrama","itna drama"},{"go","definetely","definitely"}}){
   for(auto limit:{1u,3u}){
     auto items=e.suggest(sample[1],sample[0],limit);
     assert(!items.empty() && items.front().word==sample[2] && items.front().auto_apply);
   }
 }
 for(auto pair:vector<pair<string,string>>{{"insoncistency","inconsistency"},{"inconsiatency","inconsistency"},{"immediatly","immediately"},{"enviroment","environment"}}){
   auto choices=e.suggest(pair.first);
   assert(!choices.empty() && choices.front().word==pair.second);
 }
 assert(e.suggest("insoncistency","why",1).at(0).auto_apply);
 for(auto word:{"haan","bhai","kaiku","nakko","yaar","kirrak","baigan","hau","ich","miya","vaise","waise","wapas","chalta",
     "Ameerpet","Sanathnagar","Blinkit","Zepto","Swiggy","Zomato","PhonePe","GPay","Micromax","Ryzen","5600G","32GB",
     "NVMe","SwiftUI","SideStore","Gemini","API","APK","IPA","IDM","gguf","rclone","SSH","Dayum","idk","lmao","tbh",
     "ngl","btw","fyi","fr","wyd"}){
     auto a=e.suggest(word);
     assert(a.empty() || !a.front().auto_apply || a.front().word==word);
 }
 // Previously context silently rewrote valid lower-frequency words and
 // abbreviations. Keep the exact literal and expose the alternative manually.
 for(auto sample:vector<pair<string,string>>{{"apk","abd"},{"definitely","dint"},{"the","form"},{"the","then"},{"no","log"},{"the","teem"}}){
   for(auto limit:{1u,3u}){
     auto a=e.suggest(sample.second,sample.first,limit);
     assert(!a.empty() && a[0].word==sample.second && !a[0].auto_apply);
   }
 }
 // Competing equally plausible adjacent swaps in everyday Roman Hindi or
 // technical identifiers. Preserve raw input when intent is not unique.
 for(auto raw:{"bahi","kahna","samjah","khaan","lvlm"}){
   auto a=e.suggest(raw,"",3);
   assert(!a.empty() && a[0].word==raw && !a[0].auto_apply);
 }
 for(auto raw:{"maket","pacel","sevice"}){
   auto a=e.suggest(raw,"",3);
   assert(!a.empty() && !a[0].auto_apply);
 }
 for(auto pair:vector<pair<string,string>>{{"tyoinh","typing"},{"suoer","super"}}){
   auto a=e.suggest(pair.first);
   assert(!a.empty() && a[0].auto_apply && a[0].word==pair.second);
 }
 cout<<"Protected false edits 0/46"<<endl;
 assert(e.suggest("definetel","go").at(0).word=="definitely");
 assert(!e.suggest("dint","a").at(0).auto_apply);
 for (auto literal : {"laptops","alerts","authors","featured","profiles","announcements","editors","talking","things","friends","years","happened","looking","wanted"}) {
   auto suggestions=e.suggest(literal);
   assert(!suggestions.empty() && suggestions.front().word==literal && !suggestions.front().auto_apply);
 }
 for(auto sample:vector<pair<string,string>>{{"let me","know"},{"on my","way"},{"thank","you"}}){
   auto options=e.suggest("",sample.first);
   assert(!options.empty() && options.front().word==sample.second && !options.front().auto_apply);
 }
 auto joined=e.suggest("perf wct");
 assert(!joined.empty() && joined.front().word=="perfect" && !joined.front().auto_apply);
 assert(e.suggest("good morning").empty());
 // Two edge contacts in one word, then the very same letters centred.
 // The centred version must not be forcibly rewritten.
 for(float mix:{0.f,.44f}){
   // f,d,e,o,s intended as f,e,e,l,s. Use actual staggered row centres.
   vector<Point2D> samples={{.4016f,.571f},{.3034f-.049f*mix,.571f-.162f*mix},{.2544f,.409f},
            {.8436f+.049f*mix,.409f+.162f*mix},{.2052f,.571f}};
   auto result=e.suggest("fdeos","",3,samples);
   assert(!result.empty());
   if(mix==0)assert(!result.front().auto_apply);
   else assert(result.front().auto_apply && result.front().word=="feels");
 }
 // Same typed string, different evidence at the W/E boundary.
 vector<Point2D> taps={{.4014f,.733f},{.8436f,.409f},{.3526f,.409f},{.3526f,.409f},
                       {.1562f,.409f},{.4014f,.733f},{.4508f,.409f},{.2052f,.571f}};
 auto center=e.suggest("corrwcts","",3,taps);
 taps[4].x+=.047f;
 auto edge=e.suggest("corrwcts","",3,taps);
 assert(edge.at(0).word=="corrects" && center.at(0).word=="corrects");
 assert(edge.front().score>center.front().score);
 assert(e.suggest("corrects","",3,taps).front().word=="corrects");
 taps.pop_back();
 assert(e.suggest("corrwcts","",3,taps).front().score==e.suggest("corrwcts").front().score);
 cout<<"Tap direction, literal preservation and incomplete trace fallback passed"<<endl;
 // A high-confidence two-neighbour slip can be a valid repair even when
 // the wrong keys were struck centrally. Short, ambiguous, learned and
 // explicitly rejected literals must retain the established guardrails.
 auto centredTaps=[](const string& typed) {
   const string rows[]={"qwertyuiop","asdfghjkl","zxcvbnm"};
   const float x[]={.058f,.107f,.205f}, y[]={.409f,.571f,.733f};
   vector<Point2D> points;
   for(char letter:typed)for(int r=0;r<3;++r) {
     auto column=rows[r].find(letter);
     if(column!=string::npos){points.push_back({x[r]+float(column)*.0982f,y[r]});break;}
   }
   assert(points.size()==typed.size());
   return points;
 };
 for(auto pair:vector<pair<string,string>>{{"tyoinh","typing"},{"batyert","battery"},{"welcpmw","welcome"}}){
   for(size_t limit:{1u,3u}){
     auto candidate=e.suggest(pair.first,"",limit,centredTaps(pair.first));
     assert(!candidate.empty() && candidate.front().word==pair.second && candidate.front().auto_apply);
   }
 }
 // Both internet and internee explain the same two adjacent substitutions;
 // neither is automatically committed merely because internet is common.
 auto ambiguous=e.suggest("inrerner","",3,centredTaps("inrerner"));
 assert(!ambiguous.empty() && ambiguous.front().word=="internet" && !ambiguous.front().auto_apply);
 assert(!e.suggest("uo","",3,centredTaps("uo")).front().auto_apply);
 for(auto literal:{"typing","battery","welcome","internee"}) {
   auto options=e.suggest(literal,"",3,centredTaps(literal));
   assert(!options.empty() && options.front().word==literal && !options.front().auto_apply);
 }
 e.add_personal_word("tyoinh",true);
 auto pinned=e.suggest("tyoinh","",3,centredTaps("tyoinh"));
 assert(!pinned.empty() && pinned.front().word=="tyoinh" && !pinned.front().auto_apply);
 e.remove_personal_word("tyoinh");
 e.record_rejection("tyoinh","typing");
 assert(!e.suggest("tyoinh","",1,centredTaps("tyoinh")).front().auto_apply);
 cout<<"High-confidence double-adjacent repair, competing candidates and literal guards passed"<<endl;

 // Long spelling errors are not always motor slips. A distant vowel
 // correction can use independent spelling-only evidence, but only with
 // a unique high-confidence result. Preserve ambiguous and learned input.
 for(size_t limit:{1u,3u}){
   auto repair=e.suggest("maintenence","the",limit,centredTaps("maintenence"));
   assert(!repair.empty() && repair.front().word=="maintenance" && repair.front().auto_apply);
   auto valid=e.suggest("maintenance","the",limit,centredTaps("maintenance"));
   assert(!valid.empty() && valid.front().word=="maintenance" && !valid.front().auto_apply);
 }
 auto uncertain=e.suggest("seperate","need the",3,centredTaps("seperate"));
 assert(!uncertain.empty() && !uncertain.front().auto_apply);
 e.add_personal_word("maintenence",true);
 assert(!e.suggest("maintenence","the",3,centredTaps("maintenence")).front().auto_apply);
 e.remove_personal_word("maintenence");
 e.record_rejection("maintenence","maintenance");
 assert(!e.suggest("maintenence","the",3,centredTaps("maintenence")).front().auto_apply);
 cout<<"Unique far-vowel spelling repair and protected input passed"<<endl;

 // Curated one-to-one spelling data corroborates only a sole candidate
 // independently found with contact and spelling. Preserve explicit choices.
 auto explicitRepair=e.suggest("neccesity","the important ",3,centredTaps("neccesity"));
 assert(explicitRepair.front().word=="necessity" && explicitRepair.front().auto_apply);
 assert(!e.suggest("neccesity","the important ",3).front().auto_apply);
 e.add_personal_word("neccesity",true);
 assert(e.suggest("neccesity","the important ",3,centredTaps("neccesity")).front().word=="neccesity");
 assert(!e.suggest("neccesity","the important ",3,centredTaps("neccesity")).front().auto_apply);
 e.remove_personal_word("neccesity");
 e.record_rejection("neccesity","necessity");
 assert(!e.suggest("neccesity","the important ",3,centredTaps("neccesity")).front().auto_apply);
 cout<<"Exact typo corroboration, explicit literal and rejection tests passed"<<endl;

 // Independently attested 7 and 13 letter forms use the same bounded
 // protection path, including actual contact and no-contact suggestions.
 for(const auto& word:{"dioptre","callisthenics","anaemia","haematologist","conglomerates"}){
   for(size_t limit:{1u,3u}){
     auto valid=e.suggest(word,"the",limit,centredTaps(word));
     assert(!valid.empty() && valid.front().word==word && !valid.front().auto_apply);
   }
 }
 cout<<"Attested protection across seven to thirteen letters passed"<<endl;

 // General long-word attestation covers variant spellings without
 // converting ordinary plural forms or adding new ranking candidates.
 for(const auto& word:{"acknowledgement","internationalisation","haematopoietic","professionalisation","pharmacologists","corticosteroids"}){
   for(size_t limit:{1u,3u}){
     auto valid=e.suggest(word,"the",limit,centredTaps(word));
     assert(!valid.empty() && valid.front().word==word && !valid.front().auto_apply);
   }
 }
 cout<<"Attested protection through twenty letters passed"<<endl;




 // Literal-only external attestation must not rank foreign vocabulary
 // as automatic replacements; retain user-entered spelling and alternatives.
 for(auto literal:{"receivable","ambience","multiline","artefact","acidemia"}){
   for(auto limit:{1u,3u}) {
     auto choices=e.suggest(literal,"the",limit,centredTaps(literal));
     assert(!choices.empty() && choices.front().word==literal && !choices.front().auto_apply);
     assert(none_of(choices.begin(),choices.end(),[](const Candidate& c){return c.auto_apply;}));
   }
 }
 auto manual=e.suggest("receivable","all",3,centredTaps("receivable"));
 assert(any_of(manual.begin(),manual.end(),[](const Candidate& c){return c.word=="receivables"&&!c.auto_apply;}));
 cout<<"Attested raw literals preserved without ranking additions"<<endl;
 // Source-backed technical and casual words protect literal intent in both
 // full and limited suggestions, and the static gate does not need engine load.
 for(const auto& word:{"const","fopen","mimo","oomf","ikr","bitrate"}){
   assert(gb_engine_is_attested_literal(word));
   for(size_t limit:{1u,3u}){
     for(bool contact:{false,true}){
       auto items=e.suggest(word,"the",limit,contact ? centredTaps(word):vector<Point2D>{});
       assert(!items.empty() && items.front().word==word);
       assert(none_of(items.begin(),items.end(),[](const Candidate& c){return c.auto_apply;}));
     }
   }
 }
 assert(!gb_engine_is_attested_literal("neccesity"));
 cout<<"Curated technical and informal literal gates passed"<<endl;
 // Genuine US and UK dialect suffix alternatives stay literal.
 for(const auto& word:{"fibres","hemorrhages","pasteuriser","virtualisation","containerisation","institutionalisation"}){
   assert(gb_engine_is_attested_literal(word));
   for(size_t limit:{1u,3u}){
     auto items=e.suggest(word,"the",limit,centredTaps(word));
     assert(!items.empty() && items.front().word==word);
     assert(none_of(items.begin(),items.end(),[](const Candidate& c){return c.auto_apply;}));
   }
 }
 cout<<"SCOWL exact dialect literal gates passed"<<endl;
 // Exact, unique source-attested tech words absent ranked index:
 // empty-ranking recovery, independent full-contact/no-contact agreement,
 // manual no-contact, protected personal literal, and rejection.
 for(const auto& pair:vector<pair<string,string>>{{"mutlicast","multicast"},{"preprocesor","preprocessor"},{"derefernece","dereference"}}){
   const auto manual=e.suggest(pair.first,"the",3);
   assert(manual.size()==1 && manual.front().word==pair.second && !manual.front().auto_apply);
   for(size_t limit:{1u,3u}){
     const auto contact=e.suggest(pair.first,"the",limit,centredTaps(pair.first));
     assert(contact.size()==1 && contact.front().word==pair.second && contact.front().auto_apply);
   }
   e.add_personal_word(pair.first,true);
   assert(!e.suggest(pair.first,"the",3,centredTaps(pair.first)).front().auto_apply);
   e.remove_personal_word(pair.first);
   e.record_rejection(pair.first,pair.second);
   assert(!e.suggest(pair.first,"the",3,centredTaps(pair.first)).front().auto_apply);
 }
 cout<<"Strict technical recovery and literal rejection passed"<<endl;




 // A rare deletion competing with an equally plausible distant-vowel
 // spelling has no positive evidence for automatic replacement.
 for(auto sample:vector<pair<string,string>>{{"visability","better"},{"conveniance","the"}}){
   auto options=e.suggest(sample.first,sample.second,3,centredTaps(sample.first));
   assert(options.size()>=2 && none_of(options.begin(),options.end(),[](const Candidate& c){return c.auto_apply;}));
 }
 cout<<"Competing deletion/vowel spellings withheld automatically"<<endl;




 ifstream input("Tests/heldout.tsv"), protectedWords("Tests/protected.txt");
 string p,t,w;
 int n=0, one=0, three=0, applied=0, good=0, clean=0, bad=0;
 vector<double> timings;
 while(input>>p>>t>>w){
   ++n;
   auto a=e.suggest(t,p);
   auto correct=[&](auto c){return Engine::to_lower_ascii(c.word)==w;};
   one+=!a.empty() && correct(a.front());
   three+=any_of(a.begin(),a.end(),correct);
   if(!a.empty() && a.front().auto_apply){
     ++applied; good+=correct(a.front());
     if(!correct(a.front())) cout<<"Wrong auto "<<t<<" -> "<<a.front().word<<endl;
   }
   for(int i=0;i<50;i++){
     auto start=chrono::steady_clock::now();
     e.suggest(t,p);
     timings.push_back(chrono::duration<double,micro>(chrono::steady_clock::now()-start).count());
   }
 }
 while(protectedWords>>t){
   ++clean; auto a=e.suggest(t);
   if(!a.empty()&&a.front().auto_apply&&a.front().word!=t){bad++;cout<<"False "<<t<<endl;}
 }
 assert(!timings.empty());
 sort(timings.begin(),timings.end());
 cout<<"Held out n="<<n<<" top1="<<one<<" top3="<<three<<" precision="<<good<<"/"<<applied<<" coverage="<<applied<<"/"<<n<<" false="<<bad<<"/"<<clean<<endl;
 cout<<"Literal baseline top1=0 top3=0 coverage=0 false=0 (precision undefined)"<<endl;
 cout<<"Suggest us p50="<<timings[timings.size()/2]<<" p95="<<timings[timings.size()*95/100]<<" max="<<timings.back()<<endl;
 assert(clean>=100 && n==36 && !bad && good>=0.97*applied && applied>=9 && timings[timings.size()*95/100]<1000);
 for(string s:{"dont","cant","youre","im","thankyou","inthe","alot"}){
   auto a=e.suggest(s); assert(a.at(0).auto_apply); e.record_rejection(s,a.front().word);
   assert(!e.suggest(s).at(0).auto_apply);
 }
 assert(e.suggest("teh").at(0).word=="the" && e.suggest("teh").at(0).auto_apply);
 e.add_personal_word("teh",true); assert(!e.suggest("teh","on").at(0).auto_apply);
 e.remove_personal_word("teh");assert(e.suggest("teh","on").at(0).auto_apply);
 assert(e.decode_swipe({{.1,.1},{.1,.12},{.1,.11},{.1,.12}},150).empty());
 e.add_personal_word("app",false);
 auto completions=e.suggest("app");
 assert(completions.size()>1 && completions.front().word=="app");
 for(const auto& c:completions) assert(!c.auto_apply && Engine::to_lower_ascii(c.word).find("app")==0);
 e.record_rejection("app",completions[1].word);
 for(const auto& c:e.suggest("app")) assert(c.word!=completions[1].word && !c.auto_apply);
 cout<<"Personal prefix completion and explicit rejection passed"<<endl;
 for(auto sample:vector<vector<string>>{{"yeah","fic","fix"},{"please","clixk","click"},{"gemini","aftrr","after"},{"try","thw","the"},{"do","everu","every"}}){
   for(size_t limit:{1u,3u}){
     auto a=e.suggest(sample[1],sample[0],limit);
     assert(a.at(0).word==sample[2] && a.at(0).auto_apply);
   }
 }
 for(auto word:{"fic","ABD","abd","api","apk","fr","bhai","hiii","thx","idk","fir"})
   assert(!e.suggest(word,"fan").at(0).auto_apply);
 e.record_rejection("fic","fix");
 assert(!e.suggest("fic","please").at(0).auto_apply);
 cout<<"Context, neighbouring keys, single-result boundary and rejection passed"<<endl;
 for(auto pair:vector<pair<string,string>>{{"manully","manually"},{"shoudnynhave","shouldn't have"},{"wouldntneed","wouldn't need"},{"couldntbhave","couldn't have"},{"rihht","right"},{"bjt","but"}}){
   auto x=e.suggest(pair.first);
   cout<<pair.first<<" => "<<x.at(0).word<<" auto="<<x.at(0).auto_apply<<endl;
   assert(x.front().word==pair.second && x.front().auto_apply);
 }
 e.set_flags(false,false,false); assert(!e.suggest("recieve").at(0).auto_apply);
 cout<<"Rejection, personal removal, flags and accidental swipe passed"<<endl;
 // A source-attested manual alternative cannot change the boundary decision.
 Engine manualEngine;
 assert(manualEngine.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false) && manualEngine.mapped_index());
 for(const auto& pair:vector<pair<string,string>>{
     {"electtroplating","electroplating"},{"caloriimetric","calorimetric"},
     {"hydropohbicity","hydrophobicity"}}){
   auto items=manualEngine.suggest(pair.first,"the",3);
   assert(items.size()==1 && items[0].word==pair.second && !items[0].auto_apply);
   auto boundary=manualEngine.suggest(pair.first,"the",1);
   assert(none_of(boundary.begin(),boundary.end(),[](const auto& x){return x.auto_apply;}));
   manualEngine.record_rejection(pair.first,pair.second);
   auto rejected=manualEngine.suggest(pair.first,"the",3);
   assert(none_of(rejected.begin(),rejected.end(),[&](const auto& x){return x.word==pair.second;}));
 }
 manualEngine.add_personal_word("bckpressure",true);
 auto kept=manualEngine.suggest("bckpressure","the",3);
 assert(!kept.empty() && kept.front().word=="bckpressure" && !kept.front().auto_apply);
 cout<<"Manual attested alternative, boundary, rejection and pin guards passed"<<endl;
 // Repeated consonants can be a fast-tap accident or a deliberate stretch.
 // Preserve the raw literal at the boundary and offer only a manual repair.
 for(const auto& pair:vector<pair<string,string>>{{"connnectivity","connectivity"},{"slurrring","slurring"},{"medullla","medulla"}}){
   auto items=manualEngine.suggest(pair.first,"the",3);
   assert(items.size()>=2 && items[0].word==pair.first && !items[0].auto_apply);
   assert(any_of(items.begin(),items.end(),[&](const auto& x){return x.word==pair.second && !x.auto_apply;}));
   auto boundary=manualEngine.suggest(pair.first,"the",1);
   assert(boundary.size()==1 && boundary[0].word==pair.first && !boundary[0].auto_apply);
   manualEngine.record_rejection(pair.first,pair.second);
   auto rejected=manualEngine.suggest(pair.first,"the",3);
   assert(none_of(rejected.begin(),rejected.end(),[&](const auto& x){return x.word==pair.second;}));
 }
 for(auto raw:{"broooooooo","whyyyyyy","awwwwwesome","gooooood","CRINNGGGE","connnnectivity"}){
   auto items=manualEngine.suggest(raw,"bhai",3);
   assert(items.size()==1 && items[0].word==raw && !items[0].auto_apply);
 }
 manualEngine.add_personal_word("bootstrappped",true);
 auto literalTriple=manualEngine.suggest("bootstrappped","the",3);
 assert(literalTriple.size()==1 && literalTriple[0].word=="bootstrappped" && !literalTriple[0].auto_apply);
 cout<<"Repeated internal consonant manual repair and literal protection passed"<<endl;
 // Interior swap in an existing exact literal may fill a spare manual slot,
 // but must preserve existing ranked alternatives and the commit decision.
 for(const auto& pair:vector<pair<string,string>>{{"exigenceis","exigencies"},{"pubilcizer","publicizer"},{"narctoise","narcotise"}}){
   const auto choices=manualEngine.suggest(pair.first,"the",3);
   assert(choices.size()>=2 && choices.size()<=3 &&
      none_of(choices.begin(),choices.end(),[](const auto& c){return c.auto_apply;}));
   assert(any_of(choices.begin(),choices.end(),[&](const auto& c){return c.word==pair.second;}));
   const auto boundary=manualEngine.suggest(pair.first,"the",1);
   assert(none_of(boundary.begin(),boundary.end(),[](const auto& c){return c.auto_apply;}));
   manualEngine.record_rejection(pair.first,pair.second);
   const auto rejected=manualEngine.suggest(pair.first,"the",3);
   assert(none_of(rejected.begin(),rejected.end(),[&](const auto& c){return c.word==pair.second;}));
 }
 manualEngine.add_personal_word("liberlaized",true);
 const auto pinnedSwap=manualEngine.suggest("liberlaized","the",3);
 assert(!pinnedSwap.empty() && pinnedSwap.front().word=="liberlaized" && !pinnedSwap.front().auto_apply);
 cout<<"Attested interior swap spare manual slot and boundary/rejection/pin guards passed"<<endl;
 // Exact source corroboration plus a unique interior mechanical edit,
 // no competing exact lexical neighbour/split, and both ranking lanes.
 // Frozen off-centre contacts from development #37; fresh holdouts separate.
 Engine structural;
 assert(structural.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
 struct StructuralRow{string context,raw,target;vector<Point2D> points;};
 for(const auto& row:vector<StructuralRow>{
     {"we found","depeding","depending",{{.32413134f,.591285288f},{.25413081f,.447170675f},{.919107914f,.415977865f},{.275259137f,.379674792f},{.271020532f,.543130934f},{.773073554f,.392985076f},{.666921437f,.741235971f},{.517258286f,.557491779f}}},
     {"it needs","descides","decides",{{.308246702f,.571523666f},{.2615062f,.419672221f},{.17990312f,.610194445f},{.376578152f,.7379601f},{.77491504f,.430363715f},{.276385874f,.522822797f},{.270942658f,.394343346f},{.235935166f,.549438715f}}}
 }){
     auto choices=structural.suggest(row.raw,row.context,3,row.points);
     assert(!choices.empty() && choices.front().word==row.target && choices.front().auto_apply);
     structural.set_flags(false,true,false);
     choices=structural.suggest(row.raw,row.context,3,row.points);
     assert(none_of(choices.begin(),choices.end(),[](const auto& c){return c.auto_apply;}));
     structural.set_flags(true,true,true);
     structural.record_rejection(row.raw,row.target);
     choices=structural.suggest(row.raw,row.context,3,row.points);
     assert(none_of(choices.begin(),choices.end(),[](const auto& c){return c.auto_apply;}));
 }
 cout<<"Unique source-backed interior structural repair and flag/rejection protections passed"<<endl;
 // Exact seven-letter source-backed mechanical repairs: the same
 // strict two-lane and complete lexical ambiguity gate used for longer words.
 std::array<Point2D,26> shortCenters{};
 int shortRow=0;
 for(string line:{"qwertyuiop","asdfghjkl","zxcvbnm"}){
   float x=shortRow==0?.058f:shortRow==1?.107f:.205f;
   for(char c:line){shortCenters[c-'a']={x,.409f+shortRow*.162f};x+=.0982f;}
   ++shortRow;
 }
 for(const auto& row:vector<StructuralRow>{
     {"it looks","selcted","selected",{{0.198569611f,0.544844151f},{0.265083104f,0.417292088f},{0.897409022f,0.587555051f},{0.421542585f,0.743206203f},{0.461383611f,0.428421766f},{0.264611632f,0.406303555f},{0.308139175f,0.550404251f}}},
     {"we discussed","morgage","mortgage",{{0.793870211f,0.730135143f},{0.849109232f,0.429152340f},{0.337997317f,0.420532107f},{0.481701940f,0.585447788f},{0.114527963f,0.564518869f},{0.502535164f,0.571718693f},{0.251797646f,0.398692369f}}},
     {"it looks","ditance","distance",{{0.312110752f,0.624714315f},{0.699506402f,0.453369141f},{0.427807271f,0.420611560f},{0.082331613f,0.626553297f},{0.687272429f,0.767819822f},{0.424838632f,0.735983670f},{0.227653831f,0.399858922f}}}
 }){
   Engine e7;assert(e7.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
   e7.set_centers(shortCenters);e7.set_flags(true,true,false);
   auto a=e7.suggest(row.raw,row.context,3,row.points);
   auto fast=e7.boundary_candidate(row.raw,row.context,row.points);
   assert(!a.empty()&&a.front().word==row.target&&a.front().auto_apply);
   assert(fast.size()==1&&fast.front().word==row.target&&fast.front().auto_apply);
   e7.set_flags(false,true,false);
   a=e7.suggest(row.raw,row.context,3,row.points);
   assert(none_of(a.begin(),a.end(),[](const auto& c){return c.auto_apply;}));
   e7.set_flags(true,true,true);e7.add_personal_word(row.raw,true);
   a=e7.suggest(row.raw,row.context,3,row.points);
   assert(!a.empty()&&a.front().word==row.raw&&!a.front().auto_apply);
   e7.clear_personal_words();e7.record_rejection(row.raw,row.target);
   a=e7.suggest(row.raw,row.context,3,row.points);
   assert(none_of(a.begin(),a.end(),[](const auto& c){return c.auto_apply;}));
 }
 cout<<"Seven-letter source-backed structural repair, flags, pin and rejection passed"<<endl;
 // Corroborate actual ranked dialogue words, not just the seed TSV:
 // exact source, unique full lexical neighbour and existing strict gate.
 for(const auto& row:vector<StructuralRow>{
     {"a new","conains","contains",{{0.403109014f,0.790020347f},{0.821418464f,0.373898685f},{0.672058761f,0.790434361f},{0.079110719f,0.603199720f},{0.701597333f,0.405977607f},{0.708707035f,0.725445151f},{0.186721906f,0.579814136f}}},
     {"we checked","prjects","projects",{{0.921365023f,0.463359565f},{0.344067454f,0.430647135f},{0.692633688f,0.572345495f},{0.262805730f,0.466189951f},{0.386857778f,0.789697230f},{0.448672414f,0.435629040f},{0.212154284f,0.585006416f}}},
     {"a new","reliabe","reliable",{{0.341254711f,0.372033536f},{0.227489904f,0.364869565f},{0.928208530f,0.612785161f},{0.743923664f,0.421353847f},{0.129584000f,0.560794234f},{0.579426646f,0.672051132f},{0.245579168f,0.358666688f}}}
 }){
   Engine e8;assert(e8.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
   e8.set_centers(shortCenters);e8.set_flags(true,true,false);
   auto a=e8.suggest(row.raw,row.context,3,row.points);
   auto fast=e8.boundary_candidate(row.raw,row.context,row.points);
   assert(!a.empty()&&a.front().word==row.target&&a.front().auto_apply);
   assert(fast.size()==1&&fast.front().word==row.target&&fast.front().auto_apply);
   e8.set_flags(false,true,false);a=e8.suggest(row.raw,row.context,3,row.points);
   assert(none_of(a.begin(),a.end(),[](const auto& c){return c.auto_apply;}));
   e8.set_flags(true,true,true);e8.add_personal_word(row.raw,true);
   a=e8.suggest(row.raw,row.context,3,row.points);
   assert(!a.empty()&&a.front().word==row.raw&&!a.front().auto_apply);
   e8.clear_personal_words();e8.record_rejection(row.raw,row.target);
   a=e8.suggest(row.raw,row.context,3,row.points);
   assert(none_of(a.begin(),a.end(),[](const auto& c){return c.auto_apply;}));
 }
 cout<<"Exact ranked dialogue corroboration and user controls passed"<<endl;
 // Exact historical long-word contact regressions; source corroboration
 // only activates when both ranking lanes agree and retain user control.
 std::array<Point2D,26> longCenters={{{0.1067f,0.571f},{0.5998f,0.733f},{0.4002f,0.733f},{0.3033f,0.571f},{0.2543f,0.409f},{0.4017f,0.571f},{0.5f,0.571f},{0.5983f,0.571f},{0.7457f,0.409f},{0.6967f,0.571f},{0.795f,0.571f},{0.8933f,0.571f},{0.7993f,0.733f},{0.6995f,0.733f},{0.844f,0.409f},{0.9424f,0.409f},{0.0576f,0.409f},{0.3526f,0.409f},{0.205f,0.571f},{0.4509f,0.409f},{0.6474f,0.409f},{0.5f,0.733f},{0.156f,0.409f},{0.3005f,0.733f},{0.5491f,0.409f},{0.2007f,0.733f}}};
 for(const auto& row:vector<StructuralRow>{
     {"a careful","consciencious","conscientious",{{0.364119850f,0.677265664f},{0.867590904f,0.466704976f},{0.711874813f,0.756566536f},{0.229602886f,0.574605112f},{0.366499334f,0.740917336f},{0.720965116f,0.439208752f},{0.261310539f,0.425912728f},{0.683119597f,0.718695472f},{0.393867139f,0.721732576f},{0.734531536f,0.458126896f},{0.819301782f,0.459529528f},{0.619049849f,0.461952256f},{0.198429453f,0.519392416f}}},
     {"the","correspondance","correspondence",{{0.421816762f,0.691512232f},{0.849653897f,0.442187896f},{0.330424403f,0.436925128f},{0.359031216f,0.450835528f},{0.233473712f,0.395530096f},{0.178307152f,0.570501544f},{0.957176398f,0.368103424f},{0.859517051f,0.374108080f},{0.728038899f,0.765411232f},{0.282019054f,0.515114968f},{0.131742878f,0.522464296f},{0.671736858f,0.744070360f},{0.436489008f,0.758131456f},{0.235952334f,0.435093592f}}}
 }){
   Engine e9;assert(e9.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
   e9.set_centers(longCenters);e9.set_flags(true,true,false);
   auto a=e9.suggest(row.raw,row.context,3,row.points);
   auto fast=e9.boundary_candidate(row.raw,row.context,row.points);
   assert(a.size()==1&&a.front().word==row.target&&a.front().auto_apply);
   assert(fast.size()==1&&fast.front().word==row.target&&fast.front().auto_apply);
   auto manual=e9.suggest(row.raw,row.context,3);
   assert(manual.size()==1&&manual.front().word==row.target&&!manual.front().auto_apply);
   e9.set_flags(false,true,false);a=e9.suggest(row.raw,row.context,3,row.points);
   assert(none_of(a.begin(),a.end(),[](const auto& c){return c.auto_apply;}));
   e9.set_flags(true,true,true);e9.add_personal_word(row.raw,true);
   a=e9.suggest(row.raw,row.context,3,row.points);
   assert(!a.empty()&&a.front().word==row.raw&&!a.front().auto_apply);
   e9.clear_personal_words();e9.record_rejection(row.raw,row.target);
   a=e9.suggest(row.raw,row.context,3,row.points);
   assert(none_of(a.begin(),a.end(),[](const auto& c){return c.auto_apply;}));
 }
 cout<<"Exact long ranked source corroboration and user controls passed"<<endl;
 // Medium exact source substitutions, with unchanged complete lexical
 // veto and independent spelling/contact agreement. Frozen #69 contacts.
 for(const auto& row:vector<StructuralRow>{
     {"we checked","rocorded","recorded",{{0.349593192f,0.423186541f},{0.856696486f,0.392699838f},{0.399871528f,0.727736473f},{0.833612025f,0.432056308f},{0.36348784f,0.410160422f},{0.313955784f,0.58510685f},{0.251096696f,0.397476614f},{0.31516552f,0.563900352f}}},
     {"their shop","servece","service",{{0.195461541f,0.552204192f},{0.23455067f,0.385793835f},{0.367228627f,0.413702309f},{0.496209204f,0.721051455f},{0.256613195f,0.422407657f},{0.4105964f,0.731042206f},{0.235452875f,0.404035807f}}},
     {"bhai sun","sopport","support",{{0.198769331f,0.582155526f},{0.834589958f,0.346667081f},{0.972246468f,0.371886492f},{0.928702891f,0.365403682f},{0.843723238f,0.365205258f},{0.312015563f,0.435867965f},{0.42028299f,0.434318036f}}},
     {"mujhe","condidate","candidate",{{0.41887629f,0.742974818f},{0.865417004f,0.405320138f},{0.728355289f,0.753687799f},{0.333610237f,0.534040093f},{0.737987936f,0.430513889f},{0.304367304f,0.568268776f},{0.136540905f,0.561224461f},{0.458385795f,0.399279386f},{0.264040142f,0.356593728f}}}
 }){
   Engine e10;assert(e10.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
   e10.set_centers(shortCenters);e10.set_flags(true,true,false);
   auto a=e10.suggest(row.raw,row.context,3,row.points);
   auto fast=e10.boundary_candidate(row.raw,row.context,row.points);
   assert(!a.empty()&&a.front().word==row.target&&a.front().auto_apply);
   assert(fast.size()==1&&fast.front().word==row.target&&fast.front().auto_apply);
   e10.set_flags(false,true,false);a=e10.suggest(row.raw,row.context,3,row.points);
   assert(none_of(a.begin(),a.end(),[](const auto& c){return c.auto_apply;}));
   e10.set_flags(true,true,true);e10.add_personal_word(row.raw,true);
   a=e10.suggest(row.raw,row.context,3,row.points);
   assert(!a.empty()&&a.front().word==row.raw&&!a.front().auto_apply);
   e10.clear_personal_words();e10.record_rejection(row.raw,row.target);
   a=e10.suggest(row.raw,row.context,3,row.points);
   assert(none_of(a.begin(),a.end(),[](const auto& c){return c.auto_apply;}));
 }
 cout<<"Exact medium ranked source substitutions and user controls passed"<<endl;
 // Aggregate conversational context on unseen Taskmaster-2 user turns.
 // Existing ranking gates and personal controls remain authoritative.
 for(const auto& row:vector<StructuralRow>{
     {"choose the","firet","first",{{0.41223979f,0.585409641f},{0.74633646f,0.394846201f},{0.369905084f,0.433617026f},{0.261422187f,0.410535574f},{0.455479294f,0.417785436f}}},
     {"a high","qulaiy","quality",{{0.059225142f,0.430233002f},{0.663269341f,0.420838922f},{0.883400261f,0.561887383f},{0.117404036f,0.59685117f},{0.738621831f,0.424435437f},{0.540958107f,0.419839948f}}},
     {"my mobile","phne","phone",{{0.960277736f,0.417972475f},{0.615645707f,0.590622127f},{0.710510731f,0.748946428f},{0.256707251f,0.4367176f}}},
     {"could you","chck","check",{{0.406749129f,0.722132802f},{0.601998508f,0.587206185f},{0.417301863f,0.753624558f},{0.815274715f,0.572786629f}}}
 }){
   Engine e11;assert(e11.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
   e11.set_centers(shortCenters);e11.set_flags(true,true,false);
   auto a=e11.suggest(row.raw,row.context,3,row.points);
   auto fast=e11.boundary_candidate(row.raw,row.context,row.points);
   assert(!a.empty()&&a.front().word==row.target&&a.front().auto_apply);
   assert(fast.size()==1&&fast.front().word==row.target&&fast.front().auto_apply);
   e11.set_flags(false,true,false);a=e11.suggest(row.raw,row.context,3,row.points);
   assert(none_of(a.begin(),a.end(),[](const auto& c){return c.auto_apply;}));
   e11.set_flags(true,true,true);e11.add_personal_word(row.raw,true);
   a=e11.suggest(row.raw,row.context,3,row.points);
   assert(!a.empty()&&a.front().word==row.raw&&!a.front().auto_apply);
   e11.clear_personal_words();e11.record_rejection(row.raw,row.target);
   a=e11.suggest(row.raw,row.context,3,row.points);
   assert(none_of(a.begin(),a.end(),[](const auto& c){return c.auto_apply;}));
 }
 cout<<"Independent contextual spelling and user controls passed"<<endl;
 // Source-attested ordinary absent targets, no ranked competitor;
 // no-contact path stays manual and the user retains final control.
 for(const auto& row:vector<StructuralRow>{
     {"please check","excecutable","executable",{{0.258562356f,0.428364277f},{0.320335895f,0.743400991f},{0.416420490f,0.733861566f},{0.277452320f,0.381887823f},{0.407136679f,0.746676624f},{0.665939450f,0.426939458f},{0.438437939f,0.385656506f},{0.121189199f,0.583623827f},{0.608025372f,0.721169651f},{0.915024042f,0.572379231f},{0.274072766f,0.397220731f}}},
     {"please check","unavaialbility","unavailability",{{0.650194526f,0.407688439f},{0.657242060f,0.697626889f},{0.121088527f,0.594428360f},{0.523516774f,0.785474896f},{0.092124604f,0.574134946f},{0.775750995f,0.418485522f},{0.107035793f,0.571236730f},{0.871272206f,0.609708786f},{0.596102238f,0.737324834f},{0.755630016f,0.438900322f},{0.869833648f,0.635500252f},{0.746022642f,0.434814692f},{0.452378154f,0.414184004f},{0.541061342f,0.426249176f}}},
     {"the data","normlised","normalised",{{0.721840858f,0.699259937f},{0.843481064f,0.393525749f},{0.375936389f,0.393346936f},{0.787369549f,0.694881260f},{0.861203551f,0.610049546f},{0.788846493f,0.383992463f},{0.212684393f,0.618595839f},{0.249629125f,0.351749659f},{0.293941140f,0.573618531f}}}
,
     {"the process","optmized","optimized",{{0.830147585f,0.379127416f},{0.969078182f,0.429286000f},{0.429729052f,0.456388096f},{0.801604893f,0.776075872f},{0.765528973f,0.369552424f},{0.186825888f,0.772227328f},{0.288091386f,0.466878856f},{0.269031956f,0.545254168f}}}
 }){
   Engine absent;assert(absent.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
   absent.set_centers(shortCenters);absent.set_flags(true,true,false);
   const auto manual=absent.suggest(row.raw,row.context,3);
   assert(!manual.empty()&&manual.front().word==row.target&&!manual.front().auto_apply);
   auto a=absent.suggest(row.raw,row.context,3,row.points);
   assert(!a.empty()&&a.front().word==row.target&&a.front().auto_apply);
   const auto fast=absent.boundary_candidate(row.raw,row.context,row.points);
   assert(fast.size()==1&&fast.front().word==row.target&&fast.front().auto_apply);
   absent.set_flags(false,true,false);a=absent.suggest(row.raw,row.context,3,row.points);
   assert(none_of(a.begin(),a.end(),[](const auto& c){return c.auto_apply;}));
   absent.set_flags(true,true,true);absent.add_personal_word(row.raw,true);
   a=absent.suggest(row.raw,row.context,3,row.points);
   assert(!a.empty()&&a.front().word==row.raw&&!a.front().auto_apply);
   absent.clear_personal_words();
   absent.add_personal_word(row.raw+"z",true);
   a=absent.suggest(row.raw,row.context,3,row.points);
   assert(none_of(a.begin(),a.end(),[&](const auto& c){return c.word==row.target&&c.auto_apply;}));
   absent.clear_personal_words();absent.record_rejection(row.raw,row.target);
   a=absent.suggest(row.raw,row.context,3,row.points);
   assert(none_of(a.begin(),a.end(),[](const auto& c){return c.auto_apply;}));
 }
 cout<<"Exact ordinary absent spellings and user controls passed"<<endl;
 // Development-only held-out motor fixtures, no source typo mappings.
 // The independent sealed evaluation was NOT used to select these rows.
 for(const auto& row:vector<StructuralRow>{
     {"the","ciema","cinema",{{0.428280f,0.713991f},{0.764952f,0.453990f},{0.281271f,0.439135f},{0.786544f,0.741488f},{0.092635f,0.593887f}}},
     {"look at","kidnp","kidnap",{{0.796769f,0.605779f},{0.768405f,0.449508f},{0.329937f,0.552204f},{0.715900f,0.770754f},{0.968244f,0.416906f}}},
     {"this","actul","actual",{{0.103514f,0.577303f},{0.396139f,0.775279f},{0.454654f,0.372094f},{0.632157f,0.406219f},{0.861813f,0.556190f}}},
     {"my","reembers","remembers",{{0.325829f,0.415316f},{0.237721f,0.407145f},{0.226723f,0.385787f},{0.773318f,0.724085f},{0.601957f,0.713843f},{0.281104f,0.425352f},{0.352234f,0.433297f},{0.177020f,0.529911f}}},
     {"the","pltes","plates",{{0.969129f,0.384822f},{0.891608f,0.566126f},{0.451258f,0.443376f},{0.247646f,0.408463f},{0.211880f,0.609698f}}},
     {"talk about","wakkes","wakes",{{0.176867f,0.428686f},{0.099884f,0.535723f},{0.815576f,0.527789f},{0.809959f,0.553235f},{0.257642f,0.423755f},{0.235630f,0.565353f}}},

 }) {
   Engine motor;assert(motor.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
   motor.set_flags(true,true,true);
   auto a=motor.suggest(row.raw,row.context,3,row.points);
   assert(!a.empty()&&a.front().word==row.target&&a.front().auto_apply);
   const auto fast=motor.boundary_candidate(row.raw,row.context,row.points);
   assert(fast.size()==1&&fast.front().word==row.target&&fast.front().score==a.front().score);
   motor.set_flags(false,true,true);
   assert(motor.boundary_candidate(row.raw,row.context,row.points).empty());
   motor.set_flags(true,true,true);motor.add_personal_word(row.raw,true);
   a=motor.suggest(row.raw,row.context,3,row.points);
   assert(!a.empty()&&a.front().word==row.raw&&!a.front().auto_apply);
   motor.clear_personal_words();motor.record_rejection(row.raw,row.target);
   assert(motor.boundary_candidate(row.raw,row.context,row.points).empty());
 }
 cout<<"Independent motor-edit rescue and user controls passed"<<endl;

 // Numeric-only dual motor slip confidence, development cases only.
 // No word-specific exception and no use of sealed regression outcomes.
 struct DualSlip { const char* context; const char* raw; const char* target; vector<Point2D> points; };
 for(const auto& row:vector<DualSlip>{
    {"please send","spsedung","speeding",{{0.204361f,0.586379f},{0.950347f,0.456067f},{0.227796f,0.496777f},{0.240116f,0.429905f},{0.308786f,0.546523f},{0.674279f,0.409000f},{0.696817f,0.717524f},{0.512063f,0.530233f}}},
    {"you can","xraele","cradle",{{0.341404f,0.733000f},{0.377278f,0.454743f},{0.104818f,0.622675f},{0.270782f,0.463050f},{0.901282f,0.543707f},{0.259537f,0.461745f}}},
    {"please send","examunatioj","examination",{{0.241311f,0.397961f},{0.307110f,0.735114f},{0.110738f,0.520495f},{0.801505f,0.707829f},{0.686867f,0.409000f},{0.725841f,0.717405f},{0.127606f,0.538916f},{0.481035f,0.395750f},{0.751391f,0.444470f},{0.876976f,0.451284f},{0.696300f,0.619005f}}}
 }) {
   Engine motor;assert(motor.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
   motor.set_flags(true,true,true);
   auto out=motor.suggest(row.raw,row.context,3,row.points);
   auto exact=motor.boundary_candidate(row.raw,row.context,row.points);
   assert(!out.empty() && out.front().auto_apply && out.front().word==row.target);
   assert(exact.size()==1 && exact.front().word==out.front().word && exact.front().score==out.front().score);
   motor.set_flags(false,true,true);
   assert(motor.boundary_candidate(row.raw,row.context,row.points).empty());
   motor.set_flags(true,true,true);motor.add_personal_word(row.raw,true);
   assert(motor.boundary_candidate(row.raw,row.context,row.points).empty());
   motor.clear_personal_words();motor.record_rejection(row.raw,row.target);
   const auto rejected=motor.boundary_candidate(row.raw,row.context,row.points);
   assert(rejected.empty() || rejected.front().word!=row.target);
 }
 cout<<"Numeric-only two-slip confidence and user controls passed"<<endl;
 // Productive inflection ambiguity must leave a legitimate plural or
 // verb form literal rather than silently rewriting to the known stem.
 // These are development fixtures, not source-derived spelling additions.
 struct InflectionCheck {const char* context;const char* raw;const char* stem;vector<Point2D> points;};
 for(const auto& row:vector<InflectionCheck>{
    {"this","skinflints","skinflint",{{0.189262f,0.618762f},{0.798829f,0.530229f},{0.773600f,0.390281f},{0.676884f,0.704992f},{0.418857f,0.573957f},{0.867562f,0.592920f},{0.717140f,0.375396f},{0.682942f,0.693482f},{0.461552f,0.392510f},{0.205891f,0.527364f}}},
    {"someone will","appliqued","applique",{{0.088143f,0.618118f},{0.969870f,0.384357f},{0.942692f,0.366731f},{0.876844f,0.543927f},{0.738249f,0.378968f},{0.059977f,0.422321f},{0.619910f,0.364570f},{0.280426f,0.376442f},{0.320554f,0.574155f}}},
    {"you can","repudiations","repudiation",{{0.376182f,0.431241f},{0.285447f,0.415584f},{0.918712f,0.424152f},{0.678460f,0.402712f},{0.334299f,0.615868f},{0.732733f,0.412969f},{0.125657f,0.553733f},{0.430078f,0.404149f},{0.720507f,0.449194f},{0.844297f,0.452056f},{0.702928f,0.779269f},{0.198563f,0.547324f}}},
    {"someone will","buckaroos","buckaroo",{{0.604587f,0.687032f},{0.657191f,0.449950f},{0.388118f,0.709452f},{0.764376f,0.607883f},{0.093630f,0.526230f},{0.363368f,0.424527f},{0.850003f,0.441259f},{0.860912f,0.395126f},{0.186909f,0.587687f}}}
 }) {
   Engine morph;assert(morph.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
   morph.set_flags(true,true,true);
   auto out=morph.suggest(row.raw,row.context,3,row.points);
   assert(!out.empty()&&out.front().word==row.raw&&!out.front().auto_apply);
   assert(std::any_of(out.begin(),out.end(),[&](const auto& c){return c.word==row.stem&&!c.auto_apply;}));
   assert(morph.boundary_candidate(row.raw,row.context,row.points).empty());
 }
 cout<<"Productive inflection literal safety and manual stem option passed"<<endl;
 // Official documented tool names are exact literals, not suggestions
 // and not unconditionally mapped to a neighbouring English token.
 for(const auto& word:vector<string>{"clangd","dsymutil","filecheck","tblgen","bugpoint"}){
    assert(gb_engine_is_attested_literal(word.c_str()));
    for(const auto& ctx:vector<string>{"we ran","please","cpu"}){
       auto result=structural.suggest(word,ctx,3);
       assert(!result.empty() && result.front().word==word && !result.front().auto_apply);
    }
 }
 cout<<"Exact official compiler command literal protections passed"<<endl;
 structural.set_flags(true,true,true);
 for(const auto* token:{"bunx","dkms","openapi"}) {
   assert(gb_engine_is_attested_literal(token));
   for(const size_t width:{size_t(1),size_t(3)}) {
     const auto out=structural.suggest(token,"we checked",width);
     assert(!out.empty()&&out.front().word==token&&!out.front().auto_apply);
   }
 }
 cout<<"Official CLI and schema identifier protections passed"<<endl;
 // Authoritatively attested valid spellings stay literal, including
 // clinical variants, graphics terminology and conversational terms.
 for(const auto* token:{"opencl","wgsl","shader","hematomas","oesophageal","oedematous","rasterisation","mogger","npcs","deccani","tameer","povs","fikr","biryaani"}) {
   assert(gb_engine_is_attested_literal(token));
   const auto a=structural.suggest(token,"the",3);
   assert(!a.empty()&&a.front().word==token&&!a.front().auto_apply);
 }
 // A risky guessed replacement is manual-only; deliberate exact input
 // is not removed. C ABI cached/uncached automatic policy must agree.
 for(const auto* raw:{"mogger","ngiger","niigger","nigegr"}) {
   const auto a=structural.suggest(raw,"lol",3);
   if(!a.empty()&&(a.front().word=="nigger"||a.front().word=="nigga"||a.front().word=="niggaz"||a.front().word=="niggerhead"))assert(!a.front().auto_apply);
   const auto fast=structural.boundary_candidate(raw,"lol",{});
   if(!fast.empty())assert(fast.front().word!="nigger"&&fast.front().word!="nigga"&&fast.front().word!="niggaz"&&fast.front().word!="niggerhead");
 }
 for(const auto* token:{"systemd","systemctl","journalctl","loginctl","udevadm","rustc","rustdoc","rustfmt","rustup"}) {
   assert(gb_engine_is_attested_literal(token));
   for(const auto* ctx:{"run","the","please check"}) {
      auto out=structural.suggest(token,ctx,3);
      assert(!out.empty() && out.front().word==token && !out.front().auto_apply);
   }
 }
 for(const auto* token:{"x_y","v1.2","foo123","abcDEF"}) {
   for(const auto* ctx:{"run","the","please check"}) {
      auto out=structural.suggest(token,ctx,3);
      assert(!out.empty() && out.front().word==token && !out.front().auto_apply);
   }
 }
 cout<<"Verified literal and risky automatic replacement guards passed"<<endl;
 // The uncached boundary uses the same width-three auto decision as
 // the visible strip, but does not copy manual-only alternatives.
 auto* boundaryHandle=gb_engine_create("Shared/lexicon_en_in.tsv");
 assert(boundaryHandle);
 for(auto raw:{"recieve","teh","abd","thunk","connnectivity","exigenceis","pubilcizer","qzrandomform","clangd","80%","AMD"}){
   GBCandidate full[3]{},fast{};
   auto n=gb_engine_suggest(boundaryHandle,raw,"the",full,3);
   auto decided=gb_engine_boundary_candidate(boundaryHandle,raw,"the",nullptr,0,&fast);
   assert(bool(n&&full[0].auto_apply)==bool(decided));
   if(decided){
     assert(decided==1 && fast.auto_apply && string(fast.word)==full[0].word && fast.score==full[0].score);
   }
 }
 gb_engine_set_flags(boundaryHandle,false,true,true);
 GBCandidate off{};
 assert(!gb_engine_boundary_candidate(boundaryHandle,"recieve","did",nullptr,0,&off));
 gb_engine_set_flags(boundaryHandle,true,true,true);
 gb_engine_record_rejection(boundaryHandle,"recieve","receive");
 assert(!gb_engine_boundary_candidate(boundaryHandle,"recieve","did",nullptr,0,&off));
 gb_engine_destroy(boundaryHandle);
 cout<<"Canonical boundary C ABI parity, disabled correction and rejection checks passed"<<endl;





}
