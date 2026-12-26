import re,subprocess,pathlib,random,hashlib
out=pathlib.Path('/tmp/synapse-overnight/hold19'); rng=random.Random(2719026)
old=set()
for ref in subprocess.check_output(['git','for-each-ref','refs/remotes/origin/qa','--format=%(refname)'],text=True).splitlines():
 for file in subprocess.check_output(['git','ls-tree','-r','--name-only',ref],text=True).splitlines():
  if file.startswith('QA/') and file.endswith(('.swift','.json')):
   s=subprocess.check_output(['git','show',ref+':'+file],text=True)
   old.update(re.findall(r'[A-Za-z]{3,}',s.lower()))
lex={}
for line in open('Shared/lexicon_en_in.tsv'):
 if not line.startswith('#'):
  x=line.split()
  if len(x)==3: lex[x[0].lower()]=(int(x[1]),int(x[2]))
rows=[]; used=set()
def add(kind,ctx,raw,gold):
 if raw.lower() in used or gold.lower() in used or raw.lower() in old or gold.lower() in old: return False
 rows.append((kind,ctx,raw,gold));used.update([raw.lower(),gold.lower()]);return True
def typo(w,i):
 k=rng.randrange(1,len(w)-1)
 if i%4==0:return w[:k]+w[k+1:]
 if i%4==1:return w[:k]+w[k]*2+w[k+1:]
 if i%4==2:return w[:k]+w[k+1]+w[k]+w[k+2:]
 row=next(r for r in ('qwertyuiop','asdfghjkl','zxcvbnm') if w[k] in r)
 x=row.index(w[k]);return w[:k]+row[x+1 if x<len(row)-1 else x-1]+w[k+1:]
for kind,lo,hi,limit in [('ordinary',5000,999999,48),('rare-ranked',200,3000,48)]:
 eligible=[w for w,(f,p) in lex.items() if lo<=f<=hi and not p and re.fullmatch('[a-z]{5,14}',w) and w not in old]
 rng.shuffle(eligible)
 n=0
 for w in eligible:
  raw=typo(w,n)
  if raw not in lex and raw!=w and add(kind,'the',raw,w):
   n+=1
   if n==limit:break
manual={
'tech':'photolithography electroluminescence rheostat potentiometric photoconductivity paramagnetic ferrimagnetism electromechanical spectrophotometer electroplating nebulisation photovoltaics transconductance anisotropic photogrammetric pseudorandomness deconvolution rasterisation serializability idempotence backpressure deduplication immutability bitmasking multitenancy',
'hinglish':'jugaadu mastikhor badhiya chaltey bhejna samjhaao karwaana pakkaaa dhundhna khatarnak',
'dakhani':'kaiku nakko houu hauu miyaa khairiyat itminaan zabardast bhaijaan maamu',
'genz':'brainrot doomscrolling ragebait delulu glazing loremaxxing sidequest unhinged cooked lowkey highkey',
'roman-urdu':'tawakkul khamoshi afsos mohabbat intezaar mehfil koshish lajawab mehrbaani sukoon tahammul',
'protected-tech':'OpenTelemetry Wireshark Unicode NFC WebAuthn Kubernetes Vulkan Postgres Gradle Rustfmt ARM64 Btrfs SCSI FAT32 NVMe',
'protected-symbol':'₹247.50 89% 192.0.2.19 v2.7.31 api_v3.4 x86_64 C++ C# node.js dev@sample.invalid /tmp/qa-19 #ChaiTime 👍🏽 ❤️‍🔥 👨‍👩‍👧‍👦'
}
for kind,v in manual.items():
 for i,w in enumerate(v.split()):
  if kind=='tech':
   if w not in old:
    raw=typo(w,i)
    if raw not in lex and raw!=w: add(kind,'check the',raw,w)
  else:add(kind,'kal',w,w)
sw=[]
for w in ('magnolia wainscot hammocks patchwork cobblestone lanterns rainwater thimble sandstorm velvet rosemary marzipan stereoscope hydrometer autoclave galvanometer interferometer choropleth electrolysis topography geothermic kinesiology crystallisation bioluminescence vermilion pyjama pyjamas glamourous moisturiser windscreen mesmerising encyclopaedia jalebi samosa khichdi mithai khairiyat mehfil lajawab tahammul tawakkul khamoshi mastikhor doomscrolling delulu raincheck').split():
 if w not in old and w.lower() not in used: sw.append(w)
# Deterministic expanded novel swipe words with variable drift, not chosen by output.
eligible=[w for w,(f,p) in lex.items() if 1500<=f<=12000 and not p and re.fullmatch('[a-z]{6,12}',w) and w not in old and w not in used and w not in sw]
rng.shuffle(eligible);sw += eligible[:36]
(out/'tap.tsv').write_text('\n'.join('\t'.join(r) for r in rows)+'\n')
(out/'swipe.txt').write_text('\n'.join(sw)+'\n')
print('Frozen cases',len(rows),len(sw),'previous tokens excluded',len(old))
for f in ('tap.tsv','swipe.txt'):print(f,hashlib.sha256((out/f).read_bytes()).hexdigest())
