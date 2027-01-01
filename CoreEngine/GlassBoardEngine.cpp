#include "SwipeNet.hpp"
#include "ConstrainedCTC.hpp"
#if defined(__APPLE__)
#include <TargetConditionals.h>
#if TARGET_OS_IOS
#include <os/proc.h>
#endif
#endif
#include "GlassBoardEngine.hpp"
#include "AttestedLiterals.hpp"
#include "CuratedLiterals.hpp"
#include "DialectLiterals.hpp"
#include "ExplicitTypos.hpp"
#include "ShortExplicitTypos.hpp"
#include "RankedDialogueRecovery.hpp"
#include "LongRankedRecovery.hpp"
#include "MediumSubRecovery.hpp"
#include "Context70.hpp"
#include "MixedSwipe.hpp"
#include "CorpusRomanSwipe.hpp"
#include "TechnicalRecovery.hpp"
#include "AbsentLexicalRecovery.hpp"
#include "MotorConfidence.hpp"
#include "LengthNative.hpp"
#include "SwipeModel.hpp"
#include "Conversation.hpp"
#include "Context12.hpp"
#include "NextWords.hpp"
#include "Bigram.hpp"
#include "GlassBoardBridge.h"
#include "GIFMediaSafety.hpp"
#include "GIFMediaBudget.hpp"
#include <algorithm>
#include <cctype>
#include <cmath>
#include <cstring>
#include <fstream>
#if defined(__APPLE__) || defined(__linux__)
#include <sys/mman.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>
#endif
#include <sstream>

#ifdef SYNAPSE_TRAIN
extern void trainingRow(char,const std::string&,const std::array<float,8>&);
#else
#include "SynapseWeights.hpp"
#endif
#ifdef SYNAPSE_FIT_TRACE
extern void traceExample(const std::string&,const std::array<float,16>&);
#else
#include "TraceWeights.hpp"
#endif
namespace length_research {
struct Bundle {
    std::shared_ptr<void> memory;
    Language language;
    Bundle(std::shared_ptr<void> mapped, size_t bytes):memory(std::move(mapped)),language(static_cast<const unsigned char*>(memory.get()),bytes){}
};
}
namespace glassboard {
template<class T, size_t N> static bool length_source_has(const T(&pairs)[N], const std::string& raw) {
    auto it=std::lower_bound(std::begin(pairs),std::end(pairs),raw,[](const T& p,const std::string& key){return std::strcmp(p.raw,key.c_str())<0;});
    return it!=std::end(pairs)&&raw==it->raw;
}
static bool length_source_covered(const std::string& raw) {
    return length_source_has(explicit_typos::pairs,raw)||length_source_has(short_explicit_typos::pairs,raw)||
        length_source_has(ranked_dialogue_recovery::pairs,raw)||length_source_has(long_ranked_recovery::pairs,raw)||
        length_source_has(medium_sub_recovery::pairs,raw)||length_source_has(technical_recovery::pairs,raw)||
        length_source_has(absent_lexical_recovery::pairs,raw);
}
// A ranking call retains its own snapshot until its last feature lookup.
// Only the shared publication and epoch are protected by the short lock;
// mapping, feature extraction and destruction never occur under that lock.
void Engine::discard_length_model(bool missing, bool reload) const {
    std::shared_ptr<const length_research::Bundle> retired;
    {
        std::lock_guard<std::mutex> lock(lengthModelMutex_);
        ++lengthModelEpoch_;
        retired=std::move(lengthModel_);
        if(reload || missing)lengthModelMissing_.store(missing,std::memory_order_relaxed);
    }
}
std::shared_ptr<const length_research::Bundle> Engine::prepare_length_model() const {
    if(lengthModelMissing_.load(std::memory_order_relaxed)||lengthModelPath_.empty()||!mapped_index())return {};
#if defined(__APPLE__) && TARGET_OS_IOS && !TARGET_OS_SIMULATOR
    // Keep existing memory-pressure threshold; in-flight readers retain
    // their own snapshot, but a pressure event revokes old publications.
    if(os_proc_available_memory()<20u*1024*1024){discard_length_model();return {};}
#endif
    uint64_t epoch;
    {
        std::lock_guard<std::mutex> lock(lengthModelMutex_);
        if(lengthModelMissing_.load(std::memory_order_relaxed))return {};
        if(lengthModel_)return lengthModel_;
        epoch=lengthModelEpoch_;
    }
    std::shared_ptr<const length_research::Bundle> loaded;
#if defined(__APPLE__) || defined(__linux__)
    constexpr size_t bytes=1981940;
    const int fd=open(lengthModelPath_.c_str(),O_RDONLY);
    if(fd>=0){
        struct stat st{};
        if(!fstat(fd,&st)&&size_t(st.st_size)==bytes){
            void* addr=mmap(nullptr,bytes,PROT_READ,MAP_PRIVATE,fd,0);
            if(addr!=MAP_FAILED)try {
                std::shared_ptr<void> mapped(addr,[](void*p){munmap(p,1981940);});
                loaded=std::make_shared<length_research::Bundle>(std::move(mapped),bytes);
            }catch(...){}
        }
        close(fd);
    }
#endif
    // Two first callers may map the same read-only file concurrently.
    // Only one immutable snapshot is published, not two resident models.
    // A concurrent trim/reload invalidates stale mappers before publishing.
    {
        std::lock_guard<std::mutex> lock(lengthModelMutex_);
        if(epoch!=lengthModelEpoch_||lengthModelMissing_.load(std::memory_order_relaxed))return {};
        if(lengthModel_)return lengthModel_;
        if(!loaded){lengthModelMissing_.store(true,std::memory_order_relaxed);return {};}
        lengthModel_=loaded;
    }
    return loaded;
}

std::string Engine::to_lower_ascii(const std::string& s) {
    std::string out = s;
    for (char& c : out) {
        if (c >= 'A' && c <= 'Z') c = static_cast<char>(c - 'A' + 'a');
    }
    return out;
}

bool Engine::is_protected_token(const std::string& token) {
    if(token.empty() || token.size()>32 ||
       token.find_first_not_of("abcdefghijklmnopqrstuvwxyz")!=std::string::npos) return true;
    for(size_t i=2;i<token.size();++i)
        if(token[i]==token[i-1] && token[i]==token[i-2]) return true;
    return false;
}

// Recognize only explicit shell evidence, not broad words like "run",
// "use", "command", or "which". No executable dictionary or rank changes.
// Context is bounded host text ending immediately before the current token.
bool Engine::shell_literal_context(std::string_view before) {
    const auto line=before.find_last_of("\r\n");
    if(line!=std::string_view::npos)before.remove_prefix(line+1);
    const auto ws=before.find_first_not_of(" \t");
    if(ws==std::string_view::npos)return false;
    before.remove_prefix(ws);
    before.remove_suffix(before.size()-before.find_last_not_of(" \t")-1);
    auto shellInvoker=[](std::string_view w){return w=="sudo"||w=="doas"||w=="nohup";};
    // A conventional shell prompt, including user@host:path$, makes the
    // whole current line a literal command. A dollar amount in prose does not.
    auto first=before.substr(0,before.find_first_of(" \t"));
    if(first=="$" || (first.size()>3 && first.back()=='$' &&
       first.find('@')!=std::string_view::npos && first.find(':')!=std::string_view::npos))return true;
    // Only the last invoker/options, at most three non-empty tokens.
    std::array<std::string_view,3> tail{};
    size_t n=before.size();
    for(size_t i=0;i<tail.size() && n>0;++i){
        const auto start=before.find_last_of(" \t",n-1);
        const auto a=start==std::string_view::npos?0:start+1;
        tail[i]=before.substr(a,n-a);
        const auto end=a>0?before.find_last_not_of(" \t",a-1):std::string_view::npos;
        n=end==std::string_view::npos?0:end+1;
    }
    if(shellInvoker(tail[0]))return true;
    if(tail[0]=="--" && shellInvoker(tail[1]))return true;
    // Explicit sudo/doas user selection; do not guess other flags/arguments.
    if(tail[1]=="-u" && (tail[2]=="sudo"||tail[2]=="doas") &&
       !tail[0].empty() && tail[0].front()!='-')return true;
    return false;
}

Engine::Engine() {
    init_key_centers();
    cache_geometry();
    init_bigrams();
    init_contractions_and_splits();
    lexicon_.reserve(64);
    lower_to_idx_.staging.reserve(64);

    load_builtin_defaults();
    init_swipe_vocabulary();
    finalize_index();
}

// A small, authored conversational prior. Keep it out of the tap correction index.
// Much of the supplied word list has a flat weight, including proper names.
void Engine::init_swipe_vocabulary() {
    std::istringstream words(R"(
to in of the and head major finally whole common offenders wapas vapas vaise waise hi hey hello bye morning afternoon evening night today yesterday tomorrow later now soon thanks thank please sorry okay fine cool nice welcome
am is are was were be being been has have had do did does doing done will would should can could may might must shall need needs want wants
any all some both few many much each only other another again back still here there where when what why how which who whose whom then than
he she me we us them they him her his our ours your yours their my mine its this that these those itself myself yourself up down out into
too very also really just quite totally completely almost always never sometimes often maybe probably already even every ever yet more less
good bad better best worse worst well great awesome amazing perfect decent right wrong correct true false easy hard fast slow full free sure
man bro yes yeah nope nah ok lol wow mom dad pop love hate feel feels think thought know knew like see look looks hear say said tell told
give gave get got getting take took taking go going gone come coming went make made making let lets put find found keep set use using used
test tested testing tests check checked checking write writing read reading wrote send sent sending receive received call calling message messages
type typed types typing swipe swiping swiped tap tapping taps press pressing touch touching move moving change changed changing changes fix fixed
fixing work works working worked try tried trying run running play playing wait waiting open opening close closed turn turning start starting
stop stopped show showing search searching add added update updated download downloading install installed delete deleted copy paste save saved
build building built buy buying pay paid watch watching learn learning drive driving eat eating sleep sleeping meet meeting talk talking ask asking
help helping hope hoping understand remember forget happen happened happens mean means meant miss missing think thinking bring leave left stay
live living ready late happy sad busy little small big long short high low different same real new old next last first second third important
friends friend family home office school college store shop car bike phone computer app apps screen recording video photo photos picture image
time day days week month year hour minutes people person thing things something anything nothing everyone everything place way lot part world
name word words text letter letters key keys number numbers language english hindi india money price cost water food lunch dinner tea coffee
keyboard keyboards button buttons settings theme themes dark white black glass light colour colours percentage slider effect effects sound vibration
haptics battery internet network data speed problem issue issues bug bugs wrong broken updated version file files link password account email
dayum damn bruv yikes sheesh yeet delulu rizz lowkey highkey cooked savage nocap
idk idc imo imho tbh ngl btw smh wtf wth lmao lmfao rofl lol omg omw rn wyd wbu fr afk nvm iykyk thx pls plz ttyl brb ikr tbf fyi asap dm tldr gg gtg lmk btw irl icymi wdym
damn shit bullshit crazy sick funny haha cool dude bruh bro nice lol lmao yaar haan bhai kya hai nahi kaise chalo jaldi
)");
    std::string w;
    while(words>>w) everyday_.insert(w);
    // Decode contractions on alphabetic paths. Preserve the original
    // path through the alignment pass and format only at the output edge.
    swipe_forms_=contractions_;
    swipe_forms_["wont"]="won't";
    for(const auto& stem:{"should","would","could"}){
        for(const auto& suffix:{"nt","ve"}){
            std::string path=std::string(stem)+suffix;
            auto form=contractions_.at(path);
            path.erase(path.find('l'),1);
            swipe_forms_[path]=form;
        }
    }
    for(const auto& pair:swipe_forms_) everyday_.insert(pair.first);
}

void Engine::init_key_centers() {
    const std::string r1 = "qwertyuiop";
    for (size_t i = 0; i < r1.size(); ++i) key_centers_[r1[i]] = {0.058f + static_cast<float>(i) * 0.0982f, 0.409f};
    const std::string r2 = "asdfghjkl";
    for (size_t i = 0; i < r2.size(); ++i) key_centers_[r2[i]] = {0.107f + static_cast<float>(i) * 0.0982f, 0.571f};
    const std::string r3 = "zxcvbnm";
    for (size_t i = 0; i < r3.size(); ++i) key_centers_[r3[i]] = {0.205f + static_cast<float>(i) * 0.0982f, 0.733f};
}

void Engine::init_bigrams() {
    bigrams_["no"]["lag"]=2.7f;
    bigrams_["definitely"]["don't"]=2.7f;
    bigrams_["the"]["team"]=2.6f;
    // Conversational collocations, independent of misspellings.
    bigrams_["most"]={{"common",2.f},{"important",1.6f},{"likely",1.5f}};
    bigrams_["this"]={{"whole",1.7f},{"time",1.5f},{"week",1.4f}};
    bigrams_["my"]={{"screen",1.8f},{"phone",1.7f},{"keyboard",1.6f},{"team",1.6f}};
    bigrams_["that"]={{"major",1.4f},{"was",1.6f},{"is",1.6f}};
    bigrams_["while"]["testing"]=2.7f;
    bigrams_["screen"]["recording"]=2.2f;
    bigrams_["typing"]["test"]=1.6f;
    bigrams_["keyboard"]["lag"]=1.6f;
    bigrams_["input"]["lag"]=1.6f;
    bigrams_["my"]["team"]=1.6f;
    bigrams_["our"]["team"]=1.6f;
    bigrams_["apk"]["and"]=2.8f;
    bigrams_["ipa"]["and"]=2.8f;
    bigrams_["itna"]["drama"]=2.3f;
    bigrams_["typing"]["had"]=1.6f;
    bigrams_["made"]["had"]=1.35f;
    bigrams_["every"]={{"time",1.8f},{"day",1.6f},{"week",1.5f},{"morning",1.3f}};
    bigrams_["send"]={{"me",1.6f},{"it",1.5f},{"the",1.4f}};
    bigrams_["let"]={{"me",1.8f},{"us",1.6f}};
    bigrams_["call"]={{"me",1.7f},{"you",1.3f}};
    bigrams_["can"]={{"you",1.8f},{"we",1.7f}};
    bigrams_["could"]={{"you",1.7f},{"we",1.5f}};
    bigrams_["on"]={{"my",1.3f},{"the",1.4f}};
    bigrams_["right"]["now"]=1.7f;
    bigrams_["sounds"]["good"]=1.8f;
    bigrams_["me"]={{"know",1.5f},{"the",1.2f}};
    bigrams_["see"]={{"you",1.7f},{"the",1.3f}};
    bigrams_["next"]={{"week",1.7f},{"time",1.6f},{"month",1.4f}};
    bigrams_["today"]={{"evening",1.6f},{"morning",1.4f}};
    bigrams_["how"]["are"] = 1.6f;
    bigrams_["are"]["you"] = 1.8f;
    bigrams_["see"]["you"] = 1.6f;
    bigrams_["thank"]["you"] = 1.9f;
    bigrams_["good"]["morning"] = 1.7f;
    bigrams_["good"]["night"] = 1.6f;
    bigrams_["haan"]["yaar"] = 1.8f;
    bigrams_["haan"]["bhai"] = 1.7f;
    bigrams_["kya"]["haal"] = 1.7f;
    bigrams_["theek"]["hai"] = 1.8f;
    bigrams_["in"]["hyderabad"] = 1.5f;
    bigrams_["in"]["ameerpet"] = 1.5f;
    bigrams_["near"]["sanathnagar"] = 1.5f;
    for (const auto* request : {"please","pls","yeah","can","to","just","will","gonna","should","could","need"})
        for (const auto* verb : {"fix","click","send","check","get","set","add","try","ask","use","see","put","run"})
            bigrams_[request][verb] = 0.62f;
    bigrams_["please"]["send"] = 1.5f;
    bigrams_["on"]["the"] = 1.4f;
    bigrams_["to"]["the"] = 1.4f;
    bigrams_["at"]["the"] = 1.4f;
    bigrams_["build"]["ipa"] = 1.6f;
    bigrams_["install"]["apk"] = 1.6f;
    bigrams_["no"]["cap"] = 1.6f;
    bigrams_["fr"]["bro"] = 1.4f;
}

void Engine::init_contractions_and_splits() {
    contractions_ = {
        {"dont", "don't"}, {"cant", "can't"},  {"didnt", "didn't"},
        {"doesnt", "doesn't"}, {"isnt", "isn't"}, {"arent", "aren't"}, {"wasnt", "wasn't"},
        {"werent", "weren't"}, {"havent", "haven't"}, {"hasnt", "hasn't"}, {"hadnt", "hadn't"},
        {"couldnt", "couldn't"}, {"wouldnt", "wouldn't"}, {"shouldnt", "shouldn't"},
        {"im", "I'm"}, {"ive", "I've"}, {"youre", "you're"}, {"youve", "you've"},
        {"youll", "you'll"}, {"theyre", "they're"}, {"theyve", "they've"}, {"weve", "we've"},
        {"thats", "that's"}, {"whats", "what's"}, {"heres", "here's"}, {"theres", "there's"},
         {"neednt","needn't"}, {"mustnt","mustn't"}, {"mightnt","mightn't"},
        {"couldve","could've"}, {"shouldve","should've"}, {"wouldve","would've"},
        {"itll", "it'll"}, {"whos", "who's"}, {"hes", "he's"}, {"shes", "she's"}
    };
    split_phrases_ = {
        {"inthe", "in the"}, {"onthe", "on the"}, {"tothe", "to the"}, {"ofthe", "of the"},
        {"forthe", "for the"}, {"andthe", "and the"}, {"atthe", "at the"}, {"thankyou", "thank you"},
        {"alot", "a lot"}, {"howare", "how are"}, {"areyou", "are you"}, {"seeyou", "see you"},
        {"goodmorning", "good morning"},  {"iam", "I am"}
    };
}

std::array<Point2D, 24> Engine::resample_path(const std::vector<Point2D>& pts) {
    std::array<Point2D, 24> out{};
    if (pts.empty()) return out;
    if (pts.size() == 1) { out.fill(pts[0]); return out; }
    std::vector<float> cum(pts.size(), 0.0f);
    for (size_t i = 1; i < pts.size(); ++i) {
        cum[i] = cum[i - 1] + std::hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y);
    }
    float total = cum.back();
    if (total < 1e-6f) { out.fill(pts[0]); return out; }
    size_t seg = 0;
    for (size_t k = 0; k < 24; ++k) {
        float target = (static_cast<float>(k) / 23.0f) * total;
        while (seg + 1 < pts.size() - 1 && cum[seg + 1] < target) seg++;
        float seg_len = cum[seg + 1] - cum[seg];
        float t = (seg_len > 1e-6f) ? (target - cum[seg]) / seg_len : 0.0f;
        out[k] = {pts[seg].x + t * (pts[seg + 1].x - pts[seg].x), pts[seg].y + t * (pts[seg + 1].y - pts[seg].y)};
    }
    return out;
}

std::array<Point2D, 24> Engine::normalize_shape(const std::array<Point2D, 24>& pts) {
    float mx = 0.0f, my = 0.0f;
    for (const auto& p : pts) { mx += p.x; my += p.y; }
    mx /= 24.0f; my /= 24.0f;
    float minx = 1e9f, maxx = -1e9f, miny = 1e9f, maxy = -1e9f;
    for (const auto& p : pts) {
        minx = std::min(minx, p.x); maxx = std::max(maxx, p.x);
        miny = std::min(miny, p.y); maxy = std::max(maxy, p.y);
    }
    float scale = std::max({maxx - minx, maxy - miny, 0.05f});
    std::array<Point2D, 24> out{};
    for (size_t i = 0; i < 24; ++i) out[i] = {(pts[i].x - mx) / scale, (pts[i].y - my) / scale};
    return out;
}

bool Engine::build_swipe_template(const std::string& lower, std::array<Point2D, 24>& loc) const {
    // Fixed scratch space instead of allocating two vectors for every
    // candidate. The bridge stores at most 63 UTF-8 bytes per result.
    if(lower.size()<2 || lower.size()>63) return false;
    Point2D pts[64];
    float cumulative[64]={};
    int n=0,last=0;
    for (char c:lower) {
        int index=c-'a';
        if(index<0 || index>=26)return false;
        if(n && spacing_[last][index]<0.0001f)continue;
        if(n)cumulative[n]=cumulative[n-1]+spacing_[last][index];
        pts[n++]=centers_[index];
        last=index;
    }
    if(n<2)return false;
    int j=1;
    for(int k=0;k<24;k++){
        float t=k/23.f*cumulative[n-1];
        while(j<n-1 && cumulative[j]<t)++j;
        float f=(t-cumulative[j-1])/(cumulative[j]-cumulative[j-1]);
        loc[k]={pts[j-1].x+f*(pts[j].x-pts[j-1].x),pts[j-1].y+f*(pts[j].y-pts[j-1].y)};
    }
    return true;
}

