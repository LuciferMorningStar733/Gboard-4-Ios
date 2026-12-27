from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
s=(r/'Shared/PowerTyping.swift').read_text()
g=re.search(r'static let groups = \[(.*?)\n    \]',s,re.S).group(1)
groups=re.findall(r'"([^"]+)"',g)
rom=re.search(r'static let roman=Set\(\(groups\[0\]\+"([^"]+)"',s).group(1)
words=sorted({x for x in (' '.join(groups[:2])+' '+rom).split() if re.fullmatch('[a-z]{4,20}',x)})
print("mixed swipe terms",len(words))
header='// Swipe-only candidates from the existing authored MixedWords Swift vocabulary.\n#pragma once\n#include <algorithm>\n#include <cstring>\n#include <string>\nnamespace mixed_swipe {\ninline constexpr const char* entries[]={\n'+''.join('    "'+w+'",\n' for w in words)+' };\ninline bool contains(const std::string& w){auto e=std::end(entries);auto i=std::lower_bound(std::begin(entries),e,w,[](const char* a,const std::string& b){return std::strcmp(a,b.c_str())<0;});return i!=e&&w==*i;}\n}\n'
(r/"CoreEngine/MixedSwipe.hpp").write_text(header)
