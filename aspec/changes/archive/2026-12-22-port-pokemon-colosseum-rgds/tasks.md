# Tasks: Native Pokémon Colosseum port for Anbernic RG DS (definition, spike, and port)

> Definitive change. Phase 0 agreed; decisions in `proposal.md` (`## Decisions`, `Status: accepted`).
> Current render path (2026-12-22): **custom Vulkan DRM/KMS over EasyPSP Mali** (`colosseum-renderer-vulkan-drm`); the original GLES 3.1 path was replaced.
> Delta `specs/colosseum-rgds/spec.md` synced with `aspec/specs/colosseum-rgds/spec.md` via `ancleto specs merge`; the device/package contract is also in `proposal.md` and `port/docs/BANANAOS-RGDS.md`.

## Phase 0 — Definition

- [x] 0.1 Confirm whether this change becomes the definitive change or is replaced when applying.
- [x] 0.2 Decide the code base (OrreDROID + PR #681 vs another port fork) and render backend (recommended GLES 3.1 vs Vulkan + PanVK/KMS).
- [x] 0.3 Define the performance acceptance criterion (sustained 30 fps in field and battle, 30 fps/1x/4:3) and fallback if not reached (OrreDROID Android / optimizations).
- [x] 0.4 Define distribution (personal PortMaster-format zip, licenses/credits), ISO handling (direct read vs extraction), controls (gptokeyb2 vs SDL pad), and use/state of the second screen; confirm no upstream PR is sought.

## Phase 1 — Feasibility spike (Linux arm64 + performance)

- [x] 1.1 Prepare an aarch64 Linux build of the native port by adapting PR #681 (OrreDROID/port), without game data; verify the resulting binary (ELF64 AArch64, `libSDL2`/`libEGL`/`libdrm`, embedded game image).
- [x] 1.2 Run it on the RG DS with BananaOS and the ISO in `gamedata/`; measure startup and fps in field and battle with `COLO_FPS=30`, `SMS_GX_SCALE=1`, 4:3, and no extras; record results against criterion 0.3.
  - Verified on device: ISO SHA-256 `78c40744…`; DRM master, DRM swapchain (3 FBs 640×480, pitch 2560), Mali Vulkan 1.3.303, initial `drmModeSetCrtc` + `drmModePageFlip`; clipping fallback (2.4) and weak-fixups fix (2.6) enable real boot (`movie/tpc.thp`, `gs_logo.thp`, title, field, and battle) without crashes and with clean exit (`rc=0`).
  - Visual/functional validation: title (`PRESS START`) renders; `COLO_TEST_STORY=1300:1027` leads to `PYRITE TOWN` (floor 15); `COLO_TEST_BATTLE=2800:1` starts battle in `PYRITE COLOSSEUM` (floor 35, `SNAGEM HEAD LEINE` / `ZIGZAGOON`) with correct HUD and text; XFB/window captures reviewed.
  - Final FPS with target profile (`COLO_FPS=30`, 1×, 4:3, **audio enabled**): boot/title 44–60.7, field **30.1–30.2**, battle **30.3**. **Sustained 30 fps gate 0.3 in field/battle: MET.**
  - Audio enabled without crashes: `audio: output at 48000 Hz, converted from 32000 Hz` (fix 1.4).
- 1.3 (Optional, not required) Test the OrreDROID APK on the RG DS's stock Android 14 if the Mali driver supports Vulkan 1.1 + dynamic rendering + timeline semaphores, as a performance reference or fallback. **Not executed or required:** gate 0.3 was met in the native port; it remains only as an optional comparison outside this release's scope.
- [x] 1.4 Diagnose/fix the audio crash (`soundInit` → `libSDL2` SIGSEGV) that forced `COLO_AUDIO=0` in port runs. Cause: `SDL_GetDefaultAudioInfo(NULL, &own, 0)` in BananaOS's SDL 2.32.10 writes to `*name` without checking NULL (`libSDL2+0xcc260`, `str x0,[x23]`, `x23=0`). Fix in `port/host/audio.c`: pass a real `char *default_name` and free it with `SDL_free`; the launcher no longer forces `COLO_AUDIO=0`.

## Phase 2 — Vulkan DRM/KMS renderer in `sms_gx` (path accepted 2026-12-22)

> Replaces the original GLES 3.1 backend tasks (2.1–2.3). Tasks 2.3–2.8 reflect the Mali driver findings and spike tuning.

- [x] 2.1 Implement the DRM/KMS renderer/presentation base in `sms_gx` for EasyPSP Mali: acquire DRM master before initializing Vulkan, choose connector/CRTC (DSI-2: connector 76 / CRTC 72), create images from DRM dumb buffers imported as dma-buf (`VkImportMemoryFdInfoKHR`, LINEAR modifier), `drmModeAddFB2WithModifiers`, initial SetCrtc, page flip, CRTC restoration, and SDL `offscreen` window for input/events. Implemented; functional validation in 1.2.
- [x] 2.2 Tune the arm64 build for Cortex-A55: avoid PAC instructions (`xpaci`). `__builtin_return_address(0)` was replaced with a frame-record read in `GSgetFrameStepF` (`patches/series/272-fps-120.patch`), and the whole `game.elf` was verified free of PAC instructions (`xpaci`/`paciasp`/`autiasp`/etc.: 0 matches).
- [x] 2.3 Identify the `libmali` crash when compiling pipelines (offset `+0x1ca3cd0`): reproduced in an isolated probe and corresponds to pipelines whose VS uses `gl_ClipDistance` with `shaderClipDistance=0`; resolved with the fallback in 2.4.
- [x] 2.4 Implement the clipping fallback for drivers without `shaderClipDistance` (Mali): the VS emits `v_clip` (vec2) as a varying, the FS discards (`discard`) if `v_clip.x < 0` or `v_clip.y < 0`, and the line GS propagates the varying; `early_fragment_tests` is disabled in those shaders. Drivers with support keep `gl_ClipDistance`. Verified on device: the game presents frames and exits cleanly without a crash.
- [x] 2.5 Revalidate with `SMS_VK_COMPILE_THREADS`/`SMS_VK_RECIPES` defaults (without diagnostic variables) and a clean shader cache; measure impact on startup and fps. Verified: with an empty `/data/home/.cache/sms-port`, `shader cache: new`, `1099 known programs`, and `all 1099 known programs made (compiled this session, in the background)` without a crash; boot to title and clean exit (`rc=0`).
- [x] 2.6 Fix the Linux arm64 link to export weak undefined symbols (`__start_colo_fixups`/`__stop_colo_fixups`): `tools/link.py` includes them in `hu` (`w`), `game_exports.s` exports them to the host, and `colo_apply_fixups` applies **44 fixups**. Without this, the static pointer tables (`ntscModes`, etc.) stayed zero, `fn_800D37D4` returned 0, `GSgfxVideoVsyncRate=0`, and `fadeDaemon` got `NaN`, stalling boot in black.
- [x] 2.7 Optimize the DRM present (`glvk_device.cpp`): queued page flip (wait for the pending flip at the start of the next present instead of waiting for the current one), one-frame pipelined present (submit the current frame and present the previous image after waiting for its GPU serial), wait for the pending flip before reusing an image. Verified without `EBUSY`/timeouts; raised field and battle to the 30 fps gate.
- [x] 2.8 Apply performance tuning: `sms_gx` and host with `-O3 -mcpu=cortex-a55`; launcher with GPU at 800 MHz (`fde60000.gpu`), `coarse_demand`, and CPU governor `performance`, restoring original governors/max_freq and panfrost on exit. Documented in `port/docs/BANANAOS-RGDS.md`.

## Phase 3 — BananaOS integration + PortMaster packaging

- [x] 3.1 Write the PortMaster-style launch script (`control.txt`, `mod_${CFW_NAME}.txt`, `get_controls`, `pm_finish`) with the EasyPSP Mali GPU switch (panfrost→mali_kbase→restore), `VK_ICD_FILENAMES`/`LD_LIBRARY_PATH`, upper 640×480 panel, SDL `offscreen`, audio enabled, and performance variables (30 fps, 1x, 4:3, extras off). Implemented in `port/portmaster/Colosseum.sh`; uses the SDL mapping generated by `mod_BananaOS`/`get_controls` (`/tmp/gamecontrollerdb.txt` with `retrogame_joypad`) and reads the pad natively through SDL_GameController (does not start gptokeyb). Validated from the Ports shelf (`/run/banana/launch`), with `pm_finish` and return to the menu.
- [x] 3.2 Build the PortMaster-format package (`port.json`, `gameinfo.xml`, `README.md`, real 640×480 screenshot, `licenses/`) without symlinks, game data, or bundled SDL2/drivers; document the device's EasyPSP Mali runtime requirement and missing fallback. Implemented in `port/portmaster/` with `build_zip.sh` → `port/build/colosseum.zip` (29.9 MB); installed on device preserving the ISO.
- [x] 3.3 Configure saves in `$XDG_DATA_HOME/colo-port` (under `/data/home`) and loading `gamedata/GC6E01.iso`. One-time extraction was discarded (decision `colosseum-game-data-boundary` revised): the ISO is read directly, validated at 30 fps; auto-saves are written to `/data/home/.local/share/colo-port/card-a/auto/`. Manual/zip installation tested on BananaOS preserving the ISO, clean exit (`rc=0`), panfrost restored, and return to the menu.

## Phase 4 — Validation, performance, and closure

- [x] 4.1 Validate on RG DS: title, New Game, field, battle, save/load, return from Ports; record problems.
  - Title and movies (`tpc.thp`, `gs_logo.thp`) rendered with audio.
  - Scripted input `START|A` every 30 reads: title → new game → `OUTSKIRT STAND` (field floor 1).
  - Field (`PYRITE TOWN`, floor 15) and battle (`PYRITE COLOSSEUM`, floor 35) rendered and stable.
  - Save/load: auto-saves written in `card-a/auto/` (e.g. `00000010`, `00000011`); from the title, Continue loaded the auto-save (`save anywhere: continue at floor 0xf (from 0x384)`), entering `PYRITE TOWN` (floor 15).
  - Return from Ports: launched via `/run/banana/launch` (shelf), `COLO: exit rc=0`, `COLO: restoring panfrost`, `pm_finish`.
  - Note: the physical pad was validated through the generated PortMaster mapping (`retrogame_joypad` in `/tmp/gamecontrollerdb.txt`); physical button presses remain for user confirmation on the device.
- [x] 4.2 Profile and tune (Cortex-A55/-O3 flags, visual options, threading) until 0.3 is met; document real fps and limitations.
  - Measured on device with target profile (30 fps, 1×, 4:3, audio on): field **30.1–30.2 fps**, battle **30.3 fps**, boot/title 44–60.7. Gate 0.3 met; no need for the Android fallback (optional task 1.3).
  - Results and limitations in `port/docs/BANANAOS-RGDS.md`.
- [x] 4.3 Update `## Decisions` with what was resolved, document licenses/credits and no upstream PortMaster support; close with `/cleto-archive`.
  - Documentation/decisions/licenses ready: `proposal.md` updated (renderer, perf, audio, package, ISO boundary); `port/docs/BANANAOS-RGDS.md` created; package `licenses/` with MIT + components.
  - Spec delta `specs/colosseum-rgds/spec.md` synced with `aspec/specs/colosseum-rgds/spec.md` (`ancleto specs merge`, 4 requirements ADDED); archive moved to `aspec/changes/archive/2026-12-22-port-pokemon-colosseum-rgds/`.

Web E2E does not apply: the change is a native port on hardware (RG DS/BananaOS), validated with device runs and captures; no web suite is declared.
