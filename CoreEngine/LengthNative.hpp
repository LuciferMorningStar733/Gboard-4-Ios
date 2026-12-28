#pragma once
#include "LengthNumeric.hpp"
#include "LengthParams.hpp"
#include <array>
#include <sstream>
#include <cstring>
#include <cmath>
#include <string>
#include <string_view>
#include <vector>
#include <unordered_map>
namespace length_research {
using synapse_numeric_research::Vec;using synapse_numeric_research::add;using synapse_numeric_research::avg;using synapse_numeric_research::mn;using synapse_numeric_research::mx;using synapse_numeric_research::delta;using synapse_numeric_research::get32;using synapse_numeric_research::get64;using synapse_numeric_research::code;
inline bool lowerword(std::string_view w){return !w.empty()&&std::all_of(w.begin(),w.end(),[](char c){return c>='a'&&c<='z';});}
struct Table{const unsigned char*p=nullptr;size_t n=0;const unsigned char* lookup(uint32_t k)const{size_t lo=0,hi=n;while(lo<hi){auto m=lo+(hi-lo)/2;if(get32(p+20*m)<k)lo=m+1;else hi=m;}return lo<n&&get32(p+20*lo)==k?p+20*lo:nullptr;}};
struct Language {
 std::array<Table,2> t;
 Language(const unsigned char*b,size_t size){
  if(size<80||memcmp(b,"SYNLANG1",8)||get32(b+8)!=1||get32(b+12)!=2)throw std::runtime_error("language header");
  size_t end=80;
  for(unsigned i=0;i<2;++i){auto p=b+16+32*i;uint64_t off=get64(p+16);unsigned n=get32(p+24),stride=get32(p+28);if(strncmp(reinterpret_cast<const char*>(p),i?"ctx":"grams",16)||off!=end||stride!=20||off>size||n>(size-off)/stride)throw std::runtime_error("language section");t[i]={b+off,n};end=off+size_t(n)*stride;}
  if(end!=size)throw std::runtime_error("language extra data");
 }
 Vec word(std::string w)const{
  for(auto&c:w)if(c>='A'&&c<='Z')c+=32;
  if(!lowerword(w))return Vec(16);
  std::string text="^^^"+w+"$";auto s=std::string_view(text);std::array<Vec,4> values;
  constexpr double smoothing[]{10.,12.,20.,28.};
  for(size_t i=3;i<s.size();++i){std::array<double,4> q{1./27,1./27,1./27,1./27};for(unsigned j=1;j<=4;++j){auto g=s.substr(i-j+1,j);auto a=t[0].lookup(code(g));auto b=t[1].lookup(code(g.substr(0,j-1)));for(unsigned k=0;k<4;++k){double n=a?get32(a+4+4*k):0.,d=b?get32(b+4+4*k):0.;q[k]=(n+smoothing[j-1]*q[k])/(d+smoothing[j-1]);}}for(unsigned k=0;k<4;++k)values[k].push_back(std::log(std::max(q[k],1e-12)));}
  Vec out;for(auto&v:values){Vec sorted=v;std::sort(sorted.begin(),sorted.end());double pos=.25*(v.size()-1);size_t i=size_t(pos);double q=sorted[i]+(pos-i)*(sorted[std::min(i+1,v.size()-1)]-sorted[i]);double inner=v.size()>2?std::accumulate(v.begin()+1,v.end()-1,0.)/(v.size()-2):avg(v);out.insert(out.end(),{avg(v),mn(v),q,inner});}return out;
 }
 Vec context(std::string c)const{
  std::istringstream in(c);std::vector<std::string>w;std::string s;while(in>>s)w.push_back(s);Vec a(4);unsigned n=0;for(size_t i=w.size()>2?w.size()-2:0;i<w.size();++i){auto x=w[i];for(char&ch:x)if(ch>='A'&&ch<='Z')ch+=32;if(!lowerword(x))continue;auto q=word(x);for(unsigned k=0;k<4;++k)a[k]+=q[4*k];++n;}
  if(!n)return Vec(4,.25);for(auto&q:a)q/=n;double hi=mx(a),sum=0;for(auto&q:a){q=std::exp(std::clamp((q-hi)*.75,-8.,8.));sum+=q;}for(auto&q:a)q/=sum;return a;
 }
 Vec pair(const Vec&a,const Vec&b,const Vec&p)const{Vec v=a;add(v,b);add(v,delta(a,b));add(v,p);double ap=0,bp=0,ma=-1e99,mb=-1e99;for(unsigned i=0;i<4;++i){ap+=a[4*i]*p[i];bp+=b[4*i]*p[i];ma=std::max(ma,a[4*i]);mb=std::max(mb,b[4*i]);}v.insert(v.end(),{ap,bp,bp-ap,ma,mb,mb-ma});return v;}
};
inline unsigned cc(char x){return x=='^'?27:x=='$'?28:unsigned(x-'a'+1);}
inline uint32_t key(std::initializer_list<unsigned> x){uint32_t v=0;for(auto q:x)v=(v<<6)|q;return(uint32_t(x.size())<<24)|v;}
template<size_t N> double count(const Count(&v)[N],uint32_t k){auto it=std::lower_bound(v,v+N,k,[](const Count&a,uint32_t b){return a.key<b;});return it!=v+N&&it->key==k?it->value:0.;}
inline Vec channel(std::string_view r,std::string_view w){
 std::string_view a,b;unsigned typ;if(w.size()==r.size()+1){a=w;b=r;typ=31;}else if(r.size()==w.size()+1){a=r;b=w;typ=32;}else return Vec(12);
 Vec out(12);unsigned n=0;
 for(size_t i=0;i<a.size();++i){if(a.substr(0,i)!=b.substr(0,i)||a.substr(i+1)!=b.substr(i))continue;char ch=a[i],l=i?a[i-1]:'^',rr=i+1<a.size()?a[i+1]:'$';unsigned rep=ch==l||ch==rr,edge=i==0||i+1==a.size();double es=count(event,key({typ,cc(ch)})),el=count(event,key({typ,cc(ch),cc(l),cc(rr)}));Vec f{double(typ==31),double(typ==32),double(i)/std::max<size_t>(1,a.size()-1),double(rep),double(edge),std::log1p(es),std::log1p(el),std::log((es+1)/(count(exposure,key({cc(ch)}))+20)),std::log((el+1)/(count(exposure,key({cc(ch),cc(l),cc(rr)}))+20)),std::log1p(count(event,key({typ,29+rep}))),std::log1p(count(event,key({typ,29+edge}))),std::log1p(count(event,key({typ,cc(l),cc(rr)})))};for(size_t j=0;j<12;++j)out[j]+=f[j];++n;}
 if(n)for(auto&v:out)v/=n;return out;
}
struct Candidate{std::string word;Vec f;};
struct Group{std::vector<std::string> words;std::vector<Vec>X;};
inline Group features(const Language&L,std::string_view raw,std::string ctx,bool spatial,const std::vector<Candidate>&rr){
 Group g;if(!lowerword(raw)||raw.size()<3||raw.size()>12||rr.empty())return g;
 Vec common{double(spatial),double(raw.size()),double(rr.size()),0,0,-1e99,-1e99,0.,1e99,-1e99};
 for(auto&x:rr){if(!lowerword(x.word)||std::abs(int(x.word.size())-int(raw.size()))!=1||x.f.size()!=26||std::any_of(x.f.begin(),x.f.end(),[](double z){return !std::isfinite(z);}))return {};const auto&f=x.f;common[3]+=f[0]==1;common[4]+=f[0]==2;common[5]=std::max(common[5],f[4]);common[6]=std::max(common[6],f[5]);common[7]+=f[5];common[8]=std::min(common[8],f[7]);common[9]=std::max(common[9],f[8]);}common[7]/=rr.size();
 auto A=L.word(std::string(raw)),P=L.context(std::move(ctx));
 for(auto&x:rr){Vec v{0.};auto f=x.f;if(!spatial)for(unsigned i:{10,11,12,24})f[i]=0.;for(auto&z:f)z=std::clamp(z,-30.,30.);add(v,f);auto B=L.word(x.word);add(v,L.pair(A,B,P));add(v,channel(raw,x.word));add(v,common);g.words.push_back(x.word);g.X.push_back(std::move(v));}
 Vec v{1.};add(v,Vec(26));add(v,L.pair(A,A,P));add(v,Vec(12));add(v,common);g.words.push_back(std::string(raw));g.X.push_back(std::move(v));return g;
}
inline Vec probabilities(const Group&g){
 Vec z;constexpr unsigned dim=sizeof(mean)/sizeof(double);static_assert(dim==107);
 for(auto&x:g.X){if(x.size()!=dim)throw std::runtime_error("length feature dimension");std::array<double,dim> q;for(unsigned i=0;i<dim;++i)q[i]=std::clamp((x[i]-mean[i])/sd[i],-8.,8.);double p=0.;for(unsigned h=0;h<hidden;++h){double a=0;for(unsigned j=0;j<dim;++j)a+=q[j]*theta[j*hidden+h];a+=theta[dim*hidden+h];p+=std::tanh(a)*theta[dim*hidden+hidden+h];}z.push_back(p);}
 if(z.empty())return z;double high=mx(z),sum=0;for(auto&v:z){v=std::exp(v-high);sum+=v;}for(auto&v:z)v/=sum;return z;
}
inline std::string decide(const Group&g,const Vec&p,bool spatial){if(p.empty()||p.size()!=g.words.size())return {};size_t j=std::max_element(p.begin(),p.end())-p.begin();if(j+1==p.size())return {};double sec=0;for(size_t k=0;k<p.size();++k)if(k!=j)sec=std::max(sec,p[k]);return p[j]>=(spatial?spatialCut:textCut)&&p[j]-sec>=(spatial?spatialGap:textGap)?g.words[j]:std::string{};}
}
