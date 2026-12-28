#include "GlassBoardEngine.hpp"
#include "GlassBoardBridge.h"
#include <cassert>
#include <cstring>
#include <iostream>
#include <map>
#include <string>
#include <vector>
using glassboard::Engine;
using glassboard::Candidate;

static void exact(const std::vector<Candidate>& a,const std::vector<Candidate>& b) {
    assert(a.size()==b.size());
    for(size_t i=0;i<a.size();++i){
        assert(a[i].word==b[i].word && a[i].auto_apply==b[i].auto_apply);
        assert(std::memcmp(&a[i].score,&b[i].score,sizeof(float))==0);
    }
}
static bool has(const std::vector<Candidate>& c,const std::string& word){
    for(const auto& x:c)if(x.word==word)return true;
    return false;
}
static void compare(Engine& a,Engine& b,const std::string& raw,unsigned& count){
    for(const std::string context:{"","it","the"})for(size_t width:{3,8}) {
        exact(a.suggest(raw,context,width),b.suggest(raw,context,width));++count;
        exact(a.boundary_candidate(raw,context,{}),b.boundary_candidate(raw,context,{}));++count;
    }
}
int main(){
    Engine live,restored;
    for(auto* e:{&live,&restored})assert(e->load_lexicon_tsv("Shared/lexicon_en_in.tsv",false));
    std::map<std::string,std::string> persisted;
    unsigned checks=0,oldMismatch=0;
    const std::vector<std::string> rawWords={"sta","app","st","appl","he","con"};
    for(const auto& raw:rawWords){
        auto initial=live.suggest(raw,"",8);assert(initial.size()>=3);
        auto old=initial[1].word,now=initial[2].word;
        // The old implementation accumulated superseded choices until
        // restart. Demonstrate the mismatch for every fixed fixture.
        live.record_rejection(raw,old);live.record_rejection(raw,now);
        restored.record_rejection(raw,now);
        assert(!has(live.suggest(raw,"",8),old));
        assert(has(restored.suggest(raw,"",8),old));++oldMismatch;
        live.replace_rejections(raw,{now});
        compare(live,restored,raw,checks);
        // Different exact-case keys persist simultaneously. Retain both;
        // replacing one entry must retire only its old target.
        std::string upper=raw;upper[0]=char(upper[0]-'a'+'A');
        live.replace_rejections(raw,{old,now});
        restored.record_rejection(upper,old);
        compare(live,restored,raw,checks);
        compare(live,restored,upper,checks);
        live.replace_rejections(upper,{old});
        restored.clear_personal_words();
        for(const auto& kv:persisted)restored.record_rejection(kv.first,kv.second);
        restored.record_rejection(upper,old);
        compare(live,restored,raw,checks);
        // Explicit desired state can change even with learning disabled.
        live.set_flags(true,true,false);
        live.replace_rejections(raw,{});
        live.set_flags(true,true,true);
        restored.clear_personal_words();
        for(const auto& kv:persisted)restored.record_rejection(kv.first,kv.second);
        compare(live,restored,raw,checks);
        persisted[raw]=now;
        live.replace_rejections(raw,{now});restored.record_rejection(raw,now);
    }
    // Contraction protection must remain when any case variant survives.
    live.replace_rejections("HASNT",{"hasn't"});restored.record_rejection("Hasnt","hasn't");
    compare(live,restored,"hasnt",checks);
    assert(live.boundary_candidate("hasnt","it",{}).empty());
    live.replace_rejections("hasnt",{});restored.clear_personal_words();
    for(const auto& kv:persisted)restored.record_rejection(kv.first,kv.second);
    compare(live,restored,"hasnt",checks);
    assert(!live.boundary_candidate("hasnt","it",{}).empty());
    // A full-size folded group: keep 512 distinct corrections without
    // multiplying keys; exact replacements/clears remain equivalent.
    std::vector<std::string> group;
    for(unsigned i=0;i<512;++i)group.push_back("stafake"+std::to_string(i));
    live.replace_rejections("sta",group);
    restored.clear_personal_words();
    for(const auto& kv:persisted)if(kv.first!="sta")restored.record_rejection(kv.first,kv.second);
    for(const auto& v:group)restored.record_rejection("STA",v);
    compare(live,restored,"sta",checks);
    for(unsigned i=0;i<2000;++i) {
        std::vector<std::string> values=i%3==0?std::vector<std::string>{}:i%3==1?std::vector<std::string>{"stan","stay"}:std::vector<std::string>{"start"};
        live.replace_rejections("sta",values);
        restored.clear_personal_words();
        for(const auto& kv:persisted)if(kv.first!="sta")restored.record_rejection(kv.first,kv.second);
        for(const auto& v:values)restored.record_rejection("STA",v);
        exact(live.suggest("sta","",8),restored.suggest("sta","",8));++checks;
        exact(live.suggest("con","",8),restored.suggest("con","",8));++checks;
    }
    auto* handle=gb_engine_create("Shared/lexicon_en_in.tsv");assert(handle);
    const char data[]="stan\0stay";GBCandidate before[8]{},after[8]{};
    gb_engine_replace_rejections(handle,"Sta",data,sizeof(data));
    auto n=gb_engine_suggest(handle,"sta","",before,8);assert(n>2);
    for(size_t i=0;i<n;++i)assert(std::string(before[i].word)!="stan"&&std::string(before[i].word)!="stay");
    const char badUTF8[]={'\xc0','\xaf',0};
    const char noNul[]={'s','t','a','y'};
    const std::string tooMany(513,'\0');
    const std::string tooLong=std::string(4097,'a')+'\0';
    for(const auto& malformed:std::vector<std::pair<const char*,size_t>>{
        {badUTF8,sizeof(badUTF8)},{noNul,sizeof(noNul)},
        {nullptr,1},{tooMany.data(),tooMany.size()},{tooLong.data(),tooLong.size()}}){
        gb_engine_replace_rejections(handle,"sta",malformed.first,malformed.second);
        auto m=gb_engine_suggest(handle,"sta","",after,8);
        assert(m==n&&std::memcmp(before,after,n*sizeof(GBCandidate))==0);
    }
    gb_engine_replace_rejections(handle,"sta",nullptr,0);
    auto m=gb_engine_suggest(handle,"sta","",after,8);assert(m>2);
    bool restoredStan=false;for(size_t i=0;i<m;++i)restoredStan|=std::string(after[i].word)=="stan";
    assert(restoredStan);gb_engine_destroy(handle);
    std::cout<<"Rejection state: "<<oldMismatch<<" previous live/reload mismatches demonstrated; "
             <<checks<<" exact ranking/boundary comparisons, 512-group/2000 mutations and 5 invalid packed inputs passed.\n";
}
