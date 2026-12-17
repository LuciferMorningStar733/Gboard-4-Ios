import subprocess,json,sys
def sim(*args):
 return subprocess.check_output(['xcrun','simctl',*args],text=True)
data=json.loads(sim('list','-j'))
device=next(t for t in data['devicetypes'] if t['name']=='iPhone 14 Plus')
for rt in sorted(data['runtimes'],key=lambda t:tuple(map(int,t['version'].split('.'))),reverse=True):
 if rt['isAvailable'] and '.iOS-' in rt['identifier'] and int(rt['version'].split('.')[0]) in range(18,27):
  try:
   uid=sim('create','iPhone 14 Plus',device['identifier'],rt['identifier']).strip()
   print(rt['name'],file=sys.stderr)
   print(uid)
   break
  except subprocess.CalledProcessError: continue
else: raise RuntimeError('No compatible iPhone 14 Plus simulator runtime')
