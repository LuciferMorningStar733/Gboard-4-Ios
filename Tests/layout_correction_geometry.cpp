#include "GlassBoardEngine.hpp"
#include <array>
#include <cassert>
#include <cmath>
#include <iostream>
namespace glassboard {
struct PersonalPerformanceTests {
 static void run(){
  static constexpr std::array<Point2D,26> centers{{{0.1067f,0.571f},{0.5998f,0.733f},{0.4002f,0.733f},{0.3033f,0.571f},{0.2543f,0.409f},{0.4017f,0.571f},{0.5f,0.571f},{0.5983f,0.571f},{0.7457f,0.409f},{0.6967f,0.571f},{0.795f,0.571f},{0.8933f,0.571f},{0.7993f,0.733f},{0.6995f,0.733f},{0.844f,0.409f},{0.9424f,0.409f},{0.0576f,0.409f},{0.3526f,0.409f},{0.205f,0.571f},{0.4509f,0.409f},{0.6474f,0.409f},{0.5f,0.733f},{0.156f,0.409f},{0.3005f,0.733f},{0.5491f,0.409f},{0.2007f,0.733f}}};
  Engine e;e.set_centers(centers);assert(e.tapYScale_==1.f);
  float original[26][26];for(int i=0;i<26;++i)for(int j=0;j<26;++j)original[i][j]=e.substitution_[i][j];
  auto collapsed=centers;for(auto& p:collapsed)p.y=float(.18+(double(p.y)-.34)*(.82/(1-.34)));
  e.set_centers(collapsed);assert(std::abs(e.tapYScale_-.804878f)<1e-5f);int changed=0;
  for(int i=0;i<26;++i)for(int j=0;j<26;++j){assert(e.substitution_[i][j]==original[i][j]);float dx=collapsed[i].x-collapsed[j].x,dy=collapsed[i].y-collapsed[j].y;float d=std::hypot(dx,dy);assert(e.spacing_[i][j]==d);float pre=i==j?0.f:d<=.125f?.42f:d<=.195f?.62f:1.f;changed+=pre!=original[i][j];}
  assert(changed==78);
  auto custom=collapsed;custom[0].x+=.004f;e.set_centers(custom);assert(e.tapYScale_==1.f);for(int i=0;i<26;++i)for(int j=0;j<26;++j){float d=std::hypot(custom[i].x-custom[j].x,custom[i].y-custom[j].y);float expected=i==j?0.f:d<=.125f?.42f:d<=.195f?.62f:1.f;assert(e.substitution_[i][j]==expected);assert(e.spacing_[i][j]==d);}
  e.set_centers(collapsed);assert(e.tapYScale_!=1.f);e.set_centers(centers);assert(e.tapYScale_==1.f);for(int i=0;i<26;++i)for(int j=0;j<26;++j)assert(e.substitution_[i][j]==original[i][j]);
  std::cout<<"Exact built-in 26 centers: 676 pair costs preserved, 78 previously inflated directed costs corrected; raw swipe distances unchanged; custom layout and switch-back retain original semantics.\n";
 }
};
}
int main(){glassboard::PersonalPerformanceTests::run();}
