#!/usr/bin/env python3
"""Build the pinned Unicode CLDR 48 Hindi (Latin) exact empty-only emoji fallback."""
from pathlib import Path
from collections import defaultdict,Counter
import hashlib,json,re,unicodedata,xml.etree.ElementTree as ET
import sys
R=Path(__file__).resolve().parents[1];S=R/'Shared'
assert len(sys.argv)==2
src=Path(sys.argv[1])
assert hashlib.sha256(src.read_bytes()).hexdigest()=='09f8e2fef728ccbbabc847d355538770f7c910ae93618c6c1a6e6c835ccea46a'
raw=(S/'emoji_catalog.json').read_bytes()
assert hashlib.sha256(raw).hexdigest()=='65ccdcf408f731221eae56d9e91d178be19e083cd59f9a4aa58f86e66db9b04d'
d=json.loads(raw)
def norm(s):
 s=unicodedata.normalize('NFKD',s.lower()).casefold()
 s=''.join(c for c in s if not unicodedata.combining(c))
 return ' '.join(''.join(c if c.isalnum()else' 'for c in s).split())
alias_text=(S/'UnicodeEmojiLibrary.swift').read_text().split('static let aliases:')[1].split('private static func normalize')[0]
aliases={m.group(1):[norm(v)for v in re.findall(r'"([^"]+)"',m.group(2))]for m in re.finditer(r'"([^"]+)":\[([^\]]*)\]',alias_text)}
base=[r for r in d['entries'] if not r.get('b')]
assert len(d['entries'])==3953
lookup={r['e'].replace('\ufe0f',''):r for r in base}
# Existing search rows: base catalogue, explicit aliases; English normalization exact projection.
rows=[(r['e'],norm(r['n']),aliases.get(r['e'],[]),norm(r['n']+' '+r['k']+' '+' '.join(aliases.get(r['e'],[]))))for r in base]
joined=defaultdict(list)
for r in base:
 for v in set([norm(r['n'])]+[norm(x)for x in r['k'].split('|')]+aliases.get(r['e'],[])):
  if ' 'in v and 4<=len(v.replace(' ',''))<=32:joined[v.replace(' ','')].append(r['e'])
def direct(q):
 ex,pre,other=[],[],[]
 for e,n,a,h in rows:
  if not all(t in h for t in q.split()):continue
  if n==q or q in a:ex.append(e)
  elif n.startswith(q) or any(x.startswith(q)for x in a):pre.append(e)
  else:other.append(e)
 res=ex+pre+other
 if ' ' not in q:
  res+= [x for x in joined[q] if x not in res]
 return res
terms=defaultdict(set)
for a in ET.parse(src).iter('annotation'):
 cp=a.get('cp')
 if not a.text or a.text.strip()=='↑↑↑' or cp not in lookup:continue
 if lookup[cp]['g']==d['groups'].index('Component'):continue
 for kw in a.text.split('|'):
  n=norm(kw)
  if 3<=len(n)<=64 and re.fullmatch('[a-z0-9]+(?: [a-z0-9]+)*',n) and any(c.isalpha()for c in n):
   terms[n].add(lookup[cp]['e'])
new={q:es for q,es in terms.items() if not direct(q)}
byemoji=defaultdict(list)
for q,es in sorted(new.items()):
 for e in es:byemoji[e].append(q)
for r in d['entries']:
 if r['e'] in byemoji:r['r']=byemoji[r['e']]

result={}
for row in d['entries']:
 for query in row.get('r',[]):result.setdefault(query,[]).append(row['e'])
assert len(result)==492 and sum(map(len,result.values()))==507
raw=(json.dumps(result,ensure_ascii=False,separators=(',',':'),sort_keys=True)+'\n').encode()
assert hashlib.sha256(raw).hexdigest()=='923a70416a7f24fb1679ed357cc2d1fb0ff3f5f1500b95fecef09dff4ca5ae4e'
(S/'emoji_hinglish.json').write_bytes(raw)
print('Pinned CLDR Hindi (Latin),',len(result),'exact fallback keys',len(raw),'bytes')
