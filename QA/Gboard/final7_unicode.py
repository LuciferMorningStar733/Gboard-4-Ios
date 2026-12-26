# Official stock Gboard fresh no-snapshot AVD, real calibrated UI; no login.
exec(open("QA/Gboard/holdout.py").read().split("# Corrections in original order")[0])
import base64,statistics
mode=os.environ.get("TIMED_MODE","literal");literal=mode!="correction"
def tree(name):
 shell('uiautomator dump /sdcard/settings-dump.xml',False)
 x=shell('cat /sdcard/settings-dump.xml',False)
 (D/(name+'.xml')).write_text(x);return ET.fromstring(x)
def click_text(root,label):
 n=next((v for v in root.iter('node') if v.get('text','').strip().lower()==label.lower()),None)
 if n is None:return False
 b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
 if len(b)!=4:return False
 tap([((b[0]+b[2])//2,(b[1]+b[3])//2)]);time.sleep(.7);return True
def switch_node(root,label):
 nodes=list(root.iter('node'));parents={c:p for p in nodes for c in p if c.tag=='node'}
 n=next((v for v in nodes if v.get('text','').strip().lower()==label.lower()),None)
 if n is None:return None
 while n is not None:
  switches=[d for d in n.iter('node') if d.get('checkable')=='true' and d.get('checked') in ('true','false')]
  if len(switches)==1:return switches[0]
  n=parents.get(n)
 return None
def switch_state(root,label):
 n=switch_node(root,label);return n.get('checked') if n is not None else None
def turn_off(root,label,tag):
 n=switch_node(root,label)
 if n is None:return None
 if n.get('checked')=='true':
  b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
  tap([((b[0]+b[2])//2,(b[1]+b[3])//2)]);time.sleep(.8)
  root=tree(tag)
 return switch_state(root,label)
setting_control="stock default autocorrect (correction lane)"
if literal:
 g=start('',True);m=mFor(g);w,h,imeh,nav=g
 tap([(round(w*.65),round(h-imeh+.065*(imeh-nav)))])
 time.sleep(1.5)
 try:
  root=tree('settings')
  label=next((n.get('text') for n in root.iter('node') if n.get('text','').strip().lower() in ('corrections & suggestions','text correction')),None)
  assert label and click_text(root,label),"Corrections/settings row not visible"
  root=tree('correction-options')
  labels=[n.get('text','') for n in root.iter('node') if n.get('text')]
  print("GBOARD CORRECTION LABELS",labels,flush=True)
  root=tree("auto-correction-parent")
  # Gboard 18 Settings has a nested Use auto-correction screen. Tap the
  # visible switch itself, not just the preference label.
  state=turn_off(root,"Auto-correction","after-main-auto-correction")
  if state is None:
   root=tree("nested-correction")
   state=turn_off(root,"Use auto-correction","after-nested-auto-correction")
   print("GBOARD SETTINGS Use auto-correction",state,flush=True)
   shell('input keyevent 4');time.sleep(.7)
  print("GBOARD SETTINGS auto-correction-off confirmed",state=="false",flush=True)
  root=tree("capitalization-parent")
  for label in ["Auto-capitalization","Auto-capitalisation"]:
   other=turn_off(root,label,"after-"+label)
   if other is not None:print("GBOARD SETTINGS",label,other,flush=True);break
  shot('correction-settings')
 except Exception as ex:print("Gboard literal settings not fully verified",repr(ex),flush=True)
 g=start('',True);m=mFor(g);enter("thats i ",m);time.sleep(.65)
 ctl=file('field')
 setting_control="explicit settings attempt; actual no-correction control "+repr(ctl)
 if ctl!="thats i ":setting_control+="; NOT equivalent to correction-off, observed literal outputs only"
 print("LITERAL CONTROL",setting_control,flush=True)
final=json.load(open("QA/Gboard/final-holdout7.json"))
u5=json.load(open("QA/Gboard/unicode-holdout5.json"))["rows"]
cases=[]
for i,txt in enumerate(final["literals"]):
 cases.append({"id":"U7-"+str(i+1),"raw":txt,"expected":txt,"required":final["literal_metadata"][i]["required"],"offsets":[[0,0] for ch in txt]})
for i,r in enumerate(u5):
 txt=r["expected"];cases.append({"id":"U5-"+str(i+1),"raw":txt,"expected":txt,"required":r["required"],"offsets":[[0,0] for ch in txt]})
# Only previously unsupported or one harness-mismatch row; all earlier scores preserved.
recover={"U7-21","U7-26","U7-28","U7-29","U7-30","U5-3","U5-4","U5-5","U5-6","U5-7","U5-8","U5-16","U5-17","U5-18"}
cases=[c for c in cases if c["id"] in recover]
rotation=0
g=start('',literal);w,h,imeh,nav=g
encoded=base64.b64encode(json.dumps(cases,ensure_ascii=False).encode()).decode()
cmd="am instrument -w -e literal "+str(literal).lower()+" -e w "+str(w)+" -e h "+str(h)+" -e top "+str(h-imeh)+" -e span "+str(imeh-nav)+" -e rotation "+str(rotation)+" -e cases "+shlex.quote(encoded)+" qa.gboard/.TimedTapRunner"
out=shell(cmd,False);print("TIMED INSTRUMENTATION",out,flush=True);(D/'instrumentation.txt').write_text(out)
for filename in ["timed-warm.json","timed-popup-validation.json","timed-result.json"]:
 try:(D/filename).write_text(file(filename))
 except Exception as ex:print("Missing artifact",filename,repr(ex),flush=True)
rows=json.load(open(D/'timed-result.json'))
tested=[r for r in rows if r["status"]=="tested" and r.get("all_events_injected")]
intervals=sum(max(0,r["printable_chars"]-1) for r in tested)
elapsed=sum(r["elapsed_ms"] for r in tested)
summary={"per_suite":{suite:{"tested":sum(r["id"].startswith(suite) for r in tested),"exact":sum(r["id"].startswith(suite) and r["exact"] for r in tested),"required_tested":sum(r["id"].startswith(suite) and r["required"] for r in tested),"required_exact":sum(r["id"].startswith(suite) and r["required"] and r["exact"] for r in tested),"total":sum(r["id"].startswith(suite) for r in rows)} for suite in ["U7-","U5-"]},"mode":mode,"control":setting_control,"tested":len(tested),"total":len(cases),"exact":sum(r["exact"] for r in tested),"required_total":sum(r["required"] for r in tested),"required_exact":sum(r["required"] and r["exact"] for r in tested),"aggregate_achieved_wpm":intervals*12000/elapsed if elapsed else None,"target_wpm":89.955,"extra_mode_shift_taps":sum(r["extra_mode_shift_taps"] for r in tested),"within_target_80_90":sum(80<=r["achieved_wpm"]<=90 for r in tested),"unsupported_or_harness_invalid":len(cases)-len(tested)}
for row in rows:
 print("TIMED CASE",json.dumps({k:v for k,v in row.items() if k not in ("down_ms","boundaries")},ensure_ascii=False),flush=True)
all_intervals=[b-a for r in tested for a,b in zip(r["down_ms"],r["down_ms"][1:])]
if all_intervals:
 summary["actual_interval_median_ms"]=statistics.median(all_intervals)
 summary["actual_interval_p95_ms"]=sorted(all_intervals)[int(.95*(len(all_intervals)-1))]
 summary["actual_interval_min_ms"]=min(all_intervals)
 summary["actual_interval_max_ms"]=max(all_intervals)
save_result("timed-summary.json",summary);print("GBENCH TIMED SUMMARY",json.dumps(summary),flush=True)
