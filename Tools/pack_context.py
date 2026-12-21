"""Pack authored bigrams and trigrams as sorted 56-bit keys with 8-bit weights."""
from pathlib import Path
from collections import Counter
counts=Counter()
for line in Path("Tools/conversation.txt").read_text().splitlines():
    words=line.split()
    for n in (2,3):
        for i in range(n,len(words)+1):
            counts[' '.join(words[i-n:i])]+=1
def key(s):
    h=14695981039346656037
    for c in s.encode():h=((h^c)*1099511628211)&((1<<56)-1)
    return h<<8
assert len(set(map(key,counts)))==len(counts)
rows=sorted(key(s)+min(255, (155 if ' ' in s.split(' ',1)[1] else 106)+36*n) for s,n in counts.items())
Path('CoreEngine/Context12.hpp').write_text('#pragma once\n#include <cstdint>\n#include <algorithm>\nnamespace instinct {\ninline constexpr uint64_t pairs[]={\n'+''.join(str(x)+'ULL,\n' for x in rows)+'''};
inline float confidence(const std::string& phrase) {
    uint64_t h=14695981039346656037ULL;
    for(unsigned char c:phrase) h=(h^c)*1099511628211ULL;
    const auto key=h<<8;
    auto end=pairs+sizeof(pairs)/sizeof(*pairs);
    auto p=std::lower_bound(pairs,end,key);
    return p!=end && (*p>>8)==(key>>8) ? float(*p&255)/255.f : 0.f;
}
}
''')
