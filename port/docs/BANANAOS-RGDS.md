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
- **0.0.4-untested fix — New Game on a new save slot:** after the save-slot picker chose a
  new slot (`saves: the new game goes on slot 2`), Colosseum crashed with `SIGSEGV` at
  `libc.so.6+0x9d588` (`strlen(0x53)`), the same Apple vararg ABI mismatch that XD had. The
  Colosseum binary was rebuilt with the shared shims (`colo_v_GSlogWrite`,
  `colo_va_colo_GSlogWrite`) and arm64 crash-report fixes; no game code changed. Validated
  on the RG DS: New Game with slot 2 new + slot 1 saved (with `COLO_SAVES_PICK=0` and with
  pad input), New Game on an empty card, Continue/auto-save and save/reload in temporary
  save copies, and field/battle at **30.3 fps** each (`PYRITE TOWN` floor 15 and
  `PYRITE COLOSSEUM` floor 35), audio 48000 Hz, `rc=0`, panfrost restored.

## Pokémon XD: Gale of Darkness (second package, untested)

The same port tree builds Pokémon XD: Gale of Darkness (USA, GXXE01) with `COLO_GAME=xd`:

- Decomp: `chasem-dev/Pokemon-XD-Decomp` at the pinned commit
  `919b71308ac76bf788b5ad8b67c8f7830793eaf1` (no game files needed), configured with its
  `configure.py`; 550 game units / 554 game objects, 1108 ninja steps.
- Linux arm64 build with the same toolchain/host tuning (`-O3 -mcpu=cortex-a55` for
  `sms_gx`/host; game units keep the matching `-O2` backend): `build/xd`, ELF64 AArch64,
  81 MB, `fixups: 170`, 23 C++ static constructors; PAC instructions only in host/crt as in
  the working Colosseum binary.
- Runtime uses the same EasyPSP Mali Vulkan + DRM/KMS swapchain, deferred page flip,
  pipelined present, clip-distance fallback and SDL audio fix. XD shader cache is isolated
  under `$HOME/.cache/xd-port/sms-port` (1291 known programs); saves live in
  `$HOME/.local/share/colo-port/xd/card-a`.
- Validated on the RG DS: health warning, boot logo movies (`7d9`/`7da`), title screen
  (`window00900`), New Game entering the opening ship scene (floor `0x182`) **without**
  `COLO_SKIP_MOVIES`, field `POKéMON HQ LAB` (floor 141), menu floor 549 and battle `LOSTEN`
  (floor 549, ~26–30 fps); audio output `48000 Hz` converted from `32000 Hz`; clean-cache
  compile `all 1291 known programs made (...) in the background`; `rc=0` and panfrost
  restored. The XD package was installed from `xd.zip` alongside Colosseum with both ISOs
  preserved; metadata shows the full title and a real 640×480 screenshot.
- Opening ship scene crash fixed: the XD game objects are compiled for the arm64 **Apple**
  ABI, so variadic arguments are passed entirely on the stack, while host
  `colo_GSlogWrite`/`OSPanic` read them with AAPCS `va_list`; `peopleWaitSyncMotion`'s
  `GSlogWrite("[%s]...", __FUNCTION__, ...)` therefore read `x1 = 5` and crashed in
  `strlen(5)` inside `libc`. Host now exposes `colo_v_GSlogWrite`/`colo_v_OSPanic` and
  `tools/link_macos.py` maps redefined variadic imports (`colo_GSlogWrite` ← `GSlogWrite`)
  to `va_shims.s` Apple→AAPCS shims. Crash-report diagnostics were also fixed for arm64:
  `Machine.r[32]` (was 16, truncating registers) and `/proc/self/mem` fallback when
  `process_vm_readv` returns `ENOSYS`. The fixed build ran title → opening scene → field
  floor 141 → battle floor 549 cleanly with `rc=0`.
- Measurements with the target profile (`COLO_FPS=30`, 1×, 4:3, audio on): title ~60 fps;
  field ~24–27 fps; battle ~18–23 fps sustained (44–56 ms/frame). `SMS_GX_STATS=120` shows
  `sms_gx` CPU time 17–23 ms/frame (copies ~6 ms, vertex decode 7–8 ms, batches ~5 ms) plus
  game logic, with GPU wait ~4 ms. **The 30 fps gate is not met for XD.**
