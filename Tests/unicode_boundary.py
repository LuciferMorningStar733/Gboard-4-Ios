from pathlib import Path
import json,hashlib,collections,sys
R=Path(__file__).resolve().parents[1];f=R/'Shared/emoji_catalog.json';b=f.read_bytes();assert hashlib.sha256(b).hexdigest()=='65ccdcf408f731221eae56d9e91d178be19e083cd59f9a4aa58f86e66db9b04d'
entries=json.loads(b)['entries'];assert len(entries)==3953;rows=set();C=collections.Counter()
for r in entries:
 e=r['e'];n=len(e.encode());assert 0<n<=63
 for template in ('{}','hello{}','{}bhai','path/{}','config.{}','rom{}files','{}@example.test','{}{}'):
  w=template.format(*([e]*template.count('{}')));rows.add(('emoji-mixed',w));C['template']+=1
 for k in (63,64,65):
  if n<=k:rows.add(('emoji-width',e+'a'*(k-n)))
# Independent author-constructed combining and non-Latin controls.
for e in ['é','e\u0301','अ','नमस्ते','తెలుగు','اردو','漢字','العربية','বাংলা','𝄞','\U00020000','\u200d','\ufe0f']:
 for t in ('{}','{}x','teh{}','{}-123','config/{}','abc{}xyz'):
  rows.add(('unicode-control',t.format(e)))
 for k in (63,64,65):
  n=len(e.encode());rows.add(('unicode-width',e+'a'*(k-n)))
# Unique lexical inputs per category, no source phrase or private text.
rows=sorted(rows);assert len(sys.argv)==2;p=Path(sys.argv[1]);p.write_text(''.join(f'{a}\t{b}\n'for a,b in rows));print('Unique RGI',len(entries),'generated distinct rows',len(rows),'groups',dict(collections.Counter(x[0]for x in rows)),'SHA',hashlib.sha256(p.read_bytes()).hexdigest())
