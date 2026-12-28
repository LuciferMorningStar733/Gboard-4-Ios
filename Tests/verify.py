import hashlib
from pathlib import Path
import plistlib,subprocess
app=Path("Payload/GlassBoard.app")
ext=app/"PlugIns/GlassBoardKeyboard.appex"
for folder in [app,ext]:
 d=plistlib.loads((folder/'Info.plist').read_bytes())
 assert d['DTPlatformName']=='iphoneos'
 assert d['CFBundleDisplayName']=='Synapse'
 assert d['CFBundleIdentifier']==('com.local.synapse' if folder==app else 'com.local.synapse.keyboard')
 binary=str(folder/d['CFBundleExecutable'])
 subprocess.run(['xcrun','lipo',binary,'-verify_arch','arm64'],check=True)
 platform=subprocess.check_output(['xcrun','vtool','-show-build',binary],text=True)
 assert any(line.upper().split()==['PLATFORM','IOS'] for line in platform.splitlines()),platform
 assert (folder/'layout_spec.json').is_file()
 if folder==app:
  for asset in ["lexicon_en_in.tsv","dialogue.tsv","deletes.gbidx","swipe-model.bin","NOTICE.md","Swipe-MIT.txt","FUTO-SWIPE-DATA-LICENSE.txt","length-language.bin","Length-Model-NOTICE.md"]:
   assert not (folder/asset).exists(),asset
 else:
  assert len((folder/'lexicon_en_in.tsv').read_text().splitlines())>=75002
  assert len((folder/'dialogue.tsv').read_text().splitlines())>=22500
  assert (folder/"deletes.gbidx").stat().st_size>5000000
  assert hashlib.sha256((folder/"swipe-model.bin").read_bytes()).hexdigest()=="941272a7017229a73e07d1c0bd766757e739174db3a42fb622c26256b8c46110"
  assert hashlib.sha256((folder/"length-language.bin").read_bytes()).hexdigest()=="060eab8fb65567993c0d8ef7e39bc041f19113389441132952f370ddd27519fe"
  for note in ["NOTICE.md","Swipe-MIT.txt","FUTO-SWIPE-DATA-LICENSE.txt","Length-Model-NOTICE.md"]: assert (folder/note).is_file()
 if folder==app: parent=d['CFBundleIdentifier']
 else:
  assert d['CFBundleIdentifier'].startswith(parent+'.')
  info=d['NSExtension']
  assert info['NSExtensionPointIdentifier']=='com.apple.keyboard-service'
  assert info['NSExtensionPrincipalClass']=='GlassBoardKeyboard.KeyboardViewController'
  assert info['NSExtensionAttributes']['RequestsOpenAccess']
 print(binary,d['CFBundleIdentifier'],'arm64 iPhoneOS verified')

primary=plistlib.loads((app/'Info.plist').read_bytes())['CFBundleIcons']['CFBundlePrimaryIcon']
assert primary['CFBundleIconName']=='AppIcon',primary
assert (app/'Assets.car').is_file()
assert any(list(app.glob(name+'*.png')) for name in primary['CFBundleIconFiles']),primary
print('Primary app icon verified',primary)
