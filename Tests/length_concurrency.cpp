#include "GlassBoardEngine.hpp"
#include <atomic>
#include <chrono>
#include <cstdlib>
#include <iostream>
#include <thread>
#include <vector>
#include <string>
using namespace glassboard;
struct Test { const char* ctx;const char* raw;const char* target;std::vector<Point2D> taps;};
static const std::vector<Test> cases{
 {"use the","fiives","fives",{{.405964,.574932},{.761403,.371252},{.740308,.419223},{.469776,.726709},{.243489,.375971},{.169557,.563136}}},
 {"use the","postponng","postponing",{{.977443,.392485},{.853784,.393272},{.195016,.596165},{.417339,.442029},{.973079,.333505},{.881425,.353951},{.729461,.679524},{.727279,.696039},{.483070,.612680}}},
 {"use the","concpts","concepts",{{.393399,.732214},{.842145,.394845},{.730188,.706262},{.402855,.733786},{.975261,.402709},{.450800,.394058},{.205200,.571000}}},
 {"use the","brwsing","browsing",{{.584707,.700757},{.352600,.413718},{.164929,.390126},{.211019,.558417},{.720668,.390126},{.697455,.740078},{.474341,.603243}}},
 {"please send","fetchng","fetching",{{.386324,.569427},{.263129,.428660},{.440616,.402709},{.386124,.699971},{.585634,.552126},{.679270,.758951},{.474341,.603243}}}
};
int main(int argc,char**argv){
 const int rounds=argc>1?std::atoi(argv[1]):3000, readers=argc>2?std::atoi(argv[2]):2;
 if(rounds<1||readers<2||readers>12)return 10;
 Engine e;if(!e.load_lexicon_tsv("Shared/lexicon_en_in.tsv")||!e.mapped_index())return 2;
 for(auto&c:cases){auto r=e.boundary_candidate(c.raw,c.ctx,c.taps);if(r.empty()||!r.front().auto_apply||r.front().word!=c.target){std::cerr<<"single reader already failed "<<c.raw<<"\n";return 3;}}
 e.trim_memory();
 std::atomic<int> epoch{0},done{0},errors{0};std::vector<std::thread> ts;
 for(int j=0;j<readers;++j)ts.emplace_back([&,j]{
   for(int r=1;r<=rounds;++r){
    while(epoch.load(std::memory_order_acquire)<r)std::this_thread::yield();
    const auto&c=cases[(r+j)%cases.size()];
    auto result=j%2?e.boundary_candidate(c.raw,c.ctx,c.taps):e.suggest(c.raw,c.ctx,3,c.taps);
    if(result.empty()||!result.front().auto_apply||result.front().word!=c.target)errors.fetch_add(1,std::memory_order_relaxed);
    done.fetch_add(1,std::memory_order_release);
   }
 });
 for(int r=1;r<=rounds;++r){
   // The app serializes memory trim with read/mutation on the worker;
   // trim BETWEEN rounds to force simultaneous cold model acquisition.
   e.trim_memory();
   epoch.store(r,std::memory_order_release);
   while(done.load(std::memory_order_acquire)<r*readers)std::this_thread::yield();
 }
 for(auto&t:ts)t.join();
 std::cout<<"rounds "<<rounds<<" concurrent readers "<<readers<<" decisions "<<rounds*readers<<" incorrect "<<errors.load()<<std::endl;
 if(errors.load()!=0)return 1;
 // In production the wrapper serializes trim on its worker, but also
 // stress direct invalidation while tap-only readers are live. An invalidated
 // cold mapping may conservatively abstain; it may never commit a wrong
 // word or dereference retired model storage.
 std::atomic<bool> go{false};std::atomic<int> remaining{2},wrong{0},committed{0},abstained{0};std::atomic<unsigned> trims{0};
 std::vector<std::thread> pressure;
 for(int j=0;j<2;++j)pressure.emplace_back([&,j]{
    while(!go.load(std::memory_order_acquire))std::this_thread::yield();
    for(int r=0;r<1000;++r){
        const auto&c=cases[(r+j)%cases.size()];
        auto result=j?e.boundary_candidate(c.raw,c.ctx,c.taps):e.suggest(c.raw,c.ctx,3,c.taps);
        if(!result.empty()&&result.front().auto_apply){
            if(result.front().word!=c.target)wrong.fetch_add(1,std::memory_order_relaxed);
            else committed.fetch_add(1,std::memory_order_relaxed);
        }else abstained.fetch_add(1,std::memory_order_relaxed);
    }
    remaining.fetch_sub(1,std::memory_order_release);
 });
 std::thread trimmer([&]{
    go.store(true,std::memory_order_release);
    while(remaining.load(std::memory_order_acquire)>0){
        e.trim_memory();
        trims.fetch_add(1,std::memory_order_relaxed);
        std::this_thread::sleep_for(std::chrono::microseconds(25));
    }
 });
 for(auto&t:pressure)t.join();trimmer.join();
 std::cout<<"live trim events "<<trims.load()<<" correct automatic "<<committed.load()<<" conservative abstentions "<<abstained.load()<<" wrong "<<wrong.load()<<std::endl;
 if(wrong.load()!=0||committed.load()+abstained.load()!=2000||trims.load()==0)return 1;
 e.trim_memory();
 const auto&c=cases.front();auto after=e.boundary_candidate(c.raw,c.ctx,c.taps);
 return after.empty()||!after.front().auto_apply||after.front().word!=c.target;
}
