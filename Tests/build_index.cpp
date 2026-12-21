#include "GlassBoardEngine.hpp"
#include <iostream>
int main() {
    // The build script starts this test with a placeholder index. Runtime
    // startup must keep the builtin set in this case, never heap-build the TSV.
    glassboard::Engine runtime;
    auto small=runtime.vocabulary_size();
    if(runtime.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false) ||
       runtime.vocabulary_size()!=small || runtime.suggest("the").empty())return 5;
    std::cout<<"Missing index: retained "<<small<<" builtin entries\n";
    glassboard::Engine e;
    if(!e.load_lexicon_tsv("Shared/lexicon_en_in.tsv") || e.mapped_index() ||
       !e.export_index("Shared/deletes.gbidx"))return 1;
    glassboard::Engine mapped;
    if(!mapped.load_lexicon_tsv("Shared/lexicon_en_in.tsv",false) || !mapped.mapped_index())return 2;
    for(auto word:{"tommorow","keybaord","speling","pleaes","corrects","bhai","laptops","exampel","fdeos"}){
        auto a=e.suggest(word), b=mapped.suggest(word);
        if(a.size()!=b.size())return 3;
        for(size_t i=0;i<a.size();++i)
            if(a[i].word!=b[i].word || a[i].score!=b[i].score || a[i].auto_apply!=b[i].auto_apply)return 4;
    }
    std::cout<<"Mapped index matches reference, vocabulary "<<mapped.vocabulary_size()<<"\n";
}
