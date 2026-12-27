"""Independent reference test for the precomputed Swift cold motor lookup."""
from pathlib import Path
import math
import random
import re
import string

root=Path(__file__).resolve().parents[1]
source=(root/"Shared/ColdRankedLiterals.swift").read_text()
words=set((root/"Tests/cold_words.txt").read_text().split())
ranked=set(re.findall(r'"([a-z]+)"',source.split("static let sourceWords")[0]))
table=dict(re.findall(r'"([a-z]+)": "([a-z]+)"',source))
geometry={c:(i+(0,.5,1.5)[j],j) for j,row in enumerate(('qwertyuiop','asdfghjkl','zxcvbnm')) for i,c in enumerate(row)}
def old(token):
    if not 3<=len(token)<=12 or token in words or token in ranked:return None
    swaps=[];matches=[]
    for word in words:
        if len(word)!=len(token):continue
        diff=[i for i,(a,b) in enumerate(zip(token,word)) if a!=b]
        if len(diff)==2 and diff[1]==diff[0]+1 and token[diff[0]]==word[diff[1]] and token[diff[1]]==word[diff[0]]:
            swaps.append(word);continue
        if len(diff)!=1:continue
        i=diff[0]
        if not 0<i<len(token)-1 or token[i] not in geometry or word[i] not in geometry:continue
        if math.dist(geometry[token[i]],geometry[word[i]])<1.16 and (len(token)>=5 or len(token)==3 and token[i] not in 'aeiou' and word[i] not in 'aeiou'):matches.append(word)
    result=swaps or matches
    return result[0] if len(result)==1 else None
test=set(words)|set(table)|ranked
for word in words:
    for i in range(len(word)):
        test.update(word[:i]+c+word[i+1:] for c in string.ascii_lowercase)
        if i+1<len(word):test.add(word[:i]+word[i+1]+word[i]+word[i+2:])
        test.add(word[:i]+word[i+1:])
        test.update(word[:i]+c+word[i:] for c in string.ascii_lowercase)
r=random.Random(43202712)
for _ in range(12000):test.add(''.join(r.choices(string.ascii_lowercase,k=r.randrange(3,13))))
test.update(('','a','ab','🙂','thé','TEH','123','a b','zzzzzzzzzzzzzz'))
for token in test:assert old(token)==table.get(token),(token,old(token),table.get(token))
print(f"Exact old/new motor lookup equivalence: {len(test)} independent inputs, {len(table)} entries")
