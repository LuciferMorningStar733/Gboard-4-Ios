# Verify actual stock Gboard autocorrect switch and positive controls before correction scoring.
exec(open("QA/Gboard/holdout.py").read().split("# Corrections in original order")[0])
import base64,statistics
mode="correction";literal=False
def tree(name):
 shell('uiautomator dump /sdcard/correction-control.xml',False)
 x=shell('cat /sdcard/correction-control.xml',False);(D/(name+'.xml')).write_text(x);return ET.fromstring(x)
def node_label(root,label):
 return next((n for n in root.iter('node') if n.get('text','').strip().lower()==label.lower()),None)
def click(n):
 if n is None:return False
 b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
 if len(b)!=4:return False
 tap([((b[0]+b[2])//2,(b[1]+b[3])//2)]);time.sleep(.75);return True
def switch_node(root,label):
 nodes=list(root.iter('node'));parents={c:p for p in nodes for c in p if c.tag=='node'}
 n=node_label(root,label)
 while n is not None:
  switches=[d for d in n.iter('node') if d.get('checkable')=='true' and d.get('checked') in ('true','false')]
  if len(switches)==1:return switches[0]
  n=parents.get(n)
 return None
g=start('',False);m=mFor(g);w,h,imeh,nav=g
tap([(round(w*.65),round(h-imeh+.065*(imeh-nav)))]);time.sleep(1.2)
root=tree('correction-control-settings')
label=next((n.get('text') for n in root.iter('node') if n.get('text','').strip().lower() in ('corrections & suggestions','text correction')),None)
assert label and click(node_label(root,label)),"Cannot open Gboard actual correction settings"
root=tree('correction-control-parent')
assert click(node_label(root,'Auto-correction')),"Cannot open Auto-correction preference"
root=tree('correction-control-nested')
n=switch_node(root,'Use auto-correction')
if n is None:n=switch_node(root,'Auto-correction')
assert n is not None,"Cannot determine actual auto-correction switch state"
before=n.get('checked')
if before=='false':
 click(n);root=tree('correction-control-after')
 n=switch_node(root,'Use auto-correction')
 if n is None:n=switch_node(root,'Auto-correction')
after=n.get('checked') if n is not None else None
assert after=='true',"Actual Gboard correction switch ON not verified"
print("GBOARD CORRECTION SWITCH",before,"->",after,flush=True);shot('correction-switch-on')
rows=[]
for trial in range(2):
 for raw,target in [('mesage','message'),('setings','settings'),('corection','correction')]:
  for attempt in range(2):
   g=start('',False);m=mFor(g);enter(raw,m);time.sleep(.5);actual_before=file('field')
   if actual_before==raw:break
  enter(" ",m);time.sleep(.65);actual_after=file('field')
  row={"trial":trial+1,"raw":raw,"target":target,"before":actual_before,"after":actual_after,"raw_exact":actual_before==raw,"match":actual_after==target+" "}
  rows.append(row);print("CORRECTION POSITIVE CONTROL",json.dumps(row),flush=True)
 save_result('correction-positive-control.json',rows)
 recent=rows[-3:]
 if all(r["raw_exact"] for r in recent) and sum(r["match"] for r in recent)>=2:break
 time.sleep(3)
recent=rows[-3:]
ok=all(r["raw_exact"] for r in recent) and sum(r["match"] for r in recent)>=2
state={"switch_before":before,"switch_after":after,"positive_control_pass":ok,"controls":rows,"note":"Fresh offline profile, incognito/no-personalised-learning, explicit setting verified; no login."}
save_result("correction-mode-control.json",state)
assert ok,"Gboard positive correction control failed in this profile; recall score prohibited"
setting_control="Gboard Auto-correction verified ON, initial "+str(before)+", positive control "+str(sum(r["match"] for r in recent))+"/3"
