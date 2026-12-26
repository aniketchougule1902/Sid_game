# 2.0 review status (pre-CI)

Original 1.0 campaign geometry and local progress schema remain compatible at source level. Previous QA results in native-qa.md apply to version 1.0, not this overhaul.

- Original Gemini Neon High visual concept downloaded via a persistent browser session; implemented directly in native Flutter (brass astrolabe, jade life globes, engraved controls, route-study chart). Private browser/session details are not part of the project.
- All five new cinematic WebP assets decoded successfully. Android launcher resource XML parses. Cinematic art is not gameplay footage.
- All four exact production shader pairs compiled and linked on an OpenGL ES 3.2 EGL context. Full scene/geometry Kotlin sources compiled against Android API 36.
- Seven original score cues and six effects independently decoded; total music duration 149.6 seconds. Loop discontinuity at most 0.008 full scale, maximum decoded score peak -1.88 dBFS. No clip reported.
- The Android renderer parks on opaque menu screens; it resumes when the player enters a chamber. New automated tests cover lifecycle and player-authored route notes, story imprints, visual controls and the gate crossing.
- The ARM64 APK build workflow runs all Flutter tests and verifies signing, offline permissions and bundled source asset hashes. An independent Android x86_64 emulator smoke workflow exercises actual screen controls, navigation, a physical gate crossing and the first chamber win, collecting screenshots and diagnostics.

Device visuals, runtime audio and phone performance are not proven by host shader compilation or concept art. Verify the exact CI run and test on representative physical Android devices before production distribution.

## High-detail pass

- Native UI and campaign suite passed 46/46 both on hosted CI and locally for the approved landscape controls. After bundling OFL fonts, all seven targeted UI flow tests passed again.
- Original character: 51,918 triangles, 17 materials and 11 articulated mesh batches, with seamless validated Idle and Walk animation. Actual production GLB loader rendered it on a host GLES3.2/EGL context without GL errors.
- Original material suite: 18 new 1024×1024 maps, tested for tile continuity and normal vector integrity. Source authoring scripts and licensing notices are included.
- Host renderer output shows the actual game geometry and materials, but is not a physical-handset performance measurement. The concept art is aspirational and is never presented as a gameplay screenshot.

## Cinematic 2.2 phase
- The original photoreal-inspired world panorama is now a world-space environment texture, not a gameplay overlay. New surface maps passed all 18 material validation checks and the gate aperture.
- The 75,974-triangle original animated explorer and 16,028-triangle gate passed structural QA. All four exact production shader pairs compiled and linked under GLES 3.2.
- New shoulder-camera court geometry, weathered native UI, and EGL antialias selection preserve the original 12-level maze and local saves. Mobile EGL multisampling and physical-device performance are not assumed to be verified by host previews.
