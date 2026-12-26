# Targeted secure geometry recovery, exact discovered 1080x1920 UI; synthetic test only.
exec(open("QA/Gboard/holdout.py").read().split("# Corrections in original order")[0])
rest=open("QA/Gboard/lifecycle10_traits.py").read()
exec(rest[rest.index("cases=json.load"):rest.index("rows=[]")])
case=next(x for x in cases if x["id"]=="F4");raw=case["raw"]
g,ft=start_trait("secure");assert ft=="secure 81",ft;assert g[0:2]==[1080,1920],g
shot("secure-layout-recovery")
# Coordinates read from previous actual screenshot, separate secure number row.
plan=[("q",(58,1286),True),("SHIFT",(85,1568),False),("A",(112,1426),True),("9",(915,1151),True),("SYMBOL",(85,1711),False),("_",(379,1401),True),("SYMBOL",(85,1711),False),("d",(326,1426),True),("e",(272,1286),True),("m",(861,1568),True),("o",(915,1286),True),("SYMBOL",(85,1711),False),("!",(753,1556),True)]
trace=[];expected=""
for label,pos,chars in plan:
 tap([pos]);time.sleep(.32)
 if chars:expected+=label
 actual=rawfield();trace.append({"key":label,"actual":actual,"expected":expected,"exact":actual==expected})
 save_result("secure-tap-trace.json",trace)
 if actual!=expected:shot("secure-recovery-mismatch");raise RuntimeError("Secure raw geometry mismatch at "+label)
actual=rawfield();row={"id":"F4","editor_input_type":ft,"raw":raw,"actual":actual,"expected":case["expected"],"exact":actual==case["expected"],"validation":"All per-key host prefixes exact. Physical secure layout, no actual credentials. Secure test is literal not a claim about password handling beyond Android EditorInfo type."}
save_result("secure-recovery.json",row);print("GBENCH SECURE RECOVERY",json.dumps(row),flush=True)
shot("secure-recovered")
