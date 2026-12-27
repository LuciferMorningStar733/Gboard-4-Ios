from pathlib import Path
import json,re,hashlib,collections,math,random,sys
from collections import Counter,defaultdict
r=Path(__file__).resolve().parents[1]
assert len(sys.argv)==3, 'usage: build_context_evidence.py self-dialogs.json woz-dialogs.json'
paths=dict(zip(('self-dialogs.json','woz-dialogs.json'),map(Path,sys.argv[1:])))
pins={'self-dialogs.json':'1e590ed0ccee279e40c2fb9e083d3b9417477c6bfe35ce5b2277167698dd858d','woz-dialogs.json':'cd3bc4e968487315d412c044d30af2bf0a4b33c3ef8b74c589f1e1fa832bf72f'}
known=set();proper=set()
for f in ['Shared/lexicon_en_in.tsv','Shared/dialogue.tsv']:
 for l in (r/f).read_text().splitlines():
  if l and not l.startswith('#'):
   p=l.split();w=p[0].lower();known.add(w)
   if len(p)>=3 and p[2]=='1':proper.add(w)
# Keep ordinary words and context only. No new vocabulary.
known-=proper
pair=Counter();triple=Counter();prefix=Counter();ctx2=Counter();unigram=Counter();total=0

def splitval(cid):return int(hashlib.sha256(('synapse-context70/'+cid).encode()).hexdigest()[:8],16)%10
def tokenise(text):
 for sentence in re.split('[.!?;\n]',text.lower()):
  w=re.findall(r"[a-z]+(?:'[a-z]+)?",sentence)
  if w:yield w
for name,h in pins.items():
 p=paths[name];assert hashlib.sha256(p.read_bytes()).hexdigest()==h
 for conv in json.loads(p.read_text()):
  fid=splitval(conv['conversation_id'])
  if fid>=8:continue
  for u in conv['utterances']:
   if u['speaker']!='USER':continue
   text=u['text'].strip()
   for words in tokenise(text):
    for i,w in enumerate(words):
     if not w.isalpha() or w not in known:continue
     unigram[w]+=1;total+=1
     if i and words[i-1] in known:
      a=words[i-1];prefix[a]+=1;pair[a,w]+=1
      if i>=2 and words[i-2] in known:
       x=words[i-2];ctx2[x,a]+=1;triple[x,a,w]+=1
def fnv(s):
 h=14695981039346656037
 for c in s.encode():h=((h^c)*1099511628211)&((1<<64)-1)
 return h
def maprows(counter,denom,mindata,mincontext):
 rows={}
 for key,c in counter.items():
  if c<mindata:continue
  n=denom[key[:-1] if len(key)==3 else key[0]]
  if n<mincontext:continue
  w=key[-1];p=c/n;prior=unigram[w]/total
  lift=(p+1e-5)/(prior+1e-5)
  if p<.014 or lift<2.5:continue
  # capped association-strength not a probability; minimum count, conditional share and lift
  strength=min(1.0,math.sqrt(p)*1.8)*min(1.0,math.log(lift)/math.log(6))
  if strength<.15:continue
  phrase=' '.join(key);h=fnv(phrase)
  assert h not in rows
  rows[h]=(round(255*strength),phrase,c,n)
 return rows
p=maprows(pair,prefix,8,25);t=maprows(triple,ctx2,5,12)
print('train tokens',total,'pairs',len(p),'triples',len(t))
header='''// Aggregate Taskmaster-1 USER-turn context evidence; CC BY 4.0; no source utterance text.
#pragma once
#include <cstdint>
#include <algorithm>
#include <string>
namespace contextual70 {
struct Entry{uint64_t key;uint8_t weight;};
'''
for n,d in [('pairs',p),('triples',t)]:
 header+=f'inline constexpr Entry {n}[]={{\n'+''.join(f'{{{k}ULL,{v[0]}}},\n' for k,v in sorted(d.items()))+'};\n'
header+='''inline constexpr uint64_t basis=14695981039346656037ULL, prime=1099511628211ULL;
inline uint64_t append(uint64_t h,const std::string& s){for(unsigned char c:s)h=(h^c)*prime;return h;}
inline uint64_t prefix(const std::string& s){return (append(basis,s)^static_cast<unsigned char>(' '))*prime;}
template<size_t N> inline float query(const Entry(&a)[N],uint64_t h){auto e=a+N;auto i=std::lower_bound(a,e,h,[](const Entry& x,uint64_t k){return x.key<k;});return i!=e&&i->key==h?float(i->weight)/255.f:0.f;}
inline float score(uint64_t previous,uint64_t history,bool hasHistory,const std::string& w){float p=query(pairs,append(previous,w));if(hasHistory)p=std::max(p,query(triples,append(history,w)));return p;}
}
'''
(r/'CoreEngine/Context70.hpp').write_text(header)
