# Controlled within-AVD locale crossover, synthetic controls only.
# Same stock Gboard, same device, same visible setting, same touch map,
# default verified US -> explicitly selected India -> explicitly returned US.
# Never score a matched benchmark here.
from pathlib import Path
source=Path("QA/Gboard/calibration_en_in.py").read_text()
exec(source.split('assert probe() is True')[0])
# Save the locale UI helpers before the correction settings routine overwrites
# tree/click; restore so locale evidence retains its original capture method.
locale_tree,locale_click=tree,click
def expected(loc,tag):
 lo=loc.lower().replace('_','-')
 return tag.lower() in lo
controls=[("mesage","message"),("setings","settings"),("corection","correction"),
 ("teh","the"),("recieve","receive"),("wierd","weird"),("definately","definitely"),
 ("tommorow","tomorrow"),("becuase","because"),("seperate","separate"),("adress","address"),
 ("beleive","believe"),("occured","occurred"),("acheive","achieve"),("freind","friend")]
# Verify actual switch using the same normal-editor control path, but do not
# let its old >=2/3 criterion abort the diagnostic before crossover.
ctrl=Path("QA/Gboard/ensure_correction_on.py").read_text()
exec(ctrl[ctrl.index("import base64,statistics"):ctrl.index("rows=[]\nfor trial in range(2):")])
assert after=="true"
tree,click=locale_tree,locale_click
summaries=[]
def measure(name,tag):
 rows=[]
 for i,(raw,target_word) in enumerate(controls):
  g=start("",False);m=mFor(g)
  loc=file("locale").strip()
  if not expected(loc,tag):
   shot(name+"-locale-invalid")
   raise RuntimeError("Expected "+tag+" active before control: "+loc)
  assert int(file("editor-options").strip(),16)&0x01000000==0
  enter(raw,m);time.sleep(.5);before=file("field")
  if i<3:shot(name+f"-{i+1}-prespace")
  enter(" ",m);time.sleep(.65);actual=file("field")
  row={"raw":raw,"target":target_word,"before":before,"after":actual,"raw_exact":before==raw,"match":actual==target_word+" ","locale":loc}
  rows.append(row);save_result(name+"-controls.json",rows)
  print("CROSSOVER CONTROL",name,json.dumps(row),flush=True)
 summary={"phase":name,"locale":tag,"raw_exact":sum(r["raw_exact"] for r in rows),"positive":sum(r["match"] for r in rows),"original_three":sum(r["match"] for r in rows[:3])}
 summary["strict_pass"]=summary["raw_exact"]==15 and summary["positive"]>=12 and summary["original_three"]==3
 summaries.append(summary);save_result("crossover-summary.json",summaries)
 print("CROSSOVER PHASE",json.dumps(summary),flush=True)
# Historical #16 showed US QWERTY in settings XML and all original 3 controls
# on the identical Gboard version. Confirm this exact live subtype first.
measure("A1-default-US","en-US")
# Existing explicit India add/select path uses real UI and verifies QWERTY
# with exact synthetic alphabet. No direct preference edits, no account.
assert probe() is True,"India profile could not be verified"
measure("B-explicit-IN","en-IN")
# Return to the original US profile by actual Gboard language picker.
g=start("",True);m=mFor(g);x,y=m[" "]
shell("input swipe %d %d %d %d 700"%(x,y,x,y));time.sleep(.6)
root=tree("return-US-picker")
n=node(root,lambda t:"english (us)" in t or "english (united states)" in t or "english - us" in t or "english – us" in t)
assert click(n),"Original US profile not visible in language picker"
g=start("",True);assert expected(file("locale"),"en-US")
measure("A2-return-US","en-US")
print("CROSSOVER FINAL",json.dumps({"phases":summaries,"matched_corpus_scored":False,"note":"Within-AVD locale crossover only; en-IN is the sole eligible comparison lane."}),flush=True)
assert len(summaries)==3
