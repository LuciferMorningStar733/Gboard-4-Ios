#include "GlassBoardEngine.hpp"
#include <iostream>
int main() {
    glassboard::Engine e;
    if(!e.load_lexicon_tsv("Shared/lexicon_en_in.tsv") || e.mapped_index() ||
       !e.export_index("Shared/deletes.gbidx"))return 1;
    glassboard::Engine mapped;
    if(!mapped.load_lexicon_tsv("Shared/lexicon_en_in.tsv") || !mapped.mapped_index())return 2;
    for(auto word:{"tommorow","keybaord","speling","pleaes","corrects","bhai","laptops","exampel","fdeos"}){
        auto a=e.suggest(word), b=mapped.suggest(word);
        if(a.size()!=b.size())return 3;
        for(size_t i=0;i<a.size();++i)
            if(a[i].word!=b[i].word || a[i].score!=b[i].score || a[i].auto_apply!=b[i].auto_apply)return 4;
    }
    std::cout<<"Mapped index matches reference, vocabulary "<<mapped.vocabulary_size()<<"\n";
}
