#pragma once
#include <array>
#include <atomic>
#include <mutex>
#include <marisa.h>
#include <memory>
#include <cstdint>
#include <string>
#include <string_view>
#include <unordered_map>
#include <unordered_set>
#include <utility>
#include <vector>

namespace swipekb {class SwipeNet;}
namespace length_research {struct Bundle;}
namespace glassboard {

struct Point2D {
    float x;
    float y;
};

struct Candidate {
    std::string word;
    float score = 0.0f;
    bool auto_apply = false;
};

struct LexiconEntry {
    std::string word;
    std::string lower;
    float log_freq = 0.0f;
    bool is_proper = false;

};

class Engine {
public:
    Engine();
    bool export_index(const std::string& path) const;
    bool mapped_index() const {return bool(indexMapping_);}
    bool load_lexicon_tsv(const std::string& path, bool allowBuild=true);
    void load_builtin_defaults();
    size_t vocabulary_size() const { return lexicon_.size(); }

    void set_centers(const std::array<Point2D,26>& centers);
    void set_flags(bool autocorrect, bool swipe, bool learning);
    void set_mixed_swipe(bool enabled) { mixed_swipe_enabled_=enabled; }
    void add_personal_word(const std::string& word, bool pinned = false);
    void set_personal_word_state(const std::string& word, bool pinned, int acceptance);
    void add_seed_word(const std::string& word, bool independentCorrection);
    void remove_personal_word(const std::string& word);
    void clear_personal_words();
    void record_rejection(const std::string& typed, const std::string& rejected_correction);
    void replace_rejections(const std::string& typed, const std::vector<std::string>& corrections);
    void record_acceptance(const std::string& word);

    std::vector<Candidate> suggest(const std::string& token, const std::string& prev_word = "", size_t max_out = 3, const std::vector<Point2D>& taps = {}) const;
    std::vector<Candidate> boundary_candidate(const std::string&, const std::string&, const std::vector<Point2D>&) const;
    // A separate manual-only offer for an explicitly marked physical gap
    // contact. The caller must validate the unadjusted view-space touch.
    // Never called by the automatic boundary or ordinary ranking paths.
    std::vector<Candidate> gap_seam_suggestion(const std::string&,const std::string&,
        const std::vector<Point2D>&,uint32_t) const;
    std::vector<Candidate> decode_swipe(const std::vector<Point2D>& raw_points, double duration_ms, const std::string& prev_word = "", size_t max_out = 3,
        const double* times=nullptr, float canvasAspect=0) const;
    void trim_memory();

    static bool is_protected_token(const std::string& token);
    static bool shell_literal_context(std::string_view before);
    static std::string to_lower_ascii(const std::string& s);

private:
    friend struct PersonalPerformanceTests;
    std::vector<Candidate> suggest_internal(const std::string&, const std::string&, size_t, const std::vector<Point2D>&) const;
    std::vector<Candidate> suggest_impl(const std::string&, const std::string&, size_t, const std::vector<Point2D>&, bool includeManual) const;
    std::string modelPath_;
    std::string lengthModelPath_;
    // Tap suggestions on the serial worker and immediate Space decisions
    // can rank concurrently. Publish only immutable owning snapshots.
    mutable std::mutex lengthModelMutex_;
    mutable std::shared_ptr<const length_research::Bundle> lengthModel_;
    mutable std::atomic<bool> lengthModelMissing_{false};
    mutable uint64_t lengthModelEpoch_=0;
    std::shared_ptr<const length_research::Bundle> prepare_length_model() const;
    void discard_length_model(bool missing=false, bool reload=false) const;
    mutable std::shared_ptr<swipekb::SwipeNet> network_;
    mutable bool modelMissing_=false;
    bool prepare_network() const;
    bool autocorrect_enabled_ = true;
    bool swipe_enabled_ = true;
    bool mixed_swipe_enabled_ = true;
    bool learning_enabled_ = true;