- Known limitation: Continue/load in XD now loads a copied slot 1/auto-save on the RG DS
  (`saves: slot 1 loaded`, `card: played on from the auto save`, `rc=0`); a complete
  post-load story route was not exercised in this baseline pass. Saves live under
  `$HOME/.local/share/colo-port/xd/card-a` and XD's directory and Colosseum's `card-a` remain
  separate.
- `xd.zip` is the second PortMaster package (`XD.sh` + `xd/`), first shipped in the untested
  `0.0.2-untested` release together with `colosseum.zip`; `0.0.3-untested` carried the XD
  opening crash fix and `0.0.4-untested` the Colosseum new-save crash fix. The published
  `0.0.1-untested`, `0.0.2-untested` and `0.0.3-untested` tags remain untouched.

## Regional ROM validation (USA and Europe)

The RG DS ports are built from the USA decompilations and enforce the USA disc IDs at
runtime: `host/dvd.c` compares the first six bytes of the disc against `GAME_ID`
(`GC6E01` for Colosseum, `GXXE01` for XD) and rejects any other ID before boot. The
European/PAL releases have different executables/layouts, not only different IDs:

- Colosseum: USA `GC6E01` (1875 FST files; DOL text section 0 size `0x2633a0`) vs EUR
  `GC6P01` (2009 files; `0x267f80`; localized files such as `cb_menu_fr.fsys`).
- XD: USA `GXXE01` (2565 files; DOL text section 0 size `0x2e6f80`) vs EUR `GXXP01`
  (2636 files; `0x2e8ee0`; localized files such as `battle_disk_doc_fr.fsys`).
- The pinned decompilations expose no `GC6P01`/`GXXP01` PAL configuration, and the
  build tools (`tools/game.py`, `env.sh`, `cflags.py`, `rels.py`) offer only the USA
  targets; bypassing the disc-ID check would still hit the USA address/REL layout.

| Game | Region | Disc ID | RG DS validation result |
| --- | --- | --- | --- |
| Pokémon Colosseum | USA | `GC6E01` | Supported; baseline validated (title/New Game/field/battle, audio, `rc=0`, panfrost restored) |
| Pokémon Colosseum | Europe (En,Fr,De,Es,It) | `GC6P01` | Unsupported; binary rejects the disc ID with `is not GC6E01 (GC6P01)`, `rc=1`, no boot |
| Pokémon XD: Gale of Darkness | USA | `GXXE01` | Supported (untested/prerelease); baseline validated |
| Pokémon XD: Gale of Darkness | Europe (En,Fr,De,Es,It) | `GXXP01` | Unsupported; binary rejects the disc ID with `is not GXXE01 (GXXP01)`, `rc=1`, no boot |

The RG DS rejection test used byte-exact header-preserving copies of the user-owned EUR
ISOs for the disc-ID gate; the full images cannot proceed past that gate in the current
USA build. When the expected USA ISO is absent and a known EUR ISO is present in
`gamedata/`, `Colosseum.sh`/`XD.sh` print a clear unsupported European/PAL message and
exit non-zero instead of the generic missing-ISO error; they never rename, modify, or
bypass the ISO. `COLO_LANGUAGE` language packs made from the European discs are a
separate localization feature for the **USA** disc, not European-ROM support. Japan is
out of scope for this validation.

## Game Boy Advance link (RG DS)

The base port's GBA link is exposed in both RG DS launchers and binaries on controller
socket 2. The user supplies files under `$GAMEDIR/gamedata/gba/` (never recommended in the
repo or packages):

- `gba2.sav` alone → virtual save-only GBA via `host/gba_virtual.c` (`COLO_GBA2_SAVE`
  only; no mGBA core, BIOS, or GBA screen; controller 1 drives the GBA side in trades).
- `gba2.gba` (takes precedence) → mGBA Game Pak (`COLO_GBA2` + `COLO_GBA2_SAVE`; optional
  `gba_bios.bin` → `COLO_GBA_BIOS`, otherwise built-in mGBA BIOS).
