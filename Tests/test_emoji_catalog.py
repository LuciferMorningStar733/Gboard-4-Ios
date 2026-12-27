#!/usr/bin/env python3
from pathlib import Path
import hashlib, json
ROOT=Path(__file__).resolve().parents[1]
p=ROOT/'Shared/emoji_catalog.json'
raw=p.read_bytes()
assert hashlib.sha256(raw).hexdigest()=='65ccdcf408f731221eae56d9e91d178be19e083cd59f9a4aa58f86e66db9b04d'
j=json.loads(raw); rows=j['entries']; by={x['e']:x for x in rows}
assert j['version']=='17.0' and len(rows)==len(by)==3953 and len(j['groups'])==10
assert all(0<=x['g']<10 and 6<=x['v']<=170 and x['n'] for x in rows)
assert all(x.get('b') in by and x['b']!=x['e'] and by[x['b']]['v']<=x['v'] for x in rows if 'b' in x)
assert all('b' not in by[x['b']] for x in rows if 'b' in x)
for v in [151,160,170]:
 available={x['e']:x for x in rows if x['v']<=v}
 base={x['e'] for x in available.values() if x.get('b') not in available}
 reachable=base|{x['e'] for x in available.values() if x.get('b') in base}
 assert reachable==set(available)
 print('Version',v, 'reachable',len(reachable),'base cells',len(base))
for e in ['😂','🇮🇳','🏳️‍🌈','👨‍👩‍👧‍👦','👍🏽','1️⃣','🫩','🫪','🫶','🪔','🪼']:
 assert e in by,e
assert by['👍🏽']['b']=='👍'
assert 'laugh' in (by['😂']['n']+' '+by['😂']['k']).lower()
assert 'india' in (by['🇮🇳']['n']+' '+by['🇮🇳']['k']).lower()
print('RGI catalogue and every version/variant route validated; full source hash pinned.')
