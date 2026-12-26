exec(open("QA/Gboard/holdout.py").read().split("# Corrections in original order")[0])
import base64
cases=corpus["gestures"]["cases"]
coords=";".join("%d,%d"%tuple(m[c]) for c in alphabet+" ")
kw=g[0]*.086;kh=(g[2]-g[3])*.152
def run(rows,name):
 shell("run-as qa.gboard rm -f files/transition-rows.json",False)
 data=base64.b64encode(json.dumps(rows).encode()).decode()
 cmd="am instrument -w -e keys "+shlex.quote(coords)+" -e kw "+str(kw)+" -e kh "+str(kh)+" -e cases "+shlex.quote(data)+" qa.gboard/.TransitionRunner"
 result=shell(cmd,False);(D/(name+".txt")).write_text(result);print(result,flush=True)
 vals=json.loads(file("transition-rows.json"))
 for r in vals:
  r["valid"]=r["injected_all"] and abs(r["actual_duration_ms"]-r["target_duration_ms"])<=max(75,r["target_duration_ms"]*.2)
  r["swipe_match"]=r["swipe_actual"].strip().lower()==r["word"]
  r["swipe_empty"]=not bool(r["swipe_actual"].strip())
  r["transition_exact"]=r["actual"]==r["expected"]
  r["suffix_retained"]=r["actual"].endswith(r["after_tap"])
  print("TRANSITION",json.dumps(r,ensure_ascii=False),flush=True)
 save_result(name+".json",vals);return vals
warm=[{"id":"warm"+str(i),"word":w,"after_tap":" now","expected":w+" now","swipeOffsets":[[0,0] for _ in w],"tapOffsets":[[0,0] for _ in " now"]} for i,w in enumerate(["hello","world","keyboard","quick","typing"])]
wv=run(warm,"warm-transition");good=sum(r["swipe_match"] for r in wv if r["valid"]);print("GESTURE WARM",good,"/",len(wv),flush=True);assert good>=3 and sum(r["valid"] for r in wv)>=4,"Warm swipe calibration failed; no accuracy score permitted"
rows=run(cases,"heldout-transitions");valid=[r for r in rows if r["valid"]]
summary={"total":len(rows),"valid":len(valid),"swipe_top1":sum(r["swipe_match"] for r in valid),"empty":sum(r["swipe_empty"] for r in valid),"exact_transition":sum(r["transition_exact"] for r in valid),"suffix_retained":sum(r["suffix_retained"] for r in valid),"valid_timing_tolerance":"max 75ms or20% target","warm_good":good,"note":"Actual OS MotionEvent swipe and subsequent explicit space then off-centre taps, not native decoder equivalence. Separate swipe top1 and final exact. Timing from OS injected events."}
required=[r for r in valid if r.get("required",True)];explore=[r for r in valid if not r.get("required",True)]
summary.update({"required_valid":len(required),"required_swipe_top1":sum(r["swipe_match"] for r in required),"required_transition_exact":sum(r["transition_exact"] for r in required),"exploratory_valid":len(explore),"exploratory_swipe_exact":sum(r["swipe_match"] for r in explore),"exploratory_transition_exact":sum(r["transition_exact"] for r in explore)})
save_result("transition-summary.json",summary);print("GBENCH TRANSITIONS",json.dumps(summary),flush=True)
