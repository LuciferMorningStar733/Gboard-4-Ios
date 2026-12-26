import os
if os.environ.get("TIMED_MODE")=="literal":
 exec(open("QA/Gboard/timed_speed.py").read().split("speed=json.load")[0])
 assert ctl=="thats i ","Correction-off control not verified"
else:
 control=open("QA/Gboard/ensure_correction_on.py").read()
 control=control.replace("rows=[]\nfor trial in range(2):","g=start('',False);m=mFor(g);enter('the keyboard keeps working while the language model prepares for the next word ',m);time.sleep(45);print('MODEL READINESS wait 45s no-personalized-learning',flush=True)\nrows=[]\nfor trial in range(2):")
 exec(control)
speed=json.load(open("QA/Gboard/extreme-holdout14.json"))["speed"]
cases=[r for r in (speed["literals"] if literal else speed["corrections"]) if r["required"]]
print("Pace lane mandatory non-emoji passages only; emoji entry tested separately, not conflated with high-speed text.",flush=True)
base=0 if literal else len(speed["literals"])
def start_timed():
 for attempt in range(3):
  shell('run-as qa.gboard rm -f files/geometry files/timed-telemetry.json',False)
  shell("am start -S -W -n qa.gboard/.Main --ez timed true --ez literal "+str(literal).lower()+" --es prefix ''")
  for i in range(45):
   time.sleep(.25)
   try:
    a=list(map(int,file('geometry').split()))
    if len(a)==4 and a[2]>150:time.sleep(.6);return a
   except:pass
  shell('ime enable '+ime,False);shell('ime set '+ime,False)
 raise RuntimeError("Timed host IME geometry unavailable")
def plan_for(case,g,rotation,warm=False):
 w,h,imeh,nav=g;top=h-imeh;span=imeh-nav
 centers={}
 for row,chars in enumerate(["qwertyuiop","asdfghjkl","zxcvbnm"]):
  for i,ch in enumerate(chars):
   centers[ch]=([.054,.103,.202][row]+i*.0991,[.2454,.4364,.6279][row],.086,.152)
 centers[" "]=(.55,.8195,.383,.152)
 arr=[]
 for i,(ch,off) in enumerate(zip(case["raw"],case["offsets"])):
  x,y,kw,kh=centers[ch]
  arr.append({"x":round(w*(x+off[0]*kw),2),"y":round(top+span*(y+off[1]*kh),2),"interval":180 if warm else speed["schedule"]["intervals_ms"][(i+rotation)%5]})
 return arr
def driver(plan):
 payload=base64.b64encode(json.dumps(plan).encode()).decode()
 command="CLASSPATH=/data/local/tmp/gboard-motion-driver.jar app_process /system/bin qa.gboard.MotionDriver "+shlex.quote(payload)
 out=shell(command,False)
 for line in reversed(out.splitlines()):
  try:
   value=json.loads(line)
   if "down_uptime_ms" in value:return value
  except:pass
 raise RuntimeError("Direct InputManager driver unavailable without policy changes: "+out[-2000:])
def score(case,rotation,warm=False):
 g=start_timed()
 trace=driver(plan_for(case,g,rotation,warm));time.sleep(1)
 actual=file("field")
 try:telemetry=json.loads(file("timed-telemetry.json"))
 except:telemetry=[]
 times=trace["down_uptime_ms"]
 boundaries=[]
 for i,ch in enumerate(case["raw"]):
  if ch==" " and i<len(times):
   prior=[v for v in telemetry if v["uptime_ms"]<=times[i]]
   boundaries.append({"char_index":i,"raw_prefix":case["raw"][:i],"latest_observed_before_down":prior[-1]["text"] if prior else "","observation_may_lag":True})
 duration=times[-1]-times[0] if len(times)>1 else 0
 return {"id":case["id"],"raw":case["raw"],"expected":case["expected"],"required":case["required"],"status":"tested","actual":actual,"exact":actual==case["expected"],"all_events_injected":trace["all_events_injected"],"down_ms":[t-times[0] for t in times],"up_ms":[t-times[0] for t in trace["up_uptime_ms"]],"boundaries":boundaries,"telemetry":telemetry,"elapsed_ms":duration,"printable_chars":len(times),"achieved_wpm":(len(times)-1)*12000/duration if duration else 0}
try:
 warm={"id":"warm","raw":alphabet,"expected":alphabet,"offsets":[[0,0] for c in alphabet],"required":True}
 control=score(warm,0,True);save_result("driver-warm.json",control)
 assert control["exact"] and control["all_events_injected"],"Direct injection warm control incorrect"
