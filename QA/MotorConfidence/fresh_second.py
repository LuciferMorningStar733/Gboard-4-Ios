from pathlib import Path
import csv,random,hashlib,collections
# Reuse exact deterministic motor geometry generator but never any old raw
# target/error rows, and do not inspect first sealed per-case outputs.
root=Path(__file__).resolve().parent
exec((root/'generate.py').read_text().split('for name,groups,seed in')[0].replace('root=Path(__file__).resolve().parent; base=Path(sys.argv[1]);','root=Path(__file__).resolve().parent; base=Path(sys.argv[1]);'))
old_targets=set();old_raw=set()
for f in [root.parent/'synapse_motor45/dev.tsv',root.parent/'synapse_motor45/blind.tsv',root/'fit.tsv',root/'validate.tsv',root/'sealed.tsv',root.parent/'synapse_tsi/dev.tsv',root.parent/'synapse_tsi/held.tsv']:
 for row in csv.reader(f.open(),delimiter='\t'):old_raw.add(row[2]);old_targets.add(row[3])
r=random.Random(4621227);rows=[];seen=set(old_raw)
# Unseen target stratum: new ordinary ranked spellings not present in any
# prior motor corpus, including all high-confidence available and sampled
# lower-frequency rank. New-error stratum: independent raw error and path
# from familiar high-frequency targets, reported separately.
for name,pool0,n in [('novel-target',[w for w,f in rank.items() if f>=1500 and 3<=len(w)<=12 and w not in old_targets],1500),('novel-error',[w for w,f in rank.items() if f>=3500 and 3<=len(w)<=12],1800)]:
 pool0=sorted(pool0);r.shuffle(pool0)
 for w in pool0[:n]:
  for row in make(['endpoint','adjacent','doubleSlip','omission','extra','swap'],w,r):
   if row[2] in seen:continue
   seen.add(row[2]);rows.append((name+'|'+row[0],*row[1:]))
# Lowercase words absent from rank and literal guards, no previously observed
# strings. These are legitimate spellings from both pinned dictionary forms.
lit=[w for w in oov if w not in seen];r.shuffle(lit)
rows += [literal(w,r) for w in lit[:1500]];r.shuffle(rows)
f=root/'sealed2.tsv';f.write_text(''.join('\t'.join(row)+'\n' for row in rows));print(len(rows),hashlib.sha256(f.read_bytes()).hexdigest(),collections.Counter(row[0] for row in rows))
