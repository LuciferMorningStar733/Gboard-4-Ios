# Separate synthetic learning probe. No user account, no credentials. Local learning
# is ENABLED only here; cold accuracy runs always use no-personalized-learning.
import os, pathlib
source=open("QA/Gboard/holdout.py").read().split("# Corrections in original order")[0]
source=source.replace(' --ez literal ',' --ez learn true --ez literal ')
words=[("quorvix","quorvux"),("malnora","malmora")]
def setup(name):
 os.environ["GBENCH_OUT"]="qa-gboard/"+name
 exec(source,globals())
def attempt(prefix,raw):
 g=start(prefix,False);m=mFor(g)
 enter(raw,m);time.sleep(.5);before=file('field')
 enter(' ',m);time.sleep(.6);after=file('field')
 return {"prefix":prefix,"raw":raw,"before":before,"after":after,"raw_exact":before==prefix+raw}
setup("cold-learning-control")
cold=[]
for target,typo in words:
 row=attempt("project ",typo);row["target"]=target;cold.append(row)
 print("LEARN COLD",json.dumps(row),flush=True)
save_result("cold.json",cold)
# Explicit reset before learning trials: prevents test input in control from seeding dictionary.
setup("trained")
trained=[]
for target,typo in words:
 for i in range(3):
  prefix="project "
  g=start(prefix,False);m=mFor(g)
  enter(target,m);time.sleep(.6);before=file('field')
  shot("accept-"+target+"-"+str(i)+"-before")
  # Touch first visible word position in Gboard's top suggestion strip.
  w,h,imeh,nav=g
  tap([(round(w/6),round(h-imeh+.065*(imeh-nav)))]);time.sleep(.55)
  after=file('field')
  if after==prefix+target:enter(' ',m);time.sleep(.4);after=file('field')
  if after!=prefix+target+" ":
   # Retry via actual space-delimiter commit. This records accepted only if exact.
   row=attempt(prefix,target);after=row["after"];route="space-commit"
  else:route="explicit-first-suggestion"
  good=after==prefix+target+" "
  row={"target":target,"repetition":i+1,"route":route,"before":before,"after":after,"accepted":good}
  trained.append(row);print("LEARN TRAIN",json.dumps(row),flush=True)
  shot("accept-"+target+"-"+str(i)+"-after")
  save_result("training.json",trained)
time.sleep(5)
post=[]
for target,typo in words:
 row=attempt("project ",typo);row["target"]=target;post.append(row)
 print("LEARN POST",json.dumps(row),flush=True)
 g=start("project ",False);m=mFor(g);enter(target[:4],m);time.sleep(.8)
 shot("suggestions-"+target)
save_result("post-training.json",post)
g=start('',False);m=mFor(g);enter("recieve ",m);time.sleep(.6);before=file('field')
tap([m["BACK"]]);time.sleep(.6);after=file('field');shot("undo")
save_result("undo.json",{"before_backspace":before,"after_backspace":after})
print("LEARN UNDO",repr(before),repr(after),flush=True)
print("LEARN NOTE: Unknown-word acceptance and later corrections are separate; absence of improvement does not prove no adaptation. No persistent dictionary claims without process-restart evidence.",flush=True)
