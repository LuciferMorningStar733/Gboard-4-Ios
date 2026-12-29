#!/usr/bin/env bash
# Local draft: calibration-only job on a specifically authorised standard
# GitHub Actions public-repo x64 runner. Not a release or publication.
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && ${GITHUB_REPOSITORY:-} == LuciferMorningStar733/Gboard-4-Ios && ${GITHUB_REF:-} == refs/heads/development/2.0-synapse && ${RUNNER_OS:-} == Linux && ${RUNNER_ARCH:-} == X64 ]] || { echo "Not the isolated authorised project runner"; exit 2; }
[[ ${RUNNER_ENVIRONMENT:-} == github-hosted ]] || { echo "Not a GitHub-hosted runner";exit 2; }
[[ -c /dev/kvm && -r /dev/kvm && -w /dev/kvm ]] || { echo "KVM unavailable; no slow TCG fallback";exit 2; }
HERE="$(cd "$(dirname "$0")" && pwd)"
ORIGINAL_SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
[[ -n "$ORIGINAL_SDK" && -d "$ORIGINAL_SDK" ]] || { echo "Official Android SDK missing";exit 2; }
WORK="$(mktemp -d)"
export HOME="$WORK/home" ANDROID_SDK_ROOT="$WORK/sdk" ANDROID_HOME="$WORK/sdk" ANDROID_USER_HOME="$WORK/home" ANDROID_AVD_HOME="$WORK/home/avd"
mkdir -p "$HOME" "$ANDROID_SDK_ROOT" "$ANDROID_AVD_HOME" "$WORK/download"
# Use only fixed, official archive checksums, the same published source
# used for the earlier local TCG experiment. No APK mirrors.
free_kib="$(df -Pk "$WORK" | awk 'END{print $4}')"
[[ "$free_kib" -ge 10485760 ]] || { echo "Insufficient isolated runner space";exit 2; }
fetch(){
  local name=$1 rel=$2 digest=$3 bytes=$4
  local path="$WORK/download/$name"
  curl -fsSL --connect-timeout 20 --max-time 600 "https://dl.google.com/android/repository/$rel" -o "$path"
  [[ "$(stat -c%s "$path")" == "$bytes" ]] || { echo "Official archive size mismatch";exit 2; }
  echo "$digest  $path"|sha1sum -c
}
fetch emulator.zip emulator-linux_x64-16970787.zip 5f7314368fc6c05c937f6991bb4106214dc389e7 350068887
fetch image.zip sys-img/google_apis_playstore/x86_64-36-ext19_r01.zip 68739f41080957209a4a34e1a2e65186d449776f 1927713707
fetch platformtools.zip platform-tools_r37.0.3-linux.zip e1579b288a7ae4e9bc28dedec6a154d78b3c04ed 9571024
unzip -q "$WORK/download/emulator.zip" -d "$ANDROID_SDK_ROOT"
unzip -q "$WORK/download/platformtools.zip" -d "$ANDROID_SDK_ROOT"
IMAGE="$ANDROID_SDK_ROOT/system-images/android-36-ext19/google_apis_playstore"
mkdir -p "$IMAGE"
unzip -q "$WORK/download/image.zip" -d "$IMAGE"
test -f "$IMAGE/x86_64/system.img"
rm -f "$WORK/download/"*.zip
export PATH="$ANDROID_SDK_ROOT/platform-tools:$PATH"
# This script has already verified a newly allocated GitHub-hosted runner.
# Use the official emulator discovery port on this isolated VM only. Reject
# any unexpected attached device before launch; never touch a physical one.
unset ADB_SERVER_SOCKET ADB_SERVER_PORT ANDROID_ADB_SERVER_PORT
adb start-server
[[ "$(adb devices | tail -n+2 | sed '/^[[:space:]]*$/d' | wc -l)" == 0 ]] || { echo "Unexpected attached device";exit 2; }
avd="$ANDROID_AVD_HOME/SynapseQA.avd";mkdir -p "$avd"
cat > "$ANDROID_AVD_HOME/SynapseQA.ini" <<CFG
avd.ini.encoding=UTF-8
path=$avd
path.rel=avd/SynapseQA.avd
target=android-36
CFG
cat > "$avd/config.ini" <<'CFG'
AvdId=SynapseQA
avd.ini.displayname=SynapseQA
avd.ini.encoding=UTF-8
abi.type=x86_64
hw.cpu.arch=x86_64
hw.cpu.ncore=2
hw.ramSize=3072
vm.heapSize=256
hw.lcd.width=1080
hw.lcd.height=1920
hw.lcd.density=420
hw.keyboard=no
hw.gpu.enabled=yes
hw.gpu.mode=swiftshader
hw.audioInput=no
hw.audioOutput=no
hw.camera.back=none
hw.camera.front=none
disk.dataPartition.size=5G
image.sysdir.1=system-images/android-36-ext19/google_apis_playstore/x86_64/
tag.id=google_apis_playstore
tag.display=Google Play
PlayStore.enabled=true
fastboot.forceColdBoot=yes
skin.name=1080x1920
showDeviceFrame=no
CFG
# No emulator image/APK modifications, no root, no accounts.
"$ANDROID_SDK_ROOT/emulator/emulator" -avd SynapseQA -port 5554 -accel on -gpu swiftshader -no-window -no-audio -no-boot-anim -no-snapshot -no-metrics > "$WORK/emulator.log" 2>&1 &
emu=$!
cleanup(){ kill -TERM "$emu" 2>/dev/null || true; wait "$emu" 2>/dev/null || true; adb kill-server 2>/dev/null || true; }
trap cleanup EXIT
for i in $(seq 1 100);do
 boot="$(timeout 10 adb -s emulator-5554 shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)"
 [[ "$boot" == 1 ]] && break
 kill -0 "$emu" 2>/dev/null || { echo "Official emulator stopped before boot";exit 2; }
 sleep 5
