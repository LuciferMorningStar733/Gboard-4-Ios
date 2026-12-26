import random,re,pathlib
rng=random.Random(2719039)
repo=pathlib.Path('/tmp/synapseQA')
past=set()
for path in pathlib.Path('/tmp').glob('past*.tsv'):
 for l in path.read_text().splitlines():
  parts=l.split('\t'); past.update(parts[-2:])
past.update(pathlib.Path('/tmp/past19swipe.txt').read_text().split())
rank={}
for l in (repo/'Shared/lexicon_en_in.tsv').read_text().splitlines():
 if l.startswith('#'):continue
 p=l.split('\t'); 
 if len(p)>=2 and re.fullmatch('[a-z]+',p[0]):rank[p[0]]=int(p[1])
att=set()
for f in ['AttestedLiterals.hpp','CuratedLiterals.hpp','DialectLiterals.hpp']:
 att.update(re.findall(r'"([a-z]{7,18})"',(repo/'CoreEngine'/f).read_text()))
# Sample independent general and rare valid forms, no exact raw or target reused from overnight suites.
rows=[]; targets=set(); used=set(past)
ctx=['we found','please compare','it needs','they checked','set the','a useful','review the','we tested','without any']
def emit(cat,p,r,t):
 if r in used or t in used:return False
 rows.append((cat,p,r,t));used.add(t);used.add(r);targets.add(t);return True
def mutate(w,kind):
 i=rng.randrange(1,len(w)-2)
 if kind==0:return w[:i]+w[i+1]+w[i]+w[i+2:]
 if kind==1:return w[:i]+w[i+1:]
 if kind==2:return w[:i]+w[i]+w[i:]
 return w[:i]+rng.choice('abcdefghijklmnopqrstuvwxyz')+w[i+1:]
for category,words,n in [('ranked-clear',[w for w,f in rank.items() if 7<=len(w)<=14 and f>=1000],350),('attested-clear',list(att-rank.keys()),350)]:
 c=0
 for w in rng.sample(sorted(words),len(words)):
  r=mutate(w,rng.randrange(4))
  if r==w or r in rank or r in att:continue
  if emit(category,rng.choice(ctx),r,w):c+=1
  if c>=n:break
for w in rng.sample(sorted(att),1000):
 if emit('attested-literal',rng.choice(ctx),w,w) and sum(x[0]=='attested-literal' for x in rows)>=250:break
groups={
'hinglish':'samjhauta ghabrahat khinchna bekarari darwaaza khushboo thodasa galatfahmi saafai koshishen uljhana pachtaava imandari khudgarzi paigaam saathi apnapan bharosa narmdil cheezon dostiyaa akalmandi',
'dakhani':'kaikoon nakkoich aisaich dekhich miyanlog halluich kaykoon iderich waisich sachich areybaap jaande naire khalipeeli bhaijaan chillarbaazi baiganich mastich chaaipaana',
'urdu':'mukhtasar khamoshiyaan guftagoo khushnaseebi dilchaspi naseehat zehniyat humdardi tabassum takalluf nawaazish shafqat taalluq mukammal aazmaish bepanah aafiyat ilteja',
'genz':'delulucore yapfest doomscrolling brainrotmaxxing rizzler lowkeyish highkeyish unbothered era-coded finessing maincharacter glowupping touchgrass chronicallyonline nicheposting lorekeeper ragebaiting cringeproof',
}
for cat,words in groups.items():
 for w in words.split():
  if '-' not in w:emit(cat,'kal bhai' if cat in ('hinglish','dakhani','urdu') else 'that is',w,w)
# New plausible identifier/fictional forms: no autocorrection expected, manual suggestions logged but not treated as erroneous auto.
for _ in range(400):
 w=rng.choice(['qz','vx','zy','thra','druv','sna','fyr'])+''.join(rng.choice('aeiourstlnvckmpg') for _ in range(rng.randrange(5,13)))
 if w not in rank and w not in att:emit('unknown-literal','called',w,w)
rng.shuffle(rows)
swipe=[]
for w in rng.sample(sorted(rank),len(rank)):
 if w in used or not (5<=len(w)<=11) or rank[w]<1900:continue
 if len(swipe)>=120:break
 swipe.append(w);used.add(w)
pathlib.Path('/tmp/hold24.tsv').write_text(''.join('\t'.join(row)+'\n' for row in rows))
pathlib.Path('/tmp/swipe24.txt').write_text('\n'.join(swipe)+'\n')
print(len(rows),len(swipe),{x:sum(row[0]==x for row in rows) for x in set(row[0] for row in rows)})
