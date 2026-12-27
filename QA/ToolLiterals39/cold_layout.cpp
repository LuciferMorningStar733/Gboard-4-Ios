#include "GlassBoardEngine.hpp"
#include <iostream>
using namespace glassboard;using namespace std;
int main(){Engine e;e.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false);array<Point2D,26> centers{};
centers['q'-'a']={0.05760000f,0.40900000f};
centers['w'-'a']={0.15600000f,0.40900000f};
centers['e'-'a']={0.25430000f,0.40900000f};
centers['r'-'a']={0.35260000f,0.40900000f};
centers['t'-'a']={0.45090000f,0.40900000f};
centers['y'-'a']={0.54910000f,0.40900000f};
centers['u'-'a']={0.64740000f,0.40900000f};
centers['i'-'a']={0.74570000f,0.40900000f};
centers['o'-'a']={0.84400000f,0.40900000f};
centers['p'-'a']={0.94240000f,0.40900000f};
centers['a'-'a']={0.10670000f,0.57100000f};
centers['s'-'a']={0.20500000f,0.57100000f};
centers['d'-'a']={0.30330000f,0.57100000f};
centers['f'-'a']={0.40170000f,0.57100000f};
centers['g'-'a']={0.50000000f,0.57100000f};
centers['h'-'a']={0.59830000f,0.57100000f};
centers['j'-'a']={0.69670000f,0.57100000f};
centers['k'-'a']={0.79500000f,0.57100000f};
centers['l'-'a']={0.89330000f,0.57100000f};
centers['z'-'a']={0.20070000f,0.73300000f};
centers['x'-'a']={0.30050000f,0.73300000f};
centers['c'-'a']={0.40020000f,0.73300000f};
centers['v'-'a']={0.50000000f,0.73300000f};
centers['b'-'a']={0.59980000f,0.73300000f};
centers['n'-'a']={0.69950000f,0.73300000f};
centers['m'-'a']={0.79930000f,0.73300000f};
e.set_centers(centers);
{vector<Point2D> taps={{0.46661400f,0.38692000f},{0.61401400f,0.54892000f},{0.17171400f,0.38692000f}};for(auto n:{1u,3u}){auto a=e.suggest("thw","please",n,taps);cout<<"thw n="<<n;for(auto x:a)cout<<" "<<x.word<<":"<<x.auto_apply;cout<<endl;}}
{vector<Point2D> taps={{0.81528400f,0.71092000f},{0.27001400f,0.38692000f},{0.22071400f,0.54892000f},{0.12241400f,0.54892000f},{0.51571400f,0.54892000f},{0.27001400f,0.38692000f}};for(auto n:{1u,3u}){auto a=e.suggest("mesage","please",n,taps);cout<<"mesage n="<<n;for(auto x:a)cout<<" "<<x.word<<":"<<x.auto_apply;cout<<endl;}}
{vector<Point2D> taps={{0.36831400f,0.38692000f},{0.76141400f,0.38692000f},{0.61401400f,0.54892000f},{0.61401400f,0.54892000f},{0.46661400f,0.38692000f}};for(auto n:{1u,3u}){auto a=e.suggest("rihht","please",n,taps);cout<<"rihht n="<<n;for(auto x:a)cout<<" "<<x.word<<":"<<x.auto_apply;cout<<endl;}}
{vector<Point2D> taps={{0.46661400f,0.38692000f},{0.27001400f,0.38692000f},{0.61401400f,0.54892000f}};for(auto n:{1u,3u}){auto a=e.suggest("teh","please",n,taps);cout<<"teh n="<<n;for(auto x:a)cout<<" "<<x.word<<":"<<x.auto_apply;cout<<endl;}}
{vector<Point2D> taps={{0.46661400f,0.38692000f},{0.61401400f,0.54892000f},{0.66311400f,0.38692000f},{0.71548400f,0.71092000f},{0.81071400f,0.54892000f}};for(auto n:{1u,3u}){auto a=e.suggest("thunk","please",n,taps);cout<<"thunk n="<<n;for(auto x:a)cout<<" "<<x.word<<":"<<x.auto_apply;cout<<endl;}}
{vector<Point2D> taps={{0.12241400f,0.54892000f},{0.81528400f,0.71092000f},{0.31901400f,0.54892000f}};for(auto n:{1u,3u}){auto a=e.suggest("amd","please",n,taps);cout<<"amd n="<<n;for(auto x:a)cout<<" "<<x.word<<":"<<x.auto_apply;cout<<endl;}}
{vector<Point2D> taps={{0.12241400f,0.54892000f},{0.61578400f,0.71092000f},{0.31901400f,0.54892000f}};for(auto n:{1u,3u}){auto a=e.suggest("abd","please",n,taps);cout<<"abd n="<<n;for(auto x:a)cout<<" "<<x.word<<":"<<x.auto_apply;cout<<endl;}}
{vector<Point2D> taps={{0.71548400f,0.71092000f},{0.12241400f,0.54892000f},{0.31901400f,0.54892000f}};for(auto n:{1u,3u}){auto a=e.suggest("nad","please",n,taps);cout<<"nad n="<<n;for(auto x:a)cout<<" "<<x.word<<":"<<x.auto_apply;cout<<endl;}}
}