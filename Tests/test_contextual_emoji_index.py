"""Host-side independent format/coverage test, not Swift/UIKit/device proof."""
import bisect,hashlib,json,struct,sys
from pathlib import Path
from build_contextual_emoji_index import build

source=Path(sys.argv[1]); data=Path(sys.argv[2]).read_bytes()
reread,stats=build(source)
assert reread==data
assert data[:4]==b'EMD1'
t,g,e,tb,gb=struct.unpack_from('<5I',data,4)
to=24;po=to+4*(t+1);go=po+4*(t+1);vo=go+4*(g+1);eo=vo+2*g;ts=eo+2*e;gs=ts+tb
i32=lambda o:struct.unpack_from('<I',data,o)[0]
i16=lambda o:struct.unpack_from('<H',data,o)[0]
def offsets(at,n,end):
    values=[i32(at+4*i) for i in range(n+1)]
    assert values[0]==0 and values[-1]==end and all(a<b for a,b in zip(values,values[1:]))
    return values
tor=offsets(to,t,tb);por=offsets(po,t,e);gor=offsets(go,g,gb)
keys=[data[ts+a:ts+b].decode('ascii') for a,b in zip(tor,tor[1:])]
glyphs=[data[gs+a:gs+b].decode('utf8') for a,b in zip(gor,gor[1:])]
versions=[i16(vo+2*i) for i in range(g)]
ids=[i16(eo+2*i) for i in range(e)]
assert gs+gb==len(data) and keys==sorted(set(keys)) and len(set(glyphs))==g
assert all(0<=i<g for i in ids)
assert all(len(set(ids[a:b]))==b-a for a,b in zip(por,por[1:]))
for v in [151,160,170]:
    assert {i for i in ids if versions[i]<=v}=={i for i in range(g) if versions[i]<=v}
def lookup(k,v=151):
    i=bisect.bisect_left(keys,k)
    if i>=len(keys) or keys[i]!=k:return []
    return [glyphs[j] for j in ids[por[i]:por[i+1]] if versions[j]<=v][:2]
assert lookup('heart')[0]=='❤️'
assert lookup('cool')[0]=='😎'
assert lookup('good night')[0]=='🌙'
for k in ['happy','birthday','chai','cricket','india','bicycle','cat','pizza','computer','airplane','snowflake']:
    assert lookup(k),k
assert lookup('sic')==[] and lookup('qwerty')==[]
print('PASS all offsets, keys, glyphs, postings, every version coverage; exact regeneration SHA',hashlib.sha256(data).hexdigest())
print(json.dumps(stats,ensure_ascii=False))
