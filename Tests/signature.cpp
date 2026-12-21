#include "GlassBoardEngine.hpp"
#include <iostream>
#include <sstream>
#include <cmath>
#include <cassert>
using namespace glassboard;
int main(){
    Engine e;
    assert(e.load_lexicon_tsv("Shared/lexicon_en_in.tsv"));
    auto key=[](char c){
        std::string rows[]={"qwertyuiop","asdfghjkl","zxcvbnm"};
        for(int i=0;i<3;++i)if(auto j=rows[i].find(c);j!=std::string::npos)
            return Point2D{.058f+(j+(i==0?0:i==1?.5f:1.5f))*.0982f,.409f+i*.162f};
        return Point2D{};
    };
    for(auto sentence:{"that major breakthrough finally","repeat offenders are","this whole sentence","the most common","my screen","apps vaise wapas chalta","waise"}){
        std::istringstream stream(sentence);std::string w,prev,prev2;
        while(stream>>w){
            std::vector<Point2D> pts;std::vector<double> times;
            for(int i=0;i<19;++i){
                double t=i*(w.size()-1.)/18.;auto j=size_t(t);
                auto a=key(w[j]),b=key(w[std::min(j+1,w.size()-1)]);
                float f=t-j;
                pts.push_back({a.x+f*(b.x-a.x),a.y+f*(b.y-a.y)});
                times.push_back(300*pow(i/18.,1.08));
            }
            auto choices=e.decode_swipe(pts,300,prev2.empty()?prev:prev2+" "+prev,3,times.data(),.62f);
            std::cout<<w<<" ->";
            for(auto& c:choices)std::cout<<" "<<c.word;
            std::cout<<std::endl;
            assert(!choices.empty() && choices.front().word==w);
            prev2=prev;prev=w;
        }
    }
}
