#!/usr/bin/env python3
"""Generate exact protection-only dialect words from pinned attributed TSV."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[1]
rows=[r.split('\t') for r in (root/'Tests/scowl_dialect.tsv').read_text().splitlines() if r and not r.startswith('#')]
assert all(len(x)==2 and re.fullmatch('[a-z]{3,20}',x[0]) and x[1] in {'GB','US'} for x in rows)
words=sorted({x[0] for x in rows})
license='\n'.join(line[2:] for line in (root/'Tests/scowl_dialect.tsv').read_text().splitlines() if line.startswith('#'))
head='/*\n'+license+'\n*/\n'+'''// Generated protection-only SCOWL/ESDB 2026.02.25 data. Do not edit.
// Copyright 2000-2026 by Kevin Atkinson; permissive licence and attribution
// in Shared/NOTICE.md. Exact single-dialect attestation; no ranking additions.
#pragma once
#include "CuratedLiterals.hpp"
namespace dialect_literals {
inline constexpr char entries[][21]={
'''
tail='''};
inline bool contains(const std::string& w) {
    return w.size()>=3 && w.size()<=20 && curated_literals::contains_set(entries,w);
}
}
'''
(root/'CoreEngine/DialectLiterals.hpp').write_text(head+''.join('    "'+w+'",\n' for w in words)+tail)
