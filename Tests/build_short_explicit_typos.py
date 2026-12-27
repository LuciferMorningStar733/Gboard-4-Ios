from pathlib import Path
import re,hashlib,zipfile,sys
root=Path(__file__).resolve().parents[1]
assert len(sys.argv)==5, 'usage: build_short_explicit_typos.py codespell.txt en_GB.dic en_US.dic IN.zip'
paths=dict(zip(('pinned-codespell.txt','sources/en_GB.dic','sources/en_US.dic','sources/IN.zip'),map(Path,sys.argv[1:])))
checks={'pinned-codespell.txt':'2b849e8d918d10d30dd53f6265cb09bb97181ba2a899bdacc3ef809e4650cabd','sources/en_GB.dic':'04e90f34f5263bf26780e9c4a442e9ad16584e227af49ddd1b3b21b01df5b29c','sources/en_US.dic':'f0b1a234bd178bdd01875b2a392a9647f888b8fe879f79c52aae62c2759b3647','sources/IN.zip':'06a3eba9d86628fe0d42ab1cf1c915fe826d4a6caf6392303d8152b0ba657ba7'}
for n,d in checks.items():assert hashlib.sha256(paths[n].read_bytes()).hexdigest()==d
known=set(); ranked={}
for file in ['Shared/lexicon_en_in.tsv','Shared/dialogue.tsv']:
 for l in (root/file).read_text().splitlines():
  if l and l[0]!='#':known.add(l.split()[0].lower())
  if file.endswith('lexicon_en_in.tsv'):
   try:w,f,p=l.split('\t')[:3];ranked[w.lower()]=(int(f),int(p))
   except:pass
protected=set(known)
for file in ['CoreEngine/AttestedLiterals.hpp','CoreEngine/CuratedLiterals.hpp','CoreEngine/DialectLiterals.hpp']:
 protected.update(re.findall(r'"([a-z]{3,20})"',(root/file).read_text()))
for n in ['sources/en_GB.dic','sources/en_US.dic']:
 protected.update(l.split('/',1)[0].lower() for l in paths[n].read_text(encoding='utf-8-sig').splitlines() if l)
with zipfile.ZipFile(paths['sources/IN.zip']) as z:
 with z.open('IN.txt') as f:
  for l in f:
   fields=l.decode('utf-8').split('\t');protected.update(w.lower() for w in fields[1:3]);protected.update(w.lower() for w in fields[3].split(','))
# Exact lower-case single interior insertion/deletion or adjacent swap only.
def interior_motor(raw,target):
 if raw[0]!=target[0] or raw[-1]!=target[-1]:return False
 if len(raw)==len(target):return any(raw[:i]+raw[i+1]+raw[i]+raw[i+2:]==target for i in range(1,len(raw)-2))
 if abs(len(raw)-len(target))==1:
  a,c=max([raw,target],key=len),min([raw,target],key=len);return any(a[:i]+a[i+1:]==c for i in range(1,len(a)-1))
 return False
variants=(('ization','isation'),('izations','isations'),('ize','ise'),('ized','ised'),('izes','ises'),('izing','ising'),('izer','iser'),('izers','isers'),('yze','yse'),('yzed','ysed'),('yzes','yses'),('yzing','ysing'),('or','our'),('ors','ours'),('er','re'),('ers','res'),('ense','ence'),('enses','ences'))
def dialect(target):return any(target.endswith(left) and target[:-len(left)]+right in protected for a,c in variants for left,right in [(a,c),(c,a)])
allpairs={}; conflicts=set()
for l in paths['pinned-codespell.txt'].read_text().splitlines():
 if '->' not in l:continue
 raw,target=l.split('->',1)
 if raw in allpairs and allpairs[raw]!=target:conflicts.add(raw)
 allpairs[raw]=target
pairs={}
for a,t in allpairs.items():
 if a in conflicts or not re.fullmatch('[a-z]{7}',a) or not re.fullmatch('[a-z]{6,8}',t) or a in protected or t not in ranked or ranked[t][1] or dialect(t) or not interior_motor(a,t):continue
 pairs[a]=t
print('eligible exact seven-letter source pairs',len(pairs))
header="""// Exact seven-letter typo corroboration candidate, CC BY-SA 3.0.
// Codespell dictionary (data only, pinned) and existing lexical sources; no new ranking entries.
#pragma once
#include <algorithm>
#include <cstring>
#include <iterator>
#include <string>
namespace short_explicit_typos {
struct Entry{char raw[8];char target[9];};
inline constexpr Entry pairs[]={
"""+''.join('    {"'+a+'","'+t+'"},\n' for a,t in sorted(pairs.items()))+""" };
inline const char* target(const std::string& raw){if(raw.size()!=7)return nullptr;auto end=std::end(pairs);auto it=std::lower_bound(std::begin(pairs),end,raw,[](const auto& e,const std::string& key){return std::strcmp(e.raw,key.c_str())<0;});return it!=end&&raw==it->raw?it->target:nullptr;}
}
"""
(root/'CoreEngine/ShortExplicitTypos.hpp').write_text(header)
