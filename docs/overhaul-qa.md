# 2.0 review status (pre-CI)

Original 1.0 campaign geometry and local progress schema remain compatible at source level. Previous QA results in native-qa.md apply to version 1.0, not this overhaul.

- Original Gemini Neon High visual concept downloaded via a persistent browser session; implemented directly in native Flutter (brass astrolabe, jade life globes, engraved controls, route-study chart). Private browser/session details are not part of the project.
- All five new cinematic WebP assets decoded successfully. Android launcher resource XML parses. Cinematic art is not gameplay footage.
- All four exact production shader pairs compiled and linked on an OpenGL ES 3.2 EGL context. Full scene/geometry Kotlin sources compiled against Android API 36.
- Seven original score cues and six effects independently decoded; total music duration 149.6 seconds. Loop discontinuity at most 0.008 full scale, maximum decoded score peak -1.88 dBFS. No clip reported.
- The Android renderer parks on opaque menu screens; it resumes when the player enters a chamber. New automated tests cover lifecycle and player-authored route notes, story imprints, visual controls and the gate crossing.
- The ARM64 APK build workflow runs all Flutter tests and verifies signing, offline permissions and bundled source asset hashes. An independent Android x86_64 emulator smoke workflow exercises actual screen controls, navigation, a physical gate crossing and the first chamber win, collecting screenshots and diagnostics.

Device visuals, runtime audio and phone performance are not proven by host shader compilation or concept art. Verify the exact CI run and test on representative physical Android devices before production distribution.