- Explicit `COLO_GBA2*`/`COLO_GBA_BIOS` overrides are preserved; `COLO_GBA1` is never set;
  no files leaves launch unchanged. Overrides and auto-detected paths are logged without
  reading save contents.

**Controls:** the RG DS `retrogame_joypad` SDL mapping from PortMaster includes
`back:b8` (`PAD_BACK`), so no `bindings.txt` override is needed. `Back` taps game/GBA focus
and holding ~1 second toggles GBA power; A/B/Start/L/R/D-pad/stick plus Z/X/Y Select work
the GBA; `COLO_GBA_VOLUME` sets mGBA volume. Save protection remains the base behavior:
backup before first power-on to `$XDG_DATA_HOME/colo-port/gba-backups/` (or
`COLO_GBA_BACKUPS`, max 20 per save), atomic virtual save write and mGBA flush.
`COLO_GBA_TRADE_ANYTIME=0` restores original story-gated Trade Center availability;
default is trade-anytime in both games. There is no physical GBA backend.

**Lower panel (`COLO_GBA_SCREEN=bottom`, mGBA only):** the DRM probe confirmed two
independent CRTCs: `DSI-2` connector 76/encoder 75/CRTC 72 (upper, used by the Vulkan
game swapchain) and `DSI-1` connector 74/encoder 73/CRTC 71 (lower), both connected at
640×480@60. `gx_gba_bottom.cpp` adds an opt-in CPU dumb-buffer presenter on the existing
DRM master (`glvk::drmMasterFd()`), using `DRM_FORMAT_XRGB8888` and `drmModeSetCrtc` on
CRTC 71 while the game remains on `DSI-2`. It scales/letterboxes the `240×160` mGBA frame
(2×, 480×320 centered), draws a caption/status band, updates while the GBA is on, and
restores the previous DSI-1 CRTC/mode at shutdown. If `DSI-1`, an independent CRTC, or the
DRM fd is unavailable, or the option is off, the existing upper-screen overlay is used.
Virtual save-only mode never initializes the lower presenter.

**Validation performed in this change (RG DS):**

- Launcher auto-detection for virtual and mGBA modes, backup creation, and virtual mode
  startup (`[gba] 2: virtual, from the save: TIGER's Emerald`) with no mGBA/BIOS/screen.
- Complete Colosseum virtual Trade Center trade using floor `0x394` (`gbaTradeRun`):
  `0x99` trainer/party upload, `0x55` trade upload, `traded: party slot 0 gets species 197
  (No. 197)`, `the save is written`, backup intact and `.sav` hash changed. The test save
  was a temporary copy with Emerald `POKECENTER_SAVEWARP` set to satisfy the game's
  "saved at a Pokémon Center" check; original saves were untouched.
- mGBA launch on RG DS (`[gba] 2: Game Pak ... POKEMON EMERRE`), save backup, and lower
  screen acquisition (`GBA bottom: DSI-1 connector 74 crtc 71 640x480`) with no errors and
  clean exit.
- XD real save copy loaded via Continue to `POKéMON HQ LAB` (floor 0x8d/141); XD test trade
  opened window `0x52`. Completed virtual/mGBA trade for XD, Battle Mode link,
  registration/Poké Coupon flows, lower-panel mGBA trade/audio/controls, and performance
  measurements remain pending/known limitations of this change's validation scope. GCI
  saves in `ROM/` were not loadable by the USA build (XD GCI is PAL `GXXP01`).

## Known limitations

- Requires BananaOS's EasyPSP Mali runtime; no GLES 3.1 fallback is implemented. If the
  runtime is missing, the launcher logs the requirement and exits instead of presenting a
  black screen.
- The game output stays 640×480 on the upper panel; the lower panel is used only for the
  opt-in mGBA picture with `COLO_GBA_SCREEN=bottom` (see Game Boy Advance link).
- The package is self-distributed (PortMaster format); it is not submitted to the official
  PortMaster repositories (Nintendo decomp/recomp policy). No game data is included.