    std::unordered_map<char, Point2D> key_centers_;
    struct Packed {uint32_t offset; float freq; uint16_t length; uint8_t proper, reserved;};
    struct Vocabulary : std::vector<LexiconEntry> {
        const Packed *records=nullptr;
        const char *strings=nullptr;
        size_t count=0;
        size_t size()const{return records?count:std::vector<LexiconEntry>::size();}
        // Mapped strings are immutable for the lifetime of the index.
        // Read them without allocating a pair of temporary strings when
        // rejecting prefix candidates. Only materialize surviving entries.
        std::string_view lowerView(size_t i)const{
            if(!records)return at(i).lower;
            const auto& r=records[i];
            return {strings+r.offset+r.length,r.length};
        }
        float frequencyAt(size_t i)const{return records?records[i].freq:at(i).log_freq;}
        bool properAt(size_t i)const{return records?bool(records[i].proper):at(i).is_proper;}
        LexiconEntry operator[](size_t i)const{
            if(!records)return at(i);
            auto r=records[i];
            auto p=strings+r.offset;
            return {{p,r.length},{p+r.length,r.length},r.freq,bool(r.proper)};
        }
    } lexicon_;
    uint64_t resourceTag_=0;

    // Only the start/end buckets near the gesture need full path scoring.
    std::array<std::vector<uint32_t>,26*26> swipe_buckets_;
    std::unordered_set<std::string> everyday_;
    std::vector<std::string> swipe_extras_;
    std::unordered_map<std::string,std::string> swipe_forms_;
    void init_swipe_vocabulary();
    // During seed import, IDs are mutable. Once mapped, release the hash table.
    struct Lookup {
        std::unordered_map<std::string,uint32_t> staging;
        marisa::Trie trie;
        const uint32_t* ids=nullptr;
        struct Result {
            uint32_t second;
            const Result* operator->()const{return this;}
            bool operator==(Result b)const{return second==b.second;}
            bool operator!=(Result b)const{return second!=b.second;}
        };
        Result end()const{return {UINT32_MAX};}
        Result find(const std::string& w)const{
            if(!ids){
                auto i=staging.find(w);
                return i==staging.end()?end():Result{i->second};
            }
            marisa::Agent a;
            a.set_query(w.data(),w.size());
            return trie.lookup(a)?Result{ids[a.key().id()]}:end();
        }
        bool count(const std::string& w)const{return find(w)!=end();}
        uint32_t at(const std::string& w)const{return find(w).second;}
    } lower_to_idx_;
    // SymSpell-style 1-delete hash index for O(1) candidate lookup over 75k+ words
    std::shared_ptr<void> indexMapping_;
    const uint64_t *single_=nullptr, *dual_=nullptr;
    size_t singleCount_=0, dualCount_=0;
    bool map_index(const std::string& path);
    uint64_t vocabulary_tag() const;
    std::vector<uint64_t> delete_index_;
    using CustomEntry=std::pair<const std::string,std::string>;
    std::unordered_map<std::string,std::string> custom_;
    // Stable unordered_map node addresses; one bounded pointer vector sorted
    // by initial byte. No duplicate strings or per-bucket retained capacity.
    std::vector<const CustomEntry*> customByInitial_;
    std::vector<uint32_t> alphabetical_;
    std::vector<uint64_t> second_deletes_;
    // Exact same frequent IDs, partitioned by first letter.
    std::array<std::vector<uint32_t>,26> frequentByFirst_;
    std::array<std::vector<uint32_t>,26> completions_;
    void finalize_index();
    std::unordered_map<std::string, std::string> contractions_;
    std::unordered_map<std::string, std::string> split_phrases_;
    std::unordered_map<std::string, std::unordered_map<std::string, float>> bigrams_;
    std::unordered_set<std::string> personal_words_;
    std::unordered_set<std::string> seeded_words_;
    std::unordered_set<std::string> pinned_words_;
    std::unordered_map<std::string, std::unordered_set<std::string>> rejected_pairs_;
    std::unordered_map<std::string, int> accepted_counts_;

    void init_key_centers();
    void cache_geometry();
    std::array<Point2D,26> centers_{};
    float spacing_[26][26]{}, substitution_[26][26]{};
    // Default number-row collapse stretches normalized Y, not the letter pitch.
    // Restrict correction normalization to the exact built-in affine layout.
    float tapYScale_=1.f;
    void init_bigrams();
    void init_contractions_and_splits();
    void add_word_internal(const std::string& word, float freq, bool is_proper, bool index_deletes = true);
    void index_word_deletes(uint32_t idx, const std::string& lower);
    float key_sub_cost(char a, char b) const;
    float weighted_edit_distance(const std::string& a, const std::string& b) const;
    float bounded_candidate_distance(const std::string& a,const std::string& b,float budget=1.75f) const;
    bool build_swipe_template(const std::string& lower, std::array<Point2D, 24>& loc) const;
    static std::array<Point2D, 24> resample_path(const std::vector<Point2D>& pts);
    static std::array<Point2D, 24> normalize_shape(const std::array<Point2D, 24>& pts);
};

} // namespace glassboard

