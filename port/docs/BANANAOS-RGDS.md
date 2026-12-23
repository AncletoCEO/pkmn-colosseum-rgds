# Pokémon Colosseum on BananaOS (Anbernic RG DS)

This is the device build and validation record for the native aarch64 port on the RG DS
(RK3568, 4× Cortex-A55 @ 2.0 GHz, Mali-G52 2EE, 3 GB RAM, BananaOS 0.8.1).

## Renderer / display

BananaOS exposes OpenGL ES 3.1 through Panfrost but no Vulkan it can use, and its SDL2
KMSDRM cannot create Vulkan surfaces. The port therefore uses the **EasyPSP Mali Vulkan
runtime** (`/data/banana/easypsp/runtime/0.0.5`: `mali_kbase.ko`, `libMaliVulkan.so.1`,
`libvulkan.so.1`, `mali.json`) and a **DRM/KMS scanout swapchain** inside `sms_gx`:

- The launcher unloads `panfrost`, loads `mali_kbase.ko`, and restores both (plus CPU/GPU
  governors and GPU max frequency) on exit.
- `port/ext/sms_gx/src/vk/glvk_device.cpp` takes DRM master, picks connector 76 / CRTC 72
  (DSI-2, 640×480), creates 3 dumb-buffer images imported as linear dma-bufs, adds FBs with
  `drmModeAddFB2WithModifiers`, sets the CRTC, and page-flips.
- SDL2 runs with `SDL_VIDEODRIVER=offscreen` for input/events; the display is driven by the
  DRM swapchain.
- Mali reports `shaderClipDistance=0`; the port uses the `v_clip` varying + `discard`
  fallback (`port/ext/sms_gx/src/gx_shader.cpp`) and disables `early_fragment_tests` on those
  shaders. Pipelines with `gl_ClipDistance` otherwise crash `libmali` at `+0x1ca3cd0`.
- `VK_KHR_display` enumerates no displays on this device and `vkGetMemoryFdKHR` (export)
  crashes in `libmali`, hence the dumb-buffer import path.

## Audio

The launcher enables audio by default (no `COLO_AUDIO=0`). On this BananaOS, SDL 2.32.10's
`SDL_GetDefaultAudioInfo` writes through its `name` argument without checking for NULL
(documented as nullable), which SIGSEGV'd during `soundInit` on `mainGameThread`. The fix in
`port/host/audio.c` passes a real `char *default_name` and frees it. Verified output:
`audio: output at 48000 Hz, converted from 32000 Hz` (32 kHz game blocks resampled by the
port), no crash.

## Performance

The original spike was below the 30 fps gate because the Vulkan DRM path waited synchronously
for each page flip and each GPU submission. Fixes:

1. **Deferred page flip**: `drmPresent` queues a flip instead of blocking; the previous
   pending flip is waited at the start of the next present.
2. **One-frame pipelined present**: `presentFrame` submits the current frame and presents the
   previously submitted image after waiting its GPU serial, hiding the GPU wait behind the
   next frame's CPU work. The pending page flip is waited before reusing a swapchain image.
3. **Build/profile tuning**: `sms_gx` and the host are compiled with
   `-O3 -mcpu=cortex-a55` (game objects stay on the matching `-O2` backend); the launcher sets
   the GPU to 800 MHz (performance governor, `coarse_demand`) and CPU policy to
   `performance`, restoring the originals on exit.

Measured on device with the target profile (`COLO_FPS=30`, `SMS_GX_SCALE=1`,
`COLO_WIDESCREEN=4:3`, HD/FXAA/MSAA/aniso off, audio on):

| Scene | Sustained FPS |
|---|---|
| Boot / title/menu | 44–60.7 |
| Field (`PYRITE TOWN`, floor 15) | 30.1–30.2 |
| Field (heavy 330 draws/frame) | 30.1–30.2 after the pipelined present |
| Battle (`PYRITE COLOSSEUM`, floor 35) | 30.3 |

The 30 fps gate is met in field and battle with the target profile; boot/title runs faster.
Cache-clean shader compile (`all 1099 known programs made in the background`, `rc=0`) still
works with the final build.

## Build notes

Device build uses the Linux arm64 cross toolchain (WSL/Ubuntu cross-root and Zig's clang 19.1.7
for game units). The essential flags/fixes in the tree:

