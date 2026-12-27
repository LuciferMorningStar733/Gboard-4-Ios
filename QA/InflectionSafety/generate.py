from pathlib import Path
import csv,random,hashlib,collections,sys
root=Path(__file__).resolve().parent
# Reuse the independent mechanical generator's definitions without running
# its earlier fit/validation/sealed loop, and exclude all prior raw inputs.
original=(root.parent/'synapse_motor46/generate.py').read_text().split('for name,groups,seed in')[0]
exec(original.replace('root=Path(__file__).resolve().parent; base=Path(sys.argv[1]);','root=Path(__file__).resolve().parent; base=Path(sys.argv[1]);'))
seen=set();old_targets=set()
for f in [root.parent/'synapse_motor45/dev.tsv',root.parent/'synapse_motor45/blind.tsv',root.parent/'synapse_motor46/fit.tsv',root.parent/'synapse_motor46/validate.tsv',root.parent/'synapse_motor46/sealed.tsv',root.parent/'synapse_motor46/sealed2.tsv',root.parent/'synapse_tsi/dev.tsv',root.parent/'synapse_tsi/held.tsv']:
 for row in csv.reader(f.open(),delimiter='\t'):seen.add(row[2]);old_targets.add(row[3])
r=random.Random(47261227);rows=[]
for name,pool0,n in [('novel-target',[w for w,f in rank.items() if f>=1500 and 3<=len(w)<=12 and w not in old_targets],1000),('novel-error',[w for w,f in rank.items() if f>=3500 and 3<=len(w)<=12],1500)]:
 pool0=sorted(pool0);r.shuffle(pool0)
 for w in pool0[:n]:
  for row in make(['endpoint','adjacent','doubleSlip','omission','extra','swap'],w,r):
   if row[2] in seen:continue
   seen.add(row[2]);rows.append((name+'|'+row[0],*row[1:]))
lit=[w for w in oov if w not in seen];r.shuffle(lit);rows += [literal(w,r) for w in lit[:3000]]
r.shuffle(rows);f=root/'sealed.tsv';f.write_text(''.join('\t'.join(row)+'\n' for row in rows));print(f,len(rows),hashlib.sha256(f.read_bytes()).hexdigest(),collections.Counter(x[0] for x in rows))
