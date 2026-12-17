#include "../CoreEngine/GlassBoardEngine.hpp"
#include <iostream>
#include <sstream>
#include <cassert>
#include <algorithm>
using namespace glassboard;
int main(){
 Engine e;
 assert(e.load_lexicon_tsv("Shared/lexicon_en_in.tsv"));
 // Independent deterministic single-keystroke perturbations across ordinary and local language.
 std::istringstream words("house water garden wallet laptop internet coffee grocery package traffic cinema camera evening desktop charger repair market dinner electric college ticket delivery online cancelled favourite family office airport meeting button project android storage backup yellow station battery account system machine signal printer network mobile hotel restaurant breakfast people driver gaming controller keyboard budget music story safety plug transfer message tomorrow remember correct request flight friend weekend doctor travel exercise train password cable switch parcel feedback beautiful weather service customer support school practice english colour organisation rupees tiffin bhai nahi jaldi biryani chalo yaar nakko kirrak kaiku sideload magisk bootloader hyperos swiftui blinkit swiggy");
 int total=0,one=0,three=0,applied=0,correct=0,clean=0,falsepos=0;
 std::string word;
 while(words>>word) {
  auto cleanResult=e.suggest(word);
  ++clean;
  if(!cleanResult.empty() && cleanResult.front().auto_apply && cleanResult.front().word!=word){++falsepos;std::cout<<"Clean false "<<word<<" -> "<<cleanResult.front().word<<"\n";}
  for(int i=0;i<3;i++){
   auto typo=word;
   auto pos=word.size()/2-1;
   if(i==0)std::swap(typo[pos],typo[pos+1]);
   if(i==1)typo.erase(pos,1);
   if(i==2){
     for(std::string row:{"qwertyuiop","asdfghjkl","zxcvbnm"}){
       auto idx=row.find(typo[pos]);
       if(idx!=std::string::npos){typo[pos]=row[idx+1]?row[idx+1]:row[idx-1];break;}
     }
   }
   if(word==typo)continue;
   ++total;
   auto a=e.suggest(typo);
   if(a.empty())continue;
   auto hit=[&](const Candidate& c){return Engine::to_lower_ascii(c.word)==word;};
   one+=hit(a.front()); three+=std::any_of(a.begin(),a.end(),hit);
   if(a.front().auto_apply){
    applied++;correct+=hit(a.front());
    if(!hit(a.front()))std::cout<<"Auto miss "<<typo<<" -> "<<a.front().word<<" expected "<<word<<"\n";
   }
  }
 }
 std::cout<<"Development stress n="<<total<<" top1="<<one<<" top3="<<three<<" precision="<<correct<<"/"<<applied<<" coverage="<<applied<<"/"<<total<<" clean false="<<falsepos<<"/"<<clean<<std::endl;
}
