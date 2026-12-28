#include "GlassBoardEngine.hpp"
#include <cassert>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <chrono>
using namespace glassboard;
struct Fixture {const char* context;const char* raw;const char* target;std::vector<Point2D> points;};
int main(){
 const std::vector<Fixture> cases={
  {"use the","fiives","fives",{{0.405964f,0.574932f},{0.761403f,0.371252f},{0.740308f,0.419223f},{0.469776f,0.726709f},{0.243489f,0.375971f},{0.169557f,0.563136f}}},
  {"use the","postponng","postponing",{{0.977443f,0.392485f},{0.853784f,0.393272f},{0.195016f,0.596165f},{0.417339f,0.442029f},{0.973079f,0.333505f},{0.881425f,0.353951f},{0.729461f,0.679524f},{0.727279f,0.696039f},{0.483070f,0.612680f}}},
  {"use the","concpts","concepts",{{0.393399f,0.732214f},{0.842145f,0.394845f},{0.730188f,0.706262f},{0.402855f,0.733786f},{0.975261f,0.402709f},{0.450800f,0.394058f},{0.205200f,0.571000f}}},
  {"use the","brwsing","browsing",{{0.584707f,0.700757f},{0.352600f,0.413718f},{0.164929f,0.390126f},{0.211019f,0.558417f},{0.720668f,0.390126f},{0.697455f,0.740078f},{0.474341f,0.603243f}}},
  {"please send","fetchng","fetching",{{0.386324f,0.569427f},{0.263129f,0.428660f},{0.440616f,0.402709f},{0.386124f,0.699971f},{0.585634f,0.552126f},{0.679270f,0.758951f},{0.474341f,0.603243f}}},
 };
 Engine engine;assert(engine.load_lexicon_tsv("Shared/lexicon_en_in.tsv")&&engine.mapped_index());
 for(const auto& f:cases){
  auto v=engine.boundary_candidate(f.raw,f.context,f.points);
  assert(v.size()==1&&v[0].word==f.target&&v[0].auto_apply);
  auto shown=engine.suggest(f.raw,f.context,3,f.points);
  assert(!shown.empty()&&shown[0].word==f.target&&shown[0].auto_apply);
 }
 // No-contact lane remains unchanged; disabled correction, pinned raw,
 // user rejection and trim/reload must retain their original semantics.
 assert(engine.boundary_candidate(cases[0].raw,cases[0].context,{}).empty());
 engine.trim_memory();
 auto f=cases[0];assert(engine.boundary_candidate(f.raw,f.context,f.points).front().word==f.target);
 engine.set_flags(false,true,true);assert(engine.boundary_candidate(f.raw,f.context,f.points).empty());
 engine.set_flags(true,true,true);
 engine.add_personal_word(f.raw,true);assert(engine.boundary_candidate(f.raw,f.context,f.points).empty());
 engine.remove_personal_word(f.raw);engine.record_rejection(f.raw,f.target);assert(engine.boundary_candidate(f.raw,f.context,f.points).empty());
 // Missing/corrupt model is optional; full vocabulary remains available,
 // no auto edits are introduced for these previously abstaining cases.
 namespace fs=std::filesystem;
 auto tmp=fs::temp_directory_path()/("synapse-length-test-"+std::to_string(std::chrono::steady_clock::now().time_since_epoch().count()));
 fs::create_directory(tmp);
 for(auto name:{"lexicon_en_in.tsv","dialogue.tsv","deletes.gbidx"})fs::copy_file(fs::path("Shared")/name,tmp/name);
 for(bool corrupt:{false,true}){
  if(corrupt){std::ofstream bad(tmp/"length-language.bin",std::ios::binary);bad<<"bad";}
  Engine missing;assert(missing.load_lexicon_tsv((tmp/"lexicon_en_in.tsv").string())&&missing.mapped_index());
  for(auto& q:cases)assert(missing.boundary_candidate(q.raw,q.context,q.points).empty());
 }
 fs::remove_all(tmp);
 std::cout<<"Physical-contact length rescue, canonical width, disabled text, profile, trim and missing/corrupt model passed\n";
}
