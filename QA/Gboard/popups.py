# Fresh stock image and calibrated letter touch coordinates.
exec(open("QA/Gboard/holdout.py").read().split("# Corrections in original order")[0])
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
def switch_state(root,label):
 nodes=list(root.iter('node'));parents={c:p for p in nodes for c in p if c.tag=='node'}
 n=next((v for v in nodes if v.get('text','').strip().lower()==label.lower()),None)
 if n is None:return None
 while n is not None:
  switches=[d for d in n.iter('node') if d.get('checkable')=='true' and d.get('checked') in ('true','false')]
  if len(switches)==1:return switches[0].get('checked')
  n=parents.get(n)
 return None
g=start('',True);m=mFor(g);w,h,imeh,nav=g
tap([(round(w*.65),round(h-imeh+.065*(imeh-nav)))])
time.sleep(.9);shot('gboard-settings')
try:
 root=tree('settings')
 if not click_text(root,"Text correction"):
  shell('input swipe 500 1300 500 600 500');time.sleep(.3);root=tree('settings-scroll')
  assert click_text(root,"Text correction"),"Text correction settings not visible"
 for label in ["Auto-correction","Auto-capitalization","Double-space period"]:
  root=tree('setting-'+label.replace(' ','-'))
  before=switch_state(root,label)
  if before=='true':
   click_text(root,label);root=tree('setting-after-'+label.replace(' ','-'))
  after=switch_state(root,label)
  print("GBOARD SETTINGS",label,before,after,flush=True)
 shot('text-correction-settings')
except Exception as e:print("GBOARD SETTINGS not verified",repr(e),flush=True)
g=start('',True);m=mFor(g)
enter("thats ",m);time.sleep(.5)
print("AUTO CORRECT OFF CONTROL",repr(file('field')),flush=True)
def sy(x,row):return (round(w*x),round(h-imeh+calibrated[row]*(imeh-nav)))
probes=[('apostrophe',1,sy(.4,2)),('doublequote',1,sy(.3,2)),('currency',1,sy(.25,1)),('dash',1,sy(.55,1)),('period',0,m['.'])]
for c in 'eacinouy':probes.append((c,0,m[c]))
spec=';'.join('%s,%d,%d,%d'%(name,page,pos[0],pos[1]) for name,page,pos in probes)
cmd="am instrument -w -e modeX %d -e modeY %d -e probes %s qa.gboard/.PopupProbe"%(m['SYMBOL'][0],m['SYMBOL'][1],shlex.quote(spec))
out=shell(cmd,False);print("POPUP PROBE",out,flush=True);(D/'popups.txt').write_text(out)
for name,page,pos in probes:
 try:(D/('popup-'+name+'.png')).write_bytes(s.check_output(['adb','exec-out','run-as','qa.gboard','cat','files/popup-'+name+'.png']))
 except Exception as e:print("POPUP UNAVAILABLE",name,repr(e),flush=True)
