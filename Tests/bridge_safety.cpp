#include "GlassBoardBridge.h"
#include <cassert>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <iostream>
#include <new>
#include <string>
#include <vector>

// Thread-local, one-shot injectable allocation failure. Outside the explicit
// scope allocation behaviour is unchanged. Never leave failure armed in
// assertions/logging; this is a reliability test, not physical RSS evidence.
static thread_local long fail_after=-1;
static thread_local bool failed=false;
static void* allocate(size_t n){
    if(fail_after>=0 && fail_after--==0){failed=true;fail_after=-1;throw std::bad_alloc();}
    if(auto p=std::malloc(n?n:1))return p;
    throw std::bad_alloc();
}
void* operator new(size_t n){return allocate(n);}
void* operator new[](size_t n){return allocate(n);}
void operator delete(void* p) noexcept {std::free(p);}
void operator delete[](void* p) noexcept {std::free(p);}
void operator delete(void* p,size_t) noexcept {std::free(p);}
void operator delete[](void* p,size_t) noexcept {std::free(p);}
static void arm(long n){failed=false;fail_after=n;}
static bool disarm(){fail_after=-1;return failed;}

int main(){
    auto* h=gb_engine_create("Shared/lexicon_en_in.tsv");assert(h);
    GBCandidate rows[3]{};
    const auto baseline=gb_engine_suggest(h,"teh","on",rows,3);
    assert(baseline && std::string(rows[0].word)=="the" && rows[0].auto_apply);
    const std::string boundary63=std::string(61,'a')+u8"é";
    assert(gb_engine_suggest(h,boundary63.c_str(),"",rows,3)==1);
    assert(std::string(rows[0].word)==boundary63&&!rows[0].auto_apply);
    std::string longUnicode;for(int i=0;i<20;++i)longUnicode+=u8"漢";
    longUnicode+=u8"éé";assert(longUnicode.size()==64);
    std::string longRaw;for(int i=0;i<22;++i)longRaw+=u8"漢";
    const std::vector<std::string> bad={longUnicode,longRaw,std::string(64,'a'),std::string(4097,'a'),
        std::string("\xc0\xaf",2),std::string("\xed\xa0\x80",3),std::string("\xf4\x90\x80\x80",4),std::string("\xe2\x82",2)};
    for(const auto& w:bad){
        std::memset(rows,0x5a,sizeof(rows));
        unsigned char prior[sizeof(rows)];std::memcpy(prior,rows,sizeof(rows));
        assert(gb_engine_suggest(h,w.c_str(),"",rows,3)==0);
        assert(std::memcmp(prior,rows,sizeof(rows))==0);
        assert(gb_engine_boundary_candidate(h,w.c_str(),"",nullptr,0,rows)==0);
    }
    assert(gb_engine_suggest(h,"teh","on",rows,65)==0);
    assert(gb_engine_suggest(h,"teh","on",rows,3)==baseline);
    assert(std::string(rows[0].word)=="the"&&rows[0].auto_apply);
    gb_engine_destroy(h);

    // Creation and every operation actually encountering bad_alloc must
    // return through the C ABI, never terminate, and failed mutable instances
    // must never resume ranking on a potentially half-written profile.
    arm(0);auto* missing=gb_engine_create(nullptr);assert(disarm()&&!missing);
    const std::string unique="auserdefinedwordwithoutambiguity";
    unsigned hits=0;
    for(long cut=0;cut<10;++cut){
        auto* e=gb_engine_create(nullptr);assert(e);
        arm(cut);gb_engine_add_personal_word(e,unique.c_str(),true);
        if(disarm()){
            ++hits;
            assert(gb_engine_suggest(e,"the","",rows,3)==0);
            gb_engine_clear_personal_words(e);
            gb_engine_set_flags(e,true,true,true);
            assert(gb_engine_suggest(e,"the","",rows,3)==0);
        }
        gb_engine_destroy(e);
    }
    assert(hits>=3);
    unsigned stateHits=0;
    for(long cut=0;cut<14;++cut){
        auto* e=gb_engine_create(nullptr);assert(e);
        arm(cut);gb_engine_set_personal_word_state(e,unique.c_str(),true,7);
        if(disarm()){
            ++stateHits;
            assert(gb_engine_suggest(e,"the","",rows,3)==0);
            gb_engine_clear_personal_words(e);
            gb_engine_set_flags(e,true,true,true);
            assert(gb_engine_suggest(e,"the","",rows,3)==0);
        }
        gb_engine_destroy(e);
    }
    assert(stateHits>=3);
    unsigned rejectionHits=0;
    for(long cut=0;cut<18;++cut){
        auto* h=gb_engine_create(nullptr);assert(h);
        gb_engine_record_rejection(h,"test","old");
        const char replacements[]="newcorrectionwithoutshortstring\0anotherreplacementwithoutshortstring";
        arm(cut);
        gb_engine_replace_rejections(h,unique.c_str(),replacements,sizeof(replacements));
        if(disarm()){
            ++rejectionHits;
            assert(gb_engine_suggest(h,"the","",rows,3)==0);
            gb_engine_replace_rejections(h,"test",nullptr,0);
            gb_engine_set_flags(h,true,true,true);
            assert(gb_engine_suggest(h,"the","",rows,3)==0);
        }
        gb_engine_destroy(h);
    }
    assert(rejectionHits>=3);

    auto* e=gb_engine_create(nullptr);assert(e);
    GBPoint taps[3]{{.1f,.2f},{.2f,.3f},{.3f,.4f}};
    arm(0);const auto n=gb_engine_suggest_taps(e,"teh","on",taps,3,rows,3);
    assert(disarm()&&n==0&&gb_engine_suggest(e,"the","",rows,3)==0);
    gb_engine_destroy(e);
    e=gb_engine_create(nullptr);assert(e);
    arm(0);const auto swipe=gb_engine_decode_swipe(e,taps,3,200,"",rows,3);
    assert(disarm()&&swipe==0&&gb_last_route()==0&&gb_engine_suggest(e,"the","",rows,3)==0);
    gb_engine_destroy(e);
    arm(0);bool protect=gb_engine_is_protected_token(unique.c_str());assert(disarm()&&protect);
    arm(0);bool attested=gb_engine_is_attested_literal(unique.c_str());assert(disarm()&&attested);
    std::cout<<"Bridge bounds: 8 invalid/overlong strings, exact 63-byte UTF-8, width cap; "<<hits<<" original + "<<stateHits<<" persisted-state + "<<rejectionHits<<" rejection-state"
             <<" partial-or-early mutator allocation failures; create/read/swipe/protection failures contained.\n";
}
