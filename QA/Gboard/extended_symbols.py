exec(open("QA/Gboard/holdout.py").read().split("g=start('',False);shot('keyboard-correction')")[0])
g=start('',True);m=mFor(g);w,h,imeh,nav=g
def sy(x,row):return (round(w*x),round(h-imeh+calibrated[row]*(imeh-nav)))
probes=[('plus',1,sy(.65,1)),('period-symbol1',1,sy(.82,3)),('comma-symbol1',1,sy(.20,3)),('bullet-symbol2',2,sy(.35,0)),('greater-symbol2',2,sy(.82,3)),('semicolon',1,sy(.60,2))]
spec=';'.join('%s,%d,%d,%d'%(name,page,pos[0],pos[1]) for name,page,pos in probes)
cmd="am instrument -w -e modeX %d -e modeY %d -e toggleY %d -e probes %s qa.gboard/.PopupProbe"%(m['SYMBOL'][0],m['SYMBOL'][1],sy(.075,2)[1],shlex.quote(spec))
out=shell(cmd,False);print("EXTRA POPUPS",out,flush=True);(D/'extra-popups.txt').write_text(out)
for name,page,pos in probes:
 try:(D/('popup-'+name+'.png')).write_bytes(s.check_output(['adb','exec-out','run-as','qa.gboard','cat','files/popup-'+name+'.png']))
 except Exception as e:print("POPUP UNAVAILABLE",name,repr(e),flush=True)
# Emoji picker: use only actual visible UI, type search query in settings/search not synthetic host field.
def tree(name):
 shell('uiautomator dump /sdcard/emoji-dump.xml',False)
 x=shell('cat /sdcard/emoji-dump.xml',False);(D/(name+'.xml')).write_text(x)
 r=ET.fromstring(x);print("EMOJI SCREEN",name,[n.get('text') or n.get('content-desc') for n in r.iter('node') if n.get('text') or n.get('content-desc')],flush=True);return r
def find(root,pred):
 return next((n for n in root.iter('node') if pred((n.get('text','')+' '+n.get('content-desc','')).strip().lower())),None)
def click(n):
 if n is None:return False
 b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
 if len(b)!=4:return False
 tap([((b[0]+b[2])//2,(b[1]+b[3])//2)]);time.sleep(.6);return True
g=start('',True);m=mFor(g)
tap([sy(.30,3)]);time.sleep(.75);shot('emoji-panel')
try:
 r=tree('emoji-panel')
 n=find(r,lambda x:'slightly smiling face' in x or x=='🙂')
 if n is None:
  search=find(r,lambda x:'search emoji' in x)
  if click(search):
   shell("input text slightly%ssmiling%sface");time.sleep(.7);shot('emoji-search');r=tree('emoji-search')
   n=find(r,lambda x:'slightly smiling face' in x or x=='🙂')
 if n is not None:
  click(n);time.sleep(.5);shot('emoji-after');actual=file('field')
  row={"picker_entry_verified":True,"actual_host_text":actual,"inserted_exact":actual=="🙂"}
 else:row={"picker_entry_verified":False,"reason":"Emoji grid/search not accessible via current UI tree; screenshots preserved"}
except Exception as e:row={"picker_entry_verified":False,"reason":repr(e)}
save_result("emoji-result.json",row);print("GBENCH EMOJI",json.dumps(row,ensure_ascii=False),flush=True)