except Exception as e:
 print("DIRECT HARNESS BLOCKED",repr(e),flush=True);shot("direct-blocker");save_result("direct-blocker.json",{"error":repr(e),"note":"No policy bypass attempted."});raise
rows=[]
for i,c in enumerate(cases):
 if any(ch not in alphabet+" " for ch in c["raw"]):
  rows.append({"id":c["id"],"status":"mixed-symbol-row-tested-separately-in-v2"});continue
 try:r=score(c,base+i)
 except Exception as ex:r={"id":c["id"],"status":"harness-invalid","error":repr(ex)}
 rows.append(r);save_result("direct-results.json",rows)
 print("DIRECT CASE",json.dumps({k:v for k,v in r.items() if k not in ("down_ms","up_ms","telemetry","boundaries")},ensure_ascii=False),flush=True)
tested=[r for r in rows if r["status"]=="tested" and r["all_events_injected"]]
n=sum(r["printable_chars"]-1 for r in tested);ms=sum(r["elapsed_ms"] for r in tested)
intervals=[b-a for r in tested for a,b in zip(r["down_ms"],r["down_ms"][1:])]
summary={"mode":mode,"control":setting_control,"plain_tested":len(tested),"all_cases":len(cases),"exact":sum(r["exact"] for r in tested),"required_exact":sum(r["required"] and r["exact"] for r in tested),"required_tested":sum(r["required"] for r in tested),"aggregate_achieved_wpm":n*12000/ms if ms else None,"within_target_80_90":sum(80<=r["achieved_wpm"]<=90 for r in tested),"mixed_excluded":sum(r["status"].startswith("mixed") for r in rows),"harness_invalid":sum(r["status"]=="harness-invalid" for r in rows)}
if intervals:summary.update({"interval_median_ms":statistics.median(intervals),"interval_p95_ms":sorted(intervals)[int(.95*(len(intervals)-1))],"interval_min_ms":min(intervals),"interval_max_ms":max(intervals)})
save_result("direct-summary.json",summary);print("GBENCH DIRECT SUMMARY",json.dumps(summary),flush=True)

# Same held-out mixed-symbol passages, actual UI mode/shift/long-press events, separately report achieved rate.
mixed=[]
for i,c in enumerate(cases):
 if all(ch in alphabet+" " for ch in c["raw"]):continue
 g=start('',literal);w,h,imeh,nav=g
 encoded=base64.b64encode(json.dumps([c],ensure_ascii=False).encode()).decode()
 shell('run-as qa.gboard rm -f files/timed-result.json files/timed-warm.json files/timed-popup-validation.json',False)
 cmd="am instrument -w -e literal "+str(literal).lower()+" -e w "+str(w)+" -e h "+str(h)+" -e top "+str(h-imeh)+" -e span "+str(imeh-nav)+" -e rotation "+str(base+i)+" -e cases "+shlex.quote(encoded)+" qa.gboard/.TimedTapRunner"
 output=shell(cmd,False);print("MIXED INSTRUMENTATION",output,flush=True);(D/("mixed-"+c["id"]+".txt")).write_text(output)
 try:
  rows=json.loads(file("timed-result.json"));mixed+=rows
  for row in rows:print("MIXED CASE",json.dumps({k:v for k,v in row.items() if k not in ("down_ms","boundaries")},ensure_ascii=False),flush=True)
 except Exception as e:mixed.append({"id":c["id"],"status":"harness-invalid","error":repr(e)})
save_result("mixed-results.json",mixed)
tested=[r for r in mixed if r["status"]=="tested" and r.get("all_events_injected")]
sumints=sum(r["printable_chars"]-1 for r in tested);sumtime=sum(r["elapsed_ms"] for r in tested)
smm={"mode":mode,"tested":len(tested),"total":len(mixed),"exact":sum(r["exact"] for r in tested),"actual_wpm":sumints*12000/sumtime if sumtime else None,"extra_mode_shift_taps":sum(r["extra_mode_shift_taps"] for r in tested),"note":"Actual mixed-symbol typing rate includes physical mode changes and long-press currency; no claim 90 WPM from assigned schedule."}
save_result("mixed-summary.json",smm);print("GBENCH MIXED SUMMARY",json.dumps(smm),flush=True)

if literal:exec(open("QA/Gboard/extreme14_emoji_probe.py").read())
