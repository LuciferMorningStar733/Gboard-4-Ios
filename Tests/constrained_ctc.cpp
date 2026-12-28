#include "ConstrainedCTC.hpp"
#include <cassert>
#include <cmath>
#include <cstring>
#include <iostream>
#include <random>
#include <unordered_map>
#include <unordered_set>

// Exact pre-change Viterbi decoder, retained only for regression.
namespace reference_ctc {
template<class Valid>
std::vector<constrained_ctc::State> decode(const std::vector<float>& logits,int steps,unsigned width,bool cached,Valid&& valid) {
    using State=constrained_ctc::State;
    std::vector<State> beam{{"",0,0}},next;
    std::unordered_map<std::string,bool> prefixes;prefixes.reserve(512);
    for(int t=0;t<steps;++t){
        const auto row=logits.data()+27*t;const float peak=*std::max_element(row,row+27);
        next.clear();
        for(auto& b:beam)for(int k=0;k<27;++k){
            if(k&&row[k]<peak-6.5f)continue;
            auto w=b.w;
            if(k&&k!=b.last){
                if(w.size()>=24)continue;
                w+=char('a'+k-1);
                if(cached){
                    auto f=prefixes.find(w);
                    if(f!=prefixes.end()){if(!f->second)continue;}
                    else{
                        const bool ok=valid(w.data(),w.size());
                        if(prefixes.size()<1536)prefixes.emplace(w,ok);
                        if(!ok)continue;
                    }
                } else if(!valid(w.data(),w.size()))continue;
            }
            next.push_back({w,b.score+row[k],k});
        }
        std::sort(next.begin(),next.end(),[](const State& a,const State& b){return a.score>b.score;});
        beam.clear();
        for(auto& n:next){
            if(std::none_of(beam.begin(),beam.end(),[&](const State& s){return s.last==n.last&&s.w==n.w;}))beam.push_back(n);
            if(beam.size()==width)break;
        }
    }
    return beam;
}
}
struct QueryLog {
    uint64_t hash=1469598103934665603ULL;
    size_t count=0;
    void record(const char* x,size_t n) {
        ++count;
        for(size_t i=0;i<n;++i){hash^=uint8_t(x[i]);hash*=1099511628211ULL;}
        hash^=0xff;hash*=1099511628211ULL;
    }
};
#ifndef SYNAPSE_CTC_REFERENCE_ONLY
int main() {
    using namespace constrained_ctc;
    std::mt19937 rng(17062);
    std::uniform_real_distribution<float> dist(-13.f,0.f);
    std::unordered_set<std::string> prefixes;
    for(std::string literal:{"a","aaa","address","addressed","offenders","finally","fundamental","keyboard","keyboardist","relativeness","zoologically","zzzzzzzzzzzzzzzzzzzzzzzz",
                              "abcdefghijklmnopqrstuvwx","aaaaaaaaaaaabbbbbbbbbbbb"})for(size_t n=1;n<=literal.size();++n)prefixes.insert(literal.substr(0,n));
    size_t traces=0,states=0;unsigned maxlen=0;
    for(unsigned width:{32u,48u})for(bool cached:{false,true})for(unsigned type=0;type<7;++type){
        const int T=type==6?512:96;
        std::vector<float> logits(size_t(T)*27);
        for(int t=0;t<T;++t)for(int k=0;k<27;++k){
            float* row=logits.data()+t*27;
            switch(type){
              case 0:row[k]=dist(rng);break;
              case 1:row[k]=0.f;break; // all ties
              case 2:row[k]=float((t+k)%4)-6.5f;break; // repeated ties
              case 3:row[k]=k==0?0.f:-6.5f;break; // exact cutoff
              case 4:row[k]=k==0?0.f:-6.5001f;break; // blank only
              case 5:row[k]=k==(t%2?0:(t/2)%26+1)?0.f:-20.f;break; // 24-letter cap + repeats
              default:row[k]=k==(t%3?0:t/3%26+1)?0.f:dist(rng);break; // maximum model steps
            }
        }
        for(bool unrestricted:{false,true}) {
            QueryLog oldLog,newLog;
            auto valid=[&](QueryLog& l,const char* s,size_t n){l.record(s,n);return unrestricted||prefixes.count(std::string(s,n))!=0;};
            const auto a=reference_ctc::decode(logits,T,width,cached,[&](const char* s,size_t n){return valid(oldLog,s,n);});
            const auto b=decode(logits,T,width,cached,[&](const char* s,size_t n){return valid(newLog,s,n);});
            assert(a.size()==b.size()&&oldLog.count==newLog.count&&oldLog.hash==newLog.hash);
            for(size_t i=0;i<a.size();++i){
                assert(a[i].w==b[i].w&&a[i].last==b[i].last&&std::memcmp(&a[i].score,&b[i].score,sizeof(float))==0);
                assert(b[i].w.size()<=24);maxlen=std::max(maxlen,unsigned(b[i].w.size()));++states;
            }
            ++traces;
        }
    }
    assert(maxlen==24);
    const auto yes=[](const char*,size_t){return true;};
    assert(decode({},0,32,true,yes).empty());
    assert(decode(std::vector<float>(27),1,0,true,yes).empty());
    assert(decode(std::vector<float>(28),1,32,true,yes).empty());
    assert(decode({},513,48,true,yes).empty());
    std::cout<<"Constrained CTC: "<<traces<<" traces / "<<states<<" exact ranked float states and prefix query order, tie/cutoff/repeated/24-letter and 512-frame bounds\n";
}
#endif
