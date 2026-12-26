# Fixed default en-US Gboard word-level correction comparison; separate from timed passage lane.
exec(open("QA/Gboard/holdout.py").read().split("# Literal mode:")[0])
valid=[r for r in corr if r["raw_exact"]]
required=[r for r in valid if r["required"]]
protected=[r for r in valid if r["raw"]==r["target"]]
typos=[r for r in valid if r["required"] and r["raw"]!=r["target"]]
explore=[r for r in valid if not r["required"]]
summary={"valid":len(valid),"total":len(corr),"exact":sum(r["match"] for r in valid),"required_valid":len(required),"required_exact":sum(r["match"] for r in required),"protected_total":len(protected),"protected_exact":sum(r["match"] for r in protected),"required_typos_total":len(typos),"required_typos_correct":sum(r["match"] for r in typos),"required_typos_withheld":sum(r["actual"]==r["prefix"]+r["raw"]+" " for r in typos),"required_typos_wrong":sum(not r["match"] and r["actual"]!=r["prefix"]+r["raw"]+" " for r in typos),"exploratory_total":len(explore),"exploratory_exact":sum(r["match"] for r in explore),"note":"Word-level actual centered Android taps, programmatic prefix seeded exactly as paired test host; not timed passage WPM."}
save_result("orthographic-summary.json",summary);print("GBENCH ORTHOGRAPHIC SUMMARY",json.dumps(summary),flush=True)
