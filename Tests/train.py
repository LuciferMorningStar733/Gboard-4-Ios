"""Run with OPENBLAS_NUM_THREADS=1 python3 Tests/train.py from repo root."""
import subprocess as sp, tempfile, pathlib
import numpy as np
from sklearn.neural_network import MLPClassifier
from sklearn.linear_model import LogisticRegression
with tempfile.TemporaryDirectory() as d:
    sp.run(['c++','-ICoreEngine','-std=c++17','-DSYNAPSE_TRAIN','-O3','CoreEngine/GlassBoardEngine.cpp','Tests/train_samples.cpp','-o',d+'/sim'],check=True)
    rows=sp.check_output([d+'/sim'],text=True).splitlines()
out=['#pragma once','// Frozen offline weights from Tests/train.py. Last row of each layer is the bias.','namespace synapse {']
def emit(name,a):
    a=np.where(abs(a)<1e-32,0.,a)
    out.append('inline constexpr float '+name+'[] = {'+', '.join(f'{x:.8e}f' for x in a.flatten())+'};')
for k in ['S','T']:
    data=np.array([line.split()[1:] for line in rows if line.startswith(k+' ')],dtype=float)
    x,y=data[:,1:],data[:,0]
    model=MLPClassifier((12,),random_state=12,max_iter=110,alpha=.35) if k=='S' else LogisticRegression(C=.6)
    split=int(.85*len(x))
    model.fit(x[:split],y[:split])
    p=model.predict_proba(x[split:])[:,1]
    print(k,len(y),'synthetic validation Brier',np.mean((p-y[split:])**2))
    if k=='S':
        for i,(w,b) in enumerate(zip(model.coefs_,model.intercepts_)):emit('swipe'+str(i),np.vstack([w,b]))
    else:emit('tap',np.r_[model.coef_[0],model.intercept_])
pathlib.Path('CoreEngine/SynapseWeights.hpp').write_text('\n'.join(out+['}'])+'\n')
