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
 assert len((folder/'lexicon_en_in.tsv').read_text().splitlines())>=75002
 assert len((folder/'dialogue.tsv').read_text().splitlines())>=22500
 assert (folder/"deletes.gbidx").stat().st_size>5000000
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