// Hash collisions only introduce additional candidates. Edit distance verifies the full string.
static uint32_t fingerprint(const std::string& key) {
    uint32_t hash=2166136261u;
    for (unsigned char c:key) hash=(hash^c)*16777619u;
    return hash;
}
// The signed app resources contain ordered, packed (fingerprint, word ID)
// arrays. They stay file-backed. Missing or mismatched assets use the same
// in-memory generator, which is also the native reference implementation.
static constexpr uint64_t format=0x534e504944580002ULL;
uint64_t Engine::vocabulary_tag() const {
    uint64_t tag=1469598103934665603ULL;
    for(const auto& e:lexicon_){
        tag=(tag^fingerprint(e.lower))*1099511628211ULL;
        tag=(tag^(e.is_proper?1u:0u)^(e.log_freq>=3.9f?2u:0u)^(everyday_.count(e.lower)?4u:0u))*1099511628211ULL;
    }
    return tag;
}
bool Engine::export_index(const std::string& path) const {
    if(indexMapping_ || delete_index_.empty())return false;
    const uint64_t header[]={format,resourceTag_,delete_index_.size(),second_deletes_.size(),lexicon_.size(),0};
    std::ofstream f(path,std::ios::binary|std::ios::trunc);
    f.write(reinterpret_cast<const char*>(header),sizeof(header));
    for(auto v:{&delete_index_,&second_deletes_})
        f.write(reinterpret_cast<const char*>(v->data()),v->size()*sizeof(uint64_t));
    marisa::Keyset keys;
    for(auto& e:lexicon_)keys.push_back(e.lower.data(),e.lower.size());
    marisa::Trie trie;
    trie.build(keys,MARISA_LABEL_ORDER);
    std::vector<uint32_t> ids((keys.size()+1)&~size_t(1));
    for(uint32_t i=0;i<keys.size();++i)ids[keys[i].id()]=i;
    f.write(reinterpret_cast<const char*>(ids.data()),ids.size()*4);
    std::string pool;
    for(auto& e:lexicon_){
        if(e.lower.size()!=e.word.size() || e.lower.size()>65535)return false;
        Packed r{uint32_t(pool.size()),e.log_freq,uint16_t(e.lower.size()),uint8_t(e.is_proper),0};
        f.write(reinterpret_cast<const char*>(&r),sizeof(r));
        pool+=e.word;pool+=e.lower;
    }
    f.write(pool.data(),pool.size());
    while(f.tellp()%8)f.put(0);
    auto offset=uint64_t(f.tellp());
    f.seekp(40);f.write(reinterpret_cast<char*>(&offset),8);
    f.seekp(offset);
    f<<trie;
    f.close();
    return bool(f);
}
bool Engine::map_index(const std::string& path) {
#if defined(__APPLE__) || defined(__linux__)
    int fd=open(path.c_str(),O_RDONLY);
    if(fd<0)return false;
    struct stat st{};
    if(fstat(fd,&st)!=0 || st.st_size<32 || st.st_size>32*1024*1024 || st.st_size%8){
        close(fd);return false;
    }
    size_t size=static_cast<size_t>(st.st_size);
    void* addr=mmap(nullptr,size,PROT_READ,MAP_PRIVATE,fd,0);
    close(fd);
    if(addr==MAP_FAILED)return false;
    std::shared_ptr<void> mapping(addr,[size](void* p){munmap(p,size);});
    auto data=static_cast<const uint64_t*>(addr);
    if(size<48 || data[0]!=format || data[1]!=resourceTag_ || !data[2] ||
       data[2]>size/8-6 || data[3]>size/8-6-data[2] || data[4]>200000 ||
       data[5]>=size || data[5]%8)return false;
    const size_t n=data[4],off=6+data[2]+data[3],start=data[5]/8;
    size_t meta=off+(n+1)/2;
    if(meta*8+n*sizeof(Packed)>data[5])return false;
    auto ids=reinterpret_cast<const uint32_t*>(data+off);
    auto rec=reinterpret_cast<const Packed*>(data+meta);
    for(size_t i=0;i<n;++i)if(ids[i]>=n || size_t(rec[i].offset)+2*rec[i].length>data[5]-meta*8-n*sizeof(Packed))return false;
    try {
        marisa::Trie t;
        t.map(data+start,size-start*8);
        if(t.num_keys()!=n)return false;
        lower_to_idx_.trie=std::move(t);
        lower_to_idx_.ids=ids;
        decltype(lower_to_idx_.staging){}.swap(lower_to_idx_.staging);
    } catch(...) {return false;}
    lexicon_.records=rec;lexicon_.count=n;
    lexicon_.strings=reinterpret_cast<const char*>(rec+n);
    single_=data+6;singleCount_=data[2];
    dual_=single_+singleCount_;dualCount_=data[3];
    indexMapping_=std::move(mapping);
    return true;
#else
    (void)path;
    return false;
#endif
}
void Engine::finalize_index() {
    delete_index_.clear();
    if(!indexMapping_){
        if(lexicon_.size()>50000)delete_index_.reserve(725000);
        for(uint32_t i=0;i<lexicon_.size();++i)index_word_deletes(i,lexicon_[i].lower);
    }
    std::sort(delete_index_.begin(),delete_index_.end());
    for(auto& bucket:frequentByFirst_)bucket.clear();
    for(auto& bucket:completions_) bucket.clear();
    second_deletes_.clear();
    if(indexMapping_){
        // The signed immutable packed vocabulary already contains each
        // frequency, name flag and lowercase spelling. Build exactly the
        // same ordered completion buckets without materializing temporary
        // display/lowercase strings for the 88k indexed records.
        std::vector<uint64_t> common((lexicon_.size()+63)/64);
        for(const auto& word:everyday_){
            const auto hit=lower_to_idx_.find(word);
            if(hit!=lower_to_idx_.end() && hit->second<lexicon_.size())
                common[hit->second/64]|=uint64_t(1)<<(hit->second%64);
        }
        for(uint32_t i=0;i<lexicon_.size();++i){
            if(lexicon_.properAt(i) || (lexicon_.frequencyAt(i)<3.9f &&
                !(common[i/64]&(uint64_t(1)<<(i%64)))))continue;
            const auto w=lexicon_.lowerView(i);
            if(w.empty() || w.find_first_not_of("abcdefghijklmnopqrstuvwxyz")!=std::string_view::npos)continue;
            frequentByFirst_[w.front()-'a'].push_back(i);
            if(w.size()>=5)completions_[w.front()-'a'].push_back(i);
        }
        return;
    }
    // Only common words receive a two-delete index. Keep the full seed for
    // exact matching, including personal names and protected vocabulary.
    for(uint32_t i=0;i<lexicon_.size();++i){
        const auto& e=lexicon_[i];
        const auto& w=e.lower;
        if(e.is_proper || (e.log_freq<3.9f && !everyday_.count(w)) ||
           w.find_first_not_of("abcdefghijklmnopqrstuvwxyz")!=std::string::npos) continue;
        frequentByFirst_[w.front()-'a'].push_back(i);
        if(w.size()>=5) completions_[w.front()-'a'].push_back(i);
        if(indexMapping_ || w.size()<6 || w.size()>28)continue;
        for(size_t j=0;j<w.size() && j<7;++j){
            auto d=w.substr(0,7); d.erase(j,1);
            for(size_t k=j;k<d.size();++k){
                auto dd=d; dd.erase(k,1);
                second_deletes_.push_back((uint64_t(fingerprint(dd))<<32)|i);
            }
        }
    }
    std::sort(second_deletes_.begin(),second_deletes_.end());
    if(indexMapping_)return;
    alphabetical_.resize(lexicon_.size());
    for(uint32_t i=0;i<lexicon_.size();++i) alphabetical_[i]=i;
    std::sort(alphabetical_.begin(),alphabetical_.end(),[&](auto i,auto j){
        return lexicon_[i].lower < lexicon_[j].lower;
    });
}

void Engine::index_word_deletes(uint32_t idx, const std::string& word) {
    if(word.size()<2 || word.size()>28)return;
    const auto lower=word.substr(0,7);
    // 1-delete keys (plus adjacent-swap canonical key)
    for (size_t i = 0; i < lower.size(); ++i) {
        std::string del = lower.substr(0, i) + lower.substr(i + 1);
        delete_index_.push_back((uint64_t(fingerprint(del))<<32)|idx);
    }
}

void Engine::add_word_internal(const std::string& word, float freq, bool is_proper, bool index_deletes) {
    std::string lower = to_lower_ascii(word);
    auto it = lower_to_idx_.find(lower);
    if (it != lower_to_idx_.end()) {
        lexicon_.at(it->second).log_freq = std::max(lexicon_[it->second].log_freq, std::log10(freq + 1.0f));
        return;
    }
    uint32_t idx = static_cast<uint32_t>(lexicon_.size());
    LexiconEntry e;
    e.word = word;
    e.lower = lower;
    e.log_freq = std::log10(freq + 1.0f);
    e.is_proper = is_proper;
    if(lower.size()>=2 && lower.find_first_not_of("abcdefghijklmnopqrstuvwxyz")==std::string::npos) {
        swipe_buckets_[(lower.front()-'a')*26+(lower.back()-'a')].push_back(idx);
    }
    lower_to_idx_.staging[lower] = idx;
    lexicon_.push_back(std::move(e));
    (void)index_deletes; // built once in finalize_index after resource validation
}

bool Engine::load_lexicon_tsv(const std::string& path, bool allowBuild) {
    std::ifstream in(path);
    if (!in.is_open()) return false;
    auto dir=path.substr(0,path.find_last_of("/\\")+1);
    resourceTag_=1469598103934665603ULL;
    for(auto file:{path,dir+"dialogue.tsv"}){
        std::ifstream src(file,std::ios::binary);
        // Same byte-for-byte FNV resource fingerprint, bounded block I/O
        // rather than an iostream extraction for each individual byte.
        std::array<char,16384> buf;
        while(src){
            src.read(buf.data(),buf.size());
            const auto n=src.gcount();
            for(std::streamsize i=0;i<n;++i)resourceTag_=(resourceTag_^uint8_t(buf[size_t(i)]))*1099511628211ULL;
        }
    }
    modelPath_=dir+"swipe-model.bin";
    lengthModelPath_=dir+"length-language.bin";discard_length_model(false,true);
    if(!indexMapping_ && map_index(dir+"deletes.gbidx")){
        for(auto& bucket:swipe_buckets_)bucket.clear();
        alphabetical_.clear();
        for(uint32_t i=0;i<lexicon_.size();++i){
            const auto w=lexicon_.lowerView(i);
            if(w.size()>=2 && w.find_first_not_of("abcdefghijklmnopqrstuvwxyz")==std::string_view::npos)
                swipe_buckets_[(w.front()-'a')*26+w.back()-'a'].push_back(i);
        }
        for(auto& w:everyday_)if(!lower_to_idx_.count(w))swipe_extras_.push_back(w);
        finalize_index();
        return true;
    }
    // Only development tools may build a full index in memory. An extension
    // with an unreadable, stale or absent mapping keeps its small builtin set.
    if(indexMapping_ || !allowBuild)return false;
    std::string line;
    size_t loaded = 0;
    while (std::getline(in, line)) {
        if (line.empty() || line[0] == '#') continue;
        std::stringstream ss(line);
        std::string w, f_str, p_str;
        if (!std::getline(ss, w, '\t')) continue;
        std::getline(ss, f_str, '\t');
        std::getline(ss, p_str, '\t');
        float freq = f_str.empty() ? 1500.0f : std::stof(f_str);
        bool proper = (!p_str.empty() && p_str[0] == '1');
        // Index deletes for all high-freq words and all words up to 76k cleanly
        if(everyday_.count(to_lower_ascii(w))){w=to_lower_ascii(w);proper=false;}
        add_word_internal(w, freq, proper, true);
        loaded++;
    }
    // Supplement the flat seed with common mobile and everyday terms.
    std::istringstream mobile("offenders major finally whole common apps inconsistency inconsistencies environment spellings corrects developers compilers variables libraries protocols threads manually automatically normally usually professionally personally probably possibly honestly especially properly completely directly independently incorrectly quickly slowly recently regularly instantly silently permanently temporarily successfully accidentally separately occasionally jumps sentences spelling punctuation compatibility faster fastest slower slowest quicker quickest smaller smallest larger largest longer longest shorter shortest stronger strongest lighter lightest heavier heaviest earlier earliest easier easiest smoother smoothest higher highest lower lowest newer newest older oldest smarter smartest better best worse worst scrolling responsive responsiveness accuracy accurate accurately swipes swiped taps tapped tapping gestures layouts typing predictions corrections autocorrecting correcting cursor positions dragging resizing glitches randomly frequently missing missed suggestions updates downloads messages notifications photos files contacts videos problems issues passwords keyboards applications features websites devices payments purchases orders deliveries documents meetings screenshots recordings changes improvements questions answers conversations replies permissions default settings haptic haptics glassmorphic glassmorphism translucent autocorrect keyboard keyboards clipboard typing swiping messaging testing suggestions prediction language tomorrow yesterday installed installing installation wireless bluetooth internet password location contact notification available accessibility transparent transparency intensity adjustable beautiful colour organize organise favourite already definitely actually necessary separate immediately restaurant address account battery download update storage screenshot screen recording phone laptop mobile camera display charging percentage");
    for(std::string word;mobile>>word;) add_word_internal(word,33000,false,true);
    // Preserve Roman Hindi variants and technical identifiers as valid literals.
    std::istringstream local("ich miya baigan kirrak chalta gguf rclone itna pani paani sach dekhna jaana jaane chahiye nahi nahin kaiku nakko hau kirrak bolna batana aana mutex async await init enum typedef bool struct malloc repo argv etf");
    for(std::string word;local>>word;) add_word_internal(word,1500,false,true);
    // Keep spellings distinct so a swipe retains the intended initial.
    std::istringstream roman(" waapas vaapas wahi vahi wahin vahin waha vaha wahan vahan wo vo woh voh wala vala wale vale wali vali waqt vaqt wajah vajah waisehi vaisehi warna varna waah vaah waisa vaisa waisi vaisi waali vaali waale vaale wahanse vahanse waalon vaalon walon valon");
    for(std::string word;roman>>word;) add_word_internal(word,12000,false,true);
    for(auto w:{"waise","vaise","wapas","vapas"})add_word_internal(w,48000,false,true);
    // Curated product names. Keep ordinary homographs in their original case.
    std::istringstream brands(
        "GPay SwiftUI SideStore Ryzen NVMe Gemini Micromax Xiaomi Redmi Realme OnePlus Motorola Samsung Vivo Oppo Huawei Nokia "
        "Asus Infinix Tecno Lenovo Poco iQOO Karbonn Lava Gionee Meizu Nubia Fairphone "
        "Jio Airtel Vodafone Qualcomm Snapdragon MediaTek Dimensity Exynos Adreno "
        "OneUI HyperOS OxygenOS ColorOS Android iPhone iPad MacBook AirPods OneDrive "
        "WhatsApp Instagram Telegram YouTube Netflix Spotify Flipkart PhonePe Paytm "
        "Zomato Swiggy Blinkit Zepto Rapido Myntra Meesho PayPal ChatGPT");
    for(std::string name;brands>>name;) add_word_internal(name,24000,true,true);
    // Optional companion data. Preserve seed spelling, proper-name flags and
    // stronger local priors. Keep the expensive two-edit index bounded.
    std::ifstream dialogue(path.substr(0,path.find_last_of("/\\")+1)+"dialogue.tsv");
    while (std::getline(dialogue,line)) {
        if (line.empty() || line.front()=='#') continue;
        std::istringstream row(line);
        std::string word;
        int weight;
        if (!(row>>word>>weight) || weight<1 || weight>50000 ||
            word.size()<3 || word.size()>16 ||
            word.find_first_not_of("abcdefghijklmnopqrstuvwxyz")!=std::string::npos) continue;
        auto old=lower_to_idx_.find(word);
        if (old!=lower_to_idx_.end() && lexicon_[old->second].is_proper) continue;
        // Short ambiguous gestures and taps rely more on context.
        if (word.size()==3) weight=std::min(weight,1950);
        add_word_internal(word,float(weight),false,true);
    }
    swipe_extras_.clear();
    for (const auto& word:everyday_) if (!lower_to_idx_.count(word)) swipe_extras_.push_back(word);
    indexMapping_.reset();
    modelPath_=path.substr(0,path.find_last_of("/\\")+1)+"swipe-model.bin";
    network_.reset();
    modelMissing_=false;

    finalize_index();
    return loaded > 0;
}

void Engine::load_builtin_defaults() {
    // Minimal fallback if TSV is not passed
    const std::vector<std::pair<std::string, float>> core = {
        {"lets", 24000}, {"the", 100000}, {"be", 80000}, {"to", 90000}, {"of", 85000}, {"and", 88000},
        {"in", 82000}, {"that", 70000}, {"have", 68000}, {"for", 72000}, {"you", 85000},
        {"receive", 42000}, {"friend", 46000}, {"because", 52000}, {"tomorrow", 48000},
        {"keyboard", 45000}, {"colour", 48000}, {"organise", 48000}, {"haan", 58000},
        {"yaar", 58000}, {"bhai", 58000}, {"ipa", 62000}, {"apk", 62000}, {"lmao", 60000},
        {"bruh", 60000}, {"ngl", 60000}, {"tbh", 60000}, {"sideload", 62000}, {"bootloader", 62000}
    };
    for (const auto& kv : core) add_word_internal(kv.first, kv.second, false, true);
}

void Engine::set_flags(bool autocorrect, bool swipe, bool learning) {
    autocorrect_enabled_ = autocorrect;
    swipe_enabled_ = swipe;
    learning_enabled_ = learning;
}

void Engine::add_personal_word(const std::string& word, bool pinned) {
    if (word.empty()) return;
    std::string lower = to_lower_ascii(word);
    personal_words_.insert(lower);
    seeded_words_.erase(lower);
    if (pinned) pinned_words_.insert(lower);
    auto inserted=custom_.insert_or_assign(lower,word);
    if(inserted.second){
        const auto initial=static_cast<unsigned char>(lower.front());
        auto pos=std::upper_bound(customByInitial_.begin(),customByInitial_.end(),initial,
            [](unsigned char byte,const CustomEntry* entry){return byte<static_cast<unsigned char>(entry->first.front());});
        customByInitial_.insert(pos,&*inserted.first);
    }
    if (!pinned) pinned_words_.erase(lower);
}

// Restore/update the same persisted frequency state in a single mutation.
// Tap boost saturates at seven observations; swipe already saturates at four.
void Engine::set_personal_word_state(const std::string& word, bool pinned, int acceptance) {
    if(word.empty())return;
    add_personal_word(word,pinned);
    const auto lower=to_lower_ascii(word);
    if(acceptance>0)accepted_counts_[lower]=std::min(7,acceptance);
    else accepted_counts_.erase(lower);
}

// Built-in conversational words are not the user's learned/pinned words.
// Keep their exact literal and swipe behavior. Only the ordinary English
// lane opts into independent duplicate correction; Roman dialect seeds
// remain conservative because multiple spellings are valid.
void Engine::add_seed_word(const std::string& word, bool independentCorrection) {
    if(word.empty())return;
    auto lower=to_lower_ascii(word);
    // Never downgrade an already learned/pinned spelling to a seed.
    if(personal_words_.count(lower)&&!seeded_words_.count(lower))return;
    add_personal_word(word,false);
    if(independentCorrection)seeded_words_.insert(std::move(lower));
}

void Engine::remove_personal_word(const std::string& word) {
    std::string lower = to_lower_ascii(word);
    auto found=custom_.find(lower);
    if(found!=custom_.end()){
        auto pos=std::find(customByInitial_.begin(),customByInitial_.end(),&*found);
        if(pos!=customByInitial_.end())customByInitial_.erase(pos);
        custom_.erase(found);
    }
    personal_words_.erase(lower);
    seeded_words_.erase(lower);
    pinned_words_.erase(lower);
    // Learned acceptance contributes to ranking even for a normal dictionary
    // word. Removing/evicting the personal entry must retire that boost too.
    // Rejections are a distinct explicit choice, preserved until profile reset.
    accepted_counts_.erase(lower);
}

void Engine::clear_personal_words() {
    customByInitial_.clear();
    custom_.clear();
    personal_words_.clear();
    seeded_words_.clear();
    pinned_words_.clear();
    rejected_pairs_.clear();
    accepted_counts_.clear();
}

void Engine::record_rejection(const std::string& typed, const std::string& rejected_correction) {
    if (!learning_enabled_) return;
    rejected_pairs_[to_lower_ascii(typed)].insert(to_lower_ascii(rejected_correction));
}

// Replace exactly one folded group with the currently persisted variants.
// This is an explicit profile state sync, not observation/learning; it also
// works when implicit learning is disabled. Build first, then publish once.
void Engine::replace_rejections(const std::string& typed, const std::vector<std::string>& corrections) {
    auto key=to_lower_ascii(typed);
    if(corrections.empty()) {
        rejected_pairs_.erase(key);
        return;
    }
    std::unordered_set<std::string> next;
    for(const auto& correction:corrections)next.insert(to_lower_ascii(correction));
    rejected_pairs_.insert_or_assign(std::move(key),std::move(next));
}

void Engine::record_acceptance(const std::string& word) {
    if (!learning_enabled_ || word.empty()) return;
    std::string lower = to_lower_ascii(word);
    auto& count=accepted_counts_[lower];
    if(count<7)++count;
    // Observing a known personal word must never silently unpin it or
    // replace its explicit spelling. Only create a missing OOV entry.
    if (lower_to_idx_.find(lower) == lower_to_idx_.end() && !personal_words_.count(lower)) {
        add_personal_word(word);
    }
}

void Engine::cache_geometry() {
    for(int i=0;i<26;++i)centers_[i]=key_centers_.at(char('a'+i));
    // Match only the bundled QWERTY layout after Profile.layout removes the
    // number row. Custom/rearranged geometry and the original layout retain
    // their exact prior correction behavior. Swipe templates keep raw spacing.
    static constexpr std::array<Point2D,26> reference{{{0.1067f,0.571f},{0.5998f,0.733f},{0.4002f,0.733f},{0.3033f,0.571f},{0.2543f,0.409f},{0.4017f,0.571f},{0.5f,0.571f},{0.5983f,0.571f},{0.7457f,0.409f},{0.6967f,0.571f},{0.795f,0.571f},{0.8933f,0.571f},{0.7993f,0.733f},{0.6995f,0.733f},{0.844f,0.409f},{0.9424f,0.409f},{0.0576f,0.409f},{0.3526f,0.409f},{0.205f,0.571f},{0.4509f,0.409f},{0.6474f,0.409f},{0.5f,0.733f},{0.156f,0.409f},{0.3005f,0.733f},{0.5491f,0.409f},{0.2007f,0.733f}}};
    constexpr double stretch=.82/(1-.34);
    bool collapsed=true;
    for(int i=0;i<26;++i){
        const double expected=.18+(double(reference[i].y)-.34)*stretch;
        collapsed &= std::abs(double(centers_[i].x)-reference[i].x)<1e-5 &&
                     std::abs(double(centers_[i].y)-expected)<1e-5;
    }
    tapYScale_=collapsed ? float(1./stretch) : 1.f;
    for(int i=0;i<26;++i)for(int j=0;j<26;++j){
        const float dx=centers_[i].x-centers_[j].x,dy=centers_[i].y-centers_[j].y;
        float d=std::hypot(dx,dy);
        spacing_[i][j]=d;
        const float tapD=collapsed ? std::hypot(dx,dy*tapYScale_) : d;
        substitution_[i][j]=i==j ? 0.f : tapD<=0.125f ? 0.42f : tapD<=0.195f ? 0.62f : 1.f;
    }
}

