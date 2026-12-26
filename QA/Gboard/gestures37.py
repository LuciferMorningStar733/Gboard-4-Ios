# Setup fresh profile and exact QWERTY touch calibration, identical to API37 tap benchmark.
exec(open("QA/Gboard/holdout.py").read().split("# Corrections in original order")[0])
fixed="major breakthrough finally offenders are whole sentence most common screen wapas vaise waise apps dayum idk ngl tbh lol lmao bruh fr wyd wbu yaar bhai to in of we the and".split()
words=corpus.get("swipes",fixed)
assert len(words)==32
coords=";".join("%d,%d"%tuple(m[c]) for c in alphabet)
def gestures(words,dur,name):
 shell("run-as qa.gboard rm -f files/swipes-"+str(dur)+".tsv",False)
 cmd="am instrument -w -e keys "+shlex.quote(coords)+" -e words "+shlex.quote(",".join(words))+" -e duration "+str(dur)+" qa.gboard/.GestureRunner"
 result=shell(cmd,False)
 (D/(name+".instrumentation.txt")).write_text(result)
 print(result,flush=True)
 try:data=file("swipes-"+str(dur)+".tsv")
 except:return []
 (D/(name+".tsv")).write_text(data)
 rows=[]
 for line in data.splitlines()[1:]:
  word,actual,target_ms,actual_ms,injected=line.split("\t")
  valid=injected=="true" and abs(int(actual_ms)-int(target_ms))<=max(75,int(target_ms)*.2)
  rows.append({"expected":word,"actual":actual,"target_ms":int(target_ms),"actual_ms":int(actual_ms),"injected_all":injected=="true","valid_timing":valid,"match":actual.strip().lower()==word,"empty":not bool(actual.strip()),"exact":actual.strip()==word})
 save_result(name+".json",rows)
 return rows
warm=gestures(["hello","world","keyboard","quick","typing"],0,"warm-adaptive")
warmvalid=[r for r in warm if r["valid_timing"]]
warmgood=sum(r["match"] for r in warmvalid)
print("GESTURE WARM",warmgood,"/",len(warmvalid),"total",len(warm),flush=True)
assert len(warmvalid)>=4 and warmgood>=3,"Warm gesture failed; no valid accuracy comparison"
for dur in [0]:
 rows=gestures(words,dur,"swipes-"+str(dur))
 valid=[r for r in rows if r["valid_timing"]]
 summary={"duration_ms":"adaptive 120 ms/letter (250-1800ms)","total":len(rows),"valid":len(valid),"top1_case_insensitive":sum(r["match"] for r in valid),"exact_case":sum(r["exact"] for r in valid),"empty":sum(r["empty"] for r in valid),"nonmatching_nonempty":sum(not r["empty"] and not r["match"] for r in valid),"invalid_timing_or_injection":len(rows)-len(valid)}
 save_result("gesture-summary-"+str(dur)+".json",summary)
 print("GBENCH GESTURE",json.dumps(summary),flush=True)
