exec(open("QA/Gboard/ensure_correction_on.py").read())
# Actual visible page transitions for literal identifiers; every raw string independently verified.
def enter9(raw,m,g):
 if all(ch in alphabet for ch in raw):enter(raw,m);return
 w,h,imeh,nav=g;top=h-imeh;span=imeh-nav;page=0
 def xy(x,y):return (round(w*x),round(top+span*y))
 for ch in raw:
  if ch in m:
   if page:tap([xy(.078,.8195)]);time.sleep(.3);page=0
   tap([m[ch]])
  elif ch in "1234567890_":
   if not page:tap([m['SYMBOL']]);time.sleep(.3);page=1
   if ch=='_':tap([xy(.054+3*.0991,.4364)])
   else:tap([xy(.054+"1234567890".index(ch)*.0991,.2454)])
  else:raise RuntimeError("Unmapped raw token: "+ch)
 if page:tap([xy(.078,.8195)]);time.sleep(.3)
# Corrections in original order, programmatically seed prefix exactly as Synapse test host.
corr=[]
for i,(prefix,raw,target,required) in enumerate(corpus['corrections'],1):
 for attempt in range(2):
  g=start(prefix,False);m=mFor(g)
  enter9(raw,m,g);time.sleep(.6);before=file('field')
  if before==prefix+raw:break
 if before!=prefix+raw:print('RAW DELIVERY MISMATCH after retry',i,repr(before),flush=True)
 enter(' ',m);time.sleep(.5);after=file('field')
 row={'case':i,'prefix':prefix,'raw':raw,'target':target,'required':required,'before':before,'actual':after,'raw_exact':before==prefix+raw,'match':after==prefix+target+' '}
 corr.append(row);save_result('corrections.json',corr);print('CORRECTION',json.dumps(row,ensure_ascii=False),flush=True)
valid=[r for r in corr if r["raw_exact"]]
required=[r for r in valid if r["required"]]
protected=[r for r in valid if r["required"] and r["raw"]==r["target"]]
typos=[r for r in valid if r["required"] and r["raw"]!=r["target"]]
explore=[r for r in valid if not r["required"]]
summary={"valid":len(valid),"total":len(corr),"exact":sum(r["match"] for r in valid),"required_valid":len(required),"required_exact":sum(r["match"] for r in required),"protected_total":len(protected),"protected_exact":sum(r["match"] for r in protected),"required_typos_total":len(typos),"required_typos_correct":sum(r["match"] for r in typos),"required_typos_withheld":sum(r["actual"]==r["prefix"]+r["raw"]+" " for r in typos),"required_typos_wrong":sum(not r["match"] and r["actual"]!=r["prefix"]+r["raw"]+" " for r in typos),"exploratory_total":len(explore),"exploratory_exact":sum(r["match"] for r in explore),"note":setting_control+"; word-level actual centered Android taps, programmatic prefix seeded exactly as paired test host; not timed passage WPM."}
save_result("word-summary.json",summary);print("GBENCH HARD11 WORD SUMMARY",json.dumps(summary),flush=True)
