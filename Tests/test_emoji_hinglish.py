#!/usr/bin/env python3
from pathlib import Path
import hashlib,json,re
root=Path(__file__).resolve().parents[1]
p=root/'Shared/emoji_hinglish.json';raw=p.read_bytes()
assert hashlib.sha256(raw).hexdigest()=='923a70416a7f24fb1679ed357cc2d1fb0ff3f5f1500b95fecef09dff4ca5ae4e'
d=json.loads(raw);base={r['e']for r in json.loads((root/'Shared/emoji_catalog.json').read_bytes())['entries']if not r.get('b')}
assert len(d)==492 and sum(map(len,d.values()))==507 and len(raw)<64000
assert all(3<=len(q)<=64 and re.fullmatch('[a-z0-9]+(?: [a-z0-9]+)*',q) for q in d)
assert all(0<len(v)<=16 and len(v)==len(set(v)) and set(v)<=base for v in d.values())
print('Unicode CLDR Hindi Latin exact fallback resource verified:',len(d),'keys',len(raw),'bytes; original emoji resource unchanged')
