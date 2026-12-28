#include "GlassBoardEngine.hpp"
#include <iostream>
#include <vector>
#include <string>
#include <cstring>
#include <cassert>
#include <algorithm>
using namespace glassboard;
static bool same(const std::vector<Candidate>&a,const std::vector<Candidate>&b){
 if(a.size()!=b.size())return false;
 for(size_t i=0;i<a.size();++i)
  if(a[i].word!=b[i].word||a[i].auto_apply!=b[i].auto_apply||
     std::memcmp(&a[i].score,&b[i].score,sizeof(float)))return false;
 return true;
}
static std::vector<std::string> rawForms(const std::string&w){
 std::vector<std::string> out;
 for(size_t n=2;n<w.size();++n)out.push_back(w.substr(0,n));
 for(size_t i=0;i<w.size();++i){
  auto q=w;q.erase(i,1);out.push_back(q);
  q=w;q.insert(q.begin()+i,w[i]);out.push_back(q);
  q=w;q[i]=(q[i]=='a'?'s':'a');out.push_back(q);
  if(i+1<w.size()){q=w;std::swap(q[i],q[i+1]);out.push_back(q);}
 }
 std::sort(out.begin(),out.end());out.erase(std::unique(out.begin(),out.end()),out.end());return out;
}
int main(){
 Engine e;assert(e.load_lexicon_tsv("Shared/lexicon_en_in.tsv")&&e.mapped_index());
 e.set_flags(true,true,true);
 size_t n=0,delta=0,totalLearned=0;
 for(const std::string w:{"meeting","station","tomorrow","receive","keyboard","separate","message","address","beautiful","friend","because","colour","important","really","working","probably","wonderful","almost","finally","major","system","developer","example","temporary"}){
  std::vector<std::string> raws=rawForms(w);
  std::vector<std::vector<Candidate>> old;
  for(const auto& q:raws)for(const auto* ctx:{"","the","we need"})old.push_back(e.suggest(q,ctx,3));
  e.add_personal_word(w,false);for(int i=0;i<8;i++)e.record_acceptance(w);totalLearned++;
  e.remove_personal_word(w);
  size_t j=0;
  for(const auto& q:raws)for(const auto* ctx:{"","the","we need"}){
   auto v=e.suggest(q,ctx,3);delta+=!same(old[j++],v);n++;
  }
 }
 std::cout<<"after forgotten personal acceptance exact replay "<<n-delta<<"/"<<n<<" changed "<<delta<<" words "<<totalLearned<<"\n";
 // A separately explicit rejection is not the personal frequency counter.
 auto initial=e.suggest("teh","on",3);assert(!initial.empty()&&initial[0].auto_apply);
 e.add_personal_word("teh",false);e.record_acceptance("teh");
 e.record_rejection("teh","the");e.remove_personal_word("teh");
 assert(!e.suggest("teh","on",3)[0].auto_apply);
 // Restore seed semantics after an explicit learned spelling is removed.
 e.add_seed_word("tomorrow",true);auto seed=e.suggest("tomorro","is required",3);
 e.add_personal_word("tomorrow",false);for(int i=0;i<8;i++)e.record_acceptance("tomorrow");
 e.remove_personal_word("tomorrow");e.add_seed_word("tomorrow",true);
 bool seedExact=same(seed,e.suggest("tomorro","is required",3));
 std::cout<<"explicit rejection retained; ordinary seed restoration exact "<<seedExact<<"\n";
 assert(!delta&&seedExact);
 // Accepting an OOV pin must not revoke the explicit pin or its casing.
 Engine restored;assert(restored.load_lexicon_tsv("Shared/lexicon_en_in.tsv")&&restored.mapped_index());
 restored.set_flags(true,true,true);
 e.add_personal_word("Zaphyron",true);
 restored.set_personal_word_state("Zaphyron",true,7);
 for(int i=0;i<10000;++i)e.record_acceptance("zaphyron");
 size_t pinComparisons=0;
 for(const auto& q:rawForms("zaphyron"))for(const auto* ctx:{"","the","we need"}){
  assert(same(e.suggest(q,ctx,3),restored.suggest(q,ctx,3)));pinComparisons++;
 }
 e.remove_personal_word("Zaphyron");restored.remove_personal_word("Zaphyron");
 // Direct updates and restoring the same persisted frequency are equivalent,
 // including lowering a previous state instead of adding process-local boosts.
 e.set_personal_word_state("receive",false,1000000);
 e.set_personal_word_state("receive",false,3);
 restored.set_personal_word_state("receive",false,3);
 for(const auto& q:rawForms("receive"))for(const auto* ctx:{"","the","we need"})
  assert(same(e.suggest(q,ctx,3),restored.suggest(q,ctx,3)));
 std::cout<<"OOV pin/case and saturated acceptance exact "<<pinComparisons<<" comparisons; persisted state replaces prior boost\n";
}