float Engine::key_sub_cost(char a, char b) const {
    if(a<'a'||a>'z'||b<'a'||b>'z')return a==b ? 0.f : 1.f;
    return substitution_[a-'a'][b-'a'];
}

float Engine::weighted_edit_distance(const std::string& a, const std::string& b) const {
    const size_t n = a.size(), m = b.size();
    if (n == 0) return static_cast<float>(m);
    if (m == 0) return static_cast<float>(n);
    // Only two previous rows are needed for adjacent transpositions.
    if(m>64) return 100.f; // input <=32, never within the edit budget
    float rows[3][65];
    for(size_t j=0;j<=m;++j)rows[0][j]=float(j)*0.85f;
    for (size_t i = 1; i <= n; ++i) {
        auto cur=rows[i%3], prev=rows[(i+2)%3], older=rows[(i+1)%3];
        cur[0]=float(i)*0.85f;
        for (size_t j = 1; j <= m; ++j) {
            float sub = key_sub_cost(a[i - 1], b[j - 1]);
            float del_cost = (i > 1 && a[i - 1] == a[i - 2]) ? 0.48f : 0.85f;
            float ins_cost = (j > 1 && b[j - 1] == b[j - 2]) ? 0.50f : 0.85f;
            float best = std::min({prev[j] + del_cost, cur[j - 1] + ins_cost, prev[j - 1] + sub});
            if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) {
                best = std::min(best, older[j - 2] + 0.52f);
            }
            cur[j] = best;
        }
    }
    return rows[n%3][m];
}

// Candidate callers only use distances inside their explicit <=1.75
// budget. Every insertion/deletion costs >=0.48, so more diagonal cells
// than the conservative radius cannot enter that budget. Preserve the
// original recurrence, arithmetic and transposition order in-band.
float Engine::bounded_candidate_distance(const std::string& a,const std::string& b,float budget) const {
    const size_t n=a.size(),m=b.size();
    if(n==0||m==0||n<5||m<5||budget>1.75f)return weighted_edit_distance(a,b);
    const size_t radius=budget>=1.4f?3:budget>=0.95f?2:1;
    if(m>64 || n>m+radius || m>n+radius)return 100.f;
    constexpr float inf=100.f;
    float rows[3][65];
    std::fill_n(rows[0],m+1,inf);
    std::fill_n(rows[1],m+1,inf);
    std::fill_n(rows[2],m+1,inf);
    for(size_t j=0;j<=std::min(radius,m);++j)rows[0][j]=float(j)*0.85f;
    float previousMin=0.f;
    for(size_t i=1;i<=n;++i){
        auto cur=rows[i%3],prev=rows[(i+2)%3],older=rows[(i+1)%3];
        std::fill_n(cur,m+1,inf);
        if(i<=radius)cur[0]=float(i)*0.85f;
        const size_t first=i>radius?i-radius:1,last=std::min(m,i+radius);
        const float del=(i>1 && a[i-1]==a[i-2])?0.48f:0.85f;
        float rowMin=cur[0];
        for(size_t j=first;j<=last;++j){
            const float sub=key_sub_cost(a[i-1],b[j-1]);
            const float ins=(j>1 && b[j-1]==b[j-2])?0.50f:0.85f;
            float best=std::min({prev[j]+del,cur[j-1]+ins,prev[j-1]+sub});
            if(i>1 && j>1 && a[i-1]==b[j-2] && a[i-2]==b[j-1])
                best=std::min(best,older[j-2]+0.52f);
            cur[j]=best;rowMin=std::min(rowMin,best);
        }
        // A transposition can jump two rows, so require both preceding
        // reachable row minima above budget before pruning.
        if(rowMin>budget && previousMin>budget)return inf;
        previousMin=rowMin;
    }
    return rows[n%3][m];
}

// Read-only, bounded statistical language model. No phrase text or network.
template<size_t N>
static float prior(const uint64_t (&data)[N],const std::string& phrase) {
    uint64_t key=uint64_t(fingerprint(phrase))<<8;
    const auto* p=std::lower_bound(data,data+N,key);
    return p!=data+N && (*p>>8)==(key>>8) ? float(*p&255)/255 : 0;
}

std::vector<Candidate> Engine::suggest(const std::string& token, const std::string& prev_word, size_t max_out, const std::vector<Point2D>& taps) const {
    return suggest_impl(token,prev_word,max_out,taps,true);
}

std::vector<Candidate> Engine::boundary_candidate(const std::string& token,const std::string& prev_word,const std::vector<Point2D>& taps) const {
    // Exactly the canonical width-three automatic decision, without the
    // manual-only fallback table expansion or copying unused strip items.
    if(!mapped_index() || token.empty())return {};
    auto results=suggest_impl(token,prev_word,3,taps,false);
    if(results.empty() || !results.front().auto_apply)return {};
    results.resize(1);
    return results;
}

std::vector<Candidate> Engine::gap_seam_suggestion(const std::string& token,const std::string& prev_word,
        const std::vector<Point2D>& taps,uint32_t mask) const {
    // Caller supplies the physical, unadjusted inter-row-gap markers; the
    // ranking points may have already received the normal learned bias.
    // Refuse any malformed/stale-sized mask, literal, learned/rejected word,
    // known entry or prior exact recovery table. No new vocabulary.
    const size_t n=token.size();
    if(!autocorrect_enabled_ || !mapped_index() || n<5 || n>25 || taps.size()!=n ||
       !mask || (mask>>n)!=0 || token.find_first_not_of("abcdefghijklmnopqrstuvwxyz")!=std::string::npos ||
       is_protected_token(token) || shell_literal_context(prev_word) ||
       lower_to_idx_.count(token) || personal_words_.count(token) || seeded_words_.count(token) ||
       rejected_pairs_.count(token) || contractions_.count(token) || split_phrases_.count(token) ||
       attested_literals::contains(token) || curated_literals::contains(token) || dialect_literals::contains(token) ||
       length_source_covered(token))return {};
    // The optional worker never ranks more than two marked positions.
    // This limit is a work budget, not a new confidence or lexical threshold.
    const uint32_t rest=mask&(mask-1);
    if(rest&&(rest&(rest-1)))return {};
    for(const auto& p:taps)if(!std::isfinite(p.x)||!std::isfinite(p.y)||p.x<0||p.x>1||p.y<0||p.y>1)return {};
    // A marked glyph must be a bottom-row letter. Endpoint or too-short
    // halves are later ignored as they cannot authorize a two-word split.
    for(size_t i=0;i<n;++i)if(mask&(uint32_t(1)<<i)){
        if(std::string_view("zxcvbnm").find(token[i])==std::string_view::npos)return {};
    }
    // The optional manual fallbacks in suggest_impl only add single-word
    // items in spare positions; they neither remove an existing split nor
    // change the canonical leading automatic decision. The guard above
    // already excludes the preserved literal/shell lanes. Reuse one
    // canonical width-three rank for both checks, instead of ranking twice.
    const uint32_t interior=mask&(((uint32_t(1)<<(n-2))-1)&~uint32_t(3));
    if(!interior)return {};
    const auto baseline=suggest_impl(token,prev_word,3,taps,false);
    if(!baseline.empty() && baseline.front().auto_apply)return {};
    std::string unique;
    for(size_t i=2;i+2<n;++i)if(mask&(uint32_t(1)<<i)){
        const auto left=token.substr(0,i),right=token.substr(i+1);
        auto stripped=left+right,expected=left+" "+right;
        auto points=taps;points.erase(points.begin()+i);
        // Manual-only expansions cannot add an exact two-word split or
        // displace an existing leading split.
        const auto ranked=suggest_impl(stripped,prev_word,3,points,false);
        if(ranked.empty() || to_lower_ascii(ranked.front().word)!=expected)continue;
        if(!unique.empty() && unique!=expected)return {}; // ambiguous seam
        unique=std::move(expected);
    }
    if(unique.empty()||std::any_of(baseline.begin(),baseline.end(),[&](const auto& c){return to_lower_ascii(c.word)==unique;}))return {};
    // Explicitly manual even if the stripped candidate would auto-apply.
    return {{std::move(unique),0.f,false}};
}

std::vector<Candidate> Engine::suggest_impl(const std::string& token,const std::string& prev_word,size_t max_out,const std::vector<Point2D>& taps,bool includeManual) const {
    // Attested literal-only forms must not become automatic rewrites merely
    // because the frequency/ranking lexicon lacks them. Do not add them as
    // candidates, change index weights, or prevent an explicit user choice.
    const bool shell=max_out>0 && !token.empty() && shell_literal_context(prev_word);
    const bool preserve=shell || (max_out>0 && token.size()>=3 && token.size()<=20 &&
        (attested_literals::contains(to_lower_ascii(token)) || curated_literals::contains(to_lower_ascii(token)) || dialect_literals::contains(to_lower_ascii(token))));
    if(preserve && (max_out==1 || !includeManual)) return {{token,10,false}};
    auto results=suggest_internal(token,prev_word,max_out,taps);
    if(preserve){
        const auto lower=to_lower_ascii(token);
        results.erase(std::remove_if(results.begin(),results.end(),[&](const auto& item){
            return to_lower_ascii(item.word)==lower;
        }),results.end());
        for(auto& item:results)item.auto_apply=false;
        results.insert(results.begin(),{token,10,false});
        if(results.size()>max_out)results.resize(max_out);
    }
    // A guessed change must never silently turn into a severe racial slur.
    // Exact user input, explicit manual selection and reviewed user fixes
    // remain available; the automatic decision and its fast path agree.
    for(auto& item:results)if(item.auto_apply){
        const auto proposed=to_lower_ascii(item.word);
        if((proposed=="nigger" || proposed=="nigga" || proposed=="niggaz" || proposed=="niggerhead") &&
           proposed!=to_lower_ascii(token))item.auto_apply=false;
    }
    // Productive inflection safety: a compact ranked lexicon can lack
    // regular forms of an ordinary known stem. Keep the raw literal and
    // leave the stem as an explicit manual choice. No new lexicon terms.
    if(!preserve && !results.empty() && results.front().auto_apply &&
       token.size()>=5 && token.size()<=20 && !is_protected_token(token)) {
        const auto& stem=results.front().word;
        // Every protected form extends its stem. Reject other edits before
        // probing the lexicon or constructing/comparing suffix candidates.
        if(stem.size()>=4 && token.size()>stem.size() && token.size()<=stem.size()+4 &&
           stem==to_lower_ascii(stem) && !lower_to_idx_.count(token) &&
           !personal_words_.count(token) && !rejected_pairs_.count(token)){
            const auto it=lower_to_idx_.find(stem);
            if(it!=lower_to_idx_.end() && !lexicon_[it->second].is_proper){
                auto end=[&](const char* suffix){size_t n=std::strlen(suffix);return stem.size()>=n && stem.compare(stem.size()-n,n,suffix)==0;};
                auto extends=[&](size_t prefix,const char* suffix){const size_t n=std::strlen(suffix);return token.size()==prefix+n && token.compare(0,prefix,stem,0,prefix)==0 && token.compare(prefix,n,suffix)==0;};
                const auto vowel=[](char c){return c=='a'||c=='e'||c=='i'||c=='o'||c=='u';};
                const size_t n=stem.size();
                const bool sibilant=end("s")||end("x")||end("z")||end("ch")||end("sh");
                const bool consonantY=end("y") && n>=5 && !vowel(stem[n-2]);
                const bool regularS=!sibilant && extends(n,"s");
                const bool regularES=(sibilant||end("o")) && extends(n,"es");
                const bool regularIES=consonantY && extends(n-1,"ies");
                const bool regularED=extends(n,"ed") || (end("e")&&extends(n,"d")) || (consonantY&&extends(n-1,"ied"));
                const bool regularING=extends(n,"ing") || (end("e")&&extends(n-1,"ing"));
                const char last=stem.back(),middle=stem[n-2],preceding=stem[n-3];
                const bool doubleFinal=!vowel(last)&&last!='w'&&last!='x'&&last!='y'&&vowel(middle)&&!vowel(preceding);
                const bool regularDouble=doubleFinal && token.size()>n && token[n]==last && token.compare(0,n,stem)==0 &&
                    ((token.size()==n+3&&token.compare(n+1,2,"ed")==0)||(token.size()==n+4&&token.compare(n+1,3,"ing")==0));
                if(regularS||regularES||regularIES||regularED||regularING||regularDouble){
                    for(auto& item:results)item.auto_apply=false;
                    results.erase(std::remove_if(results.begin(),results.end(),[&](const auto& item){return item.word==token;}),results.end());
                    results.insert(results.begin(),{token,10.f,false});
                    if(results.size()>max_out)results.resize(max_out);
                }
            }
        }
    }
    if(!includeManual)return results;
    // A unique one-edit neighbour in the existing licensed protection
    // tables may be useful as a *manual* suggestion when the ranked engine
    // has no candidate at all. This is deliberately not an auto-repair,
    // not a new ranked lexicon, and not a full dictionary scan. Never
    // promote a known literal, extend a word's boundaries, or compete
    // with an existing ranked/explicit technical result.
    const auto lower=to_lower_ascii(token);
    if(!preserve && mapped_index() && token==lower && max_out>=2 && results.empty() &&
       !personal_words_.count(lower) && !rejected_pairs_.count(lower) &&
       !lower_to_idx_.count(lower) && lower.size()>=7 && lower.size()<=18 &&
       lower.find_first_not_of("abcdefghijklmnopqrstuvwxyz")==std::string::npos &&
       !attested_literals::contains(lower) && !curated_literals::contains(lower) &&
       !dialect_literals::contains(lower)) {
        std::string winner;
        bool ambiguous=false;
        auto offer=[&](const std::string& w) {
            if(ambiguous || w==lower || w==winner)return;
            const bool exact=attested_literals::contains(w) ||
                curated_literals::contains(w) || dialect_literals::contains(w);
            if(!exact)return;
            if(!winner.empty()){ambiguous=true;return;}
            winner=w;
        };
        // A correction must preserve opening/ending keystrokes. Detect
        // repeated offers and abort at the second distinct exact spelling.
        for(size_t k=1;k+1<lower.size() && !ambiguous;++k){
            auto w=lower; w.erase(k,1); offer(w);
            if(k+2<lower.size()){w=lower;std::swap(w[k],w[k+1]);offer(w);}
            for(char c='a';c<='z'&&!ambiguous;++c){w=lower;w[k]=c;offer(w);}
        }
        for(size_t k=1;k<lower.size() && !ambiguous;++k)
            for(char c='a';c<='z'&&!ambiguous;++c){auto w=lower;w.insert(k,1,c);offer(w);}
        if(!ambiguous && !winner.empty() && !lower_to_idx_.count(winner))
            results.push_back({winner,0.f,false});
    }
    // A single adjacent interior transposition is unusually strong
    // mechanical evidence for a manual alternative. If the existing strip
    // has spare capacity, include one exact attested spelling without
    // suppressing any native ranked suggestion or forcing it at a boundary.
    if (!preserve && mapped_index() && max_out>=2 && results.size()<max_out &&
        token==lower && lower.size()>=8 && lower.size()<=18 &&
        !is_protected_token(lower) && !lower_to_idx_.count(lower) &&
        !personal_words_.count(lower) && !rejected_pairs_.count(lower) &&
        std::none_of(results.begin(),results.end(),[](const auto& c){return c.auto_apply;})) {
        std::string unique;
        bool ambiguous=false;
        for(size_t i=1;i+2<lower.size();++i) {
            if(lower[i]==lower[i+1])continue;
            auto swapped=lower;
            std::swap(swapped[i],swapped[i+1]);
            const bool exact=lower_to_idx_.count(swapped) ||
                attested_literals::contains(swapped) || curated_literals::contains(swapped) ||
                dialect_literals::contains(swapped) || personal_words_.count(swapped);
            if(!exact || swapped==unique)continue;
            if(!unique.empty()){ambiguous=true;break;}
            unique=swapped;
        }
        if(!ambiguous && !unique.empty() && !lower_to_idx_.count(unique) &&
           !personal_words_.count(unique) && !rejected_pairs_.count(unique) &&
           std::none_of(results.begin(),results.end(),[&](const auto& c){
               return to_lower_ascii(c.word)==unique; })) {
            // Swift adds the original literal at position one before
            // showing three buttons. Reserve the second native position
            // so the exact mechanical alternative is actually visible;
            // preserve the original leader and all existing native options.
            const auto pos=std::min<size_t>(1,results.size());
            const auto score=results.empty()?0.f:results.front().score-0.01f;
            results.insert(results.begin()+pos,{unique,score,false});
        }
    }
    // Leave elongated spellings literal. Offer a manual one-character repair
    // only for an internal triple consonant whose shortened form is already
    // in the ranked dictionary. Never touch a learned or rejected token.
    if (!preserve && mapped_index() && max_out>=2 && token==lower &&
        lower.size()>=8 && lower.size()<=18 && results.size()==1 &&
        results.front().word==token && !results.front().auto_apply &&
        !personal_words_.count(lower) && !rejected_pairs_.count(lower) &&
        !lower_to_idx_.count(lower) &&
        lower.find_first_not_of("abcdefghijklmnopqrstuvwxyz")==std::string::npos) {
        std::string repair;
        unsigned triples=0;
        for(size_t i=0;i<lower.size();) {
            size_t j=i+1;
            while(j<lower.size() && lower[j]==lower[i]) ++j;
            if(j-i>=3) {
                ++triples;
                if(j-i==3 && i>0 && j<lower.size() &&
                   std::string("aeiou").find(lower[i])==std::string::npos) {
                    auto shorter=lower; shorter.erase(i,1);
                    if(lower_to_idx_.count(shorter)) repair=shorter;
                }
            }
            i=j;
        }
        if(triples==1 && !repair.empty()) results.push_back({repair,0.f,false});
    }
    return results;
}

