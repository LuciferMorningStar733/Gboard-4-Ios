exec(open("QA/Gboard/ensure_correction_on.py").read())
# Corrections in original order, programmatically seed prefix exactly as Synapse test host.
corr=[]
for i,(prefix,raw,target,required) in enumerate(corpus['corrections'],1):
 for attempt in range(2):
  g=start(prefix,False);m=mFor(g)
  enter(raw,m);time.sleep(.6);before=file('field')
  if before==prefix+raw:break
 if before!=prefix+raw:print('RAW DELIVERY MISMATCH after retry',i,repr(before),flush=True)
 enter(' ',m);time.sleep(.5);after=file('field')
 row={'case':i,'prefix':prefix,'raw':raw,'target':target,'required':required,'before':before,'actual':after,'raw_exact':before==prefix+raw,'match':after==prefix+target+' '}
 corr.append(row);save_result('corrections.json',corr);print('CORRECTION',json.dumps(row,ensure_ascii=False),flush=True)
valid=[r for r in corr if r["raw_exact"]]
required=[r for r in valid if r["required"]]
protected=[r for r in valid if r["raw"]==r["target"]]
typos=[r for r in valid if r["required"] and r["raw"]!=r["target"]]
explore=[r for r in valid if not r["required"]]
summary={"valid":len(valid),"total":len(corr),"exact":sum(r["match"] for r in valid),"required_valid":len(required),"required_exact":sum(r["match"] for r in required),"protected_total":len(protected),"protected_exact":sum(r["match"] for r in protected),"required_typos_total":len(typos),"required_typos_correct":sum(r["match"] for r in typos),"required_typos_withheld":sum(r["actual"]==r["prefix"]+r["raw"]+" " for r in typos),"required_typos_wrong":sum(not r["match"] and r["actual"]!=r["prefix"]+r["raw"]+" " for r in typos),"exploratory_total":len(explore),"exploratory_exact":sum(r["match"] for r in explore),"note":setting_control+"; word-level actual centered Android taps, programmatic prefix seeded exactly as paired test host; not timed passage WPM."}
save_result("word-summary.json",summary);print("GBENCH PROTECTION8 WORD SUMMARY",json.dumps(summary),flush=True)
