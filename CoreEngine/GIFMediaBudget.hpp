#pragma once
#include <array>
#include <cstddef>
#include <cstdint>
#include <mutex>

// A conservative admission budget for overlapping online and saved media operations.
// This is not a memory allocator or an RSS measurement. Headroom must still be
// checked before decoding/copying. Only media operations touch it; the typing path is unchanged.
namespace gif_media {
class Reservations {
    struct Slot { uint64_t token=0; size_t bytes=0; };
    std::mutex mutex_;
    std::array<Slot,16> slots_{};
    uint64_t next_=0;
    size_t reserved_=0;
    static constexpr size_t MiB=1024*1024;
    static bool eligible(size_t bytes) {return bytes==8*MiB || bytes==12*MiB;}
    static bool fits(size_t other,size_t bytes,size_t headroom,bool unconstrained) {
        return (unconstrained && headroom==0) ||
               (other<=headroom && bytes<=headroom-other);
    }
public:
    uint64_t acquire(size_t bytes,size_t headroom,bool unconstrained) {
        std::lock_guard<std::mutex> lock(mutex_);
        if(!eligible(bytes)||!fits(reserved_,bytes,headroom,unconstrained))return 0;
        for(auto& slot:slots_)if(!slot.token) {
            // Tokens never repeat: fail closed in the effectively impossible
            // event that the 64-bit process-lifetime counter is exhausted.
            if(next_==UINT64_MAX)return 0;
            slot={++next_,bytes};reserved_+=bytes;return slot.token;
        }
        return 0;
    }
    bool canContinue(uint64_t token,size_t bytes,size_t headroom,bool unconstrained) {
        std::lock_guard<std::mutex> lock(mutex_);
        if(!token||!eligible(bytes))return false;
        for(const auto& slot:slots_)if(slot.token==token) {
            return bytes<=slot.bytes && fits(reserved_-slot.bytes,bytes,headroom,unconstrained);
        }
        return false;
    }
    void release(uint64_t token) {
        if(!token)return;
        std::lock_guard<std::mutex> lock(mutex_);
        for(auto& slot:slots_)if(slot.token==token) {
            reserved_-=slot.bytes;slot={};return;
        }
    }
};
}
