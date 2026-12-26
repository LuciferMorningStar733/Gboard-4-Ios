# Actual stock glide setting read and fixed local readiness wait, no setting changed.
base=open("QA/Gboard/holdout.py").read().split("# Corrections in original order")[0];exec(base)
def tree():
 shell('uiautomator dump /sdcard/glide-ui.xml',False);x=shell('cat /sdcard/glide-ui.xml',False);(D/"glide-settings.xml").write_text(x);return ET.fromstring(x)
def click(n):
 b=list(map(int,re.findall(r'\d+',n.get('bounds',''))));assert len(b)==4;tap([((b[0]+b[2])//2,(b[1]+b[3])//2)]);time.sleep(.7)
g=start('',False);m=mFor(g);w,h,imeh,nav=g
tap([(round(w*.65),round(h-imeh+.065*(imeh-nav)))]);time.sleep(1.2)
root=tree()
entries=[n for n in root.iter("node") if "glide" in n.get("text","").lower()]
print("GLIDE SETTINGS",[(n.get("text"),n.get("checked")) for n in entries],flush=True)
assert entries,"No actual glide configuration entry visible"
click(entries[0]);root=tree()
nodes=list(root.iter("node"));parents={c:p for p in nodes for c in p if c.tag=="node"}
labels=[n for n in nodes if "glide" in n.get("text","").lower()]
state=None
for n in labels:
 if "enable" not in n.get("text","").lower() and "glide typing" not in n.get("text","").lower():continue
 k=n
 while k is not None:
  sw=[v for v in k.iter("node") if v.get("checkable")=="true" and v.get("checked") in ("true","false")]
  if len(sw)==1:state=sw[0].get("checked");break
  k=parents.get(k)
 if state is not None:break
print("GLIDE SWITCH",state,flush=True);save_result("glide-control.json",{"actual_switch":state,"modified":False})
assert state=="true","Actual stock glide ON not verified; no score"
g=start('',False);m=mFor(g);time.sleep(45);print("GLIDE READINESS 45s local no-personalized-learning field",flush=True)
exec(open("QA/Gboard/extreme14_transitions.py").read().split("\n",1)[1])
