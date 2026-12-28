#pragma once
#include <cstddef>
#include <cstdint>
#include <cstring>

// GIF container validation for explicitly requested media. No LZW decoding,
// allocation or playback. GIF89a block framing and logical-screen bounds,
// plus keyboard-specific resource ceilings; malformed or too-large media
// is never copied into the host app by this path.
namespace gif_media {
inline constexpr std::size_t maxEncodedBytes=4'000'000;
inline constexpr uint32_t maxDimension=4096,maxCanvasPixels=6'000'000;
inline constexpr uint32_t maxFrames=512;
inline constexpr uint64_t maxFramePixels=160'000'000;
struct Reader {
    const uint8_t* bytes; std::size_t size,pos=0;
    bool has(std::size_t n)const { return n<=size-pos; }
    bool skip(std::size_t n) { if(!has(n))return false;pos+=n;return true; }
    bool read(uint8_t& v){ if(!has(1))return false;v=bytes[pos++];return true; }
    bool word(uint16_t& v){if(!has(2))return false;v=uint16_t(bytes[pos])|uint16_t(bytes[pos+1])<<8;pos+=2;return true;}
    bool subBlocks(bool requireData=false) {
        bool any=false;uint8_t n=0;
        while(read(n)){if(!n)return !requireData||any;if(!skip(n))return false;any=true;}
        return false;
    }
    bool colorTable(uint8_t packed) {return skip(std::size_t(3u)<<(1u+(packed&7u)));}
};
inline bool plausible(const uint8_t* data,std::size_t size) {
    if(!data||size<14||size>maxEncodedBytes)return false;
    if(std::memcmp(data,"GIF87a",6)!=0&&std::memcmp(data,"GIF89a",6)!=0)return false;
    Reader r{data,size,6};
    uint16_t width=0,height=0;
    uint8_t flags=0;
    if(!r.word(width)||!r.word(height)||!r.read(flags)||!r.skip(2))return false;
    if(!width||!height||width>maxDimension||height>maxDimension||
       uint32_t(width)*uint32_t(height)>maxCanvasPixels)return false;
    const bool global=(flags&0x80)!=0;
    if(global&&!r.colorTable(flags))return false;
    uint32_t frames=0,blocks=0;uint64_t pixels=0;
    uint8_t mark=0;
    while(r.read(mark)){
        // Bound work even on many tiny extension records.
        if(++blocks>4096)return false;
        if(mark==0x3b){
            // Accept a small zero-filled transport padding suffix, not a
            // second stream or unrelated content appended to a GIF.
            if(!frames||r.size-r.pos>16)return false;
            while(r.pos<r.size)if(r.bytes[r.pos++]!=0)return false;
            return true;
        }
        if(mark==0x21){
            uint8_t lab=0,n=0;
            if(!r.read(lab))return false;
            if(lab==0xf9){
                // A graphic control block is exactly four bytes followed by
                // its terminator. No variable-length interpretation.
                if(!r.read(n)||n!=4||!r.skip(4)||!r.read(n)||n!=0)return false;
            }else if(lab==0xff||lab==0x01){
                // Application ID and plain-text header have fixed sizes.
                if(!r.read(n)||n!=(lab==0xff?11:12)||!r.skip(n)||!r.subBlocks())return false;
            }else if(!r.subBlocks())return false; // comment or ignorable extension
            continue;
        }
        if(mark!=0x2c)return false;
        uint16_t x=0,y=0,w=0,h=0;uint8_t packed=0,lzw=0;
        if(!r.word(x)||!r.word(y)||!r.word(w)||!r.word(h)||!r.read(packed))return false;
        if(!w||!h||x>=width||y>=height||w>width-x||h>height-y)return false;
        if(++frames>maxFrames)return false;
        pixels+=uint64_t(w)*uint64_t(h);if(pixels>maxFramePixels)return false;
        const bool local=(packed&0x80)!=0;
        if((!global&&!local)||(local&&!r.colorTable(packed)))return false;
        if(!r.read(lzw)||lzw<2||lzw>8||!r.subBlocks(true))return false;
    }
    return false; // no trailer
}
}