std::vector<Candidate> Engine::suggest_internal(const std::string& token, const std::string& prev_word, size_t max_out, const std::vector<Point2D>& taps) const {
    std::vector<Candidate> results;
    if(max_out==0)return results;
    // Empty token with explicit history means predict the next word, never edit.
    if(token.empty()){
        if(prev_word.empty())return results;
        const auto history=to_lower_ascii(prev_word);
        const auto last=history.substr(history.find_last_of(' ')+1);
        // Enumerate only observed continuations; never scan the dictionary
        // behind a space or rank the whole vocabulary from a single prefix.
        auto offer=[&](const std::string& w,float score){
            if(w==last || w.empty())return;
            std::string display=w=="i" ? "I" : w;
            if(display.rfind("i'",0)==0)display[0]='I';
            for(auto& item:results)if(item.word==display){item.score+=score;return;}
            results.push_back({display,score,false});
        };
        auto lookup=[&](const std::string& context,bool pair){
            auto key=fingerprint(context);
            auto end=std::end(dialogue::next);
            auto it=std::lower_bound(std::begin(dialogue::next),end,key,
                [](const auto& a,uint32_t b){return a.key<b;});
            for(;it!=end && it->key==key;++it)
                offer(it->word,(pair?0.34f:0.08f)+(pair?2.45f:1.16f)*it->score/255.f);
            Conversation::shared().each(context,[&](const auto& w,float p){
                offer(w,(pair?1.25f:0.25f)+(pair?3.f:1.4f)*p);
            });
        };
        lookup(last,false);
        if(history!=last)lookup(history,true);
        auto pair=bigrams_.find(last);
        if(pair!=bigrams_.end()) for(const auto& item:pair->second)
            if(item.second>0.65f)offer(item.first,item.second*.7f);
        std::sort(results.begin(),results.end(),[](const auto& a,const auto& b){
            return a.score==b.score ? a.word<b.word : a.score>b.score;
        });
        if(results.size()>max_out)results.resize(max_out);
        return results;
    }

    // Explicit two-part query. Never automatically delete across a space.
    // Only use the joined spelling when at least one part is unknown.
    auto gap=token.find(' ');
    if(gap!=std::string::npos && gap>=2 && token.size()>=gap+3 && token.size()<=19){
        auto left=token.substr(0,gap),right=token.substr(gap+1);
        if(!is_protected_token(left) && !is_protected_token(right) &&
           (!lower_to_idx_.count(left)||!lower_to_idx_.count(right)) &&
           !personal_words_.count(left) && !personal_words_.count(right) &&
           !rejected_pairs_.count(left) && !rejected_pairs_.count(right)){
            auto joined=left+right;
            auto options=suggest(joined,prev_word,3);
            for(auto& item:options){
                auto w=to_lower_ascii(item.word);
                if(w.size()!=joined.size() || w.find_first_not_of("abcdefghijklmnopqrstuvwxyz")!=std::string::npos)continue;
                if(w!=joined && (!item.auto_apply || bounded_candidate_distance(joined,w,0.65f)>0.65f))continue;
                if(w.compare(0,left.size(),left)!=0 && w.compare(left.size(),right.size(),right)!=0)continue;
                results.push_back({item.word,item.score,false});
                break;
            }
        }
        return results;
    }

    if (is_protected_token(token)) {
        results.push_back({token, 1.0f, false});
        return results;
    }

    std::string lower = to_lower_ascii(token);
    const auto history=to_lower_ascii(prev_word);
    const auto prev_lower=history.substr(history.find_last_of(' ')+1);
    const bool useNewContext=!prev_lower.empty() && lower.size()>=4 && !lower_to_idx_.count(lower) && !personal_words_.count(lower);
    const bool hasNewHistory=useNewContext && history!=prev_lower;
    const auto newPrevious=useNewContext?contextual70::prefix(prev_lower):0ULL;
    const auto newHistory=hasNewHistory?contextual70::prefix(history):0ULL;
    auto contextual=[&](const std::string& word){
        float bonus=Conversation::shared().bonus(history,prev_lower,word)+0.38f*prior(prior0,word);
        if(!prev_lower.empty()) bonus+=prior(prior1,prev_lower+" "+word);
        if(history!=prev_lower) bonus+=prior(prior2,history+" "+word);
        if(!prev_lower.empty()){
            auto key=fingerprint(prev_lower+" "+word);
            auto end=std::end(kn::data);
            auto it=std::lower_bound(std::begin(kn::data),end,key,[](auto& x,uint32_t k){return x.key<k;});
            if(it!=end && it->key==key)bonus+=1.65f*it->weight/255.f;
        }
        if(useNewContext && word.size()>=4 && word.size()+1>=lower.size() && word.size()<=lower.size()+1 && !word.empty() && word.front()==lower.front() && word.back()==lower.back()){
            bonus+=0.4f*contextual70::score(newPrevious,newHistory,hasNewHistory,word);
        }
        return bonus;
    };

    // Protect learned literals from replacement without losing longer completions.
    const bool keep = personal_words_.count(lower) || rejected_pairs_.count(lower);
    if (keep && max_out == 1) return {{token,10,false}};
    // Exact negative omission is stronger than a fuzzy contraction
    // or a contextual bigram. In particular wasnt/hasnt and couldnt/wouldnt
    // share suffixes and were vulnerable to unordered-map iteration order.
    auto negative=contractions_.find(lower);
    if(!keep && negative!=contractions_.end() && lower.size()>=4 &&
       lower.compare(lower.size()-2,2,"nt")==0) {
        results.push_back({negative->second,12.f,autocorrect_enabled_});
        if(max_out>1)results.push_back({token,2.f,false});
        return results;
    }
    // Context can suggest alternatives but must not silently overwrite a known word.
    if(!keep && token==lower && lower.size()>=3 && lower.size()<=12){
        auto id=lower_to_idx_.find(lower);
        const bool known=id!=lower_to_idx_.end();
        auto offer=[&](std::string word){
            results.push_back({word,12,autocorrect_enabled_});
            if(max_out>1)results.push_back({token,1,false});
        };
        auto bi=bigrams_.find(prev_lower);
        if(bi!=bigrams_.end() && (!known || (max_out>1 && lexicon_[id->second].log_freq<3.2f))){
            float best=0;std::string winner;
            for(auto& pair:bi->second){
                auto w=pair.first;w.erase(std::remove(w.begin(),w.end(),char(39)),w.end());
                if(pair.second<2.5f || w==lower || w.front()!=lower.front())continue;
                float d=bounded_candidate_distance(lower,w,1.f);
                if(d<=1.f && pair.second-d>best){winner=pair.first;best=pair.second-d;}
            }
            if(!winner.empty()){
                if(known){
                    results.push_back({token,12,false});
                    results.push_back({winner,11,false});
                } else offer(winner);
                return results;
            }
        }
        if(!known){
            for(auto& pair:contractions_){
                auto& w=pair.first;
                if(w.size()<4 || w.substr(w.size()-2)!="nt" || lower.size()>w.size() || lower.size()+1<w.size())continue;
                if(lower.back()!='t' && lower[lower.size()-2]!='n')continue;
                if(bounded_candidate_distance(lower,w,1.35f)<=1.35f && lower.substr(1,2)==w.substr(1,2)){
                    offer(pair.second);return results;
                }
            }
            std::vector<std::string> swaps;
            for(size_t j=1;j<lower.size();++j){
                auto w=lower;std::swap(w[j-1],w[j]);
                if(w!=lower && lower_to_idx_.count(w) &&
                   lexicon_[lower_to_idx_.at(w)].log_freq>=4.75f &&
                   std::find(swaps.begin(),swaps.end(),w)==swaps.end())swaps.push_back(w);
            }
            if(swaps.size()==1){offer(swaps[0]);return results;}
            if(swaps.size()>1){
                // Several equally plausible permutations of exactly the same
                // letters: do not choose whichever swap was enumerated first.
                std::sort(swaps.begin(),swaps.end(),[&](const auto& a,const auto& b){
                    float x=lexicon_[lower_to_idx_.at(a)].log_freq+contextual(a);
                    float y=lexicon_[lower_to_idx_.at(b)].log_freq+contextual(b);
                    return x==y ? a<b : x>y;
                });
                results.push_back({token,12,false});
                for(const auto& w:swaps)if(results.size()<max_out)results.push_back({w,11,false});
                return results;
            }
        }
    }
    // Missing space after a negative modal. Accept a stray bottom-row
    // letter at the word break only with a complete, common second word.
    if (!keep && !lower_to_idx_.count(lower) && lower.size()>=9 && lower.size()<=15) {
        for (const char* suffix: {"have","need","send","work","take","make","want","know","like"}) {
            const size_t n=std::char_traits<char>::length(suffix);
            if(lower.compare(lower.size()-n,n,suffix)!=0)continue;
            auto left=lower.substr(0,lower.size()-n);
            if (left.size()>2 && std::string("vbnm").find(left.back())!=std::string::npos &&
                left[left.size()-2]!='n') left.pop_back();
            if(left.size()<5 || left[left.size()-2]!='n' ||
               (left.back()!='t' && key_sub_cost(left.back(),'t')>0.43f)) continue;
            left.back()='t';
            for(const std::string stem:{"should","could","would","might","must","need","does","did","was","were"}) {
                if(left.front()!=stem.front() || std::abs(int(stem.size()+2)-int(left.size()))>1) continue;
                const auto form=stem+"nt";
                if (!contractions_.count(form) || bounded_candidate_distance(left,form,0.86f)>0.86f) continue;
                results.push_back({contractions_.at(form)+" "+suffix,10,autocorrect_enabled_});
                if(max_out>1) results.push_back({token,2,false});
                return results;
            }
        }
    }
    // 1. Contraction restoration (dont -> don't, im -> I'm, etc.)
    auto con_it = contractions_.find(lower);
    if (!keep && con_it != contractions_.end()) {
        auto rej = rejected_pairs_.find(lower);
        bool rejected = (rej != rejected_pairs_.end() && rej->second.count(to_lower_ascii(con_it->second)) > 0);
        if (!rejected) {
            results.push_back({con_it->second, 12.0f, autocorrect_enabled_});
            if (results.size() < max_out) results.push_back({token, 2.0f, false});
            return results;
        }
    }

    // 2. Missed-space split phrases (inthe -> in the, thankyou -> thank you, alot -> a lot)
    auto sp_it = split_phrases_.find(lower);
    if (!keep && sp_it != split_phrases_.end()) {
        results.push_back({sp_it->second, 11.5f, autocorrect_enabled_});
        if (results.size() < max_out) results.push_back({token, 2.0f, false});
        return results;
    }

    bool valid=keep || lower_to_idx_.count(lower);
    if(valid && max_out==1)return {{token,10,false}};
    if(valid) results.push_back({token,10,false});
    // IDs are dense and bounded by the live lexicon. A lazy bitset avoids
    // per-candidate hash-node allocation and duplicate probes. Preserve
    // all candidates; score sorting below remains the tie-break authority.
    struct CandidateIds {
        size_t capacity;
        std::vector<uint64_t> flags;
        std::vector<uint32_t> order;
        explicit CandidateIds(size_t n):capacity(n){}
        bool count(uint32_t id) const {return id<capacity && !flags.empty() && (flags[id/64]&(uint64_t(1)<<(id%64)));}
        void insert(uint32_t id){
            if(id>=capacity)return;
            if(flags.empty()){flags.resize((capacity+63)/64);order.reserve(128);}
            auto& f=flags[id/64];const auto bit=uint64_t(1)<<(id%64);
            if(!(f&bit)){f|=bit;order.push_back(id);}
        }
        size_t size() const{return order.size();}
        auto begin() const{return order.begin();}
        auto end() const{return order.end();}
    } cand_ids(lexicon_.size());
    auto lookupDelete=[&](const std::string& key,const uint64_t *start,size_t count){
        if(!count)return;
        uint64_t prefix=uint64_t(fingerprint(key))<<32;
        const auto *end=start+count;
        for(auto p=std::lower_bound(start,end,prefix);p!=end && (*p>>32)==(prefix>>32);++p){
            uint32_t id=uint32_t(*p);
            if(id<lexicon_.size())cand_ids.insert(id);
        }
    };
    auto collect=[&](const std::string& key){
        if(indexMapping_)lookupDelete(key,single_,singleCount_);
        else lookupDelete(key,delete_index_.data(),delete_index_.size());
    };
    if (!valid && lower.size()>1) {
    const auto prefix=lower.substr(0,7);
    if(lower.size()>=6 && lower.size()<=28){
        auto second=[&](const std::string& k){
            if(indexMapping_)lookupDelete(k,dual_,dualCount_);
            else lookupDelete(k,second_deletes_.data(),second_deletes_.size());
        };
        second(prefix);
        for(size_t j=0;j<prefix.size();++j){
            auto d=prefix;d.erase(j,1);second(d);
            for(size_t k=j;k<d.size();++k){
                auto dd=d;dd.erase(k,1);second(dd);
                if(lower.size()>=7)collect(dd);
                if(auto i=lower_to_idx_.find(dd);i!=lower_to_idx_.end())cand_ids.insert(i->second);
            }
        }
    }
    // Direct lookup of query as a 1-delete of a longer dictionary word (handles missing-letter typos like "mornng", "wrking")
    collect(prefix);
    // Lookup each 1-delete of query (handles extra-letter, 1-sub, and adjacent-transposition typos!)
    for (size_t i = 0; i < lower.size(); ++i) {
        std::string del = lower.substr(0, i) + lower.substr(i + 1);
        if (auto exact = lower_to_idx_.find(del); exact != lower_to_idx_.end()) {
            cand_ids.insert(exact->second);
        }
        if(i<7)collect(prefix.substr(0,i)+prefix.substr(i+1));
    }
    // Adjacent transpositions explicitly checked (catches teh->the, recieve->receive, lamo->lmao, brhu->bruh)
    for (size_t i = 0; i + 1 < lower.size(); ++i) {
        std::string sw = lower;
        std::swap(sw[i], sw[i + 1]);
        if (auto exact = lower_to_idx_.find(sw); exact != lower_to_idx_.end()) {
            cand_ids.insert(exact->second);
        }
        collect(sw);
    }

    }
    // Search only prefixes present in the sorted lexicon. One extra contact
    // may be skipped. Standard delete retrieval also supplies missing letters.
    const bool spatial = !valid && taps.size()==lower.size() && lower.size()>=3 &&
        std::all_of(taps.begin(),taps.end(),[](auto p){return p.x>=0 && p.x<=1 && p.y>=0 && p.y<=1;});
    // Compute the same float operations once for each physical contact,
    // instead of repeating hash lookups for every beam and lexicon path.
    std::array<std::array<float,26>,32> tapDistance;
    if(spatial)for(size_t i=0;i<taps.size();++i)for(int c=0;c<26;++c){
        const float dx=(taps[i].x-centers_[c].x)*10.f,dy=(taps[i].y-centers_[c].y)*6.1f*tapYScale_;
        tapDistance[i][c]=dx*dx+dy*dy;
    }
    auto distance2 = [&](size_t i, char letter) {
        if(!spatial || i>=taps.size() || letter<'a' || letter>'z')return 100.f;
        return tapDistance[i][letter-'a'];
    };
    if(spatial){
        struct Path { float cost; std::string prefix; bool skipped; };
        std::vector<Path> beam{{0,"",false}},next;
        next.reserve(128);
        for(size_t i=0;i<lower.size() && !beam.empty();++i){
            next.clear();
            float home=distance2(i,lower[i]);
            for(const auto& path:beam){
                if(!path.skipped && lower.size()>=5)
                    next.push_back({path.cost+0.78f,path.prefix,true});
                for(char ch='a';ch<='z';++ch){
                    float delta=distance2(i,ch)-home;
                    if(ch!=lower[i] && (home>1 || delta>0.60f))continue;
                    auto prefix=path.prefix+ch;
                    if(indexMapping_){
                        marisa::Agent a;a.set_query(prefix.data(),prefix.size());
                        if(!lower_to_idx_.trie.predictive_search(a))continue;
                        if(i+1==lower.size() && lower_to_idx_.count(prefix))cand_ids.insert(lower_to_idx_.at(prefix));
                        next.push_back({path.cost+delta+(ch!=lower[i]?0.12f:0.f),prefix,path.skipped});
                        continue;
                    }
                    auto pos=std::lower_bound(alphabetical_.begin(),alphabetical_.end(),prefix,
                        [&](auto id,const auto& text){return lexicon_[id].lower<text;});
                    if(pos==alphabetical_.end())continue;
                    const auto& match=lexicon_[*pos].lower;
                    if(match.compare(0,prefix.size(),prefix)!=0)continue;
                    if(i+1==lower.size() && match==prefix)cand_ids.insert(*pos);
                    next.push_back({path.cost+delta+(ch!=lower[i]?0.12f:0.f),std::move(prefix),path.skipped});
                }
            }
            if(next.size()>24){
                std::partial_sort(next.begin(),next.begin()+24,next.end(),[](const Path& a,const Path& b){
                    return a.cost==b.cost?a.prefix<b.prefix:a.cost<b.cost;
                });
                next.resize(24);
            }
            beam.swap(next);
        }
    }
    struct Scored { std::string word; std::string lower; float dist; float score; bool seedDuplicate=false; };
    std::vector<Scored> scored;
    scored.reserve(cand_ids.size());

    float max_dist = (lower.size() <= 3) ? 1.15f : 1.75f;
    for (uint32_t id : cand_ids) {
        const auto& e = lexicon_[id];
        int len_diff = std::abs(static_cast<int>(e.lower.size()) - static_cast<int>(lower.size()));
        if (len_diff > 2) continue;
        float d = bounded_candidate_distance(lower, e.lower);
        if(lower.size()>=9 && !len_diff && e.log_freq>=3.9f && !e.is_proper){
            auto a=lower.find_first_not_of("abcdefghijklmnopqrstuvwxyz");
            if(a==std::string::npos){
                size_t first=0,last=lower.size()-1;
                while(first<last && lower[first]==e.lower[first])++first;
                while(last>first && lower[last]==e.lower[last])--last;
                if(last>first+1 && lower[first]==e.lower[last] && lower[last]==e.lower[first] &&
                   lower.compare(first+1,last-first-1,e.lower,first+1,last-first-1)==0)d=0.52f;
            }
        }
        if (d <= max_dist) {
            auto rej_it = rejected_pairs_.find(lower);
            if (rej_it != rejected_pairs_.end() && rej_it->second.count(e.lower) > 0) continue;

            float bigram_boost = 0.0f;
            auto bi = bigrams_.find(prev_lower);
            if (bi != bigrams_.end()) {
                auto bi2 = bi->second.find(e.lower);
                if (bi2 != bi->second.end()) bigram_boost = bi2->second;
            }
            float personal_boost = (pinned_words_.count(e.lower) ? 1.2f : 0.0f) +
                                   (accepted_counts_.count(e.lower) ? std::min(1.0f,accepted_counts_.at(e.lower)*0.15f) : 0.0f);
            const bool common=everyday_.count(e.lower);
            const float frequency=common ? std::max(e.log_freq,4.25f) : e.log_freq;
            float sc = frequency + contextual(e.lower) + bigram_boost + personal_boost - d * 3.1f;
            // Swapped taps preserve every letter. Favour a single swap over
            // unrelated neighbours, without rewriting valid or pinned words.
            if(d==0.52f && !e.is_proper && (lower.size()>=6 || (lower.size()>=4 && frequency>=4.25f)))
                sc+=std::clamp(0.74f+(frequency-3.18f)*0.45f,0.7f,1.56f);
            if(spatial && len_diff<=1){
                // Align both sides of a missing or stray contact before comparing
                // offsets. Ignore transpositions whose cheaper path is non-linear.
                float bestCost=100.f, bestEvidence=0;
                size_t count=std::min(lower.size(),e.lower.size());
                for(size_t gap=0;gap<=(len_diff?count:0);gap++){
                    float cost=len_diff?0.85f:0.f,evidence=0;
                    for(size_t k=0;k<count;k++){
                        size_t a=k+(k>=gap && lower.size()>count), b=k+(k>=gap && e.lower.size()>count);
                        if(lower[a]==e.lower[b])continue;
                        cost+=key_sub_cost(lower[a],e.lower[b]);
                        if(cost>bestCost)break;
                        float delta=distance2(a,e.lower[b])-distance2(a,lower[a]);
                        evidence+=std::clamp((0.48f-delta)*2.f,-0.9f,1.f);
                    }
                    if(cost<bestCost || (cost==bestCost && evidence>bestEvidence)){
                        bestCost=cost;bestEvidence=evidence;
                    }
                }
                if(bestCost<=d+0.001f)sc+=std::clamp(bestEvidence,-1.4f,1.4f);
            }
            if(lower.size()>=6 && e.lower.size()>=6 && (common || e.log_freq>=3.6f)) {
                if(lower.front()==e.lower.front())sc+=0.22f;
                if(lower.back()==e.lower.back())sc+=0.23f;
                if(lower.substr(0,2)==e.lower.substr(0,2))sc+=0.12f;
            }
            // An omitted interior letter usually preserves a plural suffix.
            // Require the singular to exist and the stem to match up to the gap.
            if(lower.size()>=6 && lower.back()=='s' && e.lower.size()==lower.size()+1 &&
               e.lower.back()=='s' && d<=0.88f && e.log_freq>=4.f &&
               e.lower.compare(0,3,lower,0,3)==0 &&
               lower_to_idx_.count(e.lower.substr(0,e.lower.size()-1))) sc+=0.86f;
            scored.push_back({e.word, e.lower, e.is_proper ? 2.f : d, sc});
        }
    }

    // Score apostrophe-free variants with the same key distances as
    // ordinary candidates. Keep valid spellings and proper names intact.
    if(!valid && lower.size()>=4 && lower.size()<=9) {
        for(const auto& form:contractions_){
            auto& plain=form.first;
            if(plain.size()<4 || std::abs(int(plain.size())-int(lower.size()))>1)continue;
            if(plain.front()!=lower.front() && plain.back()!=lower.back())continue;
            float d=bounded_candidate_distance(lower,plain,0.86f);
            bool negative=plain.size()>=4 && plain.compare(plain.size()-2,2,"nt")==0;
            bool omission=negative && plain.size()==lower.size()+1 &&
                          lower.compare(lower.size()-2,2,"nt")==0 && plain.front()==lower.front();
            if(d>0.63f && !(omission && d<=0.86f))continue;
            bool safe=(negative || plain.size()>=6) && (omission || d<=0.63f);
            scored.push_back({form.second,to_lower_ascii(form.second),safe ? d : 2.f,
                              (safe?4.8f:3.4f)-d*2.85f+contextual(plain)});
        }
    }
    // Prefix and same-length custom candidates both require the same
    // initial byte. Only walk that exact contiguous node range; no change
    // to the scoring/seed checks or dictionary candidates.
    const auto initial=static_cast<unsigned char>(lower.front());
    auto customStart=std::lower_bound(customByInitial_.begin(),customByInitial_.end(),initial,
        [](const CustomEntry* entry,unsigned char byte){return static_cast<unsigned char>(entry->first.front())<byte;});
    for(auto it=customStart;it!=customByInitial_.end()&&static_cast<unsigned char>((*it)->first.front())==initial;++it){
        const auto& pair=**it;
        bool prefix=pair.first.find(lower)==0;
        if(!prefix && pair.first.size()!=lower.size())continue;
        float d=prefix ? 0 : bounded_candidate_distance(lower,pair.first,1.f);
        // Mark a redundant built-in manual candidate when the dictionary
        // independently supplies exactly the same ordinary spelling with
        // one-edit evidence. Do not change personal/pinned/accepted entries.
        bool redundant=false;
        if(d<1 && !valid && lower.size()>=3 && seeded_words_.count(pair.first) &&
           !pinned_words_.count(pair.first) && !accepted_counts_.count(pair.first) &&
           pair.second==pair.first) {
            auto id=lower_to_idx_.find(pair.first);
            redundant=id!=lower_to_idx_.end()&&!lexicon_[id->second].is_proper &&
                std::any_of(scored.begin(),scored.end(),[&](const Scored& c){
                    return c.lower==pair.first && c.word==pair.second && c.dist<=0.88f;
                });
        }
        if(d<1) scored.push_back({pair.second,pair.first,2,
            (lower.size()<=2 && !pinned_words_.count(pair.first) && !accepted_counts_.count(pair.first) ? 0.25f : 4.7f)-d+(pinned_words_.count(pair.first)?1.f:0.f),redundant});
    }
    // Let common completions compete even when outside the alphabetic scan cap.
    if(lower.size()<=5 && !lower.empty() && lower.front()>='a' && lower.front()<='z'){
        // All other first-letter buckets could never match the prefix.
        // Preserve exact lexicon-ID order among the matching bucket.
        for(auto id:frequentByFirst_[lower.front()-'a']){
            auto spelling=lexicon_.lowerView(id);
            if(spelling.size()<=lower.size() || spelling.compare(0,lower.size(),lower)!=0 || cand_ids.count(id)) continue;
            const auto &e=lexicon_[id];
            float bonus=0;
            auto bi=bigrams_.find(prev_lower);
            if(bi!=bigrams_.end() && bi->second.count(e.lower))bonus=bi->second.at(e.lower);
            scored.push_back({e.word,e.lower,2,std::max(4.0f,e.log_freq)+contextual(e.lower)+bonus-2.6f-0.05f*(e.lower.size()-lower.size())});
            cand_ids.insert(id);
        }
    }
    if(!valid && lower.size()>=6){
        for(size_t cut=2;cut+2<=lower.size();++cut){
            auto left=lower.substr(0,cut),right=lower.substr(cut);
            if(!lower_to_idx_.count(left) || !lower_to_idx_.count(right))continue;
            const auto& a=lexicon_[lower_to_idx_.at(left)];
            const auto& b=lexicon_[lower_to_idx_.at(right)];
            if(a.is_proper || b.is_proper)continue;
            bool bothCommon=(a.log_freq>=3.5f || everyday_.count(left)) &&
                            (b.log_freq>=3.5f || everyday_.count(right));
            if(left=="itna" && bigrams_.at(left).count(right)){
                scored.push_back({left+" "+right,left+" "+right,.5f,9.f});
                continue;
            }
            if(!bothCommon && (left.size()<3 || right.size()<3))continue;
            auto phrase=left+" "+right;
            auto bi=bigrams_.find(left);
            bool familiar=bi!=bigrams_.end() && bi->second.count(right);
            float evidence=prior(prior1,phrase);
            float link=Conversation::shared().bonus(left,left,right);
            bool strong=bothCommon && (familiar || evidence>=0.48f || link>=0.4f);
            scored.push_back({phrase,phrase,strong ? 0.6f : 2.f,
                (bothCommon?1.7f:0.52f)+1.6f*evidence+link+(familiar ? 2.f : 0.f)+contextual(left)});
        }
    }
    // A missing space and a keyboard slip can occur in the same gesture.
    // Only use high-confidence phrases and require one intact half.
    if(!valid && lower.size()>=7 && lower.size()<=17) {
        for(const auto& first:bigrams_)for(const auto& second:first.second) {
            const auto& a=first.first;
            const auto& b=second.first;
            if(second.second<1.5f || a.size()+b.size()!=lower.size() ||
               (lower.compare(0,a.size(),a)!=0 && lower.compare(a.size(),b.size(),b)!=0))continue;
            auto joined=a+b;
            if(joined==lower)continue;
            float d=bounded_candidate_distance(lower,joined,0.65f);
            if(d<=0.65f){
                auto phrase=a+" "+b;
                scored.push_back({phrase,phrase,0.85f,3.3f-1.6f*d+contextual(a)});
            }
        }
    }
    std::vector<uint32_t> prefixIDs;
    if(indexMapping_){
        marisa::Agent a;a.set_query(lower.data(),lower.size());
        while(prefixIDs.size()<128 && lower_to_idx_.trie.predictive_search(a))prefixIDs.push_back(lower_to_idx_.ids[a.key().id()]);
    }
    const auto& sorted=indexMapping_?prefixIDs:alphabetical_;
    auto start=indexMapping_?sorted.begin():std::lower_bound(alphabetical_.begin(),alphabetical_.end(),lower,[&](auto i,const auto& k){return lexicon_[i].lower<k;});
    for(int n=0;start!=sorted.end() && n<128;++start,++n){
        const auto &e=lexicon_[*start];
        if(e.lower.compare(0,lower.size(),lower)!=0) break;
        if(e.lower==lower || cand_ids.count(*start)) continue;
        scored.push_back({e.word,e.lower,2,e.log_freq+contextual(e.lower)-2.6f-0.05f*(e.lower.size()-lower.size())});
    }
    // When the exact prefix is already damaged, offer a completion for a
    // single neighbouring-key slip. Never auto-apply these speculative endings.
    if (!valid && lower.size()>=4 && lower.size()<=12 && max_out>1 &&
        std::none_of(scored.begin(),scored.end(),[](const Scored& c){return c.dist<0.90f;})) {
        for(auto id:completions_[lower.front()-'a']){
            auto spelling=lexicon_.lowerView(id);
            if(spelling.size()<=lower.size() || spelling.size()>lower.size()+5 ||
               spelling.front()!=lower.front() || (lower.size()<7 && cand_ids.count(id))) continue;
            size_t diff=0;
            for(size_t i=1;i<lower.size() && diff<2;++i){
                if(lower[i]==spelling[i])continue;
                diff+=(lower.size()>=7 || key_sub_cost(lower[i],spelling[i])<=0.62f) ? 1 : 2;
            }
            if(diff==1) {
                const auto& e=lexicon_[id];
                scored.push_back({e.word,e.lower,2.0f,e.log_freq+contextual(e.lower)-(lower.size()>=7 ? 2.35f : 3.7f)-0.14f*(e.lower.size()-lower.size())});
            }
        }
    }
    // Preserve names, but require more than a letter or two for completion.
    if(lower.size()<=2){
        for(auto w:{"the","and","that","this","in","is","it","are","for","have","had","you","be","been","but","so","not","on","to","we","of","with"}){
            std::string word=w;
            if(word.size()>lower.size() && word.compare(0,lower.size(),lower)==0 && !keep)
                scored.push_back({word,word,2.f,3.8f+contextual(word)+(word=="the" || word=="and" ? 2.f:0.f)});
        }
        for(auto& c:scored){
            auto it=lower_to_idx_.find(c.lower);
            if(it!=lower_to_idx_.end() && lexicon_[it->second].is_proper && !pinned_words_.count(c.lower))c.score-=3.f;
            if(c.lower.compare(0,lower.size(),lower)==0 && everyday_.count(c.lower))c.score+=1.1f;
        }
    }
    std::sort(scored.begin(), scored.end(), [](const Scored& a, const Scored& b) { return a.score == b.score ? a.word < b.word : a.score > b.score; });
    // An unrelated spelling must not win merely because a seed duplicate
    // was removed. Suppress a leader's self-competition only if its
    // unboosted dictionary evidence independently remains first against
    // EVERY other candidate. Leave all other candidates and thresholds.
    if(!scored.empty() && seeded_words_.count(scored.front().lower)) {
        const auto leader=scored.front().word;
        const auto redundant=[&](const Scored& c){return c.seedDuplicate&&c.word==leader;};
        const auto independent=std::find_if(scored.begin(),scored.end(),[&](const Scored& c){return !redundant(c);});
        if(independent!=scored.end() && independent->word==leader && independent->dist<=0.88f &&
           std::any_of(scored.begin(),scored.end(),redundant)) {
            scored.erase(std::remove_if(scored.begin(),scored.end(),redundant),scored.end());
        }
    }

    for (size_t i = 0; i < scored.size() && results.size() < max_out; ++i) {
        if (keep && (scored[i].lower.size() <= lower.size() ||
                     scored[i].lower.compare(0,lower.size(),lower)!=0)) continue;
        if (auto rejected = rejected_pairs_.find(lower); rejected != rejected_pairs_.end() &&
            rejected->second.count(scored[i].lower)) continue;
        bool auto_ok = false;
        if (!valid && i == 0 && autocorrect_enabled_ && lower.size() >= 3) {
            float margin = (scored.size() > 1) ? (scored[0].score - scored[1].score) : 2.0f;
            // Short inputs and competing single edits need stronger evidence.
            const bool ambiguous = scored.size()>1 && scored[1].dist<=0.86f;
            const float threshold = ambiguous ? (lower.size()<=5 ? 1.35f : 0.94f) : 0.54f;
            const auto& leader=scored[0];
            // More than one edit needs corroboration from both ends of a long
            // word and a clear margin. Never force a completion or a proper name.
            if(lower.size()>=6 && leader.lower.size()>=7 && leader.dist>0.88f &&
               leader.dist<=1.48f && leader.lower.front()==lower.front() &&
               leader.lower.back()==lower.back() && margin>=0.98f && leader.score>0.22f &&
               (everyday_.count(leader.lower) || (lower_to_idx_.count(leader.lower) &&
                 lexicon_[lower_to_idx_.at(leader.lower)].log_freq>=3.5f)))auto_ok=true;
            // A single adjacent slip is much stronger evidence than a
            // deletion. Require a clear lead, particularly for short words.
            const bool neighbour = leader.dist <= 0.63f && leader.dist!=0.52f && leader.lower.size()==lower.size();
            if (neighbour && leader.score>=1.65f && leader.lower.front()==lower.front()) {
                if (lower.size()>=4 && margin>=1.10f) auto_ok=true;
                if (lower.size()==3 && leader.score>=3.0f && margin>=1.15f &&
                    (leader.score>=3.85f || (leader.score>=3.3f && margin>=1.45f && leader.lower.back()==lower.back()) || (bigrams_.count(prev_lower) &&
                     bigrams_.at(prev_lower).count(leader.lower)))) auto_ok=true;
            }
            // Multiple distinct near-edge taps need mutually consistent
            // physical evidence. Reject centre strikes and distant contacts.
            if(spatial && lower.size()>=4 && leader.lower.size()==lower.size() &&
               leader.dist>0.88f && leader.dist<=1.75f && leader.score>1.22f &&
               margin>=1.05f && lower_to_idx_.count(leader.lower)) {
                const auto& candidate=lexicon_[lower_to_idx_.at(leader.lower)];
                int misses=0;
                float total=0,worst=0;
                for(size_t k=0;k<lower.size();++k)if(lower[k]!=leader.lower[k]){
                    float delta=distance2(k,leader.lower[k])-distance2(k,lower[k]);
                    total+=delta;
                    worst=std::max(delta,worst);
                    ++misses;
                }
                if(!candidate.is_proper && (candidate.log_freq>=3.75f || everyday_.count(leader.lower)) &&
                   misses>=2 && misses<=3 && worst<0.51f && total<0.32f*misses)auto_ok=true;
            }
            // Two near-row substitutions can be real fast-thumb errors
            // even if the accidental key was hit centrally. Do not let the
            // spatial penalty alone veto an exceptionally strong ordinary
            // word: demand two exact horizontal neighbours, a matching
            // opening, high frequency, a clear lead, and coherent contacts.
            // Never broaden this to short strings, proper names, valid
            // literals, arbitrary edits or learned/rejected vocabulary.
            if(spatial && !auto_ok && lower.size()>=6 &&
               leader.lower.size()==lower.size() && leader.dist>=0.80f && leader.dist<=0.85f &&
               leader.lower.compare(0,2,lower,0,2)==0 && leader.score>=0.72f && margin>=1.65f &&
               everyday_.count(leader.lower) && lower_to_idx_.count(leader.lower) &&
               // If another same-length word also explains both strikes
               // within the same edit budget, let the user choose regardless
               // of its frequency. High frequency alone is not proof.
               std::none_of(scored.begin()+1,scored.end(),[&](const Scored& other){
                   return other.lower.size()==lower.size() && other.dist<=0.85f;
               })) {
                const auto& candidate=lexicon_[lower_to_idx_.at(leader.lower)];
                if(!candidate.is_proper && candidate.log_freq>=4.30f) {
                    int misses=0;bool coherent=true;
                    for(size_t k=0;k<lower.size();++k)if(lower[k]!=leader.lower[k]) {
                        ++misses;
                        if(key_sub_cost(lower[k],leader.lower[k])>0.42f ||
                           distance2(k,lower[k])>0.45f ||
                           distance2(k,leader.lower[k])-distance2(k,lower[k])>1.15f) {
                            coherent=false;break;
                        }
                    }
                    if(coherent && misses==2)auto_ok=true;
                }
            }
            if (scored[0].dist <= 0.88f && margin >= threshold && scored[0].score >= (lower.size()>=6 ? 0.96f : 1.45f) && (lower.size()>3 || scored[0].dist==0.52f || margin>1.8f)) {
                auto_ok = true;
            }
            std::array<float,8> features{std::min(4.f,margin),leader.dist,leader.score,
                float(std::min<size_t>(12,lower.size())),float(ambiguous),float(leader.lower.front()==lower.front()),
                float(leader.lower.back()==lower.back()),float(leader.dist==0.52f)};
#ifdef SYNAPSE_TRAIN
            trainingRow('T',leader.word,features);
#else
            float odds=synapse::tap[8];
            for(int j=0;j<8;j++) odds+=features[j]*synapse::tap[j];
            if(spatial && ambiguous && odds< -1.8f && leader.dist!=0.52f && leader.score<2.4f)auto_ok=false;
            if(odds>3.f && leader.dist<=0.86f && lower.size()>=6 && margin>=0.75f && leader.score>0.45f &&
               (spatial || everyday_.count(leader.lower)))auto_ok=true;
#endif
            if(leader.dist<=1.f && lower.size()>=6 && margin>=1.35f &&
               leader.lower.size()==lower.size() && leader.score>0.9f &&
               (everyday_.count(leader.lower) || (lower_to_idx_.count(leader.lower) &&
                lexicon_[lower_to_idx_.at(leader.lower)].log_freq>=3.9f)))auto_ok=true;
            // Be conservative when the winning edit removes an outer
            // keystroke, changes the opening letter, or is a rare neighbour
            // while another dictionary word explains *all* typed keystrokes
            // as an omitted interior letter. Require positive touch evidence
            // to override this competing explanation.
            if(auto_ok && lower.size()>=4 && lower.size()<=9) {
                const auto& w=leader.lower;
                bool boundaryDrop=w.size()+1==lower.size() &&
                    (lower.substr(1)==w || lower.substr(0,w.size())==w) &&
                    !(lower[0]==lower[1] || lower.back()==lower[lower.size()-2]);
                bool changedStart=w.size()==lower.size() && w.front()!=lower.front() && leader.dist!=0.52f;
                auto id=lower_to_idx_.find(w);
                bool rareNeighbour=w.size()==lower.size() && leader.dist!=0.52f && id!=lower_to_idx_.end() &&
                    !everyday_.count(w) && lexicon_[id->second].log_freq<3.7f;
                bool positive=false;
                if(spatial && w.size()==lower.size()) {
                    for(size_t k=0;k<lower.size();++k)if(w[k]!=lower[k] &&
                       distance2(k,w[k])+0.15f<distance2(k,lower[k]))positive=true;
                }
                if((boundaryDrop || changedStart || rareNeighbour) && !positive){
                    for(const auto& alternate:scored){
                        if(alternate.lower.size()!=lower.size()+1 ||
                           alternate.lower.front()!=lower.front() || alternate.lower.back()!=lower.back() ||
                           alternate.score<leader.score-(boundaryDrop ? 1.20f : 1.65f))continue;
                        auto found=lower_to_idx_.find(alternate.lower);
                        if(found==lower_to_idx_.end() || lexicon_[found->second].log_freq<3.1f)continue;
                        for(size_t k=1;k+1<alternate.lower.size();++k){
                            if(alternate.lower.substr(0,k)+alternate.lower.substr(k+1)==lower){auto_ok=false;break;}
                        }
                        if(!auto_ok)break;
                    }
                }
            }
            // A rare dictionary neighbour is not enough to force a repair
            // when a much more common alternative is close behind.
            if(auto_ok && scored.size()>1 && margin<1.18f && !everyday_.count(leader.lower)) {
                auto a=lower_to_idx_.find(leader.lower);
                auto b=lower_to_idx_.find(scored[1].lower);
                if(a!=lower_to_idx_.end() && b!=lower_to_idx_.end() &&
                   lexicon_[a->second].log_freq<3.3f &&
                   lexicon_[b->second].log_freq>4.25f)auto_ok=false;
            }
            // A rare single interior deletion and a competing same-length
            // vowel spelling can both explain identical raw taps. If the
            // independent spelling-only search still withholds a decision,
            // favour manual suggestions; taps did not prove the deletion.
            if(auto_ok && spatial && lower.size()>=7 && leader.lower.size()+1==lower.size() &&
               !everyday_.count(leader.lower)) {
                const auto id=lower_to_idx_.find(leader.lower);
                if(id!=lower_to_idx_.end() && !lexicon_[id->second].is_proper &&
                   lexicon_[id->second].log_freq<3.7f) {
                    bool deletion=false;
                    for(size_t k=1;k+1<lower.size();++k)
                        if(lower.substr(0,k)+lower.substr(k+1)==leader.lower){deletion=true;break;}
                    const auto competing=[&](const std::string& word){
                        if(word.size()!=lower.size())return false;
                        const auto alt=lower_to_idx_.find(word);
                        if(alt==lower_to_idx_.end() || lexicon_[alt->second].is_proper ||
                           lexicon_[alt->second].log_freq<lexicon_[id->second].log_freq)return false;
                        size_t changes=0,position=0;
                        for(size_t k=0;k<lower.size();++k)if(lower[k]!=word[k]){changes++;position=k;}
                        const auto vowel=[](char c){return std::string("aeiou").find(c)!=std::string::npos;};
                        return changes==1 && position>0 && position+1<lower.size() &&
                               vowel(lower[position]) && vowel(word[position]) &&
                               key_sub_cost(lower[position],word[position])>=0.9f;
                    };
                    if(deletion && std::any_of(scored.begin()+1,scored.end(),[&](const Scored& other){return competing(other.lower);})){
                        auto spelling=suggest_internal(token,prev_word,3,{});
                        if(!spelling.empty() && !spelling.front().auto_apply &&
                           std::any_of(spelling.begin(),spelling.end(),[&](const Candidate& other){return competing(to_lower_ascii(other.word));}))
                            auto_ok=false;
                    }
                }
            }
        }
        if(std::any_of(results.begin(),results.end(),[&](const auto& c){return c.word==scored[i].word;})) continue;
        results.push_back({scored[i].word, scored[i].score, auto_ok});
    }
    // A long single-vowel misspelling across distant keys can be an
    // orthographic error, not a motor slip. Use the existing no-contact
    // confidence decision only when it independently agrees on the exact
    // sole same-length spelling, never an ambiguous completion or valid word.
    if(spatial && !valid && !keep && autocorrect_enabled_ && !results.empty() &&
       !results.front().auto_apply && lower.size()>=8 && lower.size()<=12) {
        const auto target=to_lower_ascii(results.front().word);
        const auto id=lower_to_idx_.find(target);
        if(target.size()==lower.size() && target==results.front().word &&
           id!=lower_to_idx_.end() && !lexicon_[id->second].is_proper &&
           lexicon_[id->second].log_freq>=3.1f) {
            size_t difference=0,position=0;
            for(size_t k=0;k<lower.size();++k)if(lower[k]!=target[k]){difference++;position=k;}
            const auto vowel=[](char x){return std::string("aeiou").find(x)!=std::string::npos;};
            if(difference==1 && position>=2 && position+2<lower.size() &&
               vowel(lower[position]) && vowel(target[position]) &&
               key_sub_cost(lower[position],target[position])>=0.9f &&
               std::none_of(scored.begin(),scored.end(),[&](const Scored& other){
                   return other.lower!=target && other.lower.size()==lower.size() && other.dist<=1.f;
               })) {
                auto nonspatial=suggest(token,prev_word,3,{});
                if(!nonspatial.empty() && nonspatial.front().auto_apply && nonspatial.front().word==target)
                    results.front().auto_apply=true;
            }
        }
    }
    // Independently curated one-to-one spelling data is corroboration,
    // not a new candidate generator. Require the same sole ordinary word
    // in both full-contact and spelling-only searches, leave known and
    // user-protected tokens alone, and never override competing alternatives.
    if(spatial && !valid && !keep && autocorrect_enabled_ && token==lower &&
       !results.empty() && !results.front().auto_apply) {
        const auto listed=explicit_typos::target(lower);
        const auto& target=results.front().word;
        const auto id=lower_to_idx_.find(target);
        if(listed && target==listed && id!=lower_to_idx_.end() &&
           !lexicon_[id->second].is_proper &&
           std::none_of(scored.begin(),scored.end(),[&](const Scored& other){return other.lower!=target;})){
            auto spelling=suggest_internal(token,prev_word,3,{});
            if(spelling.size()==1 && spelling.front().word==target)
                results.front().auto_apply=true;
        }
    }
    // An independently listed typo may have harmless higher-edit
    // completions in the strip. Require a unique exact interior motor
    // edit (insertion, deletion or adjacent swap, not a substitution),
    // ordinary ranked target and agreement in the spelling-only lane.
    // Any competing exact one-edit explanation remains manual.
    if(spatial && !valid && !keep && autocorrect_enabled_ && token==lower &&
       lower.size()>=7 && lower.size()<=12 && !results.empty() && !results.front().auto_apply) {
        const auto primary=lower.size()==7?short_explicit_typos::target(lower):explicit_typos::target(lower);
        const auto sub=medium_sub_recovery::target(lower);
        const auto listed=primary?primary:(sub?sub:ranked_dialogue_recovery::target(lower));
        const auto& target=results.front().word;
        const auto id=lower_to_idx_.find(target);
        auto exactOne=[&](const std::string& w,bool interiorMotorOnly) {
            if(w.empty() || lower==w || w.find_first_not_of("abcdefghijklmnopqrstuvwxyz")!=std::string::npos)return false;
            if(interiorMotorOnly && (w.front()!=lower.front() || w.back()!=lower.back()))return false;
            if(w.size()==lower.size()) {
                size_t first=0,second=0,changes=0;
                for(size_t i=0;i<lower.size();++i)if(lower[i]!=w[i]){
                    if(changes==0)first=i; else if(changes==1)second=i;
                    ++changes;
                }
                if(changes==1)return !interiorMotorOnly;
                return changes==2 && second==first+1 &&
                    lower[first]==w[second] && lower[second]==w[first] &&
                    (!interiorMotorOnly || (first>0 && second+1<lower.size()));
            }
            if(w.size()+1!=lower.size() && lower.size()+1!=w.size())return false;
            const auto& longer=w.size()>lower.size()?w:lower;
            const auto& shorter=w.size()>lower.size()?lower:w;
            for(size_t k=interiorMotorOnly?1:0;k<longer.size()-(interiorMotorOnly?1:0);++k)
                if(longer.compare(0,k,shorter,0,k)==0 &&
                   longer.compare(k+1,std::string::npos,shorter,k,std::string::npos)==0)return true;
            return false;
        };
        auto competingSplit=[&](const std::string& w) {
            if(w.find(' ')==std::string::npos)return false;
            auto joined=w;joined.erase(std::remove(joined.begin(),joined.end(),' '),joined.end());
            return joined==lower;
        };
        if(listed && target==listed && id!=lower_to_idx_.end() &&
           !lexicon_[id->second].is_proper && lexicon_[id->second].log_freq>=3.5f &&
           (exactOne(target,true)||(sub && target==sub && exactOne(target,false))) &&
           std::none_of(scored.begin(),scored.end(),[&](const Scored& other){
               return other.lower!=target && (exactOne(other.lower,false)||competingSplit(other.lower)); })) {
            auto spelling=suggest_internal(token,prev_word,3,{});
            if(!spelling.empty() && spelling.front().word==target &&
               std::none_of(spelling.begin()+1,spelling.end(),[&](const Candidate& alt){
                   const auto w=to_lower_ascii(alt.word);
                   return exactOne(w,false)||competingSplit(w); })) {
                // Check the complete existing lexical universe, not just
                // candidates retained by distance/scoring. Unranked words
                // and names can be equally plausible mechanical edits.
                bool ambiguous=false;
                auto inspect=[&](const std::string& w){
                    if(w!=target && w!=lower && (lower_to_idx_.count(w) ||
                        personal_words_.count(w) || attested_literals::contains(w) ||
                        curated_literals::contains(w) || dialect_literals::contains(w)))
                        ambiguous=true;
                };
                for(size_t k=0;k<lower.size()&&!ambiguous;++k) {
                    auto w=lower;w.erase(k,1);inspect(w);
                    if(k+1<lower.size()){w=lower;std::swap(w[k],w[k+1]);inspect(w);}
                    for(char c='a';c<='z'&&!ambiguous;++c){w=lower;w[k]=c;inspect(w);}
                }
                for(size_t k=0;k<=lower.size()&&!ambiguous;++k)
                    for(char c='a';c<='z'&&!ambiguous;++c){auto w=lower;w.insert(k,1,c);inspect(w);}
                if(!ambiguous)results.front().auto_apply=true;
            }
        }
    }
    // Day-zero motor rescue: independent of external typo lists. Only
    // a single interior motor edit with coherent evidence, an already
    // top-ranked ordinary word and no exact competing interpretation qualify. Valid,
    // attested, rejected and personal raw tokens never enter the rescue.
    if(spatial && !valid && !keep && autocorrect_enabled_ && token==lower &&
       lower.size()>=4 && lower.size()<=12 && !results.empty() && !results.front().auto_apply &&
       !attested_literals::contains(lower) && !curated_literals::contains(lower) && !dialect_literals::contains(lower)){
        const auto& target=results.front().word;
        const auto id=lower_to_idx_.find(target);
        if(!target.empty() && target.front()==lower.front() && target.back()==lower.back() &&
           id!=lower_to_idx_.end() && !lexicon_[id->second].is_proper &&
           lexicon_[id->second].log_freq>=3.55f && results.front().score>=0.20f) {
            bool interior=false;
            if(target.size()==lower.size()+1) {
                for(size_t k=1;k+1<target.size();++k)
                    if(target.compare(0,k,lower,0,k)==0 &&
                       target.compare(k+1,std::string::npos,lower,k,std::string::npos)==0){interior=true;break;}
            } else if(lower.size()==target.size()+1 && lower.size()>=5) {
                for(size_t k=1;k+1<lower.size();++k)
                    if((lower[k]==lower[k-1] || lower[k]==lower[k+1]) &&
                       lower.compare(0,k,target,0,k)==0 &&
                       lower.compare(k+1,std::string::npos,target,k,std::string::npos)==0){interior=true;break;}
            } else if(lower.size()==target.size()) {
                size_t first=0,second=0,diffs=0;
                for(size_t k=0;k<lower.size();++k)if(lower[k]!=target[k]){
                    if(diffs==0)first=k;else if(diffs==1)second=k;
                    ++diffs;
                }
                if(diffs==1 && first>0 && first+1<lower.size() &&
                   key_sub_cost(lower[first],target[first])<=0.62f &&
                   distance2(first,target[first])-distance2(first,lower[first])<=0.32f)
                    interior=true;
                if(diffs==2 && first>0 && second+1<lower.size() && second==first+1 &&
                   lower[first]==target[second] && lower[second]==target[first])interior=true;
            }
            if(interior) {
                bool conflict=false;
                const float lead=scored.size()>1 ? scored[0].score-scored[1].score : 2.f;
                const bool veryStrong=!scored.empty() && scored[0].lower==target &&
                    target.size()==lower.size()+1 && lexicon_[id->second].log_freq>=4.10f &&
                    results.front().score>=0.8f && lead>=0.65f;
                auto inspect=[&](const std::string& w){
                    if(w==target || w==lower)return;
                    if(personal_words_.count(w) || curated_literals::contains(w) ||
                       dialect_literals::contains(w)){conflict=true;return;}
                    auto other=lower_to_idx_.find(w);
                    if(other!=lower_to_idx_.end()){
                        const auto& entry=lexicon_[other->second];
                        if(!veryStrong || entry.is_proper || everyday_.count(w) ||
                            lexicon_[id->second].log_freq-entry.log_freq<0.95f)conflict=true;
                    } else if(attested_literals::contains(w)) conflict=true;
                };
                for(size_t k=0;k<lower.size()&&!conflict;++k){
                    auto w=lower;w.erase(k,1);inspect(w);
                    if(k+1<lower.size()){w=lower;std::swap(w[k],w[k+1]);inspect(w);}
                    for(char c='a';c<='z'&&!conflict;++c){w=lower;w[k]=c;inspect(w);}
                }
                for(size_t k=0;k<=lower.size()&&!conflict;++k)
                    for(char c='a';c<='z'&&!conflict;++c){auto w=lower;w.insert(k,1,c);inspect(w);}
                auto splitExact=[&](const std::string& text) {
                    if(text.find(' ')==std::string::npos)return false;
                    auto joined=text;joined.erase(std::remove(joined.begin(),joined.end(),' '),joined.end());
                    return joined==lower;
                };
                if(!conflict && std::none_of(scored.begin(),scored.end(),[&](const Scored& c){return splitExact(c.lower);}))
                    results.front().auto_apply=true;
            }
        }
    }
    // A missing interior contact has no direct location to score. If the
    // unchanged spelling-only lane independently approves the same ordinary
    // top candidate, contact jitter must not make an otherwise decisive
    // omission ambiguous. Do not override an equally plausible omission,
    // personal/attested raw input or an exact split.
    if(spatial && !valid && !keep && autocorrect_enabled_ && token==lower &&
       lower.size()>=5 && lower.size()<=12 && !results.empty() && !results.front().auto_apply &&
       !attested_literals::contains(lower) && !curated_literals::contains(lower) && !dialect_literals::contains(lower)){
        const auto& target=results.front().word;
        const auto id=lower_to_idx_.find(target);
        auto interiorOmission=[&](const std::string& w){
            if(w.size()!=lower.size()+1 || w.front()!=lower.front() || w.back()!=lower.back())return false;
            for(size_t k=1;k+1<w.size();++k)
                if(w.compare(0,k,lower,0,k)==0 && w.compare(k+1,std::string::npos,lower,k,std::string::npos)==0)return true;
            return false;
        };
        auto splitExact=[&](const std::string& w){
            if(w.find(' ')==std::string::npos)return false;
            auto joined=w;joined.erase(std::remove(joined.begin(),joined.end(),' '),joined.end());return joined==lower;
        };
        if(id!=lower_to_idx_.end() && !lexicon_[id->second].is_proper &&
           lexicon_[id->second].log_freq>=3.70f && interiorOmission(target) &&
           std::none_of(scored.begin(),scored.end(),[&](const Scored& c){
               if(c.lower==target)return false;
               if(splitExact(c.lower))return true;
               if(!interiorOmission(c.lower))return false;
               auto other=lower_to_idx_.find(c.lower);
               return personal_words_.count(c.lower) || (other!=lower_to_idx_.end() &&
                        lexicon_[other->second].log_freq>=lexicon_[id->second].log_freq-0.55f);
           })){
            const auto spelling=suggest_internal(token,prev_word,3,{});
            if(!spelling.empty() && spelling.front().word==target && spelling.front().auto_apply)
                results.front().auto_apply=true;
        }
    }
    // Long exact source pairs with a uniquely corroborated ranked target.
    // Do not lower the ordinary ranking confidence or change known literals.
    if(spatial && !valid && !keep && autocorrect_enabled_ && token==lower &&
       lower.size()>=13 && lower.size()<=20 && !results.empty() && !results.front().auto_apply){
        const auto listed=long_ranked_recovery::target(lower);
        const auto id=listed?lower_to_idx_.find(listed):lower_to_idx_.end();
        if(listed && results.front().word==listed && id!=lower_to_idx_.end() && !lexicon_[id->second].is_proper){
            // Verify every live one-edit neighbour; static generation already
            // excludes competing known full dictionary and geographic spellings.
            bool conflict=false;
            auto inspect=[&](const std::string& w){
                if(w!=listed && w!=lower && (lower_to_idx_.count(w)||personal_words_.count(w)||attested_literals::contains(w)||curated_literals::contains(w)||dialect_literals::contains(w)))conflict=true;
            };
            for(size_t k=0;k<lower.size()&&!conflict;++k){
                auto w=lower;w.erase(k,1);inspect(w);
                if(k+1<lower.size()){w=lower;std::swap(w[k],w[k+1]);inspect(w);}
                for(char c='a';c<='z'&&!conflict;++c){w=lower;w[k]=c;inspect(w);}
            }
            for(size_t k=0;k<=lower.size()&&!conflict;++k)
                for(char c='a';c<='z'&&!conflict;++c){auto w=lower;w.insert(k,1,c);inspect(w);}
            auto splitExact=[&](const std::string& w){if(w.find(' ')==std::string::npos)return false;auto joined=w;joined.erase(std::remove(joined.begin(),joined.end(),' '),joined.end());return joined==lower;};
            if(!conflict && std::none_of(scored.begin(),scored.end(),[&](const Scored& c){return splitExact(c.lower);})){
                const auto spelling=suggest_internal(token,prev_word,3,{});
                if(spelling.size()==1 && spelling.front().word==listed && results.size()==1)results.front().auto_apply=true;
            }
        }
    }
    // Recover a missing technical spelling only for exact source pairs
    // whose one-edit target is uniquely attested against the full lexical
    // universe. Never compete with any existing ranked result. The
    // no-contact path is suggestion-only; the contact path requires that
    // the full-width independent spelling search has no other candidate.
    if(!valid && !keep && token==lower) {
        const auto technical=(results.empty()&&scored.empty())?technical_recovery::target(lower):nullptr;
        const auto lexical=technical?nullptr:absent_lexical_recovery::target(lower);
        const auto listed=technical?technical:lexical;
        auto exactCompetitor=[&](const std::string& w){
            if(w==lower || (listed&&w==listed))return false;
            if(w.find(' ')!=std::string::npos){auto joined=w;joined.erase(std::remove(joined.begin(),joined.end(),' '),joined.end());return joined==lower;}
            if(w.size()==lower.size()){
                for(size_t k=0;k<lower.size();++k){auto a=lower;a[k]=w[k];if(a==w)return true;if(k+1<a.size()){a=lower;std::swap(a[k],a[k+1]);if(a==w)return true;}}
            }else if(w.size()+1==lower.size() || w.size()==lower.size()+1){
                const auto& longer=w.size()>lower.size()?w:lower;const auto& shorter=w.size()>lower.size()?lower:w;
                for(size_t k=0;k<longer.size();++k)if(longer.substr(0,k)+longer.substr(k+1)==shorter)return true;
            }
            return false;
        };
        const bool existingConflict=lexical && (std::any_of(results.begin(),results.end(),[&](const auto& c){return c.auto_apply||exactCompetitor(to_lower_ascii(c.word));}) ||
            std::any_of(scored.begin(),scored.end(),[&](const auto& c){return exactCompetitor(c.lower);}));
        bool personalConflict=false;
        if(lexical && !personal_words_.empty()){
            auto test=[&](const std::string& w){if(w!=listed && w!=lower && personal_words_.count(w))personalConflict=true;};
            for(size_t k=0;k<lower.size()&&!personalConflict;++k){
                auto w=lower;w.erase(k,1);test(w);
                if(k+1<lower.size()){w=lower;std::swap(w[k],w[k+1]);test(w);}
                for(char c='a';c<='z'&&!personalConflict;++c){w=lower;w[k]=c;test(w);}
            }
            for(size_t k=0;k<=lower.size()&&!personalConflict;++k)
                for(char c='a';c<='z'&&!personalConflict;++c){auto w=lower;w.insert(k,1,c);test(w);}
        }
        if(listed && !personalConflict && !existingConflict && !lower_to_idx_.count(listed) &&
           (technical?curated_literals::contains(listed):(attested_literals::contains(listed)||curated_literals::contains(listed)||dialect_literals::contains(listed)))) {
            if(max_out<3 && spatial) {
                auto full=suggest_internal(token,prev_word,3,taps);
                if(full.size()>max_out)full.resize(max_out);
                return full;
            }
            bool apply=false;
            if(spatial && autocorrect_enabled_ && max_out>=3) {
                auto spelling=suggest_internal(token,prev_word,3,{});
                apply=!spelling.empty() && spelling.front().word==listed && !spelling.front().auto_apply &&
                      (technical?spelling.size()==1:std::none_of(spelling.begin()+1,spelling.end(),[&](const auto& c){return c.auto_apply||exactCompetitor(to_lower_ascii(c.word));}));
            }
            results.erase(std::remove_if(results.begin(),results.end(),[&](const auto& c){return to_lower_ascii(c.word)==listed;}),results.end());
            results.insert(results.begin(),{listed,0.f,apply});
            if(results.size()>max_out)results.resize(max_out);
        }
    }
    // Independent two-slip rescue. The frozen numeric abstention classifier
    // never changes an existing automatic decision, accepts no new words,
    // and only considers two physically coherent adjacent-key substitutions.
    // Early mechanical guards avoid paying model/alternative costs for the
    // large majority of boundary calls.
    if(spatial && !valid && !keep && autocorrect_enabled_ && token==lower &&
       lower.size()>=3 && lower.size()<=12 && !results.empty() && !results.front().auto_apply &&
       !scored.empty() && results.front().word==scored.front().lower &&
       scored.front().lower!=lower && scored.front().lower.size()==lower.size() &&
       !attested_literals::contains(lower) && !curated_literals::contains(lower) && !dialect_literals::contains(lower)){
        const auto& w=scored.front().lower;
        size_t first=0,last=0;int diff=0;float maxdelta=0.f,avgdelta=0.f,avgraw=0.f;
        for(size_t k=0;k<w.size();++k)if(w[k]!=lower[k]){
            if(!diff)first=k;
            last=k;++diff;
            if(diff>2)break;
            const float d=distance2(k,w[k])-distance2(k,lower[k]);
            maxdelta=std::max(maxdelta,d);avgdelta+=d;avgraw+=distance2(k,lower[k]);
        }
        if(diff==2 && !(last==first+1 && lower[first]==w[last] && lower[last]==w[first]) &&
           key_sub_cost(lower[first],w[first])<=0.62f && key_sub_cost(lower[last],w[last])<=0.62f &&
           maxdelta<=0.45f && avgdelta/2<=0.45f){
            auto id=lower_to_idx_.find(w);
            if(id!=lower_to_idx_.end() && !lexicon_[id->second].is_proper){
                const auto& entry=lexicon_[id->second];
                auto lead=scored.size()>1?scored[0].score-scored[1].score:4.f;
                int close=0,similar=0;float competing=0.f;
                for(size_t i=1;i<scored.size();++i){
                    const auto& c=scored[i];if(c.dist<=0.88f){++close;competing=std::max(competing,c.score);}
                    if(c.dist<=1.05f && c.score>=scored[0].score-1.5f)++similar;
                }
                const float features[]={4.f,float(lower.size()),entry.log_freq,scored[0].score,lead,scored[0].dist,
                    maxdelta,avgdelta/2,avgraw/2,float(first==0||last+1>=lower.size()),float(close),float(similar),
                    float(everyday_.count(w)),contextual(w),float(scored[0].score-competing)};
                if(motor_confidence::approve(features))results.front().auto_apply=true;
            }
        }
    }
    // Independent physical-contact length candidate rescue. The text-only
    // branch did not pass strict tests and is intentionally disabled.
    // All prior automatic decisions and protected/source-covered raw tokens
    // retain precedence; only ranked mechanical one-character length edits.
    if(max_out==3 && spatial && !lengthModelMissing_.load(std::memory_order_relaxed) && mapped_index() && !valid && !keep && autocorrect_enabled_ && token==lower &&
       lower.size()>=3 && lower.size()<=12 && !results.empty()&&!results.front().auto_apply &&
       !scored.empty() && !attested_literals::contains(lower)&&!curated_literals::contains(lower)&&!dialect_literals::contains(lower) && !length_source_covered(lower)){
        std::unordered_set<std::string> seen;
        size_t n=0;std::vector<length_research::Candidate> lengthCandidates;
        for(size_t rank=0;rank<std::min<size_t>(scored.size(),12);++rank){
            const auto& c=scored[rank];const auto& w=c.lower;
            if(w==lower || c.word!=w || c.dist>1.75f || w.size()<3 || w.size()>13 ||
               w.find_first_not_of("abcdefghijklmnopqrstuvwxyz")!=std::string::npos || !seen.insert(w).second)continue;
            auto id=lower_to_idx_.find(w);if(id==lower_to_idx_.end()||lexicon_[id->second].is_proper)continue;
            size_t first=0,last=0;int kind=-1,diff=0;float maxdelta=0,sumdelta=0,rawdist=0,editCost=0,repeat=0,detour=0,nearContact=0;
            if(w.size()==lower.size()){
                bool adjacent=true;
                for(size_t j=0;j<w.size();++j)if(w[j]!=lower[j]){
                    if(!diff)first=j;
                    last=j;++diff;
                    float kt=key_sub_cost(lower[j],w[j]);adjacent&=kt<=.62f;
                    float d=distance2(j,w[j])-distance2(j,lower[j]);
                    maxdelta=std::max(maxdelta,d);sumdelta+=d;rawdist+=distance2(j,lower[j]);editCost+=kt;
                    if(diff>2)break;
                }
                if(diff==1&&adjacent)kind=0;
                else if(diff==2&&last==first+1&&lower[first]==w[last]&&lower[last]==w[first])kind=3;
                else if(diff==2&&adjacent)kind=4;
            }else if(w.size()==lower.size()+1 && lower.size()>=4){
                for(size_t j=0;j<w.size();++j)if(w.compare(0,j,lower,0,j)==0 && w.compare(j+1,std::string::npos,lower,j,std::string::npos)==0){
                    kind=1;first=last=j;editCost=.85f;repeat=float((j&&w[j]==w[j-1])||(j+1<w.size()&&w[j]==w[j+1]));
                    if(j>0&&j<lower.size()){
                        auto a=centers_[w[j-1]-'a'],b=centers_[w[j]-'a'],d=centers_[w[j+1]-'a'];
                        auto m=[&](Point2D p,Point2D q){return std::hypot((p.x-q.x)*10.f,(p.y-q.y)*6.1f*tapYScale_);};
                        detour=m(a,b)+m(b,d)-m(a,d);
                    }break;
                }
            }else if(lower.size()==w.size()+1&&lower.size()>=4){
                for(size_t j=0;j<lower.size();++j)if(lower.compare(0,j,w,0,j)==0&&lower.compare(j+1,std::string::npos,w,j,std::string::npos)==0){
                    kind=2;first=last=j;editCost=.85f;rawdist=distance2(j,lower[j]);repeat=float((j&&lower[j]==lower[j-1])||(j+1<lower.size()&&lower[j]==lower[j+1]));
                    auto m=[&](Point2D p,Point2D q){return std::hypot((p.x-q.x)*10.f,(p.y-q.y)*6.1f*tapYScale_);};
                    nearContact=10.f;if(j)nearContact=std::min(nearContact,m(taps[j],taps[j-1]));
                    if(j+1<taps.size())nearContact=std::min(nearContact,m(taps[j],taps[j+1]));
                    break;
                }
            }
            if(kind<0)continue;
            const auto& e=lexicon_[id->second];float competitor=-5.f;unsigned close=0,similar=0;
            for(size_t k=0;k<scored.size();++k)if(k!=rank && scored[k].lower!=w){
                if(scored[k].dist<=.88f){++close;competitor=std::max(competitor,scored[k].score);}
                if(scored[k].dist<=1.05f&&scored[k].score>=c.score-1.5f)++similar;
            }
            const float den=float(std::max(diff,1));
            const float f[]={float(kind),float(rank),float(lower.size()),float(w.size()),e.log_freq,c.score,scored.front().score-c.score,
                c.dist,contextual(w),float(everyday_.count(w)),maxdelta,sumdelta/den,rawdist/den,editCost,repeat,
                float(first==0||last+1>=std::min(lower.size(),w.size())),float(first)/float(lower.size()),float(close),float(similar),
                c.score-competitor,float(c.word==results.front().word),float(w.front()==lower.front()),float(w.back()==lower.back()),
                detour,nearContact,float(diff)};
            if(kind==1||kind==2)lengthCandidates.push_back({w,length_research::Vec(f,f+26)});
            if(++n>=8)break;
        }
        if(!lengthCandidates.empty())if(auto model=prepare_length_model())try{
            // Same frozen 107-feature numeric MLP and independently calibrated
            // spatial confidence. The raw option is an explicit competitor.
            auto group=length_research::features(model->language,lower,prev_word,true,lengthCandidates);
            auto selected=length_research::decide(group,length_research::probabilities(group),true);
            if(!selected.empty()){
                auto updated=results;
                auto it=std::find_if(updated.begin(),updated.end(),[&](const auto& q){return q.word==selected;});
                Candidate choice{selected,0.f,true};
                if(it!=updated.end()){choice.score=it->score;updated.erase(it);}
                else {auto c=std::find_if(scored.begin(),scored.end(),[&](const auto&q){return q.word==selected;});if(c!=scored.end())choice.score=c->score;}
                // Keep literal/other alternatives and canonical width; only
                // the approved front candidate can commit.
                for(auto& q:updated)q.auto_apply=false;
                updated.insert(updated.begin(),std::move(choice));
                if(updated.size()>max_out)updated.resize(max_out);
                results.swap(updated);
            }
        }catch(...){discard_length_model(true);}
    }
    return results;
}

