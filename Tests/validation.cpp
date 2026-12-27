#include "../CoreEngine/GlassBoardEngine.hpp"
#include <algorithm>
#include <cassert>
#include <fstream>
#include <iostream>
#include <sstream>
#include <unordered_set>
using namespace glassboard;
using namespace std;

int main(){
 Engine engine;
 assert(engine.load_lexicon_tsv("Shared/lexicon_en_in.tsv"));
 // Explicit syntax, no executable-name list. Native boundary and ranked
 // suggestions must agree, including mapped and cold/no-contact lanes.
 for(const auto* ctx:{"sudo","doas","nohup","sudo --","sudo -u root","user@host:~$","$","user@host:~$ find /tmp |","a line\n$"}){
   assert(Engine::shell_literal_context(ctx));
   const auto raw=string("dont");
   auto ranked=engine.suggest(raw,ctx,3);
   assert(!ranked.empty() && ranked.front().word==raw);
   assert(none_of(ranked.begin(),ranked.end(),[](const auto& c){return c.auto_apply;}));
   assert(engine.boundary_candidate(raw,ctx,{}).empty());
 }
 for(const auto* ctx:{"","please run","the command","an exec","we use","which","price $ 9","sudoer","sudo\n","user@host:~","sudo -u"}){
   assert(!Engine::shell_literal_context(ctx));
 }

 unordered_set<string> lexicon;
 vector<string> words;
 ifstream seed("Shared/lexicon_en_in.tsv");
 string row,word;
 while(getline(seed,row)){
   istringstream line(row);int freq,proper;
   if(!(line>>word>>freq>>proper))continue;
   lexicon.insert(Engine::to_lower_ascii(word));
   if(!proper && freq>1500 && word.size()>=5 && word.find_first_not_of("abcdefghijklmnopqrstuvwxyz")==string::npos)
     words.push_back(word);
 }
 string previous;
 for(string path:{"Tests/blind.cpp","Tests/heldout.tsv","CoreEngine/benchmark_and_tests.cpp","Tests/protected.txt"}){
    ifstream file(path);
    previous.append(istreambuf_iterator<char>(file),istreambuf_iterator<char>());
 }
 int n=0,top=0,three=0,applied=0,correct=0,baseline=0,baseApplied=0,clean=0,bad=0;
 ofstream out("docs/validation.tsv");
 out<<"input\texpected\trank1\tauto\tbaseline\n";
 for(const auto& gold:words){
   if(previous.find(gold)!=string::npos)continue;
   auto a=engine.suggest(gold);
   ++clean;bad+=!a.empty() && a.front().auto_apply && a.front().word!=gold;
   for(int type=0;type<3;++type){
     size_t i=(gold.front()*31u+gold.back()*7u+type)%(gold.size()-1);
     string t=gold;
     if(type==0)swap(t[i],t[i+1]);
     if(type==1)t.erase(i,1);
     if(type==2)for(string keys:{"qwertyuiop","asdfghjkl","zxcvbnm"}){
       auto j=keys.find(t[i]);if(j!=string::npos){t[i]=j==0?keys[1]:keys[j-1];break;}
     }
     if(t==gold)continue;
     ++n;
     string base=t;
     if(!lexicon.count(t))for(size_t j=1;j<t.size();++j){
       string swapped=t;swap(swapped[j-1],swapped[j]);
       if(lexicon.count(swapped)){base=swapped;break;}
     }
     baseline+=base==gold;baseApplied+=base!=t;
     auto c=engine.suggest(t);
     auto hit=[&](const Candidate& x){return Engine::to_lower_ascii(x.word)==gold;};
     bool autoApply=!c.empty()&&c.front().auto_apply;
     bool ok=!c.empty()&&hit(c.front());
     top+=ok;three+=any_of(c.begin(),c.end(),hit);
     applied+=autoApply;correct+=autoApply&&ok;
     out<<t<<'\t'<<gold<<'\t'<<(c.empty()?"":c.front().word)<<'\t'<<autoApply<<'\t'<<base<<'\n';
   }
 }
 cout<<"Disjoint validation n="<<n<<" top1="<<top<<" top3="<<three<<" precision="<<correct<<"/"<<applied<<" coverage="<<applied<<"/"<<n<<" clean false="<<bad<<"/"<<clean<<endl;
 cout<<"Adjacent swap baseline top1=top3="<<baseline<<" precision="<<baseline<<"/"<<baseApplied<<" coverage="<<baseApplied<<"/"<<n<<" clean false=0/"<<clean<<endl;
 assert(n>150 && clean>50);
}
