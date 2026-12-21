"""Reproducible synthetic motion test. Generate the same inputs for both engines.
python3 Tests/replay_motion.py > motion-swipe.tsv
Compile Tests/replay_beta.cpp with CoreEngine/GlassBoardEngine.cpp and run it on motion-swipe.tsv.
"""
import math
import random
from pathlib import Path
r=random.Random(623142)
centers={c:(.058+(j+[0,.5,1.5][i])*.0982,.409+i*.162)
         for i,row in enumerate(['qwertyuiop','asdfghjkl','zxcvbnm']) for j,c in enumerate(row)}
words=[line.split()[0] for line in Path('Shared/dialogue.tsv').read_text().splitlines() if not line.startswith('#')]
for word in r.sample(words,1600):
    # Vary contact speed with segment length, introduce correlated hand
    # drift, cut corners, and overshoot the last key in some gestures.
    pitch=r.uniform(.065,.19)
    dx,dy=r.gauss(0,.018),r.gauss(0,.024)
    pts=[]
    for c in word:
        x,y=centers[c]
        goal=(x+dx+r.gauss(0,.025),y+dy+r.gauss(0,.043))
        if pts:
            a,b=pts[-1]
            steps=max(1,round(math.hypot(goal[0]-a,(goal[1]-b)*.61)/pitch))
            for j in range(1,steps):
                pts.append((a+(goal[0]-a)*j/steps,b+(goal[1]-b)*j/steps))
        pts.append(goal)
    if len(pts)<3:continue
    for _ in range(r.randrange(3)):
        pts=pts[:1]+[tuple(.2*u+.6*v+.2*w for u,v,w in zip(a,b,c))
                     for a,b,c in zip(pts,pts[1:],pts[2:])]+pts[-1:]
    if r.random()<.35:
        pts.append(tuple(a+.28*(a-b) for a,b in zip(pts[-1],pts[-2])))
    print(word,'',max(70,len(pts)*9),';'.join('%.5f,%.5f'%p for p in pts),sep='\t')