// Swipe and trim operations share the worker queue. Tap ranking never
// touches the neural model. Load lazily, with hysteresis after pressure.
void Engine::trim_memory(){network_.reset();discard_length_model();}
bool Engine::prepare_network() const {
    if(modelPath_.empty() || modelMissing_)return false;
#if defined(__APPLE__) && TARGET_OS_IOS && !TARGET_OS_SIMULATOR
    auto freeBytes=os_proc_available_memory();
    if(freeBytes < 20u*1024*1024){network_.reset();return false;}
    if(!network_ && freeBytes < 28u*1024*1024)return false;
#endif
    if(!network_){
        auto net=std::make_shared<swipekb::SwipeNet>();
        if(!net->load(modelPath_)){modelMissing_=true;return false;}
        network_=std::move(net);
    }
    return true;
}

static thread_local unsigned routeFlags=0;
std::vector<Candidate> Engine::decode_swipe(const std::vector<Point2D>& raw_points, double duration_ms, const std::string& prev_word, size_t max_out, const double* times, float canvasAspect) const {
    std::vector<Candidate> results;
    routeFlags=0;
    // Coordinates are normalized to the keyboard's width and height.
    // Permit generous off-key drags, but reject corrupted finite extremes
    // before length accumulation, resampling or NaN candidate ranking.
    if(!std::isfinite(duration_ms) || raw_points.size()>2048 ||
       std::any_of(raw_points.begin(),raw_points.end(),[](auto p){
           return !std::isfinite(p.x)||!std::isfinite(p.y)||
                  std::abs(p.x)>16.f||std::abs(p.y)>16.f;
       }))return results;
    if (!swipe_enabled_ || raw_points.size() < 3 || duration_ms < 60.0 || max_out == 0) return results;

    float path_len = 0.0f;
    for (size_t i = 1; i < raw_points.size(); ++i) {
        path_len += std::hypot(raw_points[i].x - raw_points[i - 1].x, raw_points[i].y - raw_points[i - 1].y);
    }
    if (!std::isfinite(path_len) || path_len < 0.085f) return results;

    auto loc = resample_path(raw_points);
    auto shape = normalize_shape(loc);
    Point2D start_pt = raw_points.front();
    Point2D end_pt = raw_points.back();
    const auto context=to_lower_ascii(prev_word);
    const auto prev_lower=context.substr(context.find_last_of(' ')+1);

    struct SwipeHit { std::string word; float score; };
    std::vector<SwipeHit> hits;
    auto better=[](const SwipeHit& a,const SwipeHit& b){
        return a.score!=b.score ? a.score>b.score : a.word<b.word;
    };
    hits.reserve(96);

    // Compare endpoints in key pitches. A row and a column should cost about
    // the same even when their normalized distances differ.
    auto metric=[](Point2D a, Point2D b) {
        const float x=a.x-b.x,y=0.61f*(a.y-b.y);
        return std::sqrt(x*x+y*y);
    };
    // A long, smooth gesture typically has a more precise start than end.
    // Compare rounded corners using a soft penalty, allowing overshoot on lift.
    const bool continuous=raw_points.size()>=14 && raw_points.size()>24.f*path_len;
    const bool glide=times && raw_points.size()>=7 && duration_ms<850 && path_len>.38f;
    float reach=glide ? .185f : continuous ? .154f : .13f;
    // Back off to one preceding token when the trigram is unseen.
    auto sequencePrior=[&](const std::string& word){
        if(prev_lower.empty())return 0.f;
        float bonus=prior(prior1,prev_lower+" "+word);
        if(context!=prev_lower)bonus+=prior(prior2,context+" "+word);
        auto b=bigrams_.find(prev_lower);
        if(b!=bigrams_.end() && b->second.count(word))bonus+=.30f*b->second.at(word);
        return std::min(1.5f,bonus+.35f*Conversation::shared().bonus(context,prev_lower,word));
    };
    enum class Tier { core, extended, rare, personal };
    auto tier=[&](const std::string& w){
        if(custom_.count(w)||pinned_words_.count(w)||(learning_enabled_ && accepted_counts_.count(w)))return Tier::personal;
        if(everyday_.count(w))return Tier::core;
        auto id=lower_to_idx_.find(w);
        if(id==lower_to_idx_.end())return Tier::extended;
        const auto& e=lexicon_[id->second];
        return e.log_freq<3.2f || (e.is_proper && e.log_freq<4.f)?Tier::rare:Tier::extended;
    };
    auto conversationBias=[&](const std::string& w){
        auto t=tier(w);
        if(t==Tier::personal)return .25f;
        if(t==Tier::core)return w.size()==2 ? .33f : .18f;
        if(t==Tier::rare)return -.26f;
        return 0.f;
    };
    auto scoreWord=[&](const std::string& word,const std::string& lower,float freq,bool proper,float ds,float de){
        if(ds>0.13f || de>reach) return;
        std::array<Point2D,24> ideal;
        if(!build_swipe_template(lower,ideal)) return;
        float locDist=0, shapeDist=0;
        // Small local shifts allow for rounded corners and slow turns. Preserve
        // order by restricting each match to a narrow band on the ideal path.
        for(int k=0;k<24;k++) {
            float direct=metric(loc[k],ideal[k]);
            float best=direct;
            for(int j=std::max(0,k-2);j<=std::min(23,k+2);++j) {
                if(j==k)continue; // direct already contains this exact metric
                float x=loc[k].x-ideal[j].x, y=(loc[k].y-ideal[j].y)*0.61f;
                best=std::min(best,std::sqrt(x*x+y*y)+0.009f*std::abs(j-k));
            }
            locDist+=(glide?.33f:.45f)*direct+(glide?.67f:.55f)*best;
            if (locDist>24.f*0.185f) return; // nonnegative remaining costs

        }
        locDist/=24;
        if(locDist>0.185f) return;
        // Defer shape normalization until location pruning has passed.
        const auto idealShape=normalize_shape(ideal);
        for(int k=0;k<24;k++)shapeDist+=metric(shape[k],idealShape[k]);
        shapeDist/=24;
        const bool common=everyday_.count(lower) && (freq>3.21f || locDist<0.078f);
        const bool known=personal_words_.count(lower);
        float score=-15*locDist-3.4f*shapeDist-6.0f*(ds+de);
        if(continuous) score-=105.f*ds*ds+18.f*de*de-2.f*de;
        // Avoid letting frequency override an exact trace.
        if(locDist<0.014f && ds+de<0.034f) score+=0.9f;
        const float language=prior(prior0,lower);
        score+=std::max({language,common ? 0.79f : 0.0f,std::clamp((freq-3.18f)*0.76f,0.0f,0.76f)});
        // Short chat paths have few turns. A physically close trace can
        // outrank an unrelated high-frequency phrase, never a distant one.
        if (common && lower.size()<=5 && (lower.size()>3 || std::adjacent_find(lower.begin(),lower.end())==lower.end()) && locDist<0.065f && ds+de<0.115f) {
            score+=0.18f*(1.f-locDist/0.065f);
        }
        if(!prev_lower.empty()) {
            score+=0.35f*Conversation::shared().bonus(context,prev_lower,lower);
            score+=prior(prior1,prev_lower+" "+lower);
            if(context!=prev_lower) score+=prior(prior2,context+" "+lower);
        }
        // Low-count inflections can be valid without being likely enough
        // to displace a near-identical high-frequency trace.
        if(!common && !known && freq<3.18f) score-=std::min(0.38f,3.18f-freq);
        if(!common && proper && freq<4 && !known && language<0.4f) score-=0.66f;
        if(known) {
            score+=pinned_words_.count(lower) ? 0.85f : 0.55f;
            auto it=accepted_counts_.find(lower);
            if(learning_enabled_ && it!=accepted_counts_.end()) score+=0.18f*std::min(4,it->second);
        }
        auto bi=bigrams_.find(prev_lower);
        if(bi!=bigrams_.end()){
            auto next=bi->second.find(lower);
            if(next!=bi->second.end()) score+=0.24f*next->second;
        }
        if(lower.size()>3 && freq>4 && std::adjacent_find(lower.begin(),lower.end())!=lower.end()) score+=0.01f;
        score+=conversationBias(lower);
        if(hits.size()==96){
            std::nth_element(hits.begin(),hits.begin()+32,hits.end(),better);
            hits.resize(32);
        }
        hits.push_back({known ? custom_.at(lower) : (common ? lower : word),score});
    };
    for(char first='a';first<='z';++first) {
        float ds=metric(start_pt,key_centers_.at(first));
        if(ds>0.13f) continue;
        for(char last='a';last<='z';++last) {
            float de=metric(end_pt,key_centers_.at(last));
            if(glide && de>.052f){
                // A short overshoot on release must not dominate the last bend.
                auto p=key_centers_.at(last);
                auto a=raw_points[raw_points.size()-2];
                de=std::min(de,.038f+metric(a,p)+.22f*metric(a,end_pt));
            }
            if(de>reach) continue;
            for(auto idx:swipe_buckets_[(first-'a')*26+(last-'a')]) {
                const auto& e=lexicon_[idx];
                scoreWord(e.word,e.lower,e.log_freq,e.is_proper,ds,de);
            }
        }
    }
    auto extra=[&](const std::string& w){
        if(w.size()<2 || !key_centers_.count(w.front()) || !key_centers_.count(w.back())) return;
        scoreWord(w,w,3.2f,false,metric(start_pt,key_centers_.at(w.front())),metric(end_pt,key_centers_.at(w.back())));
    };
    for(const auto& w:swipe_extras_) extra(w);
    if(mixed_swipe_enabled_)for(const auto* term:mixed_swipe::entries)if(!lower_to_idx_.count(term)&&!everyday_.count(term)&&!custom_.count(term))extra(term);
    if(mixed_swipe_enabled_ && (mixed_swipe::contains(prev_lower)||corpus_roman_swipe::contains(prev_lower)))
        for(const auto* term:corpus_roman_swipe::entries)if(!lower_to_idx_.count(term)&&!everyday_.count(term)&&!custom_.count(term))extra(term);
    for(const auto& kv:custom_) if(!lower_to_idx_.count(kv.first) && !everyday_.count(kv.first)) extra(kv.first);

    // Recheck the shortlist with monotone alignment. The finger can round a
    // bend or reach it early, but two hairpin turns cannot swap order.
    const auto count=std::min<size_t>(32,hits.size());
    std::partial_sort(hits.begin(),hits.begin()+count,hits.end(),better);
    hits.resize(count);
    // Key-to-raw-path projection is identical for every candidate in one
    // gesture. Compute lazily at most 26 times, using the original nearest
    // segment scan, arithmetic, tie order and original raw coordinates.
    struct Contact {float nearest=100,where=0;bool ready=false;};
    std::array<Contact,26> contactCache{};
    auto contactFor=[&](char c)->const Contact& {
        auto& value=contactCache[size_t(c-'a')];
        if(value.ready)return value;
        const auto key=key_centers_.at(c);
        float nearest=100,where=0;
        for(size_t j=1;j<raw_points.size();++j) {
            auto a=raw_points[j-1], b=raw_points[j];
            float dx=b.x-a.x,dy=(b.y-a.y)*0.61f;
            float x=key.x-a.x,y=(key.y-a.y)*0.61f;
            float t=std::clamp((x*dx+y*dy)/std::max(dx*dx+dy*dy,1e-8f),0.f,1.f);
            x-=dx*t; y-=dy*t;
            float d=x*x+y*y;
            if(d<nearest){nearest=d;where=float(j-1)+t;}
        }
        value={nearest,where,true};
        return value;
    };
    float actualPath=0;
    for(int k=1;k<24;++k) actualPath+=metric(loc[k],loc[k-1]);
    for(size_t n=0;n<count;++n) {
        std::array<Point2D,24> ideal;
        const auto spelling=to_lower_ascii(hits[n].word);
        if(!build_swipe_template(spelling,ideal)) continue;
        std::array<float,25> prev,next;
        prev.fill(1000); prev[0]=0;
        for(int i=1;i<=24;++i) {
            next.fill(1000);
            for(int j=std::max(1,i-4);j<=std::min(24,i+4);++j) {
                float d=metric(loc[i-1],ideal[j-1]);
                next[j]=d+std::min({prev[j-1],prev[j]+0.014f,next[j-1]+0.014f});
            }
            prev=next;
        }
        // Reward accurate paths only. A candidate outside the shortlist
        // cannot leapfrog a better match by escaping this pass.
        float sum=0,peak=0,direction=0,actual=actualPath,expected=0;
        for(int k=0;k<24;k++){
            float gap=metric(loc[k],ideal[k]);
            sum+=gap; peak=std::max(peak,gap);
            if(k==0) continue;
            expected+=metric(ideal[k],ideal[k-1]);
            direction+=metric({loc[k].x-loc[k-1].x,loc[k].y-loc[k-1].y},
                              {ideal[k].x-ideal[k-1].x,ideal[k].y-ideal[k-1].y});
        }
        std::array<float,8> features{10*metric(loc.front(),ideal.front()),10*metric(loc.back(),ideal.back()),
            10*sum/24,5*peak,10*prev[24]/24,direction,5*(actual-expected),expected};
#ifdef SYNAPSE_TRAIN
        trainingRow('S',hits[n].word,features);
#else
        float logit=synapse::swipe1[12];
        for(int h=0;h<12;h++){
            float v=synapse::swipe0[96+h];
            for(int j=0;j<8;j++)v+=features[j]*synapse::swipe0[j*12+h];
            logit+=std::max(0.f,v)*synapse::swipe1[h];
        }
        hits[n].score+=0.18f*std::clamp(logit,-4.f,4.f);
#endif
        // Match each intended key to the nearest segment of the actual
        // gesture. Account for brief overshoots and shortcuts around bends.
        float misses=0, worst=0, reverse=0, progress=0, keys=0;
        char previous=0;
        for(char c:spelling) {
            if(c==previous) continue;
            previous=c;
            const auto& contact=contactFor(c);
            float miss=std::sqrt(contact.nearest);
            misses+=miss;
            worst=std::max(worst,miss);
            reverse+=std::max(0.f,progress-contact.where);
            progress=contact.where;
            keys++;
        }
        if(continuous) {
            // Prefer paths that actually pass through the intended letters.
            // Saturate the penalty for a single cut corner or a lift overshoot.
            hits[n].score-=std::min(1.25f,11.f*misses/keys+4.0f*worst);
        }
        float scatter=0,biasX=0,biasY=0;
        for(int k=0;k<24;k++){
            float x=loc[k].x-ideal[k].x, y=(loc[k].y-ideal[k].y)*0.61f;
            scatter+=x*x+y*y; biasX+=x; biasY+=y;
        }
        const std::array<float,16> trace{
            features[0],features[1],features[2],features[3],features[4],features[5],
            features[6],features[7],10*misses/keys,10*worst,reverse/raw_points.size(),
            keys/6,10*std::sqrt(scatter/24),10*std::hypot(biasX,biasY)/24,
            10*std::abs(actual-expected)/(0.2f+expected),10*metric(loc[12],ideal[12])};
#ifdef SYNAPSE_FIT_TRACE
        traceExample(spelling,trace);
#else
        float evidence=trace_model::bias;
        for(int h=0;h<trace_model::width;h++){
            float z=trace_model::offset[h];
            for(int j=0;j<16;j++)z+=trace[j]*trace_model::matrix[j][h];
            evidence+=std::max(0.f,z)*trace_model::output[h];
        }
        // Preserve the existing chat prior for very short traces, whose
        // geometry alone is often ambiguous (especially doubled letters).
        float strength=std::clamp((actual-0.42f)*0.76f,0.f,0.56f);
        // The learned head was fit on sparse turns. Dense, continuous
        // tracks carry different timing and rounding statistics.
        const float density=raw_points.size()/(actual+0.15f);
        strength*=std::clamp((30.f-density)/12.f,0.f,1.f);
        hits[n].score+=strength*std::clamp(evidence,-6.f,5.f);
#endif
        hits[n].score+=12.f*std::max(0.f,0.14f-prev[24]/24.f);
    }

    // Duplicate letters collapse onto a single gesture point. When frequency
    // and shape tie (e.g. yar/yaar), prefer expanded boosted forms and shorter unranked forms.
    std::sort(hits.begin(), hits.end(), [](const SwipeHit& a, const SwipeHit& b) {
        if (a.score != b.score) return a.score > b.score;
        if (a.word.size() != b.word.size()) return a.word.size() < b.word.size();
        return a.word < b.word;
    });
    // A CTC beam can nominate words even outside both endpoint buckets.
    // Use the current letter rows, not the toolbar or number-row area.
    // Let short, quick gestures use the encoder while preserving slow
    // corner-only input and deliberate zigzags. Keep trusted local spellings.
    const bool dense=raw_points.size()>=14 && raw_points.size()>21.f*path_len && path_len>.32f;
    // A few widely spaced corners do not provide motion evidence. For
    // untimed traces require either a short burst or ~45 samples/second.
    const bool motion=times || duration_ms<=300 || (raw_points.size()-1)*1000.0>=45*duration_ms;
    const bool fast=motion && duration_ms<=420 && raw_points.size()>=7 && path_len>.25f &&
                    raw_points.size()>6.5f*path_len;
    const auto leader=hits.empty()?std::string{}:to_lower_ascii(hits.front().word);
    static const std::unordered_set<std::string> chat={"vaise","waise","apps","dayum","bruh","btw","lmao","lmfao","omg","idk","ngl","tbh","wtf","smh","lol","fr","rn","wyd","wbu","rofl","iykyk","imo","nvm","afk","yaar","bhai","haan","brb","gtg","fyi","pls","thx","omw","ikr","ttyl","wdym"};
    const bool personal=pinned_words_.count(leader) || accepted_counts_.count(leader);
    const bool local=!leader.empty() && (chat.count(leader) || custom_.count(leader) || !lower_to_idx_.count(leader) ||
        lexicon_[lower_to_idx_.at(leader)].is_proper);
    const float separation=hits.size()>1 ? hits.front().score-hits[1].score : (hits.empty()?0.f:2.f);
    routeFlags=(dense?1:0)|(fast?2:0)|(local?4:0)|(personal?8:0)|(separation<.85f?16:0);
    // Sparse 60 Hz paths can have strong motion evidence even when their
    // sample count per key is low. Keep unambiguous and personal paths local.
    const bool sparse=glide && duration_ms<=550 && path_len>.42f && separation<1.15f;
    if((dense || (!local && (sparse || (fast && separation<.85f)))) && !personal && raw_points.size()<=2048 && prepare_network()) {
        routeFlags|=32;
        swipekb::SwipeLayout layout;
        float top=1,bottom=0;
        for(auto k:centers_) {top=std::min(top,k.y);bottom=std::max(bottom,k.y);}
        float pitch=std::max(.04f,(bottom-top)/2);
        auto y=[&](float v){return ((v-top)/pitch+.5f)/3;};
        for(int i=0;i<26;i++)layout.alphabet[i]={centers_[i].x,y(centers_[i].y),.05f,1.f/6};
        float aspect=canvasAspect>0 ? std::clamp(3*pitch*canvasAspect,.18f,.52f) : .30f;
        bool timed=times && times[0]==0 && times[raw_points.size()-1]>0;
        if(timed)for(size_t i=1;i<raw_points.size();++i)
            if(!std::isfinite(times[i]) || times[i]<times[i-1] || times[i]>duration_ms+1){timed=false;break;}
        std::vector<swipekb::SwipePoint> trace;
        for(size_t i=0;i<raw_points.size();++i)
        {
            auto q=raw_points[i];
            if(timed && glide && i>0 && i+1<raw_points.size()){
                auto a=raw_points[i-1],b=raw_points[i+1];
                float f=std::min(.12f,.009f/(.001f+metric(a,q)+metric(q,b)));
                q.x+=f*(a.x+b.x-2*q.x);q.y+=f*(a.y+b.y-2*q.y);
            }
            trace.push_back({q.x,y(q.y),timed ? times[i] : duration_ms*i/(raw_points.size()-1)});
        }
        swipekb::SwipeInput input;
        std::vector<float> out;
        if(network_->buildInput(trace,layout,aspect,input) && network_->forward(input,out)){
            routeFlags|=64;
            // Keep the deployed Viterbi model and exact decision order.
            // Compact letter prefixes and bounded hash lookup replace
            // allocating/repeatedly comparing strings on each frame.
            marisa::Agent query;
            const auto beam=constrained_ctc::decode(out,input.steps,glide && separation<.45f ? 48u : 32u,
                bool(indexMapping_),[&](const char* w,size_t length){
                    if(indexMapping_){
                        query.set_query(w,length);
                        return lower_to_idx_.trie.predictive_search(query);
                    }
                    const std::string_view key(w,length);
                    auto it=std::lower_bound(alphabetical_.begin(),alphabetical_.end(),key,
                        [&](auto id,const auto& prefix){return lexicon_[id].lower<prefix;});
                    return it!=alphabetical_.end() && lexicon_[*it].lower.compare(0,length,w,length)==0;
                });
            std::vector<SwipeHit> neural;
            for(auto& b:beam){
                auto it=lower_to_idx_.find(b.w);
                if(b.w.size()<2 || it==lower_to_idx_.end())continue;
                const auto& e=lexicon_[it->second];
                float priorScore=std::clamp(e.log_freq-3.2f,0.f,1.7f)+.7f*everyday_.count(b.w);
                float score=b.score+conversationBias(b.w)+.95f*priorScore+sequencePrior(b.w);
                neural.push_back({e.word,score});
            }
            // One continuous visit can represent both letters. Recover
            // lexical doubles supported by geometry even without a CTC blank.
            for(size_t i=0;i<std::min<size_t>(12,hits.size());++i){
                auto w=to_lower_ascii(hits[i].word);
                auto end=std::unique(w.begin(),w.end());
                if(end==w.end())continue;
                w.erase(end,w.end());
                for(const auto& b:beam)if(b.w==w){
                    auto full=to_lower_ascii(hits[i].word);
                    auto id=lower_to_idx_.find(full);
                    if(id==lower_to_idx_.end())break;
                    const auto& e=lexicon_[id->second];
                    if(e.log_freq>=4.f || everyday_.count(full)){
                        float boost=std::clamp(e.log_freq-3.2f,0.f,1.7f)+.7f*everyday_.count(full);
                        neural.push_back({hits[i].word,b.score+.95f*boost+conversationBias(full)+sequencePrior(full)});
                    }
                    break;
                }
            }
            if(!neural.empty()){
                std::sort(neural.begin(),neural.end(),better);
                float anchor=hits.empty()?0:hits.front().score;
                float best=neural.front().score;

                auto rival=std::find_if(neural.begin(),neural.end(),[&](const auto& n){return n.word!=neural.front().word;});
                float gap=rival==neural.end()?1.5f:best-rival->score;
                const float strength=dense ? 1.55f : sparse ? std::clamp(.38f+.42f*gap,.38f,1.38f) : std::clamp(.24f+.37f*gap,.24f,1.28f);
                if(best>=beam.front().score-(dense?5.f:2.5f)){
                    for(auto& h:hits)h.score=anchor+.44f*(h.score-anchor)-strength;
                    for(auto& n:neural){
                        const auto nLower=to_lower_ascii(n.word);
                        float bias=dense ? -.95f : (sparse && gap>1.2f ? -.55f : -1.1f);
                        size_t matchedIdx=hits.size();
                        for(size_t hi=0;hi<hits.size();++hi){
                            if(to_lower_ascii(hits[hi].word)==nLower){
                                const float shape=hits[hi].score-anchor+strength;
                                bias=dense ? std::max(-1.2f,shape)+.55f : 1.6f*shape+.20f;
                                matchedIdx=hi;
                                break;
                            }
                        }
                        const float fused=anchor+.65f*(n.score-best)+bias;
                        if(matchedIdx<hits.size()){
                            hits[matchedIdx].score=std::max(hits[matchedIdx].score,fused);
                        } else {
                            hits.push_back({n.word,fused});
                        }
                    }
                    std::sort(hits.begin(),hits.end(),better);
                }
            }
        }
    }
    // Fuse context once per final candidate, including geometric-only results.
    if(!prev_lower.empty() && !hits.empty()){
        const float ceiling=hits.front().score;
        for(auto& h:hits){
            if(ceiling-h.score>1.8f)continue;
            auto w=to_lower_ascii(h.word);
            if(tier(w)==Tier::personal)continue;
            float pair=instinct::confidence(prev_lower+" "+w);
            float triple=context!=prev_lower ? instinct::confidence(context+" "+w):0.f;
            h.score+=std::min(0.85f,.52f*pair+.86f*triple);
        }
        std::sort(hits.begin(),hits.end(),better);
    }
    // Keep uncommon terms among alternatives, but require a larger lead
    // for them to displace a common word. User choices take precedence.
    if(!hits.empty() && tier(to_lower_ascii(hits.front().word))==Tier::rare){
        float best=hits.front().score;
        for(auto& h:hits){
            auto w=to_lower_ascii(h.word);
            auto t=tier(w);
            const float margin=(t==Tier::core) ? .58f : .38f;
            if(t==Tier::rare || best-h.score>margin)continue;
            // Demote the tail only for first place, retaining it in alternatives.
            h.score=best+.01f;
            std::sort(hits.begin(),hits.end(),better);
            break;
        }
    }
    // Plural subject + auxiliary is strong evidence when a compact
    // stroke is shared by two spellings with the same collapsed letters.
    if(times && !hits.empty() && prev_lower.size()>3 && prev_lower.back()=='s' &&
       prev_lower[prev_lower.size()-2]!='s'){
        auto collapsed=[](std::string word){
            word.erase(std::unique(word.begin(),word.end()),word.end());return word;
        };
        const auto path=collapsed(to_lower_ascii(hits.front().word));
        for(auto& h:hits){
            const auto w=to_lower_ascii(h.word);
            if((w=="are" || w=="were" || w=="have" || w=="do") && collapsed(w)==path &&
               tier(to_lower_ascii(hits.front().word))!=Tier::personal)h.score+=1.4f;
        }
        std::sort(hits.begin(),hits.end(),better);
    }
    // A near-exact, uniquely distinguishable path may identify an attested
    // literal absent from the ranked trie or an ordinary ranked word that
    // lost to the learned/frequency scorer. Keep the same high-precision
    // continuous-trace gates, never override learned choices or ambiguous
    // repeated/collinear spellings.
    if(times && raw_points.size()>=20 && duration_ms>=240 && duration_ms<=950 &&
       path_len>.38f && !hits.empty()) {
        const auto leader=to_lower_ascii(hits.front().word);
        auto geometry=[&](const std::string& word){
            std::array<Point2D,24> ideal;
            if(!build_swipe_template(word,ideal))return std::pair<float,float>{1.f,1.f};
            float sum=0,peak=0;
            for(size_t j=0;j<24;++j){float d=metric(loc[j],ideal[j]);sum+=d;peak=std::max(peak,d);}
            return std::pair<float,float>{sum/24,peak};
        };
        const float leaderDistance=geometry(leader).first;
        if(leaderDistance>.045f && tier(leader)!=Tier::personal &&
           !swipe_forms_.count(leader) && sequencePrior(leader)<.8f) {
            std::array<bool,26> first{},last{};
            for(int k=0;k<26;k++){
                first[k]=metric(start_pt,centers_[k])<=.025f;
                last[k]=metric(end_pt,centers_[k])<=.025f;
            }
            std::string best;float bestMean=1.f,bestPeak=1.f,secondMean=1.f;
            std::unordered_set<std::string> considered;
            bool bounded=true;
            auto inspect=[&](const char* word){
                if(!bounded || word[0]<'a'||word[0]>'z'||!first[word[0]-'a'])return;
                const size_t n=std::strlen(word);
                if(n<2||word[n-1]<'a'||word[n-1]>'z'||!last[word[n-1]-'a'])return;
                if(considered.size()>=4096){bounded=false;return;}
                std::string w(word);
                if(!considered.insert(w).second)return;
                const auto g=geometry(w);
                if(g.first<bestMean) {
                    secondMean=bestMean;bestMean=g.first;bestPeak=g.second;best=std::move(w);
                } else secondMean=std::min(secondMean,g.first);
            };
            for(int i=0;i<26;i++)if(first[i])for(int j=0;j<26;j++)if(last[j]){
                for(auto idx:swipe_buckets_[i*26+j])inspect(lexicon_[idx].lower.c_str());
            }
            for(const auto& w:swipe_extras_)inspect(w.c_str());
            for(const auto& kv:custom_)inspect(kv.first.c_str());
            // Static source provenance and licenses remain separate. Do not
            // insert these words into the ranking index or personal profile.
            // These generated exact-literal tables are lexicographically
            // sorted (the same invariant used by their binary membership
            // lookup). Visit only matching initial-letter ranges, retaining
            // the original per-table order, endpoint checks, tie order and
            // 4096 unique-candidate bound. No persistent index allocation.
            auto inspectSorted=[&](const auto& words){
                const auto end=std::end(words);
                for(int k=0;k<26 && bounded;++k)if(first[k]){
                    const char letter=static_cast<char>('a'+k);
                    auto it=std::lower_bound(std::begin(words),end,letter,
                        [](const auto& word,char initial){return word[0]<initial;});
                    for(;it!=end && (*it)[0]==letter && bounded;++it)inspect(*it);
                }
            };
            inspectSorted(attested_literals::entries);
            inspectSorted(attested_literals::entries7);
            inspectSorted(attested_literals::entries13);
            inspectSorted(attested_literals::entriesLong);
            inspectSorted(curated_literals::wiktionary);
            inspectSorted(curated_literals::llvm);
            inspectSorted(curated_literals::identifiers);
            inspectSorted(dialect_literals::entries);
            if(mixed_swipe_enabled_){inspectSorted(mixed_swipe::entries);inspectSorted(corpus_roman_swipe::entries);}
            const auto rankedBest=lower_to_idx_.find(best);
            const bool sourceLiteral=rankedBest==lower_to_idx_.end() &&
               (attested_literals::contains(best)||curated_literals::contains(best)||dialect_literals::contains(best)||(mixed_swipe_enabled_&&(mixed_swipe::contains(best)||corpus_roman_swipe::contains(best))));
            const bool ordinaryRanked=rankedBest!=lower_to_idx_.end() && !lexicon_[rankedBest->second].is_proper && tier(best)!=Tier::personal;
            if(bounded && best.size()>=6 && best.size()<=20 &&
               !personal_words_.count(best) && !rejected_pairs_.count(best) &&
               (sourceLiteral || ordinaryRanked) &&
               bestMean<=.018f && bestPeak<=.055f && secondMean-bestMean>=.03f &&
               leaderDistance-bestMean>=.035f) {
                const float score=hits.front().score+.01f;
                hits.erase(std::remove_if(hits.begin(),hits.end(),[&](const auto& h){return to_lower_ascii(h.word)==best;}),hits.end());
                hits.insert(hits.begin(),{ordinaryRanked?lexicon_[rankedBest->second].word:best,score});
            }
        }
    }
    // Keep real dictionary, learned and pinned alternatives only.
    for (size_t i = 0; i < hits.size() && results.size() < max_out; ++i) {
        std::string display=hits[i].word;
        const auto lower=to_lower_ascii(display);
        auto form=swipe_forms_.find(lower);
        if(form!=swipe_forms_.end() && !custom_.count(lower) && !rejected_pairs_.count(lower))
            display=form->second;
        if(std::none_of(results.begin(),results.end(),[&](const Candidate& c){return c.word==display;}))
            results.push_back({display,hits[i].score,results.empty()});
    }
    return results;
}

} // namespace glassboard

