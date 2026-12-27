import subprocess as s, json, time, os, shlex, pathlib, re, itertools, xml.etree.ElementTree as ET
D=pathlib.Path(os.environ.get('GBENCH_OUT','qa-gboard'));D.mkdir(parents=True,exist_ok=True)
corpus=json.load(open(os.environ.get('GBENCH_CORPUS','QA/Gboard/holdout-new.json')))
def adb(*a,check=True): return s.run(['adb',*map(str,a)],stdout=s.PIPE,stderr=s.STDOUT,check=check).stdout.decode('utf-8',errors='replace').replace('\r','')
def shell(x,check=True):return adb('shell',x,check=check)
def shot(name): (D/(name+'.png')).write_bytes(s.check_output(['adb','exec-out','screencap','-p']))
def file(name):return shell('run-as qa.gboard cat files/'+name)
def start(prefix='',literal=False):
 for launch in range(3):
  if launch:
   shell('ime enable '+ime,False);shell('ime set '+ime,False)
   shell('settings put secure show_ime_with_hard_keyboard 1',False)
  shell('run-as qa.gboard rm -f files/geometry',False)
  shell("am start -S -W -n qa.gboard/.Main --ez literal "+str(literal).lower()+" --es prefix "+shlex.quote(prefix))
  for i in range(45):
   time.sleep(.25)
   try:
    geom=list(map(int,file('geometry').split()))
    if len(geom)==4 and geom[2]>150:
     time.sleep(.6);return geom
   except Exception:pass
  shot('geometry-fail-'+str(launch))
  (D/('geometry-fail-'+str(launch)+'.txt')).write_text(shell('dumpsys input_method',False)+'\n'+shell('dumpsys window | grep -E "mCurrentFocus|mFocusedApp|mInputMethodWindow"',False))
 raise RuntimeError('IME geometry not visible after 3 verified start attempts')
