#pragma once
#include <algorithm>
#include <array>
#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

// The deployed decoder uses a Viterbi beam (one maximum-scoring path per
// spelling/last key), not summed CTC probabilities. Preserve the exact old
// expansion order, float accumulation, pruning, comparator and tie behavior.
// This header changes only representation and the cache/dedup lookup.
namespace constrained_ctc {
struct State {std::string w;float score;int last;};
namespace detail {
struct Word {
    uint64_t a=0,b=0;
    // Each half stores twelve 5-bit letters. The spare high bits carry
    // length, making the key exactly 16 bytes without pointer allocation.
    unsigned length()const{return unsigned((a>>60)|((b>>60)<<4));}
    bool operator==(const Word& x)const{return a==x.a&&b==x.b;}
    // Called only for alphabet indices 1..26 and length()<24.
    Word append(unsigned k)const {
        auto q=*this;const unsigned len=length();
        if(len<12)q.a|=uint64_t(k)<<(5*(11-len));
        else q.b|=uint64_t(k)<<(5*(23-len));
        constexpr uint64_t letters=(uint64_t(1)<<60)-1;
        q.a=(q.a&letters)|(uint64_t((len+1)&15u)<<60);
        q.b=(q.b&letters)|(uint64_t((len+1)>>4)<<60);
        return q;
    }
    void unpack(char* out)const {
        const unsigned len=length();
        for(unsigned i=0;i<len;++i) {
            unsigned k=unsigned(i<12?(a>>(5*(11-i)))&31u:(b>>(5*(23-i)))&31u);
            out[i]=char('a'+k-1);
        }
        out[len]='\0';
    }
    static uint64_t mix(uint64_t x) {
        x^=x>>30;x*=0xbf58476d1ce4e5b9ULL;x^=x>>27;x*=0x94d049bb133111ebULL;return x^(x>>31);
    }
    size_t hash()const{return size_t(mix(a)^mix(b+0x9e3779b97f4a7c15ULL));}
};
struct PackedState {Word w;float score;unsigned last;};
static_assert(sizeof(Word)==16,"packed prefix size");
}

// valid(buf,len) tests exactly the same lexicon/trie prefix as before.
// No state or lookup cache survives a single gesture.
template<class Valid>
std::vector<State> decode(const std::vector<float>& logits,int steps,unsigned width,bool cached,Valid&& valid) {
    if(steps<=0||steps>512||(width!=32&&width!=48)||logits.size()!=size_t(steps)*27)return {};
    using namespace detail;
    std::vector<PackedState> beam{{{},0,0}},next;
    beam.reserve(width);next.reserve(size_t(width)*4);
    // Keep an 8 KiB table of one-based indices. Prefix storage grows only
    // with observed query diversity; the 1536-entry cap matches the old
    // cache. Indices survive vector relocation, so no table rehash is needed.
    std::vector<uint16_t> slots;
    std::vector<Word> prefixes;
    std::vector<uint8_t> status;
    if(cached){slots.resize(4096);prefixes.reserve(128);status.reserve(128);}
    auto permits=[&](const Word& key) {
        size_t slot=0;
        if(cached) {
            slot=key.hash()&4095;
            while(slots[slot]) {
                const size_t id=slots[slot]-1;
                if(prefixes[id]==key)return status[id]!=0;
                slot=(slot+1)&4095;
            }
        }
        char text[25];key.unpack(text);
        const bool ok=valid(text,key.length());
        if(cached&&prefixes.size()<1536) {
            if(prefixes.size()==prefixes.capacity()) {
                const size_t size=std::min<size_t>(1536,prefixes.capacity()*2);
                prefixes.reserve(size);status.reserve(size);
            }
            prefixes.push_back(key);status.push_back(uint8_t(ok));
            slots[slot]=uint16_t(prefixes.size());
        }
        return ok;
    };
    for(int t=0;t<steps;++t) {
        const float* row=logits.data()+27*t;
        const float peak=*std::max_element(row,row+27);
        next.clear();
        // Precompute allowed symbols in the original numerical order.
        std::array<unsigned,27> keys{};unsigned count=0;
        for(unsigned k=0;k<27;++k)if(!k||!(row[k]<peak-6.5f))keys[count++]=k;
        for(const auto& b:beam)for(unsigned j=0;j<count;++j) {
            const unsigned k=keys[j];auto w=b.w;
            if(k&&k!=b.last) {
                if(w.length()>=24)continue;
                w=w.append(k);
                if(!permits(w))continue;
            }
            if(next.size()==next.capacity())
                next.reserve(std::min<size_t>(size_t(width)*27,next.capacity()*2));
            next.push_back({w,b.score+row[k],k});
        }
        std::sort(next.begin(),next.end(),[](const PackedState& a,const PackedState& b){return a.score>b.score;});
        beam.clear();
        // Same first-surviving duplicate as the old linear search, with a
        // small bounded open addressing table of indices into the new beam.
        std::array<uint8_t,128> seen{};
        for(const auto& n:next) {
            size_t slot=(n.w.hash()^size_t(n.last*0x9e3779b9u))&127;
            bool duplicate=false;
            while(seen[slot]) {
                const auto& s=beam[seen[slot]-1];
                if(s.last==n.last&&s.w==n.w){duplicate=true;break;}
                slot=(slot+1)&127;
            }
            if(duplicate)continue;
            beam.push_back(n);seen[slot]=uint8_t(beam.size());
            if(beam.size()==width)break;
        }
    }
    std::vector<State> result;result.reserve(beam.size());
    for(const auto& b:beam){char text[25];b.w.unpack(text);result.push_back({std::string(text,b.w.length()),b.score,int(b.last)});}
    return result;
}
}
