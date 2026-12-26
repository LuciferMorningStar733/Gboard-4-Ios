# Reuse setup/calibration code but do not run correction tests.
exec(open("QA/Gboard/benchmark.py").read().split("# Corrections in original order")[0])
words="major breakthrough finally offenders are whole sentence most common screen wapas vaise waise apps dayum idk ngl tbh lol lmao bruh fr wyd wbu yaar bhai to in of we the and".split()
assert len(words)==32
coords=";".join("%d,%d"%tuple(m[c]) for c in alphabet)
for dur in [350,103]:
 result=shell("am instrument -w -e keys "+shlex.quote(coords)+" -e words "+shlex.quote(",".join(words))+" -e duration "+str(dur)+" qa.gboard/.GestureRunner",False)
 (D/("instrumentation-"+str(dur)+".txt")).write_text(result)
 print(result,flush=True)
 try:
  data=file("swipes-"+str(dur)+".tsv")
 except Exception:
  raise RuntimeError("Instrumentation produced no swipe file: "+result)
 (D/("swipes-"+str(dur)+".tsv")).write_text(data)
 rows=[]
 for line in data.splitlines()[1:]:
  word,actual,target_ms,actual_ms,injected=line.split("\t")
  rows.append({"expected":word,"actual":actual,"target_ms":int(target_ms),"actual_ms":int(actual_ms),"injected_all":injected=="true","match":actual.strip().lower()==word})
 save_result("swipes-"+str(dur)+".json",rows)
 valid=[r for r in rows if r["injected_all"] and abs(r["actual_ms"]-dur)<=max(50,dur*.3)]
 print("GBENCH GESTURE",dur, "top1",sum(r["match"] for r in valid),"/",len(valid),"of total",len(rows),flush=True)
