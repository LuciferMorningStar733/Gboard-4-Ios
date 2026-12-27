from pathlib import Path
import csv,numpy as np,sys,math,collections,pickle
from sklearn.tree import DecisionTreeClassifier
from sklearn.ensemble import GradientBoostingClassifier,RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.preprocessing import StandardScaler
from sklearn.pipeline import make_pipeline
root=Path(__file__).resolve().parent

def load(name):
 r=list(csv.reader((root/name).open(),delimiter='\t'));return r,np.array([list(map(float,v[5:])) for v in r]),np.array([int(v[3]==v[4]) for v in r]),np.array([v[0]=='lowercase-oov' for v in r])
fit,X,Y,O=load('features_fit.tsv');old,A,B,_=load('features_synapse_motor45_dev.tsv');tsi,T,U,_=load('features_synapse_tsi_dev.tsv')
# Old synthetic and real-derived dev are independent from new sealed bucket.
X=np.vstack([X,A,T]);Y=np.concatenate([Y,B,U]);weights=np.concatenate([np.where(O,3.,1.),np.ones(len(B)),np.full(len(U),3.)])
val,V,L,Q=load('features_validate.tsv')
models=[]
for depth in [3,4,5,6,7]:models.append(('tree'+str(depth),DecisionTreeClassifier(max_depth=depth,min_samples_leaf=18,random_state=46)))
for depth in [2,3]:
 for n in [25,50,75]:models.append((f'boost{depth}_{n}',GradientBoostingClassifier(n_estimators=n,max_depth=depth,min_samples_leaf=15,learning_rate=.1,random_state=46)))
# No lexical identifiers or target strings in input; all 15 numeric features.
all_choices=[]
for name,model in models:
 model.fit(X,Y,sample_weight=weights);p=model.predict_proba(V)[:,1]
 for threshold in np.unique(p):
  mask=p>=threshold;ok=int(np.sum(mask& (L==1)));wrong=int(np.sum(mask&(L==0)));oov=int(np.sum(mask&Q));
  if ok>=20 and wrong<=max(0,int(ok*.01)) and oov==0:
   all_choices.append((ok,wrong,name,float(threshold),model));
 opts=[g for g in all_choices if g[2]==name]
 if opts:
  top=max(opts,key=lambda x:(x[0],-x[1]));print(name,'best',top[:4])
 else:print(name,'none')
if not all_choices:sys.exit('No general model qualifies')
# Prefer zero wrong if nearly same coverage; maximize validated correct first under fixed constraint.
opt=max(all_choices,key=lambda x:(x[0],-x[1],-len(x[2])));ok,wrong,name,threshold,model=opt
print('chosen',opt[:4]);print('train count',len(X),'validate count',len(V));mask=model.predict_proba(V)[:,1]>=threshold
for k in sorted(set(v[0].split('|')[0] for v in val)):
 m=np.array([v[0].split('|')[0]==k for v in val])&mask;print(k,'accepted',m.sum(),'correct',np.sum(m&(L==1)))
# Freeze model and exact floating threshold BEFORE any sealed extraction. Only export C++ trees and numeric features, no words.
with (root/'chosen.pkl').open('wb') as f:pickle.dump((name,threshold,model),f)
if name.startswith('tree'):
 tr=model.tree_;lines=[]
 def walk(i):
  if tr.feature[i]<0:
   prob=tr.value[i,0,1]/sum(tr.value[i,0]);return 'true' if prob>=threshold else 'false'
  return f'(f[{tr.feature[i]}]<={tr.threshold[i]:.17g}?{walk(tr.children_left[i])}:{walk(tr.children_right[i])})'
 code='inline bool approve(const float* f){return '+walk(0)+';}\n'
else:
 prior=model.init_.class_prior_[1];base=math.log(prior/(1-prior));cut=math.log(threshold/(1-threshold));code=f'inline bool approve(const float* f){{double logit={base:.17g};\n'
 for est in model.estimators_[:,0]:
  tr=est.tree_
  def walk(i):
   if tr.feature[i]<0:return f'{float(tr.value[i,0,0])*model.learning_rate:.17g}'
   return f'(f[{tr.feature[i]}]<={tr.threshold[i]:.17g}?{walk(tr.children_left[i])}:{walk(tr.children_right[i])})'
  code+='logit+='+walk(0)+';\n'
 code+=f'return logit>={cut:.17g};}}\n'
(root/'MotorConfidence.hpp').write_text('#pragma once\n// Numeric abstention classifier trained on synthetic/real development-only motor geometry.\n// No word strings, typo list or additions. See QA generator and frozen test report.\nnamespace motor_confidence {\n'+code+'}\n')
