# Distinct normal-editor stock Gboard lane, synthetic-only, fresh offline AVD.
normal_preamble=open("QA/Gboard/holdout.py").read().split("# Corrections in original order")[0].replace("--ez literal ","--ez normalEditor true --ez literal ")
exec(normal_preamble)
def tree14(name):
 shell('uiautomator dump /sdcard/mmk-qa14-settings.xml',False)
 x=shell('cat /sdcard/mmk-qa14-settings.xml',False);(D/(name+".xml")).write_text(x);return ET.fromstring(x)
def click14(n):
 b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
 if len(b)!=4:return False
 tap([((b[0]+b[2])//2,(b[1]+b[3])//2)]);time.sleep(.75);return True
def sw14(root,label):
 nodes=list(root.iter("node"));parents={c:p for p in nodes for c in p if c.tag=="node"}
 n=next((x for x in nodes if x.get("text","").strip()==label),None)
 while n is not None:
  sw=[v for v in n.iter("node") if v.get("checkable")=="true" and v.get("checked") in ("true","false")]
  if len(sw)==1:return sw[0]
  n=parents.get(n)
 return None
g=start('',False);m=mFor(g);w,h,imeh,nav=g
editor=file("editor-options").strip();assert (int(editor,16)&0x01000000)==0,"Normal EditorInfo flag was not actually removed"
print("NORMAL EDITOR OPTIONS",editor,flush=True)
privacy={"visible":False,"actual_switches":[],"verified_off":False}
try:
 tap([(round(w*.65),round(h-imeh+.065*(imeh-nav)))]);time.sleep(1.2)
 root=tree14("normal-settings-home")
 entries=[n for n in root.iter("node") if n.get("text","").strip().lower() in ("privacy","privacy & security","privacy and security")]
 print("NORMAL SETTINGS LABELS",[n.get("text","") for n in root.iter("node") if n.get("text")],flush=True)
 if entries and click14(entries[0]):
  root=tree14("normal-privacy-settings");privacy["visible"]=True
  labels=list(dict.fromkeys(n.get("text","").strip() for n in root.iter("node") if n.get("text") and ("personali" in n.get("text","").lower() or "learn from" in n.get("text","").lower()) and not any(x in n.get("text","").lower() for x in ("delete","download","policy"))))
  for label in labels:
   sw=sw14(root,label)
   if sw is None:continue
   before=sw.get("checked");after=before
   if before=="true":
    click14(sw);root=tree14("normal-privacy-after");new=sw14(root,label);after=new.get("checked") if new is not None else None
   privacy["actual_switches"].append({"label":label,"before":before,"after":after})
 privacy["verified_off"]=bool(privacy["actual_switches"]) and all(x["after"]=="false" for x in privacy["actual_switches"])
except Exception as e:privacy["inspection_error"]=repr(e)
save_result("normal-editor-control.json",{"editor_options":editor,"privacy":privacy,"fresh_no_prior_app_data":True,"offline_no_login":os.environ.get("GBENCH_KEEP_RADIOS")!="1","connected_synthetic_no_login":os.environ.get("GBENCH_KEEP_RADIOS")=="1"})
print("NORMAL PERSONALISATION",json.dumps(privacy),flush=True)
if privacy["actual_switches"]:assert privacy["verified_off"],"Visible personalization could not be confirmed OFF"
# Actual positive auto-correction controls remain mandatory. No warmed selection lottery.
ctrl=open("QA/Gboard/ensure_correction_on.py").read()
exec("import base64,statistics"+ctrl.split("import base64,statistics",1)[1])
editor=file("editor-options").strip();assert (int(editor,16)&0x01000000)==0
setting_control+="; normal EditorInfo no-incognito flag="+editor+", personalization-off verified="+str(privacy["verified_off"])+", fresh connected synthetic-only no credentials"
# Source includes real centered raw verification for every word and symbol.
body=open("QA/Gboard/hard11_words.py").read().split("\n",1)[1].replace("GBENCH HARD11","GBENCH EXTREME14")
exec(body)
