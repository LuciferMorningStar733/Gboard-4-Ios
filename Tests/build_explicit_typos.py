"""Generate exact one-to-one misspelling corroboration data.

Input: pinned codespell dictionary.txt (data only, CC BY-SA 3.0).
Never import the codespell program, call services, or change ranked vocabulary.
"""
from pathlib import Path
import hashlib
import re
import sys
import zipfile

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
pairs={}
conflicts=set()
for line in source.decode('utf-8').splitlines():
    if '->' not in line:
        continue
    raw,target=line.split('->',1)
    if not (re.fullmatch('[a-z]{8,12}',raw) and re.fullmatch('[a-z]{7,13}',target)):
        continue
    if raw in protected or target not in known or raw==target or dialect_ambiguous(target):
        continue
    if raw in pairs and pairs[raw]!=target:
        conflicts.add(raw)
    pairs[raw]=target
for raw in conflicts:
    pairs.pop(raw,None)
out='''// Generated exact typo mapping data, CC BY-SA 3.0.
// Derived from codespell dictionary.txt at 0ccc3d5ffa8ff257b1d5244b6d8c7108d2aca93c,
// a derivative of English Wikipedia Lists of common misspellings.
// Codespell contributors and English Wikipedia contributors; license and
// source attribution in Shared/NOTICE.md. This data is not program code.
#pragma once
#include <algorithm>
#include <cstring>
#include <iterator>
#include <string>
namespace explicit_typos {
struct Entry{char raw[13];char target[14];};
inline constexpr Entry pairs[]={
''' + ''.join('    {"'+raw+'","'+target+'"},\n' for raw,target in sorted(pairs.items())) + '''};
inline const char* target(const std::string& raw) {
    if(raw.size()<8 || raw.size()>12) return nullptr;
    auto end=std::end(pairs);
    auto it=std::lower_bound(std::begin(pairs),end,raw,[](const auto& entry,const std::string& key){
        return std::strcmp(entry.raw,key.c_str())<0;
    });
    return it!=end && raw==it->raw ? it->target:nullptr;
}
}
'''
(root/'CoreEngine/ExplicitTypos.hpp').write_text(out)
print(len(pairs),'eligible one-to-one source mappings; static bytes',len(pairs)*27)
