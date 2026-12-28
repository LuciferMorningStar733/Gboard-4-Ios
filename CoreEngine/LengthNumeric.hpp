#pragma once
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <numeric>
#include <stdexcept>
#include <string>
#include <string_view>
#include <vector>
namespace synapse_numeric_research {
using Vec=std::vector<double>;
inline uint32_t get32(const unsigned char*p){return uint32_t(p[0])|(uint32_t(p[1])<<8)|(uint32_t(p[2])<<16)|(uint32_t(p[3])<<24);}
inline uint64_t get64(const unsigned char*p){return uint64_t(get32(p))|(uint64_t(get32(p+4))<<32);}
inline uint32_t code(std::string_view w,unsigned tag=0){uint32_t v=0;for(char x:w){unsigned c=x=='^'?27:x=='$'?28:x-'a'+1;v=(v<<5)|c;}return(tag<<28)|(w.size()<<25)|v;}
inline double avg(const Vec&v){return std::accumulate(v.begin(),v.end(),0.)/v.size();}
inline double mn(const Vec&v){return *std::min_element(v.begin(),v.end());}
inline double mx(const Vec&v){return *std::max_element(v.begin(),v.end());}
inline void add(Vec&v,const Vec&x){v.insert(v.end(),x.begin(),x.end());}
inline Vec delta(const Vec&a,const Vec&b){Vec d(a.size());for(size_t i=0;i<a.size();++i)d[i]=b[i]-a[i];return d;}
}