done
[[ "$boot" == 1 ]] || { echo "Official emulator boot timed out";exit 2; }
[[ "$(adb devices | tail -n+2 | sed '/^[[:space:]]*$/d' | tr '\t' ' ')" == "emulator-5554 device" ]] || { echo "Unexpected attached device";exit 2; }
[[ "$(adb -s emulator-5554 shell getprop ro.kernel.qemu | tr -d '\r')" == 1 ]]
actual="$(adb -s emulator-5554 shell dumpsys package com.google.android.inputmethod.latin | tr -d '\r' | sed -n 's/^[[:space:]]*versionName=//p' | head -n1)"
printf 'Official image Gboard version: %s\n' "${actual:-unavailable}"
[[ "$actual" == 18.0.3.954559732 ]] || { echo "Exact required Gboard build unavailable: no calibration score.";exit 2; }
# Do not automatically accept a different stock build, change direct
# preferences, clear its data after syncing, or use account credentials.
default_ime="$(adb -s emulator-5554 shell settings get secure default_input_method | tr -d '\r')"
[[ "$default_ime" == com.google.android.inputmethod.latin/* ]] || { echo "Stock Gboard not configured through normal UI";exit 2; }
# Build our read-only synthetic fixture only if the runner's official SDK
# has both exact platform/build-tool versions. Never publish fixture APK.
P="$ORIGINAL_SDK/platforms/android-35/android.jar"
B="$ORIGINAL_SDK/build-tools/35.0.0"
[[ -f "$P" && -x "$B/aapt" && -x "$B/d8" && -x "$B/apksigner" ]] || { echo "Fixture SDK unavailable";exit 2; }
mkdir -p "$WORK/classes" "$WORK/dex"
javac -source 8 -target 8 -cp "$P" -d "$WORK/classes" "$HERE"/fixture/src/*.java
"$B/d8" --lib "$P" --output "$WORK/dex" $(find "$WORK/classes" -name '*.class')
"$B/aapt" package -f -M "$HERE/fixture/AndroidManifest.xml" -I "$P" -F "$WORK/unsigned.apk"
(cd "$WORK/dex" && zip -q "$WORK/unsigned.apk" classes.dex)
"$B/zipalign" -f 4 "$WORK/unsigned.apk" "$WORK/aligned.apk"
keytool -genkeypair -noprompt -keystore "$WORK/test.jks" -storepass android -keypass android -alias qa -keyalg RSA -keysize 2048 -validity 1 -dname CN=CalibrationV2 >/dev/null 2>&1
"$B/apksigner" sign --ks "$WORK/test.jks" --ks-pass pass:android --out "$WORK/fixture.apk" "$WORK/aligned.apk"
"$B/apksigner" verify "$WORK/fixture.apk"
adb -s emulator-5554 install "$WORK/fixture.apk"
adb -s emulator-5554 shell am start -n qa.synapse.calibration.v2/qa.synapse.calibration.MainActivity
# Normal language/UI configuration and readiness must be proven by driver;
# if official image starts en-US, this deliberately fails without score.
python3 "$HERE/driver.py"
