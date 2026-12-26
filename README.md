# SID Game — Memory Maze: The Lost Gate

A native Android memory adventure made with Flutter and Kotlin. No browser, WebView, server, or online asset download. Flutter handles the interface and controls; the game's 3D exploration runs on an Android OpenGL ES 3 texture.

## A city without its warning bell

Floodwater is rising. Ori, a young keeper, must retrace twelve forgotten crossings and bring the warning bell's sound back to the city. The campaign unfolds in three acts: **The Hollow Bell**, **A Hand on the Rope**, and **The Last Ferry**.

- Read each mission, memorize the maze, then navigate the unseen route.
- Tie up to three optional player-authored direction notes during the preview. They do not reveal the solution.
- Walk with the virtual stick or select a gate for an animated crossing with a following camera. Crossings and their consequences are tied to character movement, not a teleport.
- Wrong doors cost a life and trigger a checkpoint return. Earn stars and twelve unique story imprints in your archive.
- Cinematic title, lobby, chapter atlas, mission briefing, study mode, HUD, pause, settings, results and replay. Reduced motion and independent music/effects mixes are saved locally.

## Art & audio

The horizontal interface follows the approved Astra visual board across title, lobby, campaign, briefing, route study, gameplay, pause, results and archive, with patinated brass and smoked-glass controls. The earlier portrait menu artwork is no longer packaged. Fonts are bundled under their original SIL Open Font licenses for consistent appearance. The original cinematic key art is used in menus and is separate from real gameplay footage. The runtime uses custom glTF character/architecture assets, normal/roughness/color texture maps, GLSL lighting, fog, animated bell and observatory structures, VFX and continuous camera movement. The soundtrack and short game cues are original offline assets; see the audio credit/source files for details. Version 2.2 brings the camera closer to the explorer in a grounded enclosed observatory courtyard. It includes an original environment panorama sampled in world space, upgraded wet stone, bronze and cloth textures, a 75,974-triangle animated explorer, a 16,028-triangle gate with original architectural detail, atmospheric haze, realistic torch response and weathered physical UI surfaces. The renderer uses 1024-pixel material arrays, a 1536-pixel shadow map and tries 4x/2x EGL multisampling with a compatibility fallback. Graphics performance and lighting fidelity depend on the Android GPU.

## Android build

The game opens in landscape on Android phones.

Requirements: Flutter stable 3.50.4, Java 21, Android SDK API 36, OpenGL ES 3.0 compatible Android handset (Android 7+).

```sh
flutter pub get
flutter test
flutter build apk --profile --target-platform android-arm64
bash tool/verify_review_apk.sh build/app/outputs/flutter-apk/app-profile.apk
```

[Android Actions](https://github.com/aniketchougule1902/Sid_game/actions) builds and checks an ARM64 sideloadable profile APK and archives its checksum. A separate emulator workflow exercises the Android app and collects screen evidence. Check the run's actual conclusion before treating a build as verified. The profile APK is test/debug signed, not production/Play Store signed. A new CI signing certificate might prevent installation over an older test build; uninstalling an older app may erase local progress. Never commit signing keys or credentials.

The previous 1.0 build remains available for comparison: [prior GitHub Actions artifact](https://github.com/aniketchougule1902/Sid_game/actions/runs/51933522915/artifacts/17907040716). It is not the new 2.0 build.

## Project map

- `lib/`: Flutter application, narrative, saved campaign state, UI and audio bridge.
- `android/app/src/main/kotlin/com/sidgame/memory_maze/`: native EGL/GLES rendering, geometry, material shader, character animation and Android audio.
- `assets/`: bundled original menu illustrations, 3D assets and PBR textures.
- `test/` and `tool/`: campaign and widget regressions, build verification and emulator smoke test.

## Privacy

There is no login, advertising SDK, analytics SDK, or external asset download at runtime. Game progress, preferences and local sound levels remain on the device.