struct GBEngineHandle {
    glassboard::Engine impl;
    // A native allocation/other exception must not unwind across the Swift
    // C ABI. If a mutation failed halfway, its maps may disagree. Permanently
    // retire this instance; the Swift caller can continue literal typing.
    std::atomic<bool> failed{false};
};

namespace {
template<class Operation>
void bridge_mutate(GBEngineHandle* h, Operation&& op) noexcept {
    if(!h || h->failed.load(std::memory_order_acquire))return;
    try { op(h->impl); }
    catch(...) { h->failed.store(true,std::memory_order_release); }
}
template<class Operation>
size_t bridge_read(GBEngineHandle* h, Operation&& op) noexcept {
    if(!h || h->failed.load(std::memory_order_acquire))return 0;
    try {
        const auto count=op(h->impl);
        return h->failed.load(std::memory_order_acquire)?0:count;
    } catch(...) {
        h->failed.store(true,std::memory_order_release);
        return 0;
    }
}
// Swift converts the fixed C buffer into a String and may offer it for
// insertion. Never emit a partial word or a partial UTF-8 code point.
bool bridge_utf8(std::string_view s) noexcept {
    for(size_t i=0;i<s.size();) {
        const unsigned c=static_cast<unsigned char>(s[i++]);
        if(c==0)return false;
        if(c<0x80)continue;
        unsigned n=0,firstMin=0x80,firstMax=0xbf;
        if(c>=0xc2 && c<=0xdf)n=1;
        else if(c>=0xe0 && c<=0xef){n=2;if(c==0xe0)firstMin=0xa0;if(c==0xed)firstMax=0x9f;}
        else if(c>=0xf0 && c<=0xf4){n=3;if(c==0xf0)firstMin=0x90;if(c==0xf4)firstMax=0x8f;}
        else return false;
        if(n>s.size()-i)return false;
        for(unsigned j=0;j<n;++j){
            const unsigned b=static_cast<unsigned char>(s[i++]);
            if(b<(j==0?firstMin:0x80) || b>(j==0?firstMax:0xbf))return false;
        }
    }
    return true;
}
bool bridge_text(const char* p, size_t limit=4096) noexcept {
    if(!p)return false;
    for(size_t i=0;i<=limit;++i)if(p[i]=='\0')return bridge_utf8(std::string_view(p,i));
    return false;
}
size_t bridge_export(const std::vector<glassboard::Candidate>& res,GBCandidate* out,size_t max_out,bool allowAuto) noexcept {
    const size_t n=std::min(res.size(),max_out);
    // Validate the whole ranked prefix before writing anything. Dropping just
    // the first item could promote a lower-ranked automatic correction.
    for(size_t i=0;i<n;++i){
        const auto& x=res[i];
        if(x.word.empty() || x.word.size()>=sizeof(out[i].word) ||
           !std::isfinite(x.score) || !bridge_utf8(x.word))return 0;
    }
    for(size_t i=0;i<n;++i){
        const auto& x=res[i];
        std::memset(out[i].word,0,sizeof(out[i].word));
        std::memcpy(out[i].word,x.word.data(),x.word.size());
        out[i].word[x.word.size()]='\0';
        out[i].score=x.score;
        out[i].auto_apply=allowAuto && x.auto_apply;
    }
    return n;
}
bool bridge_output(GBCandidate* out,size_t count) noexcept { return out && count>=1 && count<=64; }
}

