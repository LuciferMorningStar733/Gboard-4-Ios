"""Pass the original FrequencyWords en_50k.txt as argv[1], from repo root.
Extend only spellings backed by an existing root and a published count.
"""
import sys
from pathlib import Path
seed=Path('Shared/lexicon_en_in.tsv')
out=Path('Shared/dialogue.tsv')
tag='# Inflected forms'
initial=out.read_text().split(tag)[0]
roots={w for line in seed.read_text().splitlines() if not line.startswith('#')
       for w,_,proper in [line.split('\t')] if proper=='0'}
roots.update(line.split()[0] for line in initial.splitlines() if not line.startswith('#'))
def bases(w):
    for suffix in ('s','es','ed','ing','er','ers','est','ly'):
        if w.endswith(suffix):
            root=w[:-len(suffix)]
            yield root
            if suffix in ('ed','ing','er','ers','est'):
                yield root+'e'
                if len(root)>=2 and root[-1]==root[-2]:yield root[:-1]
    for suffix in ('ies','ied','ily','ier','iest'):
        if w.endswith(suffix):yield w[:-len(suffix)]+'y'
rows=[]
for line in Path(sys.argv[1]).read_text().splitlines():
    w,n=line.split()
    if int(n)>=1200 or not 5<=len(w)<=16 or not w.isascii() or not w.isalpha() or w in roots:continue
    if any(len(base)>=3 and base in roots for base in bases(w)):
        rows.append(f'{w}\t{round(1650*(int(n)/1200)**.53)}\n')
out.write_text(initial+tag+' with attested roots. Same attribution and licence as above.\n'+''.join(rows))
print(len(rows),'additional inflections')
