#include "../CoreEngine/GlassBoardEngine.hpp"
#include <algorithm>
#include <cassert>
#include <fstream>
#include <iostream>
#include <sstream>
#include <unordered_set>
using namespace std;
using namespace glassboard;
int main(){
 Engine engine;
 assert(engine.load_lexicon_tsv("Shared/lexicon_en_in.tsv"));
 unordered_set<string> known;
 vector<string> corpus;
 ifstream input("Shared/lexicon_en_in.tsv");
 string line,word;
 while(getline(input,line)){
   int freq,proper;
   istringstream row(line);
   if(!(row>>word>>freq>>proper))continue;
   known.insert(Engine::to_lower_ascii(word));
   if(!proper && freq>1500 && word.size()>=7 && word.size()<=14 &&
      word.find_first_not_of("abcdefghijklmnopqrstuvwxyz")==string::npos) corpus.push_back(word);
 }
 int n=0,top=0,three=0,applied=0,right=0;
 string left="qwertyuiopasdfghjklzxcvbnm",rightKey="wertyuioppsdfghjkllxcvbnmm";
 for(auto gold:corpus)for(int trial=0;trial<4;++trial){
   auto typo=gold;
   auto i=1+(gold[0]+trial)%(gold.size()/2-1),j=gold.size()-2;
   if(trial%2==0)swap(typo[i],typo[i+1]);else typo[i]=rightKey[left.find(typo[i])];
   if(typo[i]==gold[i])continue;
   if(trial<2)typo.erase(j,1);
   else {typo[j]=rightKey[left.find(typo[j])];if(typo[j]==gold[j])continue;}
   if(known.count(typo)||Engine::is_protected_token(typo))continue;
   auto choices=engine.suggest(typo);
   auto hit=[&](const Candidate& c){return Engine::to_lower_ascii(c.word)==gold;};
   ++n;three+=any_of(choices.begin(),choices.end(),hit);
   if(!choices.empty()){
     top+=hit(choices.front());
     if(choices.front().auto_apply){++applied;right+=hit(choices.front());}
   }
 }
 cout<<"Synthetic two-error words n="<<n<<" top1="<<top<<" top3="<<three<<" precision="<<right<<"/"<<applied<<" coverage="<<applied<<"/"<<n<<endl;
 assert(n>100 && top*10>=n*9 && applied*10>=n*8 && right*100>=applied*97);
}