def tokens():
 shell('uiautomator dump /sdcard/qa-window.xml',False)
 x=shell('cat /sdcard/qa-window.xml',False)
 try:
  r=ET.fromstring(x);out={}
  for n in r.iter('node'):
   if n.get('package')!='com.google.android.inputmethod.latin':continue
   a=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
   if len(a)!=4:continue
   for t in [n.get('text',''),n.get('content-desc','')]:
    if t:out[t]=[(a[0]+a[2])//2,(a[1]+a[3])//2]
  return out
 except: return {}
def geom_map(g, ratios=(.25,.45,.65,.86)):
 w,h,ime,nav=g;top=h-ime;span=ime-nav
 def f(x,r):return (round(x*w),round(top+ratios[r]*span))
 out={}
 for row,letters in enumerate(['qwertyuiop','asdfghjkl','zxcvbnm']):
  offset=[.05,.10,.20][row]
  for i,c in enumerate(letters): out[c]=f(offset+.10*i,row)
 out.update({' ':f(.52,3),'SHIFT':f(.07,2),'SYMBOL':f(.07,3),',':f(.20,3),'.':f(.82,3),'BACK':f(.93,2)})
 return out
def tap(points):
 shell('; '.join('input tap %s %s'%(x,y) for x,y in points))
def enter(text,m):
 tap([m[c] for c in text])
def save_result(fn,records): (D/fn).write_text(json.dumps(records,ensure_ascii=False,indent=2))
pkg='com.google.android.inputmethod.latin'
meta=shell('pm path '+pkg,False)+'\n'+shell('dumpsys package '+pkg+' | grep -E "versionName=|versionCode="',False)+'\n'+shell('ime list -s')
(D/'ime.txt').write_text(meta)
print(meta,flush=True)
assert 'package:' in meta and pkg in meta,'Play system image does not expose Gboard'
ime=next(x.strip() for x in shell('ime list -s').splitlines() if x.strip().startswith(pkg+'/'))
print('FRESH PROFILE: dedicated newly-created no-snapshot AVD (no prior app data, no credentials); no redundant IME clear',flush=True)
shell('ime enable '+ime);shell('ime set '+ime)
selected=shell('settings get secure default_input_method').strip()
assert selected.startswith(pkg+'/'),selected
(D/'ime.txt').write_text(meta+'\nSELECTED: '+selected+'\n'+shell('getprop ro.build.fingerprint')+'\n'+shell('dumpsys input_method | grep -E "mCurrentSubtype|mCurrentMethodId|mSelectedMethodId"',False)+'\n'+shell('settings get system system_locales',False))
shell('settings put secure show_ime_with_hard_keyboard 1')
# The APK has no INTERNET permission. Disable radio networking after setup to keep corpus local.
if os.environ.get('GBENCH_KEEP_RADIOS')!='1':
 shell('svc wifi disable',False);shell('svc data disable',False)
else:
 print('CONNECTED comparison: fresh synthetic inputs exclusively, no login or user text',flush=True)
 (D/'connected-test-state.txt').write_text(shell('dumpsys connectivity',False))
# Pilot calibration, verify all letter touches before measuring.
g=start('',True);shot('keyboard-literal')
nodes=tokens();save_result('keyboard-accessibility.json',nodes)
print('geometry',g,'nodes',nodes,flush=True)
base=geom_map(g)
alphabet='qwertyuiopasdfghjklzxcvbnm'
def candidate_map(g,ratios,adjust):
 m=geom_map(g,ratios)
 for c in alphabet:
  for label in (c,c.upper()):
   if label in nodes: m[c]=nodes[label]
 for k,v in adjust.items():m[k]=v
 return m
calibrated=None
for r in [( .25,.45,.65,.86),(.22,.43,.65,.85),(.30,.49,.68,.86),(.19,.39,.61,.83),(.28,.47,.66,.86)]:
 g=start('',True)
 m=candidate_map(g,r,{})
 enter(alphabet,m);time.sleep(.35)
 observed=file('field')
 print('calibration',r,repr(observed),flush=True)
 if observed==alphabet:
  # Auto-cap should be absent (host flags). If not, record and calibrate shift.
  calibrated=r;break
if calibrated is None:
 shot('calibration-failure');raise RuntimeError('No exact QWERTY touch calibration; no accuracy score emitted')
save_result('calibration.json',{'ratios':calibrated,'actual':observed,'expected':alphabet})
def mFor(g):return candidate_map(g,calibrated,{})
g=start('',False);shot('keyboard-correction');m=mFor(g)
# Actual correction mode may have different toolbar height; confirm center taps before scoring.
enter(alphabet,m);time.sleep(.35);rawcal=file('field')
if rawcal!=alphabet:shot('correction-calibration-failure');raise RuntimeError('Correction-mode QWERTY mapping could not be verified: '+repr(rawcal))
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
# Literal mode: discover direct symbol keys via calibrated screen taps.
g=start('',True);m=mFor(g)
w,h,imeh,nav=g
def skey(x,row):return (round(x*w),round(h-imeh+calibrated[row]*(imeh-nav)))
def switch_page(old,new):
 if old==new:return
 if old==0:tap([m['SYMBOL']]);time.sleep(.7);old=1
 if new==0:tap([m['SYMBOL']]);time.sleep(.7);return
 if old!=new:tap([skey(.075,2)]);time.sleep(.7)
# Verify every symbol in its own fresh field/page to detect Gboard's automatic page return.
sym={}
for page in [1,2]:
 start('',True);switch_page(0,page);shot('symbols-page-'+str(page))
 grid=[(0,[.05+i*.1 for i in range(10)]),(1,[.05+i*.1 for i in range(10)]),(2,[.2+i*.1 for i in range(7)])]
 if page==2:grid.append((3,[.20,.82]))
 for row,xs in grid:
  for x in xs:
   start('',True);switch_page(0,page)
   pos=skey(x,row);tap([pos]);time.sleep(.5);after=file('field')
   if len(after)==1:
    tap([skey(.05,0)]);time.sleep(.4);probe=file('field')
    nxt=probe[-1:] if probe.startswith(after) and len(probe)==2 else ''
    post={'q':0,'1':1,'~':2}.get(nxt)
    if post is not None:sym.setdefault(after,(page,pos,post))
    else:print('symbol post-mode unverified',page,repr(after),repr(probe),flush=True)
   else:print('symbol probe unrecognised',page,row,x,repr(after),flush=True)
 print('SYMBOLS page',page,json.dumps({k:v for k,v in sym.items() if v[0]==page},ensure_ascii=False),flush=True)
save_result('symbol-map.json',sym)
lit=[]
for i,phrase in enumerate(corpus['literals'],1):
 missing=[c for c in phrase if c.lower() not in m and c not in sym]
 if missing:
  row={'case':i,'expected':phrase,'status':'not-executed-symbol-layout-unverified','missing':sorted(set(missing))}
  lit.append(row);print('LITERAL',json.dumps(row,ensure_ascii=False),flush=True);continue
 start('',True);page=0
 for c in phrase:
  if c.lower() in m:
   if page!=0:switch_page(page,0);page=0
   if c.isupper():tap([m['SHIFT']])
   tap([m[c.lower()]])
  else:
   nxt,pos,post=sym[c];switch_page(page,nxt);tap([pos]);time.sleep(.2);page=post
 time.sleep(.6);after=file('field')
 row={'case':i,'expected':phrase,'actual':after,'status':'pass' if after==phrase else 'miss'}
 lit.append(row);save_result('literals.json',lit);print('LITERAL',json.dumps(row,ensure_ascii=False),flush=True)
save_result('literals.json',lit)
valid=[r for r in corr if r['raw_exact']]
req=[r for r in valid if r['required']]
tested=[r for r in lit if r['status'] in ('pass','miss')]
summary={'gboard_ime':selected,'correction_valid':len(valid),'correction_total':len(corr),'correction_exact':sum(r['match'] for r in valid),'required_valid':len(req),'required_exact':sum(r['match'] for r in req),'literal_tested':len(tested),'literal_pass':sum(r['status']=='pass' for r in tested),'literal_total':len(lit),'gesture':'pending separate multi-point instrumentation','note':'Centered synthetic touch coordinates; emulator timings not physical tap-to-glyph. Host disables personalized learning and uses no-suggestions literal input type; Each corpus uses a dedicated new no-snapshot AVD; NO_PERSONALIZED_LEARNING in field. Input type asks no suggestions but does not guarantee Gboard auto-correct settings. Unverified symbols reported separately.'}
save_result('summary.json',summary);print('GBENCH SUMMARY',json.dumps(summary),flush=True)
