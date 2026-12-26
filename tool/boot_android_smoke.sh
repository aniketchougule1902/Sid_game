#!/usr/bin/env bash
set -euo pipefail
: "${ANDROID_HOME:?Missing Android SDK}"
image="system-images;android-35;google_apis;x86_64"
sdkmanager --install "platform-tools" "emulator" "$image" > "$RUNNER_TEMP/mm-sdk.log" || { tail -20 "$RUNNER_TEMP/mm-sdk.log"; exit 1; }
echo no | avdmanager create avd --force -n sid-game-qa -k "$image"
# Only this short-lived CI runner's KVM device is touched.
sudo chmod a+rw /dev/kvm
"$ANDROID_HOME/emulator/emulator" -avd sid-game-qa -no-window -no-snapshot -no-audio -no-boot-anim -accel on -gpu swiftshader_indirect -cores 2 -memory 3072 >"$RUNNER_TEMP/mm-emu.log" 2>&1 &
emu=$!
trap 'adb emu kill >/dev/null 2>&1 || true; kill "$emu" >/dev/null 2>&1 || true' EXIT
timeout 210 adb wait-for-device
for _ in {1..150}; do
  [[ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]] && break
  kill -0 "$emu" || { tail -30 "$RUNNER_TEMP/mm-emu.log"; exit 1; }
  sleep 2
done
[[ "$(adb shell getprop sys.boot_completed | tr -d '\r')" == 1 ]]
adb shell wm size 720x1280
adb shell wm density 300
adb install -r -t build/app/outputs/flutter-apk/app-profile.apk
dart tool/smoke_route.dart > "$RUNNER_TEMP/mm-route.json"
python3 tool/android_smoke.py build/android-emulator-evidence --route "$RUNNER_TEMP/mm-route.json"
