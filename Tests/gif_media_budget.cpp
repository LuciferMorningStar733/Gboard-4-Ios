#include "GlassBoardBridge.h"
#include "GIFMediaBudget.hpp"
#include <atomic>
#include <cassert>
#include <iostream>
#include <thread>
#include <vector>
static constexpr size_t M=1024*1024;
int main() {
    assert(!gb_gif_reserve(8*M,0,false));
    assert(!gb_gif_reserve(0,20*M,false));
    assert(!gb_gif_reserve(size_t(-1),size_t(-1),true));
    assert(!gb_gif_reserve(8*M,8*M-1,false));
    auto a=gb_gif_reserve(8*M,20*M,false);
    auto b=gb_gif_reserve(12*M,20*M,false);
    assert(a && b && a!=b && !gb_gif_reserve(8*M,20*M,false));
    assert(gb_gif_can_continue(a,8*M,20*M,false));
    assert(!gb_gif_can_continue(a,8*M,20*M-1,false));
    assert(!gb_gif_can_continue(a,12*M,99*M,false));
    assert(gb_gif_can_continue(b,8*M,16*M,false));
    assert(!gb_gif_can_continue(b,8*M,16*M-1,false));
    gb_gif_release(a);gb_gif_release(a);gb_gif_release(0);
    assert(!gb_gif_can_continue(a,8*M,99*M,false));
    auto c=gb_gif_reserve(8*M,20*M,false);
    assert(c && c!=a && c!=b);
    gb_gif_release(a); // stale token must not free the reused slot
    assert(!gb_gif_reserve(8*M,20*M,false));
    gb_gif_release(b);gb_gif_release(c);
    auto host=gb_gif_reserve(8*M,0,true);
    assert(host&&gb_gif_can_continue(host,8*M,0,true));
    assert(!gb_gif_can_continue(host,8*M,0,false));gb_gif_release(host);
    assert(!gb_gif_reserve(8*M,8*M-1,true)); // known low headroom stays denied
    std::vector<uint64_t> tokens;
    for(int i=0;i<16;++i) {auto t=gb_gif_reserve(8*M,0,true);assert(t);tokens.push_back(t);}
    assert(!gb_gif_reserve(8*M,0,true));
    for(auto t:tokens)gb_gif_release(t);
    // Concurrent jobs with constant synthetic 20 MiB headroom, including
    // cancellation/failure represented by release. Check simultaneous admitted
    // reservations cannot exceed the reported capacity, and all eventually free.
    std::atomic<size_t> active{0},peak{0},admitted{0},denied{0};
    std::atomic<bool> start{false};
    std::vector<std::thread> threads;
    for(int i=0;i<16;++i)threads.emplace_back([&,i]{
        while(!start.load())std::this_thread::yield();
        for(int j=0;j<10000;++j) {
            const size_t n=(i+j)%5?8*M:12*M;
            auto t=gb_gif_reserve(n,20*M,false);
            if(!t){++denied;continue;}
            auto now=active.fetch_add(n)+n;
            assert(now<=20*M);
            auto old=peak.load();while(old<now&&!peak.compare_exchange_weak(old,now)){}
            assert(gb_gif_can_continue(t,8*M,20*M,false));
            assert(!gb_gif_can_continue(t,8*M,0,false));
            ++admitted;
            if(j%17==0)std::this_thread::yield();
            active.fetch_sub(n);
            gb_gif_release(t);
        }
    });
    start=true;for(auto& t:threads)t.join();
    assert(active==0&&admitted+denied==160000&&peak<=20*M&&admitted>0&&denied>0);
    a=gb_gif_reserve(12*M,20*M,false);b=gb_gif_reserve(8*M,20*M,false);
    assert(a&&b);gb_gif_release(a);gb_gif_release(b);
    std::cout<<"GIF reservation: exact boundaries, hosted unknown, stale token, 16 slots; 160000 concurrent attempts; admitted "<<admitted<<" denied "<<denied<<" peak "<<peak/M<<" MiB; pass\n";
}
