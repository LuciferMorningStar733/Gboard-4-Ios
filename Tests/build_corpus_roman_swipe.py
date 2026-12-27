from pathlib import Path
import csv,re,hashlib,collections,zipfile,sys
r=Path(__file__).resolve().parents[1]
assert len(sys.argv)==7, 'usage: build_corpus_roman_swipe.py PHINC.csv en_GB.dic en_US.dic en_GB-ise.txt en_US.txt IN.zip'
paths=dict(zip(('PHINC.csv','en_GB.dic','en_US.dic','en_GB-ise.txt','en_US.txt','IN.zip'),map(Path,sys.argv[1:])))
pins={'PHINC.csv':'325ba383cd6d73e0c3128885e2a79133e612ec03d18c8b55506d0b4b12ec68ed','en_GB.dic':'04e90f34f5263bf26780e9c4a442e9ad16584e227af49ddd1b3b21b01df5b29c','en_US.dic':'f0b1a234bd178bdd01875b2a392a9647f888b8fe879f79c52aae62c2759b3647','en_GB-ise.txt':'82b22843c9958a1efac291e0ea7dbef22ce227dd4e5ca0fd84043cbc62e0a4f1','en_US.txt':'4ff7e0b6d86763e1e042ffd746e94cdf4432618702deac303a1669e2a838db04','IN.zip':'06a3eba9d86628fe0d42ab1cf1c915fe826d4a6caf6392303d8152b0ba657ba7'}
for n,h in pins.items():assert hashlib.sha256(paths[n].read_bytes()).hexdigest()==h
mixed=set(re.findall(r'"([a-z]{4,20})"',(r/'CoreEngine/MixedSwipe.hpp').read_text()))
existing=set(mixed)
for file in ['Shared/lexicon_en_in.tsv','Shared/dialogue.tsv']:
 for l in (r/file).read_text().splitlines():
  if l and not l.startswith('#'):existing.add(l.split()[0].lower())
negative=set(existing)
for file in ['CoreEngine/AttestedLiterals.hpp','CoreEngine/CuratedLiterals.hpp','CoreEngine/DialectLiterals.hpp']:
 negative.update(re.findall(r'"([a-z]{3,20})"',(r/file).read_text()))
for n in ['en_GB-ise.txt','en_US.txt']:
 negative.update(l.lower() for l in paths[n].read_text().splitlines() if re.fullmatch('[a-z]{3,20}',l))
for n in ['en_GB.dic','en_US.dic']:
 negative.update(l.split('/',1)[0].lower() for l in paths[n].read_text(encoding='utf-8-sig').splitlines() if l)
with zipfile.ZipFile(paths['IN.zip']) as z:
 with z.open('IN.txt') as f:
  for l in f:
   a=l.decode().split('\t');negative.update(w.lower() for w in a[1:3]);negative.update(w.lower() for w in a[3].split(','))
freq=collections.Counter()
with paths['PHINC.csv'].open(encoding='utf-8-sig') as f:
 for row in csv.DictReader(f):
  text=row['Sentence'].lower()
  if int(hashlib.sha256(text.encode()).hexdigest()[:8],16)%5==0:continue
  text=re.sub(r'https?://\S+|@\w+|#\w+',' ',text)
  freq.update({w for w in re.findall(r'\b[a-z]{4,20}\b',text) if w not in negative and not re.search(r'(.)\1\1',w)})
def collapse(x):return re.sub(r'(.)\1+',r'\1',x)
collapsed={collapse(w) for w in existing if re.fullmatch('[a-z]+',w)}
chosen=set((r/'Tests/roman_corpus_candidates.txt').read_text().split())
pairs=[]
for w in sorted(chosen,key=lambda x:(-freq[x],x)):
 if freq[w]<16 or w in existing:continue
 path=collapse(w)
 if path in collapsed:continue
 collapsed.add(path);pairs.append((w,freq[w]))
def one(a,t):
 if a[0]!=t[0] or a[-1]!=t[-1]:return False
 if len(a)==len(t):
  d=[i for i,(x,y) in enumerate(zip(a,t)) if x!=y]
  return len(d)==1 or (len(d)==2 and d[1]==d[0]+1 and a[d[0]]==t[d[1]] and a[d[1]]==t[d[0]])
 if abs(len(a)-len(t))==1:
  x,y=sorted([a,t],key=len,reverse=True);return any(x[:i]+x[i+1:]==y for i in range(1,len(x)-1))
 return False
keep=[]
for w,n in sorted(pairs,key=lambda x:(-x[1],x[0])):
 if any(c>=3*n and one(w,a) for a,c in keep):continue
 keep.append((w,n))
print("vetted noncompeting Roman Hindi swipe terms",len(keep))
header='// Vetted common Roman-Hindi forms observed in PHINC aggregate training counts.\n#pragma once\n#include <algorithm>\n#include <cstring>\n#include <string>\nnamespace corpus_roman_swipe {\ninline constexpr const char* entries[]={\n'+''.join('    "'+w+'",\n' for w,n in sorted(keep))+' };\ninline bool contains(const std::string& w){auto e=std::end(entries);auto i=std::lower_bound(std::begin(entries),e,w,[](const char* a,const std::string& b){return std::strcmp(a,b.c_str())<0;});return i!=e&&w==*i;}\n}\n'
(r/"CoreEngine/CorpusRomanSwipe.hpp").write_text(header)
