"""Generate a deterministic compact index from bundled Unicode/CLDR sources.
No external fetch or personal text. Base glyphs only, variants remain in drawer.
"""
from pathlib import Path
import collections,hashlib,json,re,struct,sys,unicodedata

CAT="65ccdcf408f731221eae56d9e91d178be19e083cd59f9a4aa58f86e66db9b04d"
HIN="923a70416a7f24fb1679ed357cc2d1fb0ff3f5f1500b95fecef09dff4ca5ae4e"
def sha(b): return hashlib.sha256(b).hexdigest()
def norm(s):
    s=unicodedata.normalize("NFKD",s.casefold())
    s="".join(c for c in s if not unicodedata.combining(c))
    t=" ".join(re.findall("[a-z]+",s))
    if not re.fullmatch(r"[a-z]+(?: [a-z]+){0,3}",t) or not 2<=len(t)<=64: return None
    # Preserve whole words; numeric/foreign scripts are deliberately not
    # transformed into a misleading English prediction.
    if any(c.isalnum() and not ("a"<=c<="z") for c in s):return None
    return t

def build(shared):
    raw=(shared/"emoji_catalog.json").read_bytes(); hin=(shared/"emoji_hinglish.json").read_bytes()
    assert sha(raw)==CAT and sha(hin)==HIN
    entries=json.loads(raw)["entries"]; hinglish=json.loads(hin)
    all_glyphs={r["e"] for r in entries}
    base=[r for r in entries if not r.get("b") or r["b"] not in all_glyphs]
    glyphs=[r["e"] for r in base]; by={g:i for i,g in enumerate(glyphs)}
    # Parse exact existing source-controlled authored aliases, don't expand
    # the standard Unicode assets or use the user's private chat text.
    aliases={}
    source=(shared/"UnicodeEmojiLibrary.swift").read_text()
    body=source.split("static let aliases:[String:[String]]=[",1)[1].split("\n    ]",1)[0]
    for line in body.splitlines():
        m=re.fullmatch(r'\s*"([^"]+)":(\[.*\]),?\s*',line)
        if m:aliases[m[1]]=json.loads(m[2])
    assert len(aliases)==50
    postings=collections.defaultdict(dict)
    def add(term,i,rank):
        k=norm(term)
        if k is not None:postings[k][i]=min(rank,postings[k].get(i,99))
    for i,r in enumerate(base):
        add(r["n"],i,1)
        for k in r["k"].split("|"):add(k,i,3)
        for k in aliases.get(r["e"],[]):add(k,i,0)
    for k,gs in hinglish.items():
        for g in gs:
            if g in by:add(k,by[g],2)
    # Full postings, not just top 2: each supported glyph stays indexed.
    terms=sorted(postings); tb=b"";to=[0];po=[0];ids=[]
    for k in terms:
        tb+=k.encode();to.append(len(tb))
        ids.extend(sorted(postings[k],key=lambda i:(postings[k][i],i)));po.append(len(ids))
    gb=b"";go=[0]
    for g in glyphs:gb+=g.encode();go.append(len(gb))
    uint32=lambda x:struct.pack("<"+"I"*len(x),*x)
    uint16=lambda x:struct.pack("<"+"H"*len(x),*x)
    assert len(set(ids))==len(base)
    blob=b"EMD1"+uint32([len(terms),len(base),len(ids),len(tb),len(gb)])+uint32(to)+uint32(po)+uint32(go)+uint16([r["v"] for r in base])+uint16(ids)+tb+gb
    counts={"catalog":len(entries),"base":len(base),"terms":len(terms),"single":sum(" " not in k for k in terms),"phrases":sum(" " in k for k in terms),"edges":len(ids),"categories":len(set(r["g"] for r in base)),"aliases":sum(map(len,aliases.values())),"bytes":len(blob),"sha256":sha(blob),"versions":{}}
    for v in [151,160,170]:
        eligible={i for i,r in enumerate(base) if r["v"]<=v}
        found={i for i in ids if i in eligible}
        counts["versions"][str(v)]={"eligible":len(eligible),"indexed":len(found),"terms":sum(any(i in eligible for i in postings[k]) for k in terms)}
        assert found==eligible
    return blob,counts

if __name__=="__main__":
    blob,counts=build(Path(sys.argv[1]));Path(sys.argv[2]).write_bytes(blob);print(json.dumps(counts,indent=2,ensure_ascii=False))
