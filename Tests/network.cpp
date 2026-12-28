#include "SwipeNet.hpp"
#include <cassert>
#include <iostream>
#include <limits>
#include <cstring>
#include <cstdlib>

int main() {
    using namespace swipekb;
    const auto path="Shared/swipe-model.bin";
    std::ifstream f(path,std::ios::binary);
    std::vector<uint8_t> data((std::istreambuf_iterator<char>(f)),{});
    SwipeNet file,reference;
    assert(file.load(path) && reference.loadBytes(data));
    assert(file.parameterCount()==reference.parameterCount());
    SwipeLayout layout;
    for(int i=0;i<26;++i)layout.alphabet[i]={.05f+.1f*(i%10),.16667f+(i/10)/3.f,.05f,1.f/6};
    float error=0;
    for(int n:{7,14,23,46}){
        std::vector<SwipePoint> trace;
        for(int i=0;i<n;++i)trace.push_back({float(i)/n,.5f+.3f*std::sin(i*.6f),i*16.67});
        SwipeInput input;assert(file.buildInput(trace,layout,.3f,input));
        std::vector<float> a,b;
        assert(file.forward(input,a)&&reference.forward(input,b)&&a.size()==b.size());
        for(size_t i=0;i<a.size();++i){
            assert(std::isfinite(a[i])&&std::isfinite(b[i]));
            error=std::max(error,std::abs(a[i]-b[i]));
        }
    }
    std::cout<<"Mapped / reference maximum log-probability difference "<<error<<std::endl;
    assert(error<.002f);
    // Reject malformed direct inputs before consuming vector data.
    std::vector<SwipePoint> valid{{.1f,.2f,0},{.3f,.4f,50},{.6f,.7f,100}};
    SwipeInput input;assert(file.buildInput(valid,layout,.3f,input));
    std::vector<float> output;
    auto malformed=input;malformed.feats.pop_back();
    assert(!file.forward(malformed,output)&&output.empty());
    malformed=input;malformed.pos[0]=std::numeric_limits<float>::quiet_NaN();
    assert(!file.forward(malformed,output)&&output.empty());
    malformed=input;malformed.keys.pop_back();
    assert(!file.forward(malformed,output)&&output.empty());
    malformed=input;malformed.keyCount=1000000;
    assert(!file.forward(malformed,output)&&output.empty());
    malformed=input;malformed.feats[0]=std::numeric_limits<float>::infinity();
    assert(!file.forward(malformed,output)&&output.empty());
    malformed=input;malformed.feats[0]=1.e30f;
    assert(!file.forward(malformed,output)&&output.empty());
    auto badTrace=valid;badTrace[1].x=std::numeric_limits<float>::quiet_NaN();
    assert(!file.buildInput(badTrace,layout,.3f,malformed));
    badTrace=valid;badTrace[1].t=-1;
    assert(!file.buildInput(badTrace,layout,.3f,malformed));
    assert(!file.buildInput(valid,layout,0.f,malformed));
    auto badLayout=layout;badLayout.alphabet[0].hw=0.f;
    assert(!file.buildInput(valid,badLayout,.3f,malformed));
    // Source file format: magic/10 uint32, channel widths, conv weights
    // then mapped GRU matrices. Check copied and mapped corrupted tensors.
    const auto u32=[&](size_t at){uint32_t v;std::memcpy(&v,data.data()+at,4);return v;};
    assert(u32(8)==0); // the shipped model is float32
    size_t pos=44+4*u32(24);uint32_t ch=u32(16);
    for(uint32_t i=0;i<u32(24);++i){
        uint32_t co=u32(44+4*i);pos+=4*(size_t(co)*ch*u32(28)+co);ch=co;
    }
    assert(pos+4<data.size());
    auto bad=data;
    const float nan=std::numeric_limits<float>::quiet_NaN();
    std::memcpy(bad.data()+44+4*u32(24),&nan,4);
    SwipeNet copiedBad;assert(!copiedBad.loadBytes(bad)&&!copiedBad.ready());
    bad=data;std::memcpy(bad.data()+pos,&nan,4);
    assert(!copiedBad.loadBytes(bad));
    char tmp[]="/tmp/synapse-net-invalid-XXXXXX";
    const int fd=mkstemp(tmp);assert(fd>=0);close(fd);
    {std::ofstream dst(tmp,std::ios::binary|std::ios::trunc);dst.write(reinterpret_cast<const char*>(bad.data()),bad.size());assert(dst.good());}
    SwipeNet mappedBad;bool accepted=mappedBad.load(tmp);unlink(tmp);
    assert(!accepted&&!mappedBad.ready());
    std::cout<<"Malformed model and input bounds passed; valid network unchanged."<<std::endl;
}
