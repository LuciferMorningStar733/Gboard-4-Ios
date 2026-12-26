# Separate official first-party locale profile. No account, no network, no APK source.
exec(open("QA/Gboard/holdout.py").read().split("g=start('',False);shot('keyboard-correction')")[0])
target=os.environ.get("LOCALE_TARGET","en-IN")
def tree(name):
 shell('uiautomator dump /sdcard/locale-dump.xml',False)
 x=shell('cat /sdcard/locale-dump.xml',False)
 (D/(name+'.xml')).write_text(x)
 r=ET.fromstring(x)
 print("LOCALE SCREEN",name,[n.get('text') or n.get('content-desc') for n in r.iter('node') if n.get('text') or n.get('content-desc')],flush=True)
 return r
def node(root,pred):
 return next((n for n in root.iter('node') if pred((n.get('text','')+' '+n.get('content-desc','')).strip().lower()) and n.get('bounds')),None)
def click(n):
 if n is None:return False
 b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
 if len(b)!=4:return False
 tap([((b[0]+b[2])//2,(b[1]+b[3])//2)]);time.sleep(.9);return True
def match_target(x):
 if target=="en-IN":return "english (india)" in x or "english – india" in x or "english - india" in x
 return "fiji" not in x and ("hinglish" in x or "hindi (latin)" in x or "hindi (india)" in x or "हिन्दी (भारत)" in x or "हिंदी (भारत)" in x)
def status(reason,ok=False,locale=None):
 row={"target":target,"verified":ok,"reason":reason,"active_subtype":locale,"network":"WiFi/mobile data disabled; no login","gboard_package":pkg}
 save_result("locale-status.json",row);print("GBENCH LOCALE STATUS",json.dumps(row,ensure_ascii=False),flush=True)
def probe():
 g=start("",True);m=mFor(g);w,h,imeh,nav=g
 initial=file("locale");print("INITIAL SUBTYPE",initial,flush=True)
 tap([(round(w*.65),round(h-imeh+.065*(imeh-nav)))]);time.sleep(1.3)
 root=tree("settings")
 if not click(node(root,lambda x:x=="languages" or x.startswith("languages english"))):return status("Languages preference not accessible")
 root=tree("languages")
 if not click(node(root,lambda x:"add keyboard" in x)):return status("Add keyboard row not accessible")
 root=tree("add-keyboard")
 n=node(root,match_target)
 if n is None:
  search=node(root,lambda x:"search" in x)
  if click(search):
   query="India" if target=="en-IN" else "Hindi"
   shell("input text "+shlex.quote(query));time.sleep(.6);root=tree("search-results")
   n=node(root,match_target)
 if n is None:
  for i in range(8):
   shell("input swipe 500 1650 500 700 350");time.sleep(.3);root=tree("scroll-"+str(i));n=node(root,match_target)
   if n is not None:break
 if not click(n):return status("Requested official language not visible in offline language list")
 root=tree("layout")
 if target=="hi-Latn":
  latin=node(root,lambda x:("hinglish" in x or "latin" in x or x=="abc" or "abc (qwerty)" in x) and "→" not in x and "हिन्दी" not in x and "हिंदी" not in x)
  if latin is None:return status("Hindi present, but no verified Latin/Hinglish layout in offline UI")
  click(latin);root=tree("latin-layout")
 else:
  q=node(root,lambda x:x=="qwerty")
  if q is not None:click(q);root=tree("india-qwerty")
 done=node(root,lambda x:x=="done" or x=="add")
 if done is not None:click(done)
 time.sleep(1);root=tree("after-add")
 labels=[(n.get('text','')+' '+n.get('content-desc','')).strip() for n in root.iter('node')]
 if any("sign in" in x.lower() or "network error" in x.lower() or "download failed" in x.lower() for x in labels):return status("Offline locale pack could not be added without network/account")
 g=start("",True);m=mFor(g);x,y=m[" "]
 # Real Gboard spacebar language picker.
 shell("input swipe %d %d %d %d 700"%(x,y,x,y));time.sleep(.5);root=tree("language-picker")
 n=node(root,match_target)
 if n is not None:click(n)
 else:
  print("Target not found in picker; inspect current subtype",flush=True)
  shell("input keyevent 4",False)
 g=start("",True);m=mFor(g);loc=file("locale");shot("locale-keyboard")
 print("ACTIVE SUBTYPE",loc,flush=True)
 lo=loc.lower()
 if target=="en-IN":ok="en_in" in lo or "en-in" in lo
 else:ok=bool(re.search(r"(^|\\s)hi(?:[_-]|\\b)",lo)) and ("latn" in lo or "latin" in lo or "hinglish" in lo) and ("_in" in lo or "-in" in lo)
 if not ok:return status("Cannot verify active requested locale/subtype (do not score)",False,loc)
 enter(alphabet,m);time.sleep(.5);actual=file("field")
 if actual!=alphabet:return status("Locale layout QWERTY exact tap calibration failed",False,loc)
 g=start("",False);m=mFor(g);enter("haan bhai ",m);time.sleep(.5);script=file("field")
 if target=="hi-Latn" and any(ord(c)>127 for c in script):return status("Hindi Latin input transliterated into another script; not comparable with exact Latin corpus",False,loc)
 status("Official language selected, verified and typed offline",True,loc)
 rows=[]
 for i,(prefix,raw,expected,required) in enumerate(corpus["corrections"],1):
  for attempt in range(2):
   g=start(prefix,False);m=mFor(g);enter(raw,m);time.sleep(.5);before=file("field")
   if before==prefix+raw:break
  enter(" ",m);time.sleep(.55);after=file("field")
  row={"case":i,"prefix":prefix,"raw":raw,"target":expected,"required":required,"before":before,"actual":after,"raw_exact":before==prefix+raw,"match":after==prefix+expected+" "}
  rows.append(row);save_result("locale-corrections.json",rows);print("LOCALE CORRECTION",json.dumps(row,ensure_ascii=False),flush=True)
 valid=[r for r in rows if r["raw_exact"]]
 req=[r for r in valid if r["required"]]
 prot=[r for r in valid if r["raw"]==r["target"]]
 summary={"locale":target,"active_subtype":loc,"valid":len(valid),"total":len(rows),"exact":sum(r["match"] for r in valid),"required_valid":len(req),"required_exact":sum(r["match"] for r in req),"protected_valid":len(prot),"protected_exact":sum(r["match"] for r in prot)}
 save_result("locale-summary.json",summary);print("GBENCH LOCALE SUMMARY",json.dumps(summary,ensure_ascii=False),flush=True)
try:probe()
except Exception as e:
 shot("locale-blocked")
 status("Locale setup/harness blocker: "+repr(e),False)
