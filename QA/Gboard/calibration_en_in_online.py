# Separate official first-party locale profile. No account, no network, no APK source.
exec(open("QA/Gboard/holdout.py").read().split("g=start('',False);shot('keyboard-correction')")[0].replace("--ez literal ", "--ez normalEditor true --ez literal "))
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
 return "hinglish" in x or "hindi (latin)" in x or "hindi (india)" in x or x.strip()=="hindi" or "हिन्दी" in x
def status(reason,ok=False,locale=None):
 row={"target":target,"verified":ok,"reason":reason,"active_subtype":locale,"network":"Enabled on isolated fresh AVD; synthetic controls only, no login","gboard_package":pkg}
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
 if not click(n):return status("Requested official language not visible in language list")
 root=tree("layout")
 if target=="hi-Latn":
  latin=node(root,lambda x:"hinglish" in x or "latin" in x or x=="abc" or "abc (qwerty)" in x)
  if latin is None:return status("Hindi present, but no verified Latin/Hinglish layout in offline UI")
  click(latin);root=tree("latin-layout")
 else:
  q=node(root,lambda x:x=="qwerty")
  if q is not None and node(root,lambda x:x=="done") is None:click(q);root=tree("india-qwerty")
 done=node(root,lambda x:x=="done" or x=="add")
 if done is not None:click(done)
 time.sleep(1);root=tree("after-add")
 labels=[(n.get('text','')+' '+n.get('content-desc','')).strip() for n in root.iter('node')]
 if any("sign in" in x.lower() or "network error" in x.lower() or "download failed" in x.lower() for x in labels):return status("Locale pack could not be added without account/authentication")
 # New diagnostic: English India is the sole installed keyboard language.
 # #40 kept English US alongside India, which may lower auto-commit confidence.
 # Use only verified stock language-settings controls; no target training.
 assert click(node(root,lambda x:x=="edit")), "Language edit UI unavailable"
 edited=tree("edit-languages")
 us=node(edited,lambda x:x=="english (us)" or x=="english (us), qwerty")
 assert us is not None,"English US language row was not verified"
 assert click(us),"Could not select English US separately"
 marked=tree("only-us-selected")
 # The edit UI should provide a Remove/Delete control after selection.
 remove=node(marked,lambda x:x in ("delete","remove","delete language","remove language","delete selected languages"))
 assert remove is not None,"Verified remove control unavailable; no scoring"
 assert click(remove),"Could not remove English US from isolated fixture"
 root=tree("remove-us-result")
 if node(root,lambda x:x in ("remove","delete")) is not None and node(root,lambda x:"english (us)" in x) is not None:
  click(node(root,lambda x:x in ("remove","delete")));root=tree("remove-us-confirmed")
 assert node(root,lambda x:"english (india)" in x) is not None and node(root,lambda x:"english (us)" in x) is None,"Single en-IN language was not verified"
 g=start("",True);m=mFor(g);x,y=m[" "]
 g=start("",True);m=mFor(g);loc=file("locale");shot("locale-keyboard")
 print("ACTIVE SUBTYPE",loc,flush=True)
 lo=loc.lower()
 if target=="en-IN":ok="en_in" in lo or "en-in" in lo
 else:ok=("hi" in lo or "hinglish" in lo) and ("latn" in lo or "latin" in lo or "hinglish" in lo)
 if not ok:return status("Cannot verify active requested locale/subtype (do not score)",False,loc)
 enter(alphabet,m);time.sleep(.5);actual=file("field")
 if actual!=alphabet:return status("Locale layout QWERTY exact tap calibration failed",False,loc)

 status("Official language selected, verified QWERTY; network available",True,loc)
 return True

assert probe() is True,"Requested English India locale was not verified"
# The known-success #16 path used Android input tap, not direct MotionDriver.
# Keep control words separate from a future sealed matched corpus.
# Preserve the normal host EditorInfo flag and the privacy setup.
normal=open("QA/Gboard/extreme14_normal_words.py").read().split("# Actual positive auto-correction controls remain mandatory.")[0]
# The preamble would restart geometry/calibration and should not toggle locale.
# Execute only the settings/privacy block using the current validated mapping.
exec(normal[normal.index("def tree14"):])
ctrl=open("QA/Gboard/ensure_correction_on.py").read().split("rows=[]\nfor trial in range(2):")[0]
# Avoid rerunning holdout.py and causing language/reset changes.
exec(ctrl[ctrl.index("import base64,statistics"):])
assert after=="true"
# Give stock Gboard's newly selected language a single fixed network-enabled
# initialization interval (no training, no sign-in, no private input).
# Record package/subtype and actual network state, then use exact same controls.
shell("dumpsys connectivity > /sdcard/connectivity42.txt",False)
(D/"connectivity-at-language-init.txt").write_text(shell("cat /sdcard/connectivity42.txt",False))
g=start("",False);m=mFor(g)
time.sleep(120)
shot("after-online-language-initialization")
assert "en_in" in file("locale").lower() or "en-in" in file("locale").lower()

controls=[("mesage","message"),("setings","settings"),("corection","correction"),
 ("teh","the"),("recieve","receive"),("wierd","weird"),("definately","definitely"),
 ("tommorow","tomorrow"),("becuase","because"),("seperate","separate"),("adress","address"),
 ("beleive","believe"),("occured","occurred"),("acheive","achieve"),("freind","friend")]
rows=[]
for i,(raw,target_word) in enumerate(controls):
 g=start("",False);m=mFor(g)
 loc=file("locale").lower()
 assert "en_in" in loc or "en-in" in loc,loc
 assert not int(file("editor-options").strip(),16)&0x01000000
 enter(raw,m);time.sleep(.5)
 raw_before=file("field")
 shot(f"control-{i+1}-prespace")
 root=tree(f"control-{i+1}-suggestions")
 labels=[{"text":n.get("text"),"description":n.get("content-desc")} for n in root.iter("node") if n.get("package")==pkg and (n.get("text") or n.get("content-desc"))]
 enter(" ",m);time.sleep(.65);actual=file("field")
 row={"raw":raw,"target":target_word,"before":raw_before,"after":actual,"raw_exact":raw_before==raw,"match":actual==target_word+" ","visible_suggestions":labels,"locale":loc}
 rows.append(row);save_result("calibration-controls.json",rows);print("GBOARD CALIBRATION CONTROL",json.dumps(row),flush=True)
ok=all(r["raw_exact"] for r in rows) and all(r["match"] for r in rows[:3]) and sum(r["match"] for r in rows)>=12
summary={"locale":"en-IN","raw_exact":sum(r["raw_exact"] for r in rows),"positive":sum(r["match"] for r in rows),"original_three":sum(r["match"] for r in rows[:3]),"calibrated":ok,"note":"Calibration only; sole en-IN stock official locale selected while network available, fixed 120-second initialization, no account and synthetic controls. Exact input and space commit; no manual selection. No paired score."}
save_result("calibration-summary.json",summary);print("GBOARD CALIBRATION SUMMARY",json.dumps(summary),flush=True)
assert ok,"Prerequisite calibration gate failed; no matched corpus scored"
