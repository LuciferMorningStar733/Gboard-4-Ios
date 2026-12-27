from pathlib import Path
import hashlib, random, re, sys, math
base=Path(sys.argv[1]); out=Path(sys.argv[2]);out.mkdir(exist_ok=True)
rank={}
for fn in ('Shared/lexicon_en_in.tsv','Shared/dialogue.tsv'):
 for l in (base/fn).read_text().splitlines():
  if not l or l.startswith('#'):continue
  f=l.split('\t');w=f[0].lower()
  if len(f)==3 and f[2]!='0':continue
  if re.fullmatch('[a-z]+',w):rank[w]=max(rank.get(w,0),int(f[1]))
attested=set()
for n in ('AttestedLiterals','CuratedLiterals','DialectLiterals'):
 attested.update(re.findall(r'"([a-z]{3,20})"',(base/'CoreEngine'/f'{n}.hpp').read_text()))
sources=set()
for fn in ['ExplicitTypos','ShortExplicitTypos','RankedDialogueRecovery','LongRankedRecovery','MediumSubRecovery','TechnicalRecovery','AbsentLexicalRecovery']:
 sources.update(re.findall(r'\{"([a-z]+)","[a-z]+"\}',(base/'CoreEngine'/f'{fn}.hpp').read_text()))
known=set(rank)|attested
coords={c:(.058+.0982*x if y==0 else (.107+.0982*x if y==1 else .205+.0982*x),[.409,.571,.733][y]) for y,row in enumerate(('qwertyuiop','asdfghjkl','zxcvbnm')) for x,c in enumerate(row)}
near={c:[d for d in coords if c!=d and math.hypot((coords[c][0]-coords[d][0])*10,(coords[c][1]-coords[d][1])*6.1)<1.16] for c in coords}
# Target partitions entirely disjoint, ranked existing words only; no source-covered raw spelling routes.
pool=[w for w,f in rank.items() if f>=3000 and 4<=len(w)<=12]
contexts=['please check','we need','send the','my','a new','this','I have','we have','the','can you','please','look at','please send','working on','talk about','could you']
def gen(part,seed):
 r=random.Random(seed); sel=[w for w in pool if int.from_bytes(hashlib.sha256(w.encode()).digest()[:4],'big')%2==part];r.shuffle(sel)
 out=[]
 for w in sel[:2400]:
  idx=r.randrange(1,len(w)-1);x=w[idx]
  e=[]
  e.append(('drop',w[:idx]+w[idx+1:]))
  e.append(('double',w[:idx]+x+w[idx:]))
  if idx+1<len(w)-1:e.append(('swap',w[:idx]+w[idx+1]+x+w[idx+2:]))
  if near[x]:
   n=r.choice(near[x]);e.append(('adjacent',w[:idx]+n+w[idx+1:]))
  for tag,raw in e:
   if raw==w or raw in known or raw in sources or re.search(r'(.)\1\1',raw):continue
   if not re.fullmatch('[a-z]{3,13}',raw):continue
   context=r.choice(contexts).lower()
   path=[]
   for i,c in enumerate(raw):
    a,b=coords[c];a+=r.uniform(-.031,.031);b+=r.uniform(-.048,.048)
    if tag=='adjacent' and i==idx:
     ax,ay=coords[c];tx,ty=coords[x]
     frac=r.uniform(.20,.43)
     a=ax+(tx-ax)*frac;b=ay+(ty-ay)*frac
    path.append(f'{a:.6f},{b:.6f}')
   out.append((tag,context,raw,w,';'.join(path)))
 return out
def write(name,rows):
 p=out/name;p.write_text(''.join('\t'.join(row)+'\n' for row in rows));print(name,len(rows),hashlib.sha256(p.read_bytes()).hexdigest())
write('dev.tsv',gen(0,4412271905))
# Sealed test is only read when candidate has been frozen; never tune on its output.
write('blind.tsv',gen(1,4512271905))
r=random.Random(50984427)
clean=r.sample(sorted(w for w in rank if 3<=len(w)<=16),4000)
clean+=r.sample(sorted(w for w in attested if w not in set(clean)),998)
clean+=['systemd','rustc','systemctl','udevadm','journalctl','bunx','dkms','openapi','bhai','kya','kaiku','nakko','hau','kirrak','baigan','miya','vaise','waise','wapas','povs','genz','lol','lmao','btw','fyi','idk','tbh','ngl','bruh','fam','slay','yeet','ghosted','hyderabad','Kompally','API','ISBN','MCB','500018','16A','RTX','SwiftUI','SideStore','GenZ','github','Gboard','Synapse','hojana','zabardast','shukriya']*2
assert len(clean)==5098
rows=[]
for raw in clean:
 p=[]
 for c in raw:
  if c in coords:
   x,y=coords[c];p.append(f'{x+r.uniform(-.031,.031):.6f},{y+r.uniform(-.048,.048):.6f}')
 rows.append(('clean',r.choice(contexts).lower(),raw,raw,';'.join(p)))
write('clean5098.tsv',rows)
