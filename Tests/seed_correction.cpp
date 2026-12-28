#include "GlassBoardEngine.hpp"
#include <cassert>
#include <iostream>
using namespace glassboard;
static void setup(Engine& e){
    assert(e.load_lexicon_tsv("Shared/lexicon_en_in.tsv") && e.mapped_index());
    e.set_flags(true,true,true);
}
static bool applies(Engine& e,const std::string& raw,const std::string& ctx,const std::string& expected,const std::vector<Point2D>& pts={}){
    const auto b=e.boundary_candidate(raw,ctx,pts);
    const auto s=e.suggest(raw,ctx,3,pts);
    assert((b.empty()) == (s.empty()||!s[0].auto_apply));
    return !b.empty()&&b[0].auto_apply&&b[0].word==expected&&s[0].word==expected;
}
int main(){
    Engine old;setup(old);old.add_personal_word("meeting");old.add_personal_word("tomorrow");
    Engine e;setup(e);e.add_seed_word("meeting",true);e.add_seed_word("tomorrow",true);
    const std::vector<Point2D> taps={{.804739f,.716193f},{.276083f,.381272f},{.277629f,.395979f},{.428624f,.378160f},{.761100f,.399808f},{.716076f,.619792f},{.502174f,.529694f}};
    assert(!applies(old,"meetijg","at a","meeting",taps));
    assert(applies(e,"meetijg","at a","meeting",taps));
    assert(!applies(old,"meetin","the","meeting"));
    assert(applies(e,"meetin","the","meeting"));
    assert(!applies(old,"tomorro","is required","tomorrow"));
    assert(applies(e,"tomorro","is required","tomorrow"));
    // Seed literal, explicit personal override/pin, rejected correction,
    // learning/acceptance and clear/reload cannot inherit the seed shortcut.
    assert(e.boundary_candidate("meeting","at a",{}).empty());
    e.add_personal_word("meeting",true);
    assert(!applies(e,"meetijg","at a","meeting",taps));
    e.add_seed_word("meeting",true);
    assert(!applies(e,"meetijg","at a","meeting",taps));
    e.clear_personal_words();e.add_seed_word("meeting",true);
    assert(applies(e,"meetijg","at a","meeting",taps));
    e.record_rejection("meetijg","meeting");
    assert(e.boundary_candidate("meetijg","at a",taps).empty());
    e.clear_personal_words();e.add_seed_word("idhar",false);e.add_seed_word("acha",false);e.add_seed_word("baad",false);e.add_seed_word("bhai",false);
    for(auto [raw,ctx]:std::vector<std::pair<std::string,std::string>>{{"izhar","un ka"},{"axha","jo mujhy"},{"baaz","aur"},{"bhaj","inhein jail"}})
        assert(e.boundary_candidate(raw,ctx,{}).empty());
    std::cout<<"Seed self-competition: ordinary dictionary evidence independently wins; user/profile and Roman literals retained.\n";
}
