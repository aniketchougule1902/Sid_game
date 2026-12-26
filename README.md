# SID Game — Memory Maze: The Lost Gate

A native Android memory-adventure written in Flutter and Kotlin. There is no browser, WebView, HTML runtime, or server requirement. Flutter provides the intro, lobby, campaign selection and touch HUD; the game image is a native OpenGL ES 3 surface rendered by the Android GPU and presented as a Flutter texture.

## Gameplay

- Memorize the entire maze for a limited time, then explore without seeing future choices.
- Move using the virtual thumbstick or choose a gate. The explorer physically walks through the arch and across the bridge while the camera follows. The score and gate count change only on arrival.
- A wrong gate leads to a dead end and a return along the checkpoint path. Three lives, checkpoints every three successful gates, a 12-level campaign, stars and saved progress.
- Intro, lobby, three campaign realms, settings, preview, pause, results and replay. Reduced motion, study and sound preferences are local to the device.

## Graphics

Native GLSL materials use custom albedo, normal and roughness textures created for the project. Original glTF geometry, animated hero and custom architecture are bundled locally. The cinematic intro art, procedural texture sources and gameplay art are distinct; title illustrations are not screenshots of gameplay. Actual image quality and performance depend on the Android GPU.

## Development

Requirements: Flutter stable, Java 21, Android SDK (API 36), and Android device compatible with OpenGL ES 3.0. No web target is generated.

```sh
flutter pub get
flutter test
flutter build apk --profile --target-platform android-arm64
```

The profile build is intended for Android sideload testing. It is signed with a test/debug certificate, not a production release key. For production/Play distribution, create your own app signing keys and follow the Android/Flutter release signing workflow. Never commit credentials, keys, local SDK paths or untracked build products.

The Flutter state and screens live in `lib/`. `android/app/src/main/kotlin/com/sidgame/memory_maze/` contains the native EGL/GLES rendering surface, mesh generation, GLB loading & animation and shader/material code. `assets/` contains original artwork and on-device materials, shaders' source texture generation and models. `test/` contains campaign and UI regression tests.

## Verified Android build

- Source build: `dcc4814bdf0a1362f281b2cf5a87cf4f7c356625`
- [Passing GitHub Actions run](https://github.com/aniketchougule1902/Sid_game/actions/runs/51933522915) and [ARM64 profile APK artifact](https://github.com/aniketchougule1902/Sid_game/actions/runs/51933522915/artifacts/17907040716)
- APK SHA-256: `e288ae49ffcc2d4054eaa8b74da2ac3eba75a626300221a7ebd5c35f34284daa`
- Android APK signature, package identity, OpenGL ES 3.0 requirement, ARM64 engine/application and exact bundled assets were inspected after the build. Device runtime and performance still require an actual Android handset.

Run `tool/verify_review_apk.sh path/to/app-profile.apk` with the Android SDK available to repeat the APK checks.

## Privacy

The game is offline-first: there is no login, advertising SDK, analytics SDK or external asset download at runtime. Game progress and preferences are kept on the device.
