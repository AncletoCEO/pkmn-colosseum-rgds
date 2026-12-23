# Proposal: Native Pokémon Colosseum port for Anbernic RG DS (BananaOS + PortMaster)

## Problem

The goal is to run **Pokémon Colosseum (USA, GC6E01)** natively on an **Anbernic RG DS non-Plus (3 GB RAM)** with **BananaOS** and launch it from the **PortMaster** ecosystem. A GameCube emulator is not viable on this hardware, and the repository is still empty: only `ROM/Pokemon Colosseum (USA).iso` exists (untracked).

### Verified state

- **ROM:** `1,459,978,240` bytes, header `GC6E01`, SHA-256 `78c4074429fa598b97bfac296bf8e0f7e93f5cb6d8679f8d2653ca902820f6c5` (expected GC6E01 rev 0 USA dump for the Colosseum projects).
- **Device:** RG DS non-Plus, 3 GB RAM, Rockchip **RK3568** (4× Cortex-A55 @2.0 GHz), GPU **Mali-G52 2EE**, two 640×480 screens.
- **BananaOS:** aarch64 Buildroot + glibc; Mesa 25.0.7 **Panfrost** with **OpenGL ES 3.1 / GL 3.1** and **no system Vulkan** (`-Dvulkan-drivers=`); system SDL2 2.32.10 with **KMSDRM + OpenGL ES** (Buildroot builds it with `--disable-video-vulkan`); no compositor.
- **Verified on the RG DS (spike):**
  - SDL2 KMSDRM provides **OpenGL ES 3.1 (Mesa 25.0.7 Panfrost)** even when requesting GL 3.3 core; `sms_gx` GL fails because it emits GLSL `#version 330 core` (`GLSL 3.30 is not supported`).
  - SDL2 KMSDRM does not create Vulkan surfaces (`No dynamic Vulkan support in current SDL video driver`); the **EasyPSP 0.0.5** runtime (`/data/banana/easypsp/runtime/0.0.5`) provides `mali_kbase.ko`, `libMaliVulkan.so.1`, `libvulkan.so.1`, and `mali.json` → **Mali-G52 Vulkan 1.3.303**. It is used with `rmmod panfrost; insmod mali_kbase.ko`, `LD_LIBRARY_PATH=$EB_LIB`, `VK_ICD_FILENAMES/VK_DRIVER_FILES=$EB_LIB/mali.json`, and panfrost is restored on exit.
  - The upper panel is **connector 76 / CRTC 72** (DSI-2), 640×480, DRM formats `AB24`/`AR24`, pitch 2560. `VK_KHR_display` enumerates **0 displays**; `vkGetMemoryFdKHR` (Vulkan→dma-buf export) segfaults in `libmali`. The stable path is **dumb buffer DRM → `drmPrimeHandleToFD` → import into Vulkan (`VkImportMemoryFdInfoKHR`, LINEAR modifier) → `drmModeAddFB2WithModifiers` → page flip**.
  - Clang with the Darwin target `arm64-apple-macos11.0-elf` emits `xpaci x30` (ARMv8.3 PAC) for `__builtin_return_address(0)`, which the Cortex-A55 does not support (SIGILL in `GSgetFrameStepF`); it was replaced with a frame-record read (`__builtin_frame_address(0)`), with no PAC instructions.
  - The Mali driver reports **`shaderClipDistance=0`**; pipelines with VS using `gl_ClipDistance` segfault in `libmali` during `vkCreateGraphicsPipelines` (offset `+0x1ca3cd0`). A fallback was implemented in `gx_shader.cpp`: when the Vulkan backend does not support clip distance, the VS passes `v_clip` (vec2) as a varying and the FS does `discard` if `v_clip.x < 0` or `v_clip.y < 0` (the line GS propagates it); drivers with support keep `gl_ClipDistance`. With this fallback the game presented DRM frames and exited cleanly (`COLO_EXIT_AT=300`, `rc=0`, `exit at retrace 300`).
  - **arm64 link / fixups:** `tools/link.py` did not include weak undefined symbols (`w`) in `hu`, so `__start_colo_fixups`/`__stop_colo_fixups` were not exported to `game_exports.s`; the host linked them as null and `colo_apply_fixups` applied `fixups: 0`. The game's static pointer tables (`ntscModes`, etc.) stayed zero: `fn_800D37D4` returned 0, `GSgfxVideoVsyncRate` stayed 0, and the first `fadeDaemon` did `0/0 = NaN` (`fade.elapsed=nan`), freezing `fadeCheck(1)` on a black screen. Fixed in `tools/link.py` by treating `w` as undefined; now `game_exports.s` exports both symbols, `colo_apply_fixups` applies **44 fixups**, `vsync=60`, the fade completes, and boot continues (`movie/tpc.thp`, `gs_logo.thp`, title, field, and battle).
  - **Functional validation (2026-12-22/23):** with `COLO_FPS=30`, 1×, 4:3, and the Vulkan DRM/KMS path, the game reaches title (`PRESS START`), field (`PYRITE TOWN`, floor 15 with `COLO_TEST_STORY=1300:1027`), and battle (`PYRITE COLOSSEUM`, floor 35, `SNAGEM HEAD LEINE` / `ZIGZAGOON`, with `COLO_TEST_BATTLE=2800:1`), renders correctly (XFB/window captures verified), and exits cleanly (`rc=0`) without crashes. Scripted input (`START|A` every 30 reads) drove title → new game → `OUTSKIRT STAND` (floor 1), and auto-saves were written to `/data/home/.local/share/colo-port/card-a/auto/`.
  - **Audio resolved:** the `soundInit` crash was a null write inside `SDL_GetDefaultAudioInfo(NULL, &own, 0)` in BananaOS's `libSDL2` 2.32.10 (writes to `*name` without checking NULL, although the docs allow it; `str x0,[x23]` with `x23=0`). In `host/audio.c` a real `char *default_name` is passed and freed; with audio enabled, boot and game run without crash (`audio: output at 48000 Hz, converted from 32000 Hz`), and `COLO_AUDIO=0` is no longer used.
  - **Performance resolved:** the gate was met by optimizing the DRM present and the build: queued page flip (wait for the pending flip at the start of the next present), one-frame pipelined present (present the previous image after waiting for its GPU serial, hiding `waitSerial`), `sms_gx`/host with `-O3 -mcpu=cortex-a55`, GPU at 800 MHz, and CPU governor `performance` (restored on exit). FPS measured with the target profile and audio: boot/title 44–60.7, field 30.1–30.2, battle 30.3; the sustained 30 fps gate is **met** in field and battle.
  - **PortMaster package:** `port/portmaster/` contains `Colosseum.sh` (control.txt/mod_BananaOS/get_controls, EasyPSP Mali, 30/1×/4:3 profile, audio, `pm_finish`), `port.json`, `gameinfo.xml`, `README.md`, real 640×480 screenshot, `licenses/`, and `build_zip.sh`. `colosseum.zip` was installed on the device preserving the ISO, launched from the Ports shelf, reached the title with audio, exited `rc=0`, and restored panfrost.
  - Launch from BananaUI is triggered with `/run/banana/launch` (with an input to wake the UI); `run-port` coordinates the DRM master with BananaUI.
