"""Generate unique one-edit absent-target recovery map from licensed lexical sources.

Input: pinned codespell dictionary.txt (data only, CC BY-SA 3.0).
Inputs: dictionary.txt GB.dic US.dic IN.zip SCOWL-GB.txt SCOWL-US.txt. No rank additions.
"""
from pathlib import Path
import hashlib
import re
import sys
import zipfile
import collections
import string

source=Path(sys.argv[1]).read_bytes()
assert hashlib.sha256(source).hexdigest()=='2b849e8d918d10d30dd53f6265cb09bb97181ba2a899bdacc3ef809e4650cabd'
root=Path(__file__).resolve().parents[1]
known=set()
for file in ('Shared/lexicon_en_in.tsv','Shared/dialogue.tsv'):
    known.update(line.split()[0].lower() for line in (root/file).read_text().splitlines()
                 if line and not line.startswith('#'))
guard=(root/'CoreEngine/AttestedLiterals.hpp').read_text().split('inline constexpr char entries[][13] = {',1)[1].split('};',1)[0]
protected=known|set(re.findall(r'"([a-z]{8,12})"',guard))
# Separate build-time negative sources: never emit these word lists.
for filename,digest in ((sys.argv[2],'04e90f34f5263bf26780e9c4a442e9ad16584e227af49ddd1b3b21b01df5b29c'),
                        (sys.argv[3],'f0b1a234bd178bdd01875b2a392a9647f888b8fe879f79c52aae62c2759b3647')):
    data=Path(filename).read_bytes()
    assert hashlib.sha256(data).hexdigest()==digest
    protected.update(line.split('/',1)[0].lower() for line in data.decode('utf-8-sig').splitlines() if line)
places=Path(sys.argv[4])
assert hashlib.sha256(places.read_bytes()).hexdigest()=='be0baa789c9179335203aa5db6e3c3050efbdbb96b3e3da94d1f9de37ce4b471'
with zipfile.ZipFile(places) as archive:
    with archive.open('IN.txt') as entries:
        for line in entries:
            fields=line.decode('utf-8').split('	')
            protected.update(name.lower() for name in fields[1:3])
            protected.update(name.lower() for name in fields[3].split(','))
# Withhold new automatic corrections to targets with attested common dialect
# alternates. Match suffix variants, not arbitrary internal substitutions.
dialect=(('ization','isation'),('izations','isations'),('ize','ise'),
         ('ized','ised'),('izes','ises'),('izing','ising'),('izer','iser'),
         ('izers','isers'),('yze','yse'),('yzed','ysed'),('yzes','yses'),
         ('yzing','ysing'),('or','our'),('ors','ours'),('er','re'),
         ('ers','res'),('ense','ence'),('enses','ences'))
def dialect_ambiguous(target):
    for a,b in dialect:
        for left,right in ((a,b),(b,a)):
            if target.endswith(left) and target[:-len(left)]+right in protected:
                return True
    return False

# All existing protected exact literals and both published SCOWL dictionary
# lists are negative exclusions and competitors. Only precise technical
# categories or official standard-library/keyword identifiers qualify.
attested=set(re.findall(r'"([a-z]{3,20})"',(root/'CoreEngine/AttestedLiterals.hpp').read_text()))
curated=set(re.findall(r'"([a-z]{3,20})"',(root/'CoreEngine/CuratedLiterals.hpp').read_text()))
dialect_words=set(re.findall(r'"([a-z]{3,20})"',(root/'CoreEngine/DialectLiterals.hpp').read_text()))
protected|=attested|curated|dialect_words
for path,digest in ((sys.argv[5],'82b22843c9958a1efac291e0ea7dbef22ce227dd4e5ca0fd84043cbc62e0a4f1'),
                    (sys.argv[6],'4ff7e0b6d86763e1e042ffd746e94cdf4432618702deac303a1669e2a838db04')):
    data=Path(path).read_bytes()
    assert hashlib.sha256(data).hexdigest()==digest
    protected.update(w.lower() for w in data.decode().splitlines() if re.fullmatch('[A-Za-z]{3,20}',w))
technical={r.split('	')[0] for r in (root/'Tests/curated_wiktionary.tsv').read_text().splitlines() if r.split('	')[1].startswith('en:')}
technical.update(r.split('	')[0] for r in (root/'Tests/curated_llvm.tsv').read_text().splitlines())
allpairs=collections.defaultdict(set)
for line in source.decode().splitlines():
    if '->' not in line:continue
    a,b=line.split('->',1)
    if re.fullmatch('[a-z]{8,20}',a):allpairs[a].add(b)

def one_edits(a):
    out=set()
    for i in range(len(a)):
        out.add(a[:i]+a[i+1:])
        for c in string.ascii_lowercase:
            if c!=a[i]:out.add(a[:i]+c+a[i+1:])
        if i+1<len(a) and a[i]!=a[i+1]:out.add(a[:i]+a[i+1]+a[i]+a[i+2:])
    for i in range(len(a)+1):
        for c in string.ascii_lowercase:out.add(a[:i]+c+a[i:])
    return out
pairs={}
for a,options in allpairs.items():
    if len(options)!=1:continue
    b=next(iter(options))
    if not re.fullmatch('[a-z]{7,20}',b) or a in protected or b in known or b not in technical or b not in curated or dialect_ambiguous(b):continue
    # An exact one-character edit or adjacent transposition must have
    # exactly one known or independently attested possible spelling.
    if one_edits(a)&protected=={b}:pairs[a]=b
out="""// Exact absent-target typo mapping data, CC BY-SA 3.0.
// Codespell contributors and English Wikipedia contributors; source
// and license in Shared/NOTICE.md. Ordinary target corroboration from
// source-attested technical literals. No rank changes.
#pragma once
#include <algorithm>
#include <cstring>
#include <iterator>
#include <string>
namespace technical_recovery {
struct Entry{char raw[21];char target[21];};
inline constexpr Entry pairs[]={
""" + ''.join('    {"'+a+'","'+b+'"},\n' for a,b in sorted(pairs.items())) + """};
inline const char* target(const std::string& raw) {
    if(raw.size()<8 || raw.size()>20) return nullptr;
    auto end=std::end(pairs);
    auto it=std::lower_bound(std::begin(pairs),end,raw,[](const auto& entry,const std::string& key){
        return std::strcmp(entry.raw,key.c_str())<0;
    });
    return it!=end && raw==it->raw?it->target:nullptr;
}
}
"""
(root/'CoreEngine/TechnicalRecovery.hpp').write_text(out)
print(len(pairs),'unique absent technical targets; static bytes',len(pairs)*42)
