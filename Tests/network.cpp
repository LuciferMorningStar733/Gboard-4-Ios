#include "SwipeNet.hpp"
#include <cassert>
#include <iostream>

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
}
