import json,re,zipfile,collections,pathlib,hashlib,random
P=pathlib.Path;import sys;src=P(sys.argv[1]);root=P(sys.argv[2]);out=P(sys.argv[3]);out.mkdir(parents=True,exist_ok=True)
pins={'hindi.zip':'d199e4ad97f93eb737dbd0a882bf95dedc3c44ccdce5d8f0bd979ea37aa8c80e','hi.translit.sampled.train.tsv':'4b3f872d3363a91f949dfb640acab6a968ed7d2d65829a22af662c3e99ef7803','hi.translit.sampled.dev.tsv':'62019ba0e046ceffd7211a2797daf2d2970da77586ee056dcecaa34c38392bce','hi.translit.sampled.test.tsv':'37dccdd2ca18a520267588b472f293ce805a1444a5ca2a99169417da17d9bafd'}
for f,h in pins.items():assert hashlib.sha256((src/f).read_bytes()).hexdigest()==h
def xlit(split):
 with zipfile.ZipFile(src/'hindi.zip') as z:
  data=json.loads(z.read('HiEn_ann1_'+split+'.json'))
  return {r for rs in data.values() for r in rs if re.fullmatch('[a-z]{4,18}',r)}
def dak(split):
 c=collections.Counter()
 for l in (src/('hi.translit.sampled.'+split+'.tsv')).read_text().splitlines():
  v=l.split('\t')
  if len(v)==3 and re.fullmatch('[a-z]{4,18}',v[1]):c[v[1]]+=int(v[2])
 return c
x=xlit('train');d=dak('train');dual={w for w in x if d[w]>=2}
lex={}
for line in (root/'Shared/lexicon_en_in.tsv').read_text().splitlines():
 if line.startswith('#'):continue
 v=line.split('\t')
 if len(v)>=3 and re.fullmatch('[a-z]+',v[0]):lex[v[0]]=(int(v[1]),v[2])
att=set()
for f in ['AttestedLiterals','CuratedLiterals','DialectLiterals']:
 att.update(re.findall(r'"([a-z]{3,20})"',(root/'CoreEngine'/(f+'.hpp')).read_text()))
typos=set()
for f in ['ExplicitTypos','TechnicalRecovery']:
 typos.update(re.findall(r'\{"([a-z]+)","[a-z]+"\}',(root/'CoreEngine'/(f+'.hpp')).read_text()))
allowed=sorted(dual-set(lex)-att-typos)
sw=(root/'Shared/PowerTyping.swift').read_text();group=re.search(r'static let groups = \[\s*"([^"]+)"',sw).group(1);more=re.search(r'static let roman=Set\(\(groups\[0\]\+"([^"]+)"',sw).group(1)
anchors=sorted({w for w in (group+' '+more).split() if len(w)>=4 and w in dual})
hdr=['// Hindi exact contextual protection, training-only, CC BY-SA 4.0.','// Dakshina (Google Research) and StoryWeaver/AI4Bharat Xlit (CC BY 4.0).','// Exact Roman form cross-attested; not a ranked vocabulary or translation.','#pragma once','#include <algorithm>','#include <cstring>','#include <iterator>','#include <string>','namespace regional_literals {','inline constexpr char entries[][19]={']+['    "'+w+'",' for w in allowed]+['};','inline constexpr char anchors[][19]={']+['    "'+w+'",' for w in anchors]+['};','template<typename Table> inline bool contains(const Table& t,const std::string& w){','    auto end=std::end(t);','    auto it=std::lower_bound(std::begin(t),end,w,[](const auto& a,const auto& b){return std::strcmp(a,b.c_str())<0;});','    return it!=end && w==*it;','}','inline bool context(const std::string& history) {','    size_t end=history.size();','    for(int i=0;i<2 && end>0;++i){','        auto pos=history.rfind(\' \',end-1);','        auto start=pos==std::string::npos?0:pos+1;','        if(contains(anchors,history.substr(start,end-start)))return true;','        end=pos==std::string::npos?0:pos;','    }','    return false;','}','inline bool protects(const std::string& lower,const std::string& history) {','    return lower.size()>=4 && lower.size()<=18 && context(history) && contains(entries,lower);','}','}']
(out/'RegionalLiterals.hpp').write_text('\n'.join(hdr)+'\n')
(out/'allow.tsv').write_text('\n'.join(w+'\t'+str(d[w]) for w in allowed)+'\n')
# Evaluation is separate source splits; no data from test/dev enters candidate table.
prior=set()
for directory in sys.argv[4:]:
 for f in P(directory).glob('*.tsv'):
  for line in f.read_text().splitlines():prior.update(line.split('\t')[-2:])
r=random.Random(274001)
dd=dak('test');dv=dak('dev')
pool={w for w,n in (dd+dv).items() if n>=2 and w not in lex and w not in att and w not in typos and w not in prior}
pool.update((xlit('valid')|xlit('test'))-set(lex)-att-typos-prior)
pool={x for x in pool if re.fullmatch('[a-z]{4,18}',x)}
sample=r.sample(sorted(pool),min(1500,len(pool)))
rows=[]
for w in sample:
 for ctx in ['kal bhai','we found']:
  rows.append(('regional-source-literal' if ctx=='kal bhai' else 'english-context-literal',ctx,w,w))
used=set(sample)|prior
for w in r.sample(sorted(lex),len(lex)):
 if w in used or not (6<=len(w)<=14 and lex[w][0]>=1200 and lex[w][1]=='0'):continue
 i=r.randrange(1,len(w)-1);raw=w[:i]+w[i+1:]
 if raw in used or raw in lex or raw in att or raw in typos:continue
 rows.append(('mixed-english-omission','kal bhai',raw,w));used.update((w,raw))
 if sum(x[0]=='mixed-english-omission' for x in rows)>=1000:break
r.shuffle(rows)
fixture=out/'fresh40.tsv';fixture.write_text(''.join('\t'.join(x)+'\n' for x in rows))
print('dual',len(dual),'allow',len(allowed),'anchors',len(anchors),anchors,'heldout rows',len(rows),'allowlist overlap',sum(w in allowed for w in sample),'SHA',hashlib.sha256(fixture.read_bytes()).hexdigest())
