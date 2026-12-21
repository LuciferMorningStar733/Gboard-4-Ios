"""Generate compact interpolated Kneser-Ney scores using the build_next.py training fold."""
from build_next import source,hashword
import sys,re,math
from collections import Counter,defaultdict
from pathlib import Path
pairs=defaultdict(Counter)
for path in sys.argv[1:]:
    for i,line in enumerate(source(path)):
        if i%5==0:continue
        for s in re.split('[.!?;]',line.lower()):
            words=re.findall("[a-z]+(?:'[a-z]+)?",s)
            for a,b in zip(words,words[1:]):pairs[a][b]+=1
cont=Counter(b for counts in pairs.values() for b in counts)
total=sum(cont.values())
assert total>1000
rows={}
for a,counts in pairs.items():
    n=sum(counts.values())
    for b,c in counts.items():
        if c<5:continue
        p=(c-.75+.75*len(counts)*cont[b]/total)/n
        key=hashword(a+" "+b)
        assert key not in rows
        rows[key]=round(255*math.sqrt(p))
Path('CoreEngine/Bigram.hpp').write_text('#pragma once\nnamespace kn { struct Pair {uint32_t key;unsigned char weight;};\ninline constexpr Pair data[]={\n'+''.join('{%du,%d},\n'%v for v in sorted(rows.items()))+'};}\n')