extern "C" {
GBEngineHandle* gb_engine_create(const char* lexicon_tsv_path) {
    try {
        auto h = std::make_unique<GBEngineHandle>();
        if (lexicon_tsv_path && *lexicon_tsv_path)
            h->impl.load_lexicon_tsv(lexicon_tsv_path, false);
        return h.release();
    } catch (...) {
        // Never unwind through the Swift C ABI. The wrapper allows literal typing.
        return nullptr;
    }
}
void gb_engine_destroy(GBEngineHandle* engine) { delete engine; }
void gb_engine_set_flags(GBEngineHandle* engine, bool autocorrect, bool swipe, bool learning) {
    bridge_mutate(engine,[&](auto& e){e.set_flags(autocorrect,swipe,learning);});
}
void gb_engine_set_mixed_swipe(GBEngineHandle* engine, bool enabled) {
    bridge_mutate(engine,[&](auto& e){e.set_mixed_swipe(enabled);});
}
void gb_engine_add_personal_word(GBEngineHandle* engine, const char* word, bool pinned) {
    if(bridge_text(word))bridge_mutate(engine,[&](auto& e){e.add_personal_word(word,pinned);});
}
void gb_engine_set_personal_word_state(GBEngineHandle* engine, const char* word, bool pinned, int acceptance) {
    if(bridge_text(word))bridge_mutate(engine,[&](auto& e){e.set_personal_word_state(word,pinned,acceptance);});
}
void gb_engine_add_seed_word(GBEngineHandle* engine, const char* word, bool independentCorrection) {
    if(bridge_text(word))bridge_mutate(engine,[&](auto& e){e.add_seed_word(word,independentCorrection);});
}
void gb_engine_remove_personal_word(GBEngineHandle* engine, const char* word) {
    if(bridge_text(word))bridge_mutate(engine,[&](auto& e){e.remove_personal_word(word);});
}
void gb_engine_clear_personal_words(GBEngineHandle* engine) {
    bridge_mutate(engine,[](auto& e){e.clear_personal_words();});
}
void gb_engine_record_rejection(GBEngineHandle* engine, const char* typed, const char* rejected_correction) {
    if(bridge_text(typed)&&bridge_text(rejected_correction))
        bridge_mutate(engine,[&](auto& e){e.record_rejection(typed,rejected_correction);});
}
// NUL-delimited UTF-8 corrections, explicit byte count. Validate the whole
// bounded group before replacing any state. A zero-byte group removes it.
void gb_engine_replace_rejections(GBEngineHandle* engine,const char* typed,
                                  const char* packed,size_t bytes) {
    if(!bridge_text(typed)||bytes>512u*4097u||(bytes&&!packed))return;
    bridge_mutate(engine,[&](auto& e){
        std::vector<std::string> corrections;
        size_t offset=0;
        while(offset<bytes){
            if(corrections.size()>=512)return;
            const auto remaining=std::min(bytes-offset,size_t(4097));
            const auto* end=static_cast<const char*>(std::memchr(packed+offset,0,remaining));
            if(!end)return;
            std::string_view value(packed+offset,size_t(end-(packed+offset)));
            if(!bridge_utf8(value))return;
            corrections.emplace_back(value);
            offset+=value.size()+1;
        }
        e.replace_rejections(typed,corrections);
    });
}
void gb_engine_record_acceptance(GBEngineHandle* engine, const char* word) {
    if(bridge_text(word))bridge_mutate(engine,[&](auto& e){e.record_acceptance(word);});
}
size_t gb_engine_suggest(GBEngineHandle* engine, const char* current_token, const char* prev_word, GBCandidate* out_candidates, size_t max_out) {
    return gb_engine_suggest_taps(engine,current_token,prev_word,nullptr,0,out_candidates,max_out);
}
size_t gb_engine_suggest_taps(GBEngineHandle* engine,const char* current_token,const char* prev_word,
                              const GBPoint* points,size_t count,GBCandidate* out_candidates,size_t max_out) {
    if(!engine || !bridge_output(out_candidates,max_out) || !bridge_text(current_token) || (prev_word&&!bridge_text(prev_word)))return 0;
    return bridge_read(engine,[&](auto& e){
        std::vector<glassboard::Point2D> taps;
        if(points && count<=28)for(size_t i=0;i<count;++i)taps.push_back({points[i].x,points[i].y});
        auto res=e.suggest(current_token,prev_word?prev_word:"",max_out,taps);
        // Missing/corrupt mapped index cannot authorize silent rewriting.
        return bridge_export(res,out_candidates,max_out,e.mapped_index());
    });
}
size_t gb_engine_boundary_candidate(GBEngineHandle* engine,const char* token,const char* prev_word,
                                    const GBPoint* points,size_t count,GBCandidate* out) {
    if(!engine || !out || !bridge_text(token) || (prev_word&&!bridge_text(prev_word)))return 0;
    return bridge_read(engine,[&](auto& e){
        std::vector<glassboard::Point2D> taps;
        if(points && count<=28)for(size_t i=0;i<count;++i)taps.push_back({points[i].x,points[i].y});
        return bridge_export(e.boundary_candidate(token,prev_word?prev_word:"",taps),out,1,true);
    });
}
size_t gb_engine_gap_seam_suggestion(GBEngineHandle* engine,const char* token,const char* prev_word,
                                    const GBPoint* points,size_t count,uint32_t mask,GBCandidate* out) {
    if(!engine||!out||!points||count<5||count>25||!mask||!bridge_text(token)||
       (prev_word&&!bridge_text(prev_word)))return 0;
    return bridge_read(engine,[&](auto& e){
        std::vector<glassboard::Point2D> taps;
        taps.reserve(count);
        for(size_t i=0;i<count;++i)taps.push_back({points[i].x,points[i].y});
        return bridge_export(e.gap_seam_suggestion(token,prev_word?prev_word:"",taps,mask),out,1,false);
    });
}
size_t gb_engine_decode_swipe(GBEngineHandle* engine, const GBPoint* points, size_t point_count, double duration_ms, const char* prev_word, GBCandidate* out_candidates, size_t max_out) {
    return gb_engine_decode_timed(engine,points,point_count,duration_ms,nullptr,0,prev_word,out_candidates,max_out);
}
float gb_pair_confidence(const char* phrase){
    if(!bridge_text(phrase))return 0.f;
    try { return std::max(instinct::confidence(phrase), glassboard::prior(prior1,phrase)); }
    catch(...) { return 0.f; }
}
unsigned gb_last_route(void){return glassboard::routeFlags;}
void gb_engine_trim_memory(GBEngineHandle* engine){bridge_mutate(engine,[](auto& e){e.trim_memory();});}
size_t gb_engine_decode_timed(GBEngineHandle* engine,const GBPoint* points,size_t point_count,double duration_ms,
        const double* times,float aspect,const char* prev_word,GBCandidate* out_candidates,size_t max_out){
    glassboard::routeFlags=0;
    if(!engine || !points || point_count==0 || point_count>2048 ||
        !bridge_output(out_candidates,max_out) || (prev_word&&!bridge_text(prev_word)))return 0;
    return bridge_read(engine,[&](auto& e){
        std::vector<glassboard::Point2D> pts;
        pts.reserve(point_count);
        for(size_t i=0;i<point_count;++i)pts.push_back({points[i].x,points[i].y});
        return bridge_export(e.decode_swipe(pts,duration_ms,prev_word?prev_word:"",max_out,times,aspect),out_candidates,max_out,true);
    });
}
bool gb_engine_is_attested_literal(const char* token) {
    if(!token)return false;
    if(!bridge_text(token))return true;
    try {
        const auto lower=glassboard::Engine::to_lower_ascii(token);
        return attested_literals::contains(lower) || curated_literals::contains(lower) || dialect_literals::contains(lower);
    } catch(...) { return true; }
}
bool gb_engine_shell_literal_context(const char* before) {
    if(!before)return false;
    if(!bridge_text(before))return true;
    try { return glassboard::Engine::shell_literal_context(before); }
    catch(...) { return true; }
}
bool gb_engine_is_protected_token(const char* token) {
    if(!bridge_text(token))return true;
    try { return glassboard::Engine::is_protected_token(token); }
    catch(...) { return true; }
}
}

