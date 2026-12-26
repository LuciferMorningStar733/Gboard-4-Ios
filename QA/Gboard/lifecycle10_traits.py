exec(open("QA/Gboard/ensure_correction_on.py").read())
cases=json.load(open("QA/Gboard/lifecycle-holdout10.json"))["fields"]
def start_trait(trait):
 for attempt in range(3):
  shell('run-as qa.gboard rm -f files/geometry files/field-trait',False)
  shell("am start -S -W -n qa.gboard/.Main --ez literal false --es trait "+shlex.quote(trait)+" --es prefix ''")
  for i in range(45):
   time.sleep(.2)
   try:
    g=list(map(int,file('geometry').split()));ft=file('field-trait')
    if len(g)==4 and g[2]>150 and ft.startswith(trait+" "):time.sleep(.5);return g,ft
   except:pass
  shell('ime enable '+ime,False);shell('ime set '+ime,False)
 raise RuntimeError("Trait IME geometry unavailable "+trait)
def xy(g,x,y):
 w,h,imeh,nav=g;return round(w*x),round(h-imeh+(imeh-nav)*y)
def rawfield():return file('field')
def alpha(g):
 out={}
 for j,letters in enumerate(["qwertyuiop","asdfghjkl","zxcvbnm"]):
  for i,ch in enumerate(letters):out[ch]=xy(g,[.054,.103,.202][j]+i*.0991,[.2454,.4364,.6279][j])
 out.update({" ":xy(g,.55,.8195),"SHIFT":xy(g,.078,.6279),"SYMBOL":xy(g,.078,.8195)})
 return out
def symbol_candidates(g,ch):
 out=[]
 if ch==".":out.extend([(0,xy(g,.797,.8195)),(0,xy(g,.85,.8195)),(0,xy(g,.70,.8195))])
 if ch=="@":out.extend([(0,xy(g,.20,.8195)),(0,xy(g,.28,.8195)),(0,xy(g,.70,.8195))])
 if ch=="/":out.extend([(0,xy(g,.20,.8195)),(0,xy(g,.28,.8195)),(0,xy(g,.70,.8195))])
 grids={1:["1234567890","@#$_&-+()/","*\"':;!?"],2:["~`|•√π÷×§∆","£¢€¥^°={}\\","%©®™✓[]"]}
 for page,rs in grids.items():
  for row,chars in enumerate(rs):
   if ch in chars:out.append((page,xy(g,(.202 if row==2 else .054)+chars.index(ch)*.0991,[.2454,.4364,.6279][row])))
 if ch==".":out.append((1,xy(g,.797,.8195)))
 return out
def setpage(g,page):
 if page:tap([xy(g,.078,.8195)]);time.sleep(.35)
 if page==2:tap([xy(g,.078,.6279)]);time.sleep(.35)
def calibrate_symbol(trait,ch):
 for page,pos0 in symbol_candidates(g,ch):
  h,ft=start_trait(trait)
  # Candidate coordinates are same verified visible layout size; scale if different.
  pos=next((p for pg,p in symbol_candidates(h,ch) if pg==page and p==pos0),pos0)
  setpage(h,page);tap([pos]);time.sleep(.35);v=rawfield()
  if v==ch:
   tap([xy(h,.054,.2454)]);time.sleep(.35);after=rawfield()
   post={"q":0,"1":1,"~":2}.get(after[-1:]) if after.startswith(ch) and len(after)==2 else None
   if post is not None:return (page,pos,post)
 return None
def probe_numeric(trait,wanted):
 result={}
 for x in [.125,.375,.625,.875,.167,.5,.833]:
  for y in [.2454,.4364,.6279,.8195,.20,.40,.60,.80]:
   h,_=start_trait(trait);p=xy(h,x,y);tap([p]);time.sleep(.25);v=rawfield()
   if len(v)==1 and v in wanted:result.setdefault(v,p)
   if wanted.issubset(result):return result
 return result
rows=[]
for c in cases:
 trait=c["trait"];raw=c["raw"];expected=c["expected"];r={"id":c["id"],"trait":trait,"raw":raw,"expected":expected}
 try:
  g,ft=start_trait(trait);r["editor_input_type"]=ft;shot("trait-"+trait)
  (D/("trait-"+trait+"-ime.txt")).write_text(shell('dumpsys input_method | grep -E "inputType=|mCurrentSubtype|mCurrentMethodId|mSelectedMethodId"',False))
  if trait=="decimal":
   mp=probe_numeric(trait,set(raw));r["numeric_probe"]=mp
   if any(ch not in mp for ch in raw):raise RuntimeError("Numeric key layout not verified")
   g,_=start_trait(trait);tap([mp[ch] for ch in raw]);time.sleep(.6)
  elif trait.startswith("ordinary"):
   m=alpha(g);tap([m[ch] for ch in raw]);time.sleep(.6)
  else:
   syms={}
   for ch in sorted(set(raw)-set(alphabet)-set(alphabet.upper())):
    syms[ch]=calibrate_symbol(trait,ch)
   r["symbol_probe"]=syms
   if any(v is None for v in syms.values()):raise RuntimeError("One or more trait symbol keys not positively calibrated")
   g,_=start_trait(trait);m=alpha(g);page=0
   for ch in raw:
    if ch.lower() in alphabet:
     if page:tap([m["SYMBOL"]]);time.sleep(.35);page=0
     if ch.isupper():tap([m["SHIFT"]]);time.sleep(.25)
     tap([m[ch.lower()]])
    else:
     desired,pos,post=syms[ch]
     if page!=desired:
      if page:tap([m["SYMBOL"]]);time.sleep(.35);page=0
      if desired:setpage(g,desired);page=desired
     tap([pos]);time.sleep(.25);page=post
   time.sleep(.6)
  actual=rawfield();r.update({"status":"tested","actual":actual,"exact":actual==expected});shot("trait-result-"+c["id"])
 except Exception as e:
  r.update({"status":"harness-invalid","error":repr(e)});shot("trait-blocked-"+c["id"])
 rows.append(r);save_result("field-traits.json",rows);print("TRAIT CASE",json.dumps(r,ensure_ascii=False),flush=True)
valid=[r for r in rows if r["status"]=="tested"]
summary={"mode":"real Android EditorInfo trait fields, fresh fixture per case, not same OS lifecycle as iOS","control":setting_control,"tested":len(valid),"total":len(rows),"exact":sum(r["exact"] for r in valid),"invalid":len(rows)-len(valid),"note":"All typing via actual Gboard touches. Synthetic secure input only. Trait switches are fresh host launches, not equivalent to iOS extension lifecycle. Coordinate calibration failures excluded."}
save_result("field-summary.json",summary);print("GBENCH FIELD SUMMARY",json.dumps(summary),flush=True)
