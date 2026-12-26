import json,plistlib,pathlib,hashlib
root=pathlib.Path('.')
layout=json.loads((root/'Shared/layout_spec.json').read_text())
assert hashlib.sha256((root/'Shared/lexicon_en_in.tsv').read_bytes()).hexdigest()=='4c6b5160605fd79c88c299e39d54562c94174db6e66186b438d67edb46b6119e'
for name,page in layout['pages'].items():
 keys=page['keys']
 assert len(set(k['id'] for k in keys))==len(keys)
 for k in keys:
  assert k['y']>=layout['toolbarHeightRatio'] and k['x']>=0 and k['x']+k['w']<=1 and k['y']+k['h']<=1
  for b in keys:
   if b==k:continue
   assert min(k['x']+k['w'],b['x']+b['w'])-max(k['x'],b['x'])<1e-6 or min(k['y']+k['h'],b['y']+b['h'])-max(k['y'],b['y'])<1e-6
 print(name,len(keys),'unique IDs, all within bounds and no overlap')
s=layout['pages']['symbols']['keys']
assert s[12]['label']=='₹' and s[27]['label']=='?' and s[28]['id']=='backspace'
assert layout['pages']['numpad']['keys'][11]['id']=='space'
# Stable legacy IDs keep saved key arrangements compatible, even when a
# default symbol label has moved to make frequently used percent accessible.
assert next(k for k in s if k['id']=='symbol__')['label']=='%'
assert next(k for k in layout['pages']['symbols2']['keys'] if k['id']=='symbol_Δ')['label']=='_'
assert any(k['label']=='%' for k in layout['pages']['numpad']['keys'])

ext=plistlib.loads((root/'GlassBoardKeyboard/Info.plist').read_bytes())['NSExtension']
assert ext['NSExtensionPointIdentifier']=='com.apple.keyboard-service' and ext['NSExtensionAttributes']['RequestsOpenAccess']
print('Symbol slots, pad space, source plist, attached dictionary SHA-256 passed')
