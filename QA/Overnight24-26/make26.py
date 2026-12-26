import re,random,pathlib
root=pathlib.Path('/tmp/synapseQA')
rank={p[0]:int(p[1]) for l in (root/'Shared/lexicon_en_in.tsv').read_text().splitlines() if not l.startswith('#') and (p:=l.split('\t')) and len(p)>=2 and re.fullmatch('[a-z]+',p[0])}
old=set()
for f in list(pathlib.Path('/tmp').glob('past*.tsv'))+[pathlib.Path('/tmp/hold24.tsv'),pathlib.Path('/tmp/hold25.tsv')]:
 for l in f.read_text().splitlines():old.update(l.split('\t')[-2:])
rng=random.Random(281026)
rows=[]
for w in rng.sample(sorted(rank),len(rank)):
 if len(w)<7 or len(w)>17 or w in old:continue
 runs=list(re.finditer(r'([^aeiou])\1',w))
 if len(runs)!=1:continue
 m=runs[0]
 if m.start()==0 or m.end()==len(w):continue
 raw=w[:m.start()]+w[m.start()]+w[m.start():]
 if raw in rank or raw in old:continue
 rows.append(('triple-consonant-clear','we checked',raw,w))
 old.update((raw,w))
 if len(rows)==200:break
for w in rng.sample(sorted(rank),len(rank)):
 if len(w)<7 or len(w)>17 or w in old:continue
 m=re.search(r'([aeiou])\1',w)
 if not m or m.start()==0 or m.end()==len(w):continue
 raw=w[:m.start()]+w[m.start()]+w[m.start():]
 if raw in rank or raw in old:continue
 rows.append(('intentional-vowel-stretch','bro that is',raw,raw));old.update((raw,w))
 if sum(x[0]=='intentional-vowel-stretch' for x in rows)==150:break
for w in ['pleassseee','cringggge','broooooooo','whyyyyyy','ahhhhhh','awwwwwesome','yessssssss','omggggggg','realllllly','nawwwwwab','helllloooo','brrrrrrrrr','arreeyyyyy','yeaaaaaah','whatttever','supppperrr','bassssssss','gooooood','nakkkooooo','noooooo','snnnnaap','mnnnnnna','mmmmmokay','baaaaais','kaaaaikuuu','bessssstie']:
 if w not in old:rows.append(('intentional-slang','bhai',w,w));old.add(w)
rng.shuffle(rows)
pathlib.Path('/tmp/hold26.tsv').write_text(''.join('\t'.join(x)+'\n' for x in rows))
print(len(rows))
