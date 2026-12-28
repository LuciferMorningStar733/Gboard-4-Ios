#include "GlassBoardEngine.hpp"
#include <cassert>
#include <iostream>
using namespace glassboard;
int main() {
    Engine e;assert(e.load_lexicon_tsv("Shared/lexicon_en_in.tsv") && e.mapped_index());
    e.set_flags(true,true,true);
    const std::vector<std::pair<std::string,std::string>> forms={
        {"hasnt","hasn't"},{"wasnt","wasn't"},{"isnt","isn't"},{"dont","don't"},
        {"doesnt","doesn't"},{"didnt","didn't"},{"cant","can't"},{"couldnt","couldn't"},
        {"wouldnt","wouldn't"},{"shouldnt","shouldn't"},{"havent","haven't"},{"hadnt","hadn't"},
        {"arent","aren't"},{"werent","weren't"},{"neednt","needn't"},{"mustnt","mustn't"},{"mightnt","mightn't"}
    };
    unsigned total=0;
    for(const auto &[raw,target]:forms) {
        for(const auto *context:{"","it","he","we","it really","you know","they already","I","she probably","this change"}) {
            auto s=e.suggest(raw,context,3);auto b=e.boundary_candidate(raw,context,{});
            assert(!s.empty() && s[0].word==target && s[0].auto_apply);
            assert(b.size()==1 && b[0].word==target && b[0].auto_apply);
            assert(e.boundary_candidate(target,context,{}).empty());
            ++total;
        }
        assert(e.boundary_candidate(raw,"sudo",{}).empty());
        auto s=e.suggest(raw,"sudo",3);
        assert(!s.empty() && s[0].word==raw && !s[0].auto_apply);
        for(auto &c:s)assert(!c.auto_apply);
    }
    for(const auto *raw:{"wont","hasn't","hasn’t","isn't","wasn't","isn’t","wasn’t","HASNT","Hasnt","foo.wasnt","wasnt.txt","hasnt_1"})
        assert(e.boundary_candidate(raw,"it",{}).empty());
    for(const auto &[raw,target]:forms) {
        e.add_personal_word(raw);assert(e.boundary_candidate(raw,"it",{}).empty());
    }
    e.clear_personal_words();
    for(const auto &[raw,target]:forms) {
        e.record_rejection(raw,target);assert(e.boundary_candidate(raw,"it",{}).empty());
    }
    e.clear_personal_words();e.set_flags(false,true,true);
    for(const auto &[raw,target]:forms) assert(e.boundary_candidate(raw,"it",{}).empty());
    std::cout<<"Canonical negative omission: "<<total<<" context/strip/boundary checks; personal/rejected/correct/CLI/identifier/explicit apostrophe protected\n";
}
