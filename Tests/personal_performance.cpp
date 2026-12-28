#include "GlassBoardEngine.hpp"
#include <algorithm>
#include <cassert>
#include <cstring>
#include <iostream>
#include <random>
#include <string>
#include <unordered_set>
#include <vector>
namespace glassboard {
struct PersonalPerformanceTests {
    static void budget(Engine& e,const std::string& a,const std::string& b,size_t& n,size_t& exact){
        float full=e.weighted_edit_distance(a,b);
        for(float limit:{.65f,.86f,1.f,1.35f,1.75f}){
            float bounded=e.bounded_candidate_distance(a,b,limit);
            assert((full<=limit)==(bounded<=limit));
            if(full<=limit){assert(!std::memcmp(&full,&bounded,sizeof(float)));++exact;}
            ++n;
        }
    }
    static void index(const Engine& e){
        std::unordered_set<const Engine::CustomEntry*> live;
        for(const auto& node:e.custom_)live.insert(&node);
        assert(live.size()==e.customByInitial_.size());
        unsigned initial=0;
        for(const auto* p:e.customByInitial_){
            assert(live.erase(p)==1); // establish pointer is live before reading
            assert(!p->first.empty());
            auto b=static_cast<unsigned char>(p->first.front());
            assert(b>=initial);
            initial=b;
        }
        assert(live.empty());
    }
};
}
using namespace glassboard;
static std::string key(size_t i){std::string w="zqlearn";w[0]=char('a'+(i/512)%26);for(int j=0;j<5;++j){w+=char('a'+i%26);i/=26;}return w;}
int main(){
    Engine e;assert(e.load_lexicon_tsv("Shared/lexicon_en_in.tsv")&&e.mapped_index());
    std::mt19937 g(67331);size_t n=0,exact=0;
    for(int i=0;i<50000;++i){
        std::string a;int len=1+g()%40;const std::string alphabet=i%3==0?"as":i%3==1?"qwertasdfgzxcvb":"abcdefghijklmnopqrstuvwxyz";
        for(int k=0;k<len;++k)a+=alphabet[g()%alphabet.size()];
        auto b=a;int edits=g()%5;
        for(int j=0;j<edits;++j){
            if(b.empty()){b+="a";continue;}size_t k=g()%b.size();
            switch(g()%5){case 0:b.erase(k,1);break;case 1:b.insert(k,1,b[k]);break;case 2:b.insert(k,1,alphabet[g()%alphabet.size()]);break;case 3:b[k]=alphabet[g()%alphabet.size()];break;case 4:if(k+1<b.size())std::swap(b[k],b[k+1]);break;}
        }
        PersonalPerformanceTests::budget(e,a,b,n,exact);
    }
    for(int x=0;x<256;++x)for(int y=0;y<256;++y){
        std::string a,b;for(int j=0;j<8;++j){a+=(x>>j)&1?'a':'s';b+=(y>>j)&1?'a':'s';}
        PersonalPerformanceTests::budget(e,a,b,n,exact);
    }
    std::vector<std::string> live;
    for(size_t i=0;i<512;++i){auto w=key(i);live.push_back(w);e.set_personal_word_state(w,i%7==0,4);}
    PersonalPerformanceTests::index(e);
    for(size_t i=0;i<20000;++i){
        auto k=i%live.size();e.remove_personal_word(live[k]);live[k]=key(i+512);e.set_personal_word_state(live[k],i%7==0,6);
        if(i%4==0)e.set_personal_word_state(live[k],i%7==0,7);
        if(i%100==0){
            PersonalPerformanceTests::index(e);
            auto r=e.suggest(live[k],"the",3);assert(!r.empty()&&r[0].word==live[k]&&!r[0].auto_apply);
        }
    }
    e.add_personal_word("Zaphyron",true);e.record_acceptance("zaphyron");e.add_personal_word("Éclair",true);e.add_personal_word("9space",true);
    PersonalPerformanceTests::index(e);e.remove_personal_word("zaphyron");PersonalPerformanceTests::index(e);
    e.clear_personal_words();PersonalPerformanceTests::index(e);
    std::cout<<"Budget comparisons "<<n<<" exact in-budget float scores "<<exact<<"; no mismatch; 512-live-key initial index 20,000 churn and clear passed\n";
}
