#!/usr/bin/env python3
"""Generate compact Unicode 17 RGI entries and CLDR 48 English search annotations.
Usage: python3 Tests/build_emoji_catalog.py emoji-test.txt annotations/en.xml annotationsDerived/en.xml
Only data, never images or proprietary assets. Unicode License v3.
"""
from pathlib import Path
import collections, hashlib, json, re, sys, xml.etree.ElementTree as ET
ROOT=Path(__file__).resolve().parents[1]
pins=('1d8a944f88d7952f7ef7c5167fef3c67995bcae24543949710231b03a201acda',
      '8511aadd046fdba2f0ffe590266ced8bbf48175ad139b2675d85d7141057b235',
      'd76bd041c8c9e7b00b716aff8b7d9dbf509877010e191d5efd068be2553e066e')
paths=[Path(x) for x in sys.argv[1:]]
assert len(paths)==3 and tuple(hashlib.sha256(x.read_bytes()).hexdigest() for x in paths)==pins
groups=[]; rows=[]
annotations=collections.defaultdict(set)
for p in paths[1:]:
    for a in ET.parse(p).iter('annotation'):
        if a.get('type')=='tts' or not a.text: continue
        key=a.get('cp','').replace('\ufe0f','')
        annotations[key].update(w.strip() for w in a.text.split('|') if w.strip())
tones=set(range(0x1F3FB,0x1F400))
def has_tone(s):return any(ord(c) in tones for c in s)
def strip_name(name):
    # Remove only the modifier phrases. Never remove gender, hair, profession,
    # direction or relationship identity from an emoji.
    head,sep,tail=name.partition(':')
    if not sep:return name
    segments=[x.strip() for x in tail.split(',')]
    remain=[x for x in segments if not re.fullmatch(r'(?:light|medium-light|medium|medium-dark|dark) skin tone',x)]
    return (head+': '+', '.join(remain)) if remain else head
for l in paths[0].read_text().splitlines():
    if l.startswith('# group: '):
        groups.append(l.split(': ',1)[1]);continue
    if l.startswith('#') or ';' not in l:continue
    a,comment=l.split('#',1)
    codes,stat=a.split(';')
    if stat.strip() not in ('fully-qualified','component'):continue
    glyph=''.join(chr(int(c,16)) for c in codes.split())
    shown,v,name=comment.strip().split(' ',2)
    assert shown==glyph
    ver=int(v[1:].split('.')[0])*10+int(v[1:].split('.')[1])
    words=annotations[glyph.replace('\ufe0f','')]
    # Remove duplicate exact names from the keyword string to keep the bundle small.
    keywords=' | '.join(sorted(w for w in words if w.casefold()!=name.casefold()))
    rows.append({'e':glyph,'n':name,'v':ver,'g':len(groups)-1,'k':keywords})
by_name={r['n']:r['e'] for r in rows if not has_tone(r['e'])}
all_glyphs={r['e'] for r in rows}
for r in rows:
    if has_tone(r['e']) and groups[r['g']]!='Component':
        plain=''.join(c for c in r['e'] if ord(c) not in tones)
        base=plain if plain in all_glyphs and not has_tone(plain) else by_name.get(strip_name(r['n']))
        if base and base!=r['e']:r['b']=base
assert len(rows)==3953 and len(all_glyphs)==len(rows)
out={'version':'17.0','groups':groups,'entries':rows}
(ROOT/'Shared/emoji_catalog.json').write_text(json.dumps(out,ensure_ascii=False,separators=(',',':'))+'\n')
print('Unicode',len(rows),'entries; grouped variants',sum('b' in r for r in rows),'CLDR annotated',sum(bool(r['k']) for r in rows))