void glassboard::Engine::set_centers(const std::array<glassboard::Point2D,26>& centers) {
    for (auto p: centers) {
        if (!(p.x>0 && p.x<1 && p.y>0 && p.y<1)) return;
    }
    for(size_t i=0;i<26;++i) key_centers_[char('a'+i)]=centers[i];
    cache_geometry();

}

extern "C" void gb_engine_set_centers(GBEngineHandle* engine,const GBPoint* points,size_t count) {
    if(!engine || !points || count!=26) return;
    std::array<glassboard::Point2D,26> centers;
    for(size_t i=0;i<26;++i) centers[i]={points[i].x,points[i].y};
    bridge_mutate(engine,[&](auto& e){e.set_centers(centers);});
}


extern "C" bool gb_gif_plausible(const uint8_t* bytes, size_t size) {
    return gif_media::plausible(bytes,size);
}


// Lazy initialization: no network or budget state work on the typing path.
static gif_media::Reservations& gifReservations() {
    static gif_media::Reservations r;
    return r;
}
extern "C" uint64_t gb_gif_reserve(size_t bytes,size_t headroom,bool unconstrained) {
    try {return gifReservations().acquire(bytes,headroom,unconstrained);}catch(...){return 0;}
}
extern "C" bool gb_gif_can_continue(uint64_t token,size_t bytes,size_t headroom,bool unconstrained) {
    try {return gifReservations().canContinue(token,bytes,headroom,unconstrained);}catch(...){return false;}
}
extern "C" void gb_gif_release(uint64_t token) {
    try {gifReservations().release(token);}catch(...){}
}
