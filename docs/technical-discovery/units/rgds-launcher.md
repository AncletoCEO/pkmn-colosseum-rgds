---
node: units/rgds-launcher
kind: dossier
read_when: questions about the RG DS launcher, the GPU driver switch, the performance profile and the PortMaster packaging
covers: [launcher, GPU driver switch, 30 fps profile, PortMaster packaging, save and cache isolation]
sources: ["port/portmaster/**", "port/ext/sms_gx/**"]
sourcesSha: 61a03efb9a1f4387
generatedAt: '2026-12-23T16:29:00.677Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# RG DS launcher and PortMaster packaging

## Purpose

Start the native binary on BananaOS with the Mali Vulkan runtime and its own DRM/KMS output, set
the target profile (30 fps, 1× internal, 4:3, 640×480) and return the system (driver and
governors) to its original state on exit. Each game has its own package and launcher so both can
be installed side by side without sharing saves or caches. (declared: `README.md`,
`port/portmaster/*/README.md`)

## Relevant journey

1. The Ports shelf runs `Colosseum.sh` (or `XD.sh`) from `/data/roms/ports/`.
2. `HOME=/data/home` and the `XDG_*` variables are set; `XD.sh` also exports
   `XDG_CACHE_HOME=${XD_CACHE_HOME:-$HOME/.cache/xd-port}`. All output goes to the log
   `$HOME/colo-run.log` (`$HOME/xd-run.log` for XD). (observed)
3. The PortMaster folder is looked up and `control.txt` and `mod_${CFW_NAME}.txt` (BananaOS) are
   sourced; `get_controls` builds the pad mapping (`SDL_GAMECONTROLLERCONFIG` and
   `COLO_CONTROLLER_DB`), `pm_platform_helper` is called and, on exit, `pm_finish`. `gptokeyb` is
   not started. (observed)
4. Hard checks: if the binary `$GAMEDIR/colosseum.aarch64` / `xd.aarch64` or the ISO
   `gamedata/GC6E01.iso` / `GXXE01.iso` is missing, the launcher prints a message and exits 1.
   (observed)
5. Driver: `panfrost` is unloaded and `mali_kbase.ko` is loaded from the EasyPSP runtime
   (`/data/banana/easypsp/runtime/<ver>`, version read from `/data/banana/easypsp/current`); if the
   runtime is missing it aborts (never a black screen). With `MALI_ACTIVE=1` it exports
   `LD_LIBRARY_PATH`, `VK_ICD_FILENAMES` and `VK_DRIVER_FILES` and sets `governor=performance`,
   `max_freq=800 MHz`, `power_policy=coarse_demand` and CPU `performance`. (observed)
6. Exported profile: `SMS_GX_BACKEND=vulkan`, `SMS_VK_DRM=1`, `COLO_FPS=30`, `SMS_GX_SCALE=1`,
   `COLO_WIDESCREEN=4:3`, `COLO_HD_MODELS=0`, `COLO_HD_TEXT=0`, `SMS_ANISO=0`,
   `SMS_TEXTURE_PACK_MB=0`, `COLO_FPS_LOG=1`, `COLO_DISC=$ISO`, `SDL_VIDEODRIVER=offscreen`,
   `SDL_KMSDRM_FIRST=${BANANA_TOP:-DSI-2}`. (observed)
7. `cd "$GAMEDIR"` and `exec` of the binary with the ISO as argument; `rc` is logged, `pm_finish`
   is called and the launcher exits with that `rc`. The `restore_gpu` trap (EXIT/INT/TERM/HUP)
   restores governors and `max_freq`, unloads `mali_kbase` and reloads `panfrost`. (observed)
8. Presentation: the launcher draws nothing; `port/ext/sms_gx/src/vk/glvk_device.cpp` takes DRM
   master, connector 76 / CRTC 72 (DSI-2, 640×480), imports 3 dumb buffers as linear dma-bufs,
   registers FBs with `drmModeAddFB2WithModifiers` and does a deferred page flip with a one-frame
   pipelined present. (declared: `port/docs/BANANAOS-RGDS.md`)

## Rules, contracts and risks

- **Packaging** (`port/portmaster/build_zip.sh`): modes `all` (default), `colosseum`, `xd` and the
  legacy form `<bin> <out.zip>`. It copies the binary to `<game>/<colosseum|xd>.aarch64`, sets
  permissions (755 directories/script/binary, 644 files), **rejects symlinks**, and compresses with
  Python's `zipfile` with fixed timestamps `2026-01-01 00:00:00` (reproducible package).
  (observed)
- **Metadata**: `port.json` version 4 with `items` (`Colosseum.sh`+`colosseum/`, `XD.sh`+`xd/`),
  `attr.porter: ["ancleto"]`, `arch: ["aarch64"]`, `availability: "free"` and declared `reqs`
  (BananaOS with the EasyPSP runtime + own ISO). (observed)
- **Isolation**: Colosseum saves in `$HOME/.local/share/colo-port`; XD in
  `$HOME/.local/share/colo-port/xd/card-a` with its `XDG_CACHE_HOME=$HOME/.cache/xd-port`.
  Packages carry no game data, no SDL2 and no drivers. (declared)
- **System risk**: the launcher swaps kernel modules and governors; a termination its trap cannot
  catch may leave `mali_kbase` loaded and the `performance` profile active. (inferred)
- **Hard dependency**: without the EasyPSP runtime there is no Vulkan output and no GLES 3.1
  fallback; the second panel stays off. (declared: `README.md`)
- **Cache inconsistency**: `README.md` documents `$HOME/.cache/sms-port` for Colosseum and
  `$HOME/.cache/xd-port/sms-port` for XD, while `port/run.sh` (desktop) overrides
  `SMS_GX_SHADER_CACHE` to `$HOME/.cache/colo-port/gx-programs.bin`; `XD.sh` exports
  `XDG_CACHE_HOME=$HOME/.cache/xd-port`. See `unknowns.md`. (conflicting)
- **Distribution**: packages are self-distributed in PortMaster format; they are not submitted to
  the official repositories. (declared)

## Key paths

| Path | Role |
| --- | --- |
| `port/portmaster/Colosseum.sh` | Colosseum launcher: driver, profile and execution |
| `port/portmaster/XD.sh` | XD launcher: the same plus `XDG_CACHE_HOME=$HOME/.cache/xd-port` and its own log |
| `port/portmaster/build_zip.sh` | Writes `port/build/colosseum.zip` and `port/build/xd.zip` |
| `port/portmaster/colosseum/port.json`, `port/portmaster/xd/port.json` | Package metadata (version 4) |
| `port/portmaster/colosseum/gameinfo.xml`, `port/portmaster/xd/gameinfo.xml` | Ports shelf metadata |
| `port/portmaster/*/licenses/` | MIT licence of the port and `THIRD-PARTY.md` |
| `port/portmaster/colosseum/README.md`, `port/portmaster/xd/README.md` | Requirements, installation, saves, measured performance |
| `port/ext/sms_gx/src/vk/glvk_device.cpp` | DRM/KMS swapchain and page flip |
| `port/ext/sms_gx/src/gx_shader.cpp` | `v_clip`+`discard` fallback when `shaderClipDistance=0` |
| `port/host/audio.c` | `SDL_GetDefaultAudioInfo` NULL-`name` workaround (SDL 2.32.10) |
| `port/docs/BANANAOS-RGDS.md` | Device build/validation record and layout |