- `port/tools/link.py`: export weak undefined symbols (`__start_colo_fixups` /
  `__stop_colo_fixups`) so the host applies the 44 static-pointer fixups; without them
  `ntscModes`/`GSgfxVideoVsyncRate` stayed zero and boot froze on a black screen.
- `port/patches/series/272-fps-120.patch`: avoids ARMv8.3 PAC instructions on Cortex-A55.
- `port/host/audio.c`: SDL default-audio-info NULL-name workaround.
- `port/ext/sms_gx/src/vk/glvk_device.cpp`: DRM/KMS swapchain, deferred flip and pipelined
  present.
- `sms_gx` CMake and host `COLO_HOST_CFLAGS` use `-O3 -mcpu=cortex-a55` for the RG DS build
  (host flags are appended after the default `-O2`, so the last flag wins).

Example environment used by the spike build:

```sh
# sms_gx (clean configure or pass to CMake):
-DCMAKE_C_FLAGS_RELWITHDEBINFO="-O3 -g -DNDEBUG -mcpu=cortex-a55"
-DCMAKE_CXX_FLAGS_RELWITHDEBINFO="-O3 -g -DNDEBUG -mcpu=cortex-a55"
# host (after removing stale host objects so link.py recompiles them):
COLO_HOST_CFLAGS="-I$CROSS/usr/include -I$CROSS/usr/include/aarch64-linux-gnu -O3 -mcpu=cortex-a55"
```

The game units are still built with the decompilation-compatible `-O2` backend; a full
game-unit `-O3` rebuild is not needed for the 30 fps gate.

## Packaging and runtime layout

`port/portmaster/` contains the PortMaster-format package sources:

- `Colosseum.sh`: launcher installed at `/data/roms/ports/Colosseum.sh`.
- `colosseum/`: metadata (`port.json`, `gameinfo.xml`, `README.md`, `screenshot.png`,
  `licenses/`) installed at `/data/roms/ports/colosseum/`.
- `build_zip.sh`: copies `port/build/colosseum` to `colosseum/colosseum.aarch64` and writes
  `port/build/colosseum.zip` (no symlinks, no game data, no SDL/drivers).

Runtime layout on the device:

```
/data/roms/ports/Colosseum.sh
/data/roms/ports/colosseum/colosseum.aarch64
/data/roms/ports/colosseum/gamedata/GC6E01.iso   # player-supplied ISO (direct read)
/data/roms/ports/colosseum/port.json, gameinfo.xml, README.md, screenshot.png, licenses/
```

The port reads `gamedata/GC6E01.iso` directly (no one-time extraction); direct ISO reads were
validated at sustained 30 fps and avoid duplicating 1.4 GB on the device. Saves, settings and
auto saves live in `$HOME/.local/share/colo-port` (`/data/home/.local/share/colo-port`).

The launcher sources PortMaster's `control.txt` and `mod_BananaOS.txt`, calls `get_controls`
to build the RG DS `retrogame_joypad` mapping (exported as `SDL_GAMECONTROLLERCONFIG` and
passed as `COLO_CONTROLLER_DB`), plays the pad natively through SDL_GameController (no
gptokeyb), and calls `pm_finish` after the game exits so the Ports shelf returns.

## Validation performed (2026-12-22/23)

- Boot → movies (`tpc.thp`, `gs_logo.thp`) → title (`PRESS START`) rendered, with audio.
- Scripted input (`START|A` every 30 reads) drove title → new game → Outskirt Stand
  (field, floor 1), proving the input path and new-game flow.
- `COLO_TEST_STORY=1300:1027` reached Pyrite Town (field, floor 15);
  `COLO_TEST_BATTLE=2800:1` reached battle in Pyrite Colosseum (floor 35, `SNAGEM HEAD LEINE`
  / `ZIGZAGOON`). Window/XFB captures confirmed correct rendering.
- Auto saves were written under `/data/home/.local/share/colo-port/card-a/auto/` during field
  and battle transitions.
- Package zip installed over the device preserving the user ISO; launch from the Ports shelf
  reached the title with audio, exited `rc=0`, restored `panfrost` and logged `pm_finish`.

## Known limitations

- Requires BananaOS's EasyPSP Mali runtime; no GLES 3.1 fallback is implemented. If the
  runtime is missing, the launcher logs the requirement and exits instead of presenting a
  black screen.
- The second display stays off; output is 640×480 on the upper panel.
- The package is self-distributed (PortMaster format); it is not submitted to the official
  PortMaster repositories (Nintendo decomp/recomp policy). No game data is included.
