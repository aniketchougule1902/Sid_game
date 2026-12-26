#!/usr/bin/env bash
set -euo pipefail
: "${ANDROID_HOME:?Missing Android SDK}"
# GitHub-hosted images include Android CLI tools, but not always on PATH.
# Prefer the tools belonging to the active SDK. Avoid accidentally mixing SDKs.
find_sdk_tool() {
  local name=$1 tool
  for tool in "$ANDROID_HOME/cmdline-tools/latest/bin/$name" "$ANDROID_HOME/tools/bin/$name"; do
    [[ -x "$tool" ]] && { printf '%s\n' "$tool"; return 0; }
  done
  if [[ -d "$ANDROID_HOME/cmdline-tools" ]]; then
    while IFS= read -r tool; do
      [[ -x "$tool" ]] && { printf '%s\n' "$tool"; return 0; }
    done < <(find "$ANDROID_HOME/cmdline-tools" -type f -path "*/bin/$name" | sort -Vr)
  fi
  command -v "$name" && return 0
  printf 'Android command-line tool %s is not installed beneath %s or on PATH.\n' "$name" "$ANDROID_HOME" >&2
  return 1
}
sdkmanager_path=$(find_sdk_tool sdkmanager)
avdmanager_path=$(find_sdk_tool avdmanager)
export PATH="$(dirname "$sdkmanager_path"):$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
image="system-images;android-35;google_apis;x86_64"
"$sdkmanager_path" --sdk_root="$ANDROID_HOME" --install "platform-tools" "emulator" "$image" > "$RUNNER_TEMP/mm-sdk.log" || { tail -20 "$RUNNER_TEMP/mm-sdk.log"; exit 1; }
echo no | "$avdmanager_path" create avd --force -n sid-game-qa -k "$image"
# Only this ephemeral CI runner is touched. Preserve diagnostics even if the
# virtual device cannot boot (no false claim of Android screenshot coverage).
evidence="$PWD/build/android-emulator-evidence"
mkdir -p "$evidence"
cp "$RUNNER_TEMP/mm-sdk.log" "$evidence/sdk-install.log" || true
emulator="$ANDROID_HOME/emulator/emulator"
if [[ -e /dev/kvm ]]; then sudo chmod a+rw /dev/kvm; fi
if "$emulator" -accel-check >"$evidence/acceleration.log" 2>&1; then accel=on; else accel=off; fi
adb start-server
cleanup() {
  cp "$RUNNER_TEMP/mm-emu.log" "$evidence/emulator-boot.log" 2>/dev/null || true
  adb devices -l >"$evidence/adb-devices.log" 2>&1 || true
  adb emu kill >/dev/null 2>&1 || true
  [[ -z "${emu:-}" ]] || kill "$emu" >/dev/null 2>&1 || true
}
trap cleanup EXIT
"$emulator" -avd sid-game-qa -no-window -no-snapshot -no-audio -no-boot-anim -accel "$accel" -gpu swiftshader_indirect -cores 2 -memory 3072 >"$RUNNER_TEMP/mm-emu.log" 2>&1 &
emu=$!
for _ in {1..210}; do
  if [[ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]]; then break; fi
  if ! kill -0 "$emu" 2>/dev/null; then tail -40 "$RUNNER_TEMP/mm-emu.log"; exit 1; fi
  sleep 2
done
if [[ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" != "1" ]]; then
  tail -50 "$RUNNER_TEMP/mm-emu.log"; adb devices -l; exit 1
fi
adb shell wm size 720x1280
adb shell wm density 300
adb install -r -t build/app/outputs/flutter-apk/app-profile.apk
dart tool/smoke_route.dart > "$RUNNER_TEMP/mm-route.json"
python3 tool/android_smoke.py build/android-emulator-evidence --route "$RUNNER_TEMP/mm-route.json"
