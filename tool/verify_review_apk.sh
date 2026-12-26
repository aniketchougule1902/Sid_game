#!/usr/bin/env bash
# Check an installable tester APK without transferring it or exposing signing keys.
set -euo pipefail
apk=${1:?Usage: tool/verify_review_apk.sh path/to/review.apk}
sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}
test -d "$sdk/build-tools" || { echo 'Set ANDROID_HOME to an installed Android SDK.' >&2; exit 2; }
build_tools=$(find "$sdk/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)
test -x "$build_tools/aapt"
test -x "$build_tools/apksigner"
badging=$("$build_tools/aapt" dump badging "$apk")
grep -q "^package: name='com.sidgame.memory_maze'" <<<"$badging"
grep -q "^sdkVersion:'24'" <<<"$badging"
manifest=$("$build_tools/aapt" dump xmltree "$apk" AndroidManifest.xml)
grep -Eiq "android:glEsVersion.*0x0*30000" <<<"$manifest"
if grep -Eq "^uses-permission: name='android.permission.(INTERNET|RECORD_AUDIO|CAMERA|READ_CONTACTS)'" <<<"$badging"; then
  echo 'Unexpected device permission in review APK.' >&2; exit 1
fi
files=$(unzip -Z -1 "$apk")
grep -qx 'lib/arm64-v8a/libflutter.so' <<<"$files"
grep -Eq '^assets/flutter_assets/assets/models/.+\.glb$' <<<"$files"
"$build_tools/apksigner" verify --verbose --print-certs "$apk"
printf 'Verified: offline Android APK, ARM64, OpenGL ES 3.0, bundled 3D art.\n'
sha256sum "$apk"
