"""Build compact conversational continuations from Taskmaster-1 USER turns.
Pass the two TM-1-2019 files, woz-dialogs.json followed by self-dialogs.json.
Uses only the initial 168000 lines from each, with a separate evaluation fold.
"""
from collections import Counter, defaultdict
from pathlib import Path
import json, re, sys, math
def source(path):
    text=''.join(Path(path).read_text().splitlines(keepends=True)[:168000])
    if path.endswith('.txt'): return text.splitlines()
    return [json.loads(s) for s in re.findall(r'"speaker": "USER",\s+"text": ("(?:\\.|[^"\\])*")',text)]
def hashword(s):
    h=2166136261
    for b in s.encode():h=((h^b)*16777619)&0xffffffff
    return h
def generate():
    counts=defaultdict(Counter)
    excluded=set('uh um ah hmm huh yeah mm okay yep pizza pizzas uber coffee starbucks tickets movie movies rides lyft latte pepperoni theater theatre justin san francisco seattle york angeles los chicago diego boston sacramento hello hi hey sorry sure'.split())
    allowed={line.split()[0] for line in Path('Shared/dialogue.tsv').read_text().splitlines() if not line.startswith('#')}
    allowed.update('i a to it at by do of on an in or is up if so as my we he me no am go us be hi ok i\'m i\'ll i\'ve don\'t can\'t it\'s that\'s'.split())
    for path in sys.argv[1:]:
        for i,line in enumerate(source(path)):
            if i%5==0:continue
            for sentence in re.split('[.!?;]',line.lower()):
                words=re.findall("[a-z]+(?:'[a-z]+)?",sentence)
                for j,w in enumerate(words):
                    if w not in allowed or w in excluded:continue
                    for n in (1,2):
                        if j>=n and words[j-1]!=w:counts[' '.join(words[j-n:j])][w]+=1
    rows=[]; seen=set()
    for ctx,choices in counts.items():
        key=hashword(ctx)
        if key in seen:raise ValueError('context collision')
        seen.add(key)
        for w,c in choices.most_common(5):
            if c<5:break
            rows.append((key,w,round(255*c/(sum(choices.values())+10))))
    rows.sort()
    print(len(rows),'continuations')
    output=['#pragma once','// Taskmaster-1 derived frequency table. See ATTRIBUTION.md.','namespace dialogue {',
            'struct Entry {uint32_t key; const char *word; unsigned char score;};',
            'inline constexpr Entry next[] = {']
    output.extend('{%du,"%s",%d},'%r for r in rows)
    Path('CoreEngine/NextWords.hpp').write_text('\n'.join(output+['};','}'])+'\n')
if __name__=='__main__':generate()