- **PortMaster on BananaOS:** installed from the App Store; `run-port` runs `.sh` files from `roms/ports` on the upper display (`DSI-2`), `HOME=/data/home`, `PYSDL2_DLL_PATH=/usr/lib`, and provides `mod_BananaOS.txt` with the pad mapping.
- **Repository:** `aspec/changes/port-pokemon-colosseum-rgds` is the definitive change; `port/` contains the adapted OrreDROID tree with the Linux arm64 patch and the spike's DRM/KMS Vulkan support; `PRODUCT.md` and `.ancletorc` define project commands and rules.

### Projects investigated

| Project | Status | Verdict |
|---|---|---|
| [dougchansan/pkmn-colosseum](https://github.com/dougchansan/pkmn-colosseum) | 100% matching decompilation (MIT; the repo describes itself as an AI-made decomp) | Real base for the native port |
| [chasem-dev/orre-launcher](https://github.com/chasem-dev/orre-launcher) + [ThConMan/OrreDROID](https://github.com/ThConMan/OrreDROID) | Native port from the decomp (`host/`, `ext/sms_gx`); runs on Android arm64 and macOS arm64; **PR #681 open adds Linux arm64** (ELF, `COLO_BASE`, `befix --arm64`) | Best candidate |
| [snatcherLeo/OrrePort](https://github.com/snatcherLeo/OrrePort) | Native port with Aurora (Vulkan/D3D12), Windows only | Less useful |
| [jelle-05/pkmn-colosseum-3ds](https://github.com/jelle-05/pkmn-colosseum-3ds) | Early 3DS port (ARM11, big-endian) | Reference, not a path |
| [dougchansan/pkmn-colosseum-recomp](https://github.com/dougchansan/pkmn-colosseum-recomp) | Static recompilation (DolRecomp + ModernGekko), verified on aarch64 Pi 4 with Vulkan V3D: ~12.8 fps base and ~22.8 fps with PGO + dual-core at 1080p | Discarded: requires Vulkan, renders below 30 fps, and PortMaster does not accept precompiled recompilations or AI-generated decompilations |
| [whovian64/pocket-native](https://github.com/whovian64/pocket-native) | Recompiled 3DS games; runs on RG DS with BananaOS and ships **PanVK** (`libvulkan_panfrost.so`, ~20 MB) | Useful precedent, not directly reusable |

### The critical point: rendering on BananaOS

The native port uses `sms_gx`, which today is **OpenGL 3.3 core (GLSL 330)** with optional **Vulkan** and Metal backends. On the RG DS, SDL2 KMSDRM provides **OpenGL ES 3.1** (not GL 3.3) and `sms_gx` GL fails because of GLSL 330; furthermore, SDL2 KMSDRM does not expose Vulkan surfaces. The accepted path (2026-12-22) is to **use the Mali/EasyPSP runtime for Vulkan and add a custom DRM/KMS swapchain to `sms_gx`** (DRM dumb buffers → dma-buf → Vulkan import → `drmModeAddFB2WithModifiers` + page flip), with an SDL `offscreen` window only for input/events. The Vulkan backend compiles GLSL 330 to SPIR-V, so there is no need to port the renderer to GLSL ES 310. The GLES 3.1 backend remains an unimplemented alternative (fallback if EasyPSP is unavailable or the performance gate requires it).

## Proposed change

Native aarch64 Linux port of Pokémon Colosseum aimed at the RG DS with BananaOS, packaged in **PortMaster format** for local/self-distributed installation:

```
BananaOS (RK3568, aarch64, glibc)
└─ Ports shelf → run-port (SDL_KMSDRM_FIRST=DSI-2, HOME=/data/home)
   └─ Colosseum.sh (PortMaster header + gptokeyb2 + pm_finish; switches panfrost→EasyPSP mali_kbase and restores)
      └─ colosseum.aarch64 (host + AOT decompiled code, arm64)
         ├─ EasyPSP Mali Vulkan (mali.json) + custom DRM/KMS swapchain (dumb-buffer dma-buf import, page flip)
         ├─ system SDL2 in offscreen mode (events and gamecontroller; no Vulkan surface)
         ├─ system ALSA
         ├─ gptokeyb2 / SDL pad → PAD
         └─ reads gamedata/GC6E01.iso (player ISO; no data in the package)
```

- **Base:** OrreDROID (full native-port source) adapting PR #681 for Linux arm64; prune Android/iOS/launcher and keep the port + renderer.
- **Renderer:** `sms_gx` Vulkan backend with custom DRM/KMS presentation: DRM master before initializing Vulkan, connector/CRTC DSI-2, images from DRM dumb buffers imported as dma-buf (LINEAR modifier), `drmModeAddFB2WithModifiers`, initial SetCrtc, and event-waited page flip, restoring the CRTC; SDL `offscreen` window for input/events. The Mali/EasyPSP runtime is loaded from `/data/banana/easypsp/runtime/<version>/lib` (not bundled in the port).
- **Target configuration:** 30 fps (original rate), `SMS_GX_SCALE=1`, 4:3, 640×480 on the upper screen, no HD text/models/textures/FXAA/MSAA/aniso.
- **Game data:** never versioned or packaged; the player supplies their GC6E01 ISO at `gamedata/GC6E01.iso`, read directly (the one-time extraction was discarded after validating performance and avoiding duplicating 1.4 GB). Saves go in `$XDG_DATA_HOME/colo-port` (under `/data/home`).
- **Proposed phases:** scope definition → arm64 build/performance spike on device → Vulkan DRM/KMS renderer → PortMaster packaging → validation, tuning, and documentation. Details are in `tasks.md`.
- **Status (2026-12-22/23):** decisions are accepted (`## Decisions`, `Status: accepted`); the render path is Vulkan DRM/KMS. Implementation and validation complete: boot/render/audio/input/autosave/load and PortMaster package validated on the RG DS; the sustained 30 fps gate is met in field (30.1–30.2) and battle (30.3). Build/validation documentation is in `port/docs/BANANAOS-RGDS.md` and the package in `port/portmaster/`. The `specs/colosseum-rgds/spec.md` delta was synced with the canonical spec `aspec/specs/colosseum-rgds/spec.md` (4 requirements ADDED); the change is archived in `aspec/changes/archive/2026-12-22-port-pokemon-colosseum-rgds/`.

## Scope

**In:**
- Record the research and decisions needed to define the definitive change.
- Implement the Linux arm64 + Vulkan DRM/KMS spike on EasyPSP Mali and measure performance on the RG DS.
- Plan PortMaster packaging and the implementation sequence.
- Fix device, BananaOS, and PortMaster constraints.

**Out:**
- Publish to the official PortMaster repository (policy restrictions for Nintendo decompilations / AI-generated decomp); PortMaster self-distributed format only.
- Distribute ROM/ISO, assets, textures, or game data.
- Support RG DS Plus or other CFWs/devices as the primary target.
- GLES 3.1 as primary backend and bundled Vulkan + PanVK path (evaluable as a fallback if EasyPSP Mali is unavailable or fails gate 0.3).
- Stock Android as primary target (optional fallback only, task 1.3).

## Risks

- **RK3568 performance (mitigated, gate met):** the initial spike gave title ~20 fps, field ~14.6–26.4, and battle ~18–20; deferred page flip, pipelined present, `-O3 -mcpu=cortex-a55` on `sms_gx`/host, and GPU 800 MHz/CPU performance raised sustained FPS to field 30.1–30.2 and battle 30.3. There is a small margin (~1–3 ms/frame in field): future heavier scenes may need more tuning or fallback evaluation on stock Android (optional task 1.3).
- **Audio (resolved):** the `soundInit` SIGSEGV was `SDL_GetDefaultAudioInfo` with `name=NULL` in the device's SDL 2.32.10; fixed in `host/audio.c`. The launcher uses audio enabled (`48000 Hz` converted from `32000 Hz`) and no longer depends on `COLO_AUDIO=0`.
- **EasyPSP Mali runtime dependency:** the device has it at `/data/banana/easypsp/runtime/0.0.5`; the launcher checks it at startup, documents it as a requirement, and fails with a clear log if missing (not packaged in the zip). No GLES fallback is implemented.
- **Custom DRM/KMS swapchain and coexistence with BananaUI:** validated by launching from the shelf via `run-port`/`/run/banana/launch`: queued/pipelined page flip works, the CRTC is restored on exit, and the launcher restores panfrost, governors, and max_freq.
- **Mali Vulkan driver quirks:** `VK_KHR_display` enumerates 0 displays, `vkGetMemoryFdKHR` (export) crashes in `libmali` (dumb-buffer import is used instead), `shaderClipDistance=0`, and shaders with `gl_ClipDistance` crash the compiler (fixed with `v_clip` + `discard`). Clean-cache background compilation (1099 programs, `rc=0`) was revalidated with the final build.
- **ARMv8.3 instructions on Cortex-A55:** clang's Darwin target emits `xpaci` for `__builtin_return_address`; it was avoided in the FPS patch by reading the frame record, and `game.elf` was verified free of PAC instructions.
- **Linux arm64 support not merged upstream (draft PR #681):** adapted in `port/` and the aarch64 build/link was verified on device.
- **BananaOS quirks (no compositor, 640×480 SDL KMSDRM, upper screen, glibc):** validated on the RG DS with SDL offscreen for events/input and the custom DRM swapchain; `control.txt`/`mod_BananaOS.txt`/`get_controls` provide the pad mapping.
- **PortMaster policy:** not acceptable in the official repo; distributed as a personal PortMaster-format `colosseum.zip` in `port/portmaster/`, with component licenses and credits, no symlinks, no game data, and no bundled SDL/drivers.
- **ISO handling and review:** hash verified; keep `ROM/` out of git; `gamedata/GC6E01.iso` is read directly (without extraction) after validating sustained 30 fps and avoiding an extra 1.4 GB.
- **Licenses/legal:** decompiled code is MIT (with a notice on original game text); no game data is included; `licenses/` includes MIT and the component summary (mGBA MPL2, Inter OFL, dolphin_sdk CC0, port_headers MIT, etc.) without redistributing SDL or Mali/EasyPSP.

## Decisions

- **memory_key:** colosseum-port-base
  **Choice:** Native arm64 port based on the `pkmn-colosseum` decompilation (OrreDROID/OrreLauncher + PR #681 Linux arm64).
  **Discarded:** Static DolRecomp + ModernGekko recompilation and a GameCube emulator.
  **Justification:** The decomp is 100% matching; the port exists and runs on ARM64 (Android/macOS, Linux arm64 PR); recompilation does not reach 30 fps on ARM, requires Vulkan, and PortMaster does not accept precompiled recompilations.
  **Refs:** https://github.com/dougchansan/pkmn-colosseum ; https://github.com/ThConMan/OrreDROID ; https://github.com/chasem-dev/orre-launcher/pull/681
  **Status:** accepted

- **memory_key:** colosseum-renderer-gles
  **Choice:** OpenGL ES 3.1 backend in `sms_gx` using system SDL2 KMSDRM + Mesa Panfrost.
  **Discarded:** Vulkan path (bundled PanVK + custom KMS/DRM surface).
  **Justification:** BananaOS exposes GLES 3.1 with Panfrost and its SDL2 comes with KMSDRM + OpenGL ES but without Vulkan (`-Dvulkan-drivers=` and `--disable-video-vulkan`); GLES avoids bundling drivers/SDL and fits PortMaster.
  **Refs:** https://docs.mesa3d.org/drivers/panfrost.html ; https://github.com/Banalinux/BananaLinux ; https://github.com/buildroot/buildroot/blob/master/package/sdl2/sdl2.mk
  **Status:** replaced (2026-12-22) by `colosseum-renderer-vulkan-drm`

- **memory_key:** colosseum-renderer-vulkan-drm
  **Choice:** `sms_gx` Vulkan backend presenting through a custom DRM/KMS swapchain on EasyPSP Mali: DRM master before initializing Vulkan, images from DRM dumb buffers imported as dma-buf (`VkImportMemoryFdInfoKHR`, LINEAR modifier), `drmModeAddFB2WithModifiers`, initial SetCrtc + page flip, SDL `offscreen` window for input/events.
  **Discarded:** GLES 3.1 backend in `sms_gx` (requires porting shaders to GLSL ES 310 and features); `VK_KHR_display` (Mali enumerates 0 displays on the RG DS); export via `vkGetMemoryFdKHR` (crashes in `libmali`); bundled PanVK.
  **Justification:** On the device, SDL2 KMSDRM only provides GLES 3.1 (GLSL 330 fails) and does not support Vulkan surfaces; the EasyPSP 0.0.5 runtime already provides Mali Vulkan 1.3.303. The existing Vulkan backend compiles GLSL 330 to SPIR-V and reuses the renderer; importing DRM dumb buffers avoids the `libmali` export crash. The DRM swapchain (3 FBs, pitch 2560), Mali Vulkan, queued page flip, and one-frame pipelined present, the clipping fallback (varying + discard), and the full game in title, field, and battle at sustained 30 fps with audio were validated.
  **Refs:** `/data/banana/easypsp/runtime/0.0.5` ; `port/ext/sms_gx/src/vk/glvk_device.cpp` ; `port/ext/sms_gx/src/gx_platform.cpp` ; `port/patches/series/272-fps-120.patch` ; `port/docs/BANANAOS-RGDS.md`
  **Status:** accepted (2026-12-22, closed 2026-12-23)

- **memory_key:** colosseum-distribution-portmaster-personal
  **Choice:** Package in PortMaster format for personal/self-distributed installation, without a PR to the official repo.
  **Discarded:** Submitting the port to PortMaster-New or PortMaster-MV as an official contribution.
  **Justification:** Nintendo decompilations go to multiverse and PortMaster rules reject AI-generated or unvetted decomps/recomps; the decomp repo describes itself as an AI decompilation.
  **Refs:** https://github.com/PortsMaster/PortMaster-New/blob/main/CONTRIBUTING.md ; https://github.com/PortsMaster-MV/PortMaster-MV-New/blob/main/AGENTS.md ; https://github.com/dougchansan/pkmn-colosseum
  **Status:** accepted

- **memory_key:** colosseum-target-profile
  **Choice:** RG DS non-Plus (3 GB) + BananaOS; 30 fps, `SMS_GX_SCALE=1`, 4:3, 640×480 on the upper screen, no HD/models/textures/FXAA/MSAA.
  **Discarded:** 60 fps/4× as on the PC port, use of the second screen, and primary support for other CFWs.
  **Justification:** The hardware is Cortex-A55 + Mali-G52; the PC port profile is too heavy and performance is the main risk.
  **Refs:** https://www.notebookcheck.net/Anbernic-RG-DS-Global-pricing-and-complete-specs-emerge-before-official-release.1150554.0.html ; https://github.com/Banalinux/BananaLinux
  **Status:** accepted

- **memory_key:** colosseum-perf-spike-gate
  **Choice:** Run a Linux arm64 build + device performance spike before full implementation; use its result as a decision gate: require sustained 30 fps in field and battle at 1x and 4:3, and if not reached, pause and decide optimizations or fallback (including the OrreDROID APK on stock Android).
  **Discarded:** Implementing the full backend and packaging before measuring fps.
  **Justification:** The main unknown is whether the native port sustains 30 fps on RK3568; measure it with minimal work and define a fallback if it fails.
  **Refs:** https://github.com/chasem-dev/orre-launcher/pull/681 ; https://github.com/dougchansan/pkmn-colosseum-recomp/blob/master/docs/pi4-performance-2026-08-20.md
  **Status:** accepted (gate met 2026-12-23: field 30.1–30.2, battle 30.3; see `colosseum-perf-gate-result`)

- **memory_key:** colosseum-perf-gate-result
  **Choice:** Optimize the Vulkan DRM port/renderer (without using the Android fallback): queued page flip, one-frame pipelined present, `sms_gx`/host with `-O3 -mcpu=cortex-a55`, GPU at 800 MHz, and CPU governor `performance` restored on exit.
  **Discarded:** Evaluating/migrating to the OrreDROID/stock Android fallback for the main target; leaving the gate below 30 fps.
  **Justification:** The initial spike measured title ~20, field ~14.6–26.4, and battle ~18–20 fps; with the optimizations the target profile (30 fps, 1x, 4:3, audio enabled) sustains field 30.1–30.2 fps and battle 30.3 fps (boot/title 44–60.7), with clean exit and correct rendering. The Android fallback remains only as optional task 1.3.
  **Refs:** `tasks.md` (1.2, 2.7, 4.2) ; `port/docs/BANANAOS-RGDS.md` ; `port/ext/sms_gx/src/vk/glvk_device.cpp`
  **Status:** accepted (2026-12-23)

- **memory_key:** colosseum-audio-sdl-null-name
  **Choice:** Keep audio enabled; fix the `SDL_GetDefaultAudioInfo` crash in `host/audio.c` by passing a real `char *name` and freeing it with `SDL_free`.
  **Discarded:** Leaving `COLO_AUDIO=0` as a permanent workaround; patching the system `libSDL2`.
  **Justification:** BananaOS's SDL 2.32.10 writes to `*name` without checking NULL (although the documentation allows NULL), causing SIGSEGV in `soundInit` (`libSDL2+0xcc260`, `str x0,[x23]`, `x23=0`). With the fix, audio outputs at 48000 Hz converting the game's 32 kHz blocks, without a crash.
  **Refs:** `port/host/audio.c` ; `tasks.md` (1.4)
  **Status:** accepted (2026-12-23)

- **memory_key:** colosseum-game-data-boundary
  **Choice:** The player supplies their GC6E01 rev 0 ISO (SHA-256 verified) at `colosseum/gamedata/GC6E01.iso` and the port reads it directly; game data is never versioned or distributed. Saves go in `$XDG_DATA_HOME/colo-port`.
  **Discarded:** Including the ROM/ISO or extracted assets in the repository or port package; extracting the ISO once to device data (would duplicate 1.4 GB and was not necessary).
  **Justification:** Direct ISO reading was validated on the RG DS with sustained 30 fps in field/battle; it avoids redistributing commercial data and respects the PortMaster rule that the player supplies their own data.
  **Refs:** `ROM/Pokemon Colosseum (USA).iso` ; https://github.com/PortsMaster/PortMaster-New/blob/main/CONTRIBUTING.md ; `port/docs/BANANAOS-RGDS.md`
  **Status:** accepted (reviewed 2026-12-23)

- **memory_key:** colosseum-portmaster-package
  **Choice:** PortMaster-format package in `port/portmaster/` (`Colosseum.sh` + `colosseum/` with `port.json`, `gameinfo.xml`, `README.md`, real 640×480 screenshot, `licenses/`), generated with `build_zip.sh` as `colosseum.zip`; the launcher uses `control.txt`/`mod_BananaOS.txt`/`get_controls` for the `retrogame_joypad` mapping and the pad is read natively through SDL_GameController (no gptokeyb), closing with `pm_finish`.
  **Discarded:** Submitting the port to the official PortMaster repository; bundling SDL2, Mali/EasyPSP drivers, or game data; using gptokeyb for a game with native gamepad support.
  **Justification:** Meets the PortMaster format and distribution restrictions (no symlinks, no game data, no bundled drivers). The zip was installed on the device preserving the ISO, and shelf launch, audio, title, `rc=0` exit, panfrost restoration, and return to the menu were validated.
  **Refs:** `port/portmaster/` ; `port/docs/BANANAOS-RGDS.md` ; `tasks.md` (3.1–3.3, 4.1)
  **Status:** accepted (2026-12-23)
