# Native integration QA

## Checks completed

- **Native boundary:** Flutter's `sidgame/renderer` channel and Android agree on initialization, resize, frames, errors and disposal. The landscape/portrait-aware Flutter texture is produced by an Android EGL window surface; it is not a WebView. A full maze graph is sent once per layout and kept in the native frame mailbox for incremental updates.
- **Android APIs:** The mesh generation, GLB loader, shader setup and scene code compiled against the actual Android API 36 SDK classes. This compile check alone does not launch a Flutter activity.
- **Phone framing:** Applying the production view and projection matrices with the hero at the center places the west/east thresholds at 13.3% / 86.6% of frame width at 390 × 844 and 32.3% / 67.9% at 844 × 390. Both sides remain available in the initial camera view.
- **Movement and visibility:** World axes and 14-unit room spacing agree in Dart and Kotlin. Both the joystick and compass gate controls drive continuous positions; the gate count/score changes on arrival. Wrong choices run the actor to the threshold and along the previously traveled path to a checkpoint. After preview, the renderer builds only the active room, a committed traversal and (when needed) previously visited rollback segments. The optional 2D map is a preview-only accessibility aid.
- **GPU program smoke test:** The sky, world-material, shadow-depth and additive-glow programs were compiled and linked in a surfaceless Mesa llvmpipe OpenGL ES 3.2 context. Both stages of all four programs passed. A separate host harness rendered four 480 × 640 reference frames (lobby and three play realms) from the game shaders, packaged models/materials and Kotlin-generated level geometry with representative cameras. These are graphics reference renders, not Android screenshots or device performance tests.
- **Bundled art:** All three GLB v2 assets have valid GLB/BIN headers, declared lengths, meshes and no external image dependencies. The primary explorer has 7,618 triangles, 11 meshes and separate Walk and Idle clips. The original animated keeper remains a fallback. All 18 PNG maps across six material sets decode at the expected 512 × 512 dimensions. Mesh pose switching resets the bind transforms before sampling a new clip.
- **Offline source check:** Gameplay, the HUD and renderer load local assets; no application network client, ad SDK, analytics SDK, or account API was found. Developer/build-time dependencies are separate. No private keys, signing credentials, account emails, or common token patterns were found in the reviewed application source.

## Device acceptance before calling this production-ready

The checks above do not establish device FPS, battery use, driver compatibility or store readiness. ADB reported no connected Android device or emulator; the host exposed no hardware virtualization device. Android execution was not part of these checks.

1. Sideload the test APK on a compatible ARM64 Android device with OpenGL ES 3.0. Launch offline; check that the intro, lobby, live keeper and first chamber render.
2. In both orientations, use the joystick and tap a gate. Confirm the keeper crosses the bridge rather than snapping, and returns to an idle pose when stopped.
3. Check that overview and map hide as soon as play begins; wrong choices cost exactly one life; reach a checkpoint and make another wrong choice.
4. Pause, background and restore during preview and during traversal; rotate during both. Test a retry after a lost rendering context if reproducible. Confirm no skipped gates, orphaned input or leakage of upcoming choices.
5. Complete a level, close and relaunch; confirm stars, unlocks and preferences persist. Check text at increased system font size and play a full chamber on a lower-end handset to evaluate performance.
