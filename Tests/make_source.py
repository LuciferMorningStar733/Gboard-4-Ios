"""Generate a private SideStore source directory, without uploading anything."""
import argparse, datetime, hashlib, json, pathlib, plistlib, shutil, urllib.parse, zipfile

def build(ipa, base, folder, public=False):
    url = urllib.parse.urlsplit(base)
    if url.scheme != "https" or not url.hostname or url.username or url.query or url.fragment:
        raise ValueError("Choose a stable HTTPS directory without credentials or query strings")
    base = base.rstrip("/") + "/"
    with zipfile.ZipFile(ipa) as archive:
        root = "Payload/GlassBoard.app/"
        app = plistlib.loads(archive.read(root + "Info.plist"))
        keyboard = plistlib.loads(archive.read(root + "PlugIns/GlassBoardKeyboard.appex/Info.plist"))
        version = app["CFBundleShortVersionString"]
        if (app["DTPlatformName"] != "iphoneos" or keyboard["DTPlatformName"] != "iphoneos"
            or keyboard["CFBundleShortVersionString"] != version
            or keyboard["NSExtension"]["NSExtensionPointIdentifier"] != "com.apple.keyboard-service"
            or not all(x.isdigit() for x in version.split("."))):
            raise ValueError("Expected a GlassBoard device package with matching keyboard")
    permissions = {k:v for info in (app,keyboard) for k,v in info.items() if k.endswith("UsageDescription")}
    digest = hashlib.sha256(ipa.read_bytes()).hexdigest()
    name = f"GlassBoard-{version}-{digest[:12]}.ipa"
    release = dict(version=version, date=datetime.datetime.now(datetime.timezone.utc).date().isoformat(),
                   downloadURL=base+name, size=ipa.stat().st_size, sha256=digest, minOSVersion=app["MinimumOSVersion"])
    entry = dict(name="GlassBoard", bundleIdentifier=app["CFBundleIdentifier"], developerName="GlassBoard",
                 localizedDescription="Private build with offline typing and a keyboard extension.",
                 iconURL=base+"Redline.png", versions=[release], appPermissions=dict(entitlements=[],privacy=permissions))
    feed = dict(name="GlassBoard Private",identifier="com.local.glassboard.private",apps=[entry],news=[])
    if public:
        if app["CFBundleIdentifier"]!="com.local.glassboard" or keyboard["CFBundleIdentifier"]!="com.local.glassboard.keyboard":
            raise ValueError("Unexpected bundle identifiers")
        feed.update(name="GlassBoard Redline", identifier="com.local.glassboard.redline",iconURL=entry["iconURL"])
        entry.update(localizedDescription="Native keyboard with offline swipe typing, Indian English, custom layouts and optional Gemini tools.",tintColor="DE3347")
    folder.mkdir(exist_ok=True,parents=True)
    shutil.copyfile(ipa,folder/name)
    icon=pathlib.Path(__file__).resolve().parents[1]/"GlassBoardApp/Assets.xcassets/AppIcon.appiconset/Redline.png"
    shutil.copyfile(icon,folder/"Redline.png")
    tmp=folder/"source.json.tmp"
    tmp.write_text(json.dumps(feed,indent=2),encoding="utf-8")
    tmp.replace(folder/"source.json")

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ipa",type=pathlib.Path)
    parser.add_argument("base")
    parser.add_argument("folder",type=pathlib.Path)
    parser.add_argument("--public",action="store_true")
    build(**vars(parser.parse_args()))
