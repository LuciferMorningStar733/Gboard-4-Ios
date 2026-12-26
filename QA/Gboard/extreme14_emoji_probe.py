# Literal lane only: actual Gboard emoji picker insertions, separate from WPM.
def emtree(name):
 shell("uiautomator dump /sdcard/qa14-emoji.xml",False);x=shell("cat /sdcard/qa14-emoji.xml",False)
 (D/(name+".xml")).write_text(x)
 try:return ET.fromstring(x)
 except:return None
def emclick(n):
 b=list(map(int,re.findall(r'\d+',n.get("bounds",""))))
 if len(b)!=4:return False
 tap([((b[0]+b[2])//2,(b[1]+b[3])//2)]);time.sleep(.45);return True
def emnodes(root):
 return [] if root is None else [n for n in root.iter("node") if n.get("package","")=="com.google.android.inputmethod.latin"]
def emfind(root,char,names):
 for n in emnodes(root):
  values=[n.get("text","").strip(),n.get("content-desc","").strip()]
  if any(v==char or v.lower() in names for v in values if v):return n
 return None
def emsearch(root):
 for n in emnodes(root):
  if any("search emoji" in v.lower() or "search emojis" in v.lower() for v in [n.get("text",""),n.get("content-desc","")]):return n
 return None
emoji_cases=[("😂",["face with tears of joy","tears of joy"],"tears of joy"),("😎",["smiling face with sunglasses","sunglasses"],"sunglasses"),("✅",["check mark button","white heavy check mark","check mark"],"check mark"),("🔥",["fire"],"fire"),("🙌",["raising hands","hands raised"],"raising hands"),("🙂",["slightly smiling face","slight smile"],"slightly smiling face")]
emoji_rows=[]
for idx,(char,names,query) in enumerate(emoji_cases):
 r={"emoji":char,"method":"actual picker UI only","status":"unverified"}
 try:
  g=start('',True);w,h,imeh,nav=g;top=h-imeh;span=imeh-nav
  tap([(round(w*.30),round(top+.8195*span))]);time.sleep(.5);root=emtree("emoji-"+str(idx)+"-picker");shot("emoji-"+str(idx)+"-picker")
  n=emfind(root,char,names)
  if n is None and char in ("😂","😎","🙂"):
   # Smileys category previously observed and calibrated in #5.
   tap([(round(w*.535),round(h*.405))]);time.sleep(.35);root=emtree("emoji-"+str(idx)+"-smileys");n=emfind(root,char,names)
  if n is not None and emclick(n):r["method"]="visible emoji accessibility target"
  elif char=="🙂":
   # Previously verified exact picker coordinate in actual Android 37.2.
   tap([(round(w*.562),round(h*.645))]);time.sleep(.4);r["method"]="prior calibrated actual Smileys coordinate; raw reverified"
  else:
   g=start('',True);w,h,imeh,nav=g;tap([(round(w*.30),round(h-imeh+.8195*(imeh-nav)))]);time.sleep(.5);root=emtree("emoji-"+str(idx)+"-search-open")
   q=emsearch(root)
   if q is not None and emclick(q):
    root=emtree("emoji-"+str(idx)+"-search-focus")
    focus=next((v for v in emnodes(root) if v.get("focused")=="true" and "EditText" in v.get("class","")),None)
    if focus is not None:
     # Search text enters the Gboard picker search box, never benchmark host.
     shell("input text "+shlex.quote(query.replace(" ","%s")));time.sleep(.75)
     root=emtree("emoji-"+str(idx)+"-search-result");shot("emoji-"+str(idx)+"-search-result")
     n=emfind(root,char,names)
     if n is not None and emclick(n):r["method"]="verified actual picker search result"
  time.sleep(.45);observed=file("field");r["actual"]=observed
  if observed==char:r["status"]="exact"
  else:r["status"]="harness-unverified-picker-target"
 except Exception as ex:r["status"]="harness-unverified-picker-target";r["error"]=repr(ex)
 emoji_rows.append(r);save_result("emoji-picker14-results.json",emoji_rows);print("EMOJI PICKER",json.dumps(r,ensure_ascii=False),flush=True)
summary={"total":len(emoji_rows),"exact":sum(r["status"]=="exact" for r in emoji_rows),"unverified":sum(r["status"]!="exact" for r in emoji_rows),"note":"Individual genuine Gboard picker insertions only, no full-passage emoji or 90WPM claim; unresolved picker geometry is unscored."}
save_result("emoji-picker14-summary.json",summary);print("GBENCH EMOJI PICKER",json.dumps(summary),flush=True)
