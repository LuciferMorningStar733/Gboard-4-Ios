from pathlib import Path
import hashlib,re,zipfile,collections,string,sys
root=Path(__file__).resolve().parents[1]
assert len(sys.argv)==7, "usage: build_medium_sub_recovery.py codespell.txt en_GB.dic en_US.dic IN.zip en_GB-ise.txt en_US.txt"
paths=dict(zip(("pinned-codespell.txt","sources/en_GB.dic","sources/en_US.dic","sources/IN.zip","sources/en_GB-ise.txt","sources/en_US.txt"),map(Path,sys.argv[1:])))
checks={'pinned-codespell.txt':'2b849e8d918d10d30dd53f6265cb09bb97181ba2a899bdacc3ef809e4650cabd','sources/en_GB.dic':'04e90f34f5263bf26780e9c4a442e9ad16584e227af49ddd1b3b21b01df5b29c','sources/en_US.dic':'f0b1a234bd178bdd01875b2a392a9647f888b8fe879f79c52aae62c2759b3647','sources/IN.zip':'06a3eba9d86628fe0d42ab1cf1c915fe826d4a6caf6392303d8152b0ba657ba7','sources/en_GB-ise.txt':'82b22843c9958a1efac291e0ea7dbef22ce227dd4e5ca0fd84043cbc62e0a4f1','sources/en_US.txt':'4ff7e0b6d86763e1e042ffd746e94cdf4432618702deac303a1669e2a838db04'}
for n,d in checks.items():assert hashlib.sha256(paths[n].read_bytes()).hexdigest()==d
known=set();ranked=set();dialogue=set()
for file in ['Shared/lexicon_en_in.tsv','Shared/dialogue.tsv']:
 for l in (root/file).read_text().splitlines():
  if l and l[0]!='#':
   w=l.split()[0].lower();known.add(w)
   (ranked if file.endswith('lexicon_en_in.tsv') else dialogue).add(w)
attested=set()
for file in ['CoreEngine/AttestedLiterals.hpp','CoreEngine/CuratedLiterals.hpp','CoreEngine/DialectLiterals.hpp']:
 attested.update(re.findall(r'"([a-z]{3,20})"',(root/file).read_text()))
protected=known|attested
for n in ['sources/en_GB.dic','sources/en_US.dic']:
 protected.update(l.split('/',1)[0].lower() for l in paths[n].read_text(encoding='utf-8-sig').splitlines() if l)
with zipfile.ZipFile(paths['sources/IN.zip']) as z:
 with z.open('IN.txt') as f:
  for l in f:
   fields=l.decode('utf-8').split('\t');protected.update(w.lower() for w in fields[1:3]);protected.update(w.lower() for w in fields[3].split(','))
scowl=set()
for n in ('sources/en_GB-ise.txt','sources/en_US.txt'):
 scowl.update(l.lower() for l in paths[n].read_text().splitlines() if re.fullmatch('[a-z]{3,20}',l))
protected|=scowl

def one_edits(a):
 out=set()
 for i in range(len(a)):
  out.add(a[:i]+a[i+1:])
  if i+1<len(a) and a[i]!=a[i+1]:out.add(a[:i]+a[i+1]+a[i]+a[i+2:])
  for c in string.ascii_lowercase:
   if c!=a[i]:out.add(a[:i]+c+a[i+1:])
 for i in range(len(a)+1):
  for c in string.ascii_lowercase:out.add(a[:i]+c+a[i:])
 return out

def interior_motor(raw,target):
 if raw[0]!=target[0] or raw[-1]!=target[-1]:return False
 if len(raw)==len(target):return any(raw[:i]+raw[i+1]+raw[i]+raw[i+2:]==target for i in range(1,len(raw)-2))
 if abs(len(raw)-len(target))==1:
  a,c=max([raw,target],key=len),min([raw,target],key=len);return any(a[:i]+a[i+1:]==c for i in range(1,len(a)-1))
 return False
def interior_sub(a,t):
 if len(a)!=len(t) or a[0]!=t[0] or a[-1]!=t[-1]:return False
 dif=[(i,x,y) for i,(x,y) in enumerate(zip(a,t)) if x!=y]
 if len(dif)!=1:return False
 i,x,y=dif[0]
 if not 1<=i<len(a)-1:return False
 rows=['qwertyuiop','asdfghjkl','zxcvbnm']
 keys={c:(j+(0 if ri==0 else .5 if ri==1 else 1.5),ri) for ri,row in enumerate(rows) for j,c in enumerate(row)}
 ax,ay=keys[x];bx,by=keys[y]
 return (ax-bx)**2+(ay-by)**2<=2.5 or (x in 'aeiou' and y in 'aeiou')
pairs=collections.defaultdict(set)
for l in paths['pinned-codespell.txt'].read_text().splitlines():
 if '->' not in l:continue
 a,t=l.split('->',1)
 if re.fullmatch('[a-z]{7,12}',a):pairs[a].add(t)
existing=set(re.findall(r'\{"([a-z]{8,20})","[a-z]{7,20}"\}',(root/'CoreEngine/TechnicalRecovery.hpp').read_text()))
result={}
for a,opts in pairs.items():
 if len(opts)!=1:continue
 t=next(iter(opts))
 if not re.fullmatch('[a-z]{7,12}',t) or a in protected or t not in known or t not in scowl or a in existing or not interior_sub(a,t):continue
 if one_edits(a)&protected=={t}:result[a]=t
print("exact medium substitution source pairs",len(result))
header='// Exact ranked medium substitution source corroboration, Codespell CC BY-SA 3.0.\n#pragma once\n#include <algorithm>\n#include <cstring>\n#include <iterator>\n#include <string>\nnamespace medium_sub_recovery {\nstruct Entry{char raw[13];char target[13];};\ninline constexpr Entry pairs[]={\n'+''.join('    {"'+a+'","'+t+'"},\n' for a,t in sorted(result.items()))+' };\ninline const char* target(const std::string& raw){if(raw.size()<7||raw.size()>12)return nullptr;auto end=std::end(pairs);auto it=std::lower_bound(std::begin(pairs),end,raw,[](const auto& e,const std::string& key){return std::strcmp(e.raw,key.c_str())<0;});return it!=end&&raw==it->raw?it->target:nullptr;}\n}\n'
(root/"CoreEngine/MediumSubRecovery.hpp").write_text(header)
