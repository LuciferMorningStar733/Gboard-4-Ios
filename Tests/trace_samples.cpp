#include "GlassBoardEngine.hpp"
#include <fstream>
#include <iostream>
#include <random>
#include <algorithm>
using namespace glassboard;
using namespace std;
string target;
int group;
void traceExample(const string& word,const array<float,16>& features) {
    cout<<group<<" "<<(word==target);
    for(auto f:features) cout<<" "<<f;
    cout<<'\n';
}
int main(int argc,char **argv) {
    if(argc!=2)return 2;
    mt19937 rng(92103+stoi(argv[1]));
    Engine e;
    if(!e.load_lexicon_tsv("Shared/lexicon_en_in.tsv"))return 1;
    vector<string> words;
    for(auto file:{"Shared/dialogue.tsv","Shared/lexicon_en_in.tsv"}){
        ifstream input(file);
        string line;
        int count=0;
        while(getline(input,line)){
            auto w=line.substr(0,line.find('\t'));
            if(w.size()<3 || w.size()>13 || w.find_first_not_of("abcdefghijklmnopqrstuvwxyz")!=string::npos)continue;
            words.push_back(w);
            if(++count==14000)break;
        }
    }
    Point2D p[26]; int row=0;
    for(string keys:{"qwertyuiop","asdfghjkl","zxcvbnm"}){
        float x=row==0?.058f:row==1?.107f:.205f;
        for(char ch:keys){p[ch-'a']={x,.409f+row*.162f}; x+=.0982f;}row++;
    }
    normal_distribution<float> noise;
    for(group=0;group<4000;group++){
        target=words[rng()%words.size()];
        float dx=.014f*noise(rng),dy=.024f*noise(rng);
        float spread=.015f+.006f*(rng()%6);
        vector<Point2D> path;
        int density=2+rng()%6;
        for(char ch:target){
            auto b=p[ch-'a'];
            b.x+=dx+spread*noise(rng); b.y+=dy+spread*noise(rng)*1.57f;
            if(!path.empty()){
                auto a=path.back();
                int samples=std::max(1,density+int(rng()%3)-1);
                for(int j=1;j<samples;j++)path.push_back({a.x+(b.x-a.x)*j/samples+noise(rng)*.005f,a.y+(b.y-a.y)*j/samples+noise(rng)*.008f});
            }
            path.push_back(b);
        }
        int passes=rng()%5;
        for(int k=0;k<passes;k++){
            auto copy=path;
            for(size_t j=1;j+1<path.size();j++)path[j]={(copy[j-1].x+2*copy[j].x+copy[j+1].x)/4,(copy[j-1].y+2*copy[j].y+copy[j+1].y)/4};
        }
        e.decode_swipe(path,170);
    }
}
