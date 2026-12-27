from pathlib import Path
import re,random,hashlib,csv,math,sys,collections
root=Path(__file__).resolve().parent; base=Path(sys.argv[1]);rank={};known=set();sources=set();attested=set()
for fn in ('Shared/lexicon_en_in.tsv','Shared/dialogue.tsv'):
 for l in (base/fn).read_text().splitlines():
  if not l or l.startswith('#'):continue
  f=l.split('\t');w=f[0].lower();known.add(w)
  if len(f)==3 and f[2]!='0':continue
  if re.fullmatch('[a-z]+',w):rank[w]=max(rank.get(w,0),int(f[1]))
for n in ('AttestedLiterals','CuratedLiterals','DialectLiterals'):
 attested.update(re.findall(r'"([a-z]{3,20})"',(base/'CoreEngine'/f'{n}.hpp').read_text()))
known |= attested
for fn in ['ExplicitTypos','ShortExplicitTypos','RankedDialogueRecovery','LongRankedRecovery','MediumSubRecovery','TechnicalRecovery','AbsentLexicalRecovery']:
 sources.update(re.findall(r'\{"([a-z]+)","[a-z]+"\}',(base/'CoreEngine'/f'{fn}.hpp').read_text()))
old=set()
for file in [root.parent/'synapse_motor45/dev.tsv',root.parent/'synapse_motor45/blind.tsv',root.parent/'synapse_tsi/dev.tsv',root.parent/'synapse_tsi/held.tsv']:
 old.update(r[3] for r in csv.reader(file.open(),delimiter='\t'))
coords={c:(.058+(x+[0,.5,1.5][y])*.0982,.409+.162*y) for y,row in enumerate(('qwertyuiop','asdfghjkl','zxcvbnm')) for x,c in enumerate(row)}
near={c:sorted(d for d in coords if c!=d and math.hypot((coords[c][0]-coords[d][0])*10,(coords[c][1]-coords[d][1])*6.1)<1.22) for c in coords}
contexts=['please check','we need','send the','my','a new','this','i have','we have','the','can you','please','look at','please send','working on','talk about','could you','in the','one more','you can','someone will']
# No previous candidate-specific or final targets; disjoint word hash buckets.
pool=sorted(w for w,f in rank.items() if f>=2500 and 3<=len(w)<=12 and w not in old)
sc=set.intersection(*[{l.strip() for l in (root.parent/'synapse_tsi/case_sources'/f).read_text().splitlines() if re.fullmatch('[a-z]{3,12}',l)} for f in ('en_GB-ise.txt','en_US.txt')]);oov=sorted(w for w in sc-known-sources-old)
def bucket(w):return int.from_bytes(hashlib.sha256(('newmotor46|'+w).encode()).digest()[:8],'big')%4

def make(tags,word,r):
 n=len(word)
 def near_sub(ids):
  raw=list(word);wrong={}
  for idx in ids:
   options=near[word[idx]]
   if not options:return None
   raw[idx]=r.choice(options);wrong[idx]=word[idx]
  return ''.join(raw),wrong
 idx=r.randrange(n);r2=r.randrange(1,n-1) if n>2 else idx
 xs=[]
 for tag in tags:
  if tag=='endpoint':
   result=near_sub([r.choice([0,n-1])]);xs.append((tag,*result)) if result else None
  elif tag=='adjacent':
   result=near_sub([idx]);xs.append((tag,*result)) if result else None
  elif tag=='doubleSlip' and n>=4:
   result=near_sub(r.sample(range(n),2));xs.append((tag,*result)) if result else None
  elif tag=='omission' and n>=4:xs.append((tag,word[:r2]+word[r2+1:],{}))
  elif tag=='extra' and n>=4:xs.append((tag,word[:r2]+word[r2]+word[r2:],{}))
  elif tag=='swap' and n>=4:xs.append((tag,word[:r2]+word[r2+1]+word[r2]+word[r2+2:],{}))
 for tag,raw,wrong in xs:
  if raw==word or raw in known or raw in sources or not re.fullmatch('[a-z]{3,13}',raw) or re.search(r'(.)\1\1',raw):continue
  p=[]
  for i,c in enumerate(raw):
   x,y=coords[c];x+=r.uniform(-.035,.035);y+=r.uniform(-.054,.054)
   if i in wrong:
    # Raw tap remains on the observed letter but may drift toward correct key.
    a,b=coords[c];tx,ty=coords[wrong[i]];frac=r.uniform(.03,.47);x=a+(tx-a)*frac;y=b+(ty-b)*frac
   p.append(f'{x:.6f},{y:.6f}')
  yield (tag,r.choice(contexts),raw,word,';'.join(p))

def literal(w,r):
 p=[]
 for c in w:
  x,y=coords[c];p.append(f'{x+r.uniform(-.032,.032):.6f},{y+r.uniform(-.050,.050):.6f}')
 return ('lowercase-oov',r.choice(contexts),w,w,';'.join(p))
for name,groups,seed in [('fit',{0,1},4601227),('validate',{2},4602227),('sealed',{3},4603227)]:
 r=random.Random(seed); words=[w for w in pool if bucket(w) in groups]; r.shuffle(words);lit=[w for w in oov if bucket(w) in groups];r.shuffle(lit)
 rows=[]; seen=set()
 for w in words:
  for row in make(['endpoint','adjacent','doubleSlip','omission','extra','swap'],w,r):
   if row[2] in seen:continue
   seen.add(row[2]);rows.append(row)
 rows += [literal(w,r) for w in lit[:1000]]
 r.shuffle(rows);fn=root/(name+'.tsv');fn.write_text(''.join('\t'.join(row)+'\n' for row in rows));print(name,len(rows),hashlib.sha256(fn.read_bytes()).hexdigest(),collections.Counter(r[0] for r in rows))
