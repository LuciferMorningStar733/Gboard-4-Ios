"""Source-derived dual human Hindi romanization exact literal table, CC BY-SA 4.0.
Provide the official Dakshina v1.0 Hindi lexicon TSVs and StoryWeaver/AI4Bharat
Hindi_Xlit_dataset.zip. Preserve the separate original data licences.
"""
from pathlib import Path
import hashlib,zipfile,json,collections,unicodedata,re,sys
root=Path(sys.argv[1]);src=Path(sys.argv[2]);dest=Path(sys.argv[3])
pins={
'hindi.zip':'d199e4ad97f93eb737dbd0a882bf95dedc3c44ccdce5d8f0bd979ea37aa8c80e',
'hi.translit.sampled.dev.tsv':'62019ba0e046ceffd7211a2797daf2d2970da77586ee056dcecaa34c38392bce',
'hi.translit.sampled.test.tsv':'37dccdd2ca18a520267588b472f293ce805a1444a5ca2a99169417da17d9bafd',
'hi.translit.sampled.train.tsv':'4b3f872d3363a91f949dfb640acab6a968ed7d2d65829a22af662c3e99ef7803'}
for name,sha in pins.items():assert hashlib.sha256((src/name).read_bytes()).hexdigest()==sha,name
m=collections.defaultdict(set)
with zipfile.ZipFile(src/'hindi.zip') as z:
 for n in z.namelist():
  if n.endswith('.json'):
   for h,rs in json.loads(z.read(n)).items():
    for r in rs:
     if re.fullmatch('[a-z]{4,18}',r):m[r].add(unicodedata.normalize('NFC',h))
dual=collections.defaultdict(set)
for p in sorted(src.glob('hi.translit.sampled.*.tsv')):
 for row in p.read_text().splitlines():
  vals=row.split('\t')
  if len(vals)!=3:continue
  h,r,count=vals;h=unicodedata.normalize('NFC',h)
  if re.fullmatch('[a-z]{4,18}',r) and int(count)>=2 and h in m.get(r,set()):dual[r].add((h,int(count)))
lex=set(l.split()[0].lower() for l in (root/'Shared/lexicon_en_in.tsv').read_text().splitlines() if l and not l.startswith('#'))
prot=set()
for f in ['AttestedLiterals.hpp','DialectLiterals.hpp','CuratedLiterals.hpp']:
 prot.update(re.findall('"([a-z]+)"',(root/'CoreEngine'/f).read_text()))
typos=set()
for f in ['ExplicitTypos.hpp','TechnicalRecovery.hpp']:
 typos.update(re.findall(r'\{"([a-z]+)","[a-z]+"\}',(root/'CoreEngine'/f).read_text()))
eligible=sorted(set(dual)-lex-prot-typos)
header=['// Generated from dual exact Hindi romanizations (CC BY-SA 4.0).',
'// Dakshina v1.0 (Google Research); StoryWeaver & AI4Bharat Xlit (CC BY 4.0).',
'// Attribution and source hashes: Shared/NOTICE.md; no ranking additions.',
'#pragma once','#include <algorithm>','#include <cstring>','#include <iterator>','#include <string>','namespace roman_literals {','inline constexpr char entries[][19]={']
header += ['    "'+w+'",' for w in eligible]
header += ['};','inline bool contains(const std::string& w) {',
'    if(w.size()<4 || w.size()>18)return false;',
'    const auto end=std::end(entries);',
'    auto it=std::lower_bound(std::begin(entries),end,w,[](const auto& a,const auto& b){return std::strcmp(a,b.c_str())<0;});',
'    return it!=end && w==*it;','}','}']
(dest/'RomanLiterals.hpp').write_text('\n'.join(header)+'\n')
(dest/'roman_literals.tsv').write_text('\n'.join(w+'\t'+','.join(h+':'+str(c) for h,c in sorted(dual[w])) for w in eligible)+'\n')
print(len(dual),len(eligible),hashlib.sha256((dest/'RomanLiterals.hpp').read_bytes()).hexdigest())
