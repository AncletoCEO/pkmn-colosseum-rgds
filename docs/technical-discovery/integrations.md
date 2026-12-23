---
node: integrations
kind: integrations
read_when: understanding the port's external systems, observable contracts and private dependencies
generatedAt: '2026-12-23T16:29:00.677Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Integrations and external dependencies

## Device (RG DS / BananaOS)

| System | Observable contract | Paths |
| --- | --- | --- |
| EasyPSP Mali Vulkan | Runtime at `/data/banana/easypsp/runtime/<ver>` (the launcher reads `/data/banana/easypsp/current`; the recorded version is `0.0.5`) with `mali_kbase.ko`, `libMaliVulkan.so.1`, `libvulkan.so.1`, `mali.json`; injected through `LD_LIBRARY_PATH`, `VK_ICD_FILENAMES` and `VK_DRIVER_FILES`. Missing ⇒ the launcher logs the requirement and exits with code 1 (no black screen). | `port/portmaster/Colosseum.sh`, `port/portmaster/XD.sh`, `port/docs/BANANAOS-RGDS.md` |
| Kernel modules / DVFS | `rmmod panfrost` → `insmod mali_kbase.ko`; `governor=performance`, `max_freq=800000000`, `power_policy=coarse_demand` on `/sys/class/devfreq/fde60000.gpu` and `scaling_governor=performance` on CPU policy0; all restored on exit (trap `EXIT`). | `port/portmaster/Colosseum.sh`, `port/portmaster/XD.sh` |
| DRM/KMS | Own swapchain inside `sms_gx`: takes DRM master, connector 76 / CRTC 72 (DSI-2, 640×480), 3 dumb buffers imported as linear dma-bufs, `drmModeAddFB2WithModifiers`, deferred page flip and a one-frame pipelined present; `VK_KHR_display` enumerates no displays and `vkGetMemoryFdKHR` crashes in `libmali`. SDL runs with `SDL_VIDEODRIVER=offscreen` for events/input only. | `port/ext/sms_gx/src/vk/glvk_device.cpp`, `port/portmaster/Colosseum.sh` |
| Capability `shaderClipDistance=0` | Fallback `v_clip` + `discard` and `early_fragment_tests` disabled on those shaders to avoid the `libmali` crash on `gl_ClipDistance` (`+0x1ca3cd0`). | `port/ext/sms_gx/src/gx_shader.cpp` |
| Audio ALSA/SDL2 2.32.10 | Game blocks at 32 kHz resampled to 48 kHz; workaround in `port/host/audio.c` for the NULL `name` of `SDL_GetDefaultAudioInfo`. The packages bundle no SDL2 and no drivers. | `port/host/audio.c`, `port/portmaster/Colosseum.sh` |
| Panel / display | 640×480 output on the upper panel (`BANANA_TOP`, default `DSI-2`); the second panel stays off, with no GLES fallback. | `port/portmaster/Colosseum.sh`, `README.md` |

## PortMaster (launcher integration)

- The launcher looks for PortMaster in `/opt/system/Tools/PortMaster/`, `/opt/tools/PortMaster/`,
  `$XDG_DATA_HOME/PortMaster/`, `$SELF/PortMaster`, `/data/roms/ports/PortMaster/`,
  `/roms/ports/PortMaster/`; it sources `control.txt` and `mod_${CFW_NAME}.txt` (BananaOS), uses
  `get_controls`, `sdl_controllerconfig`/`SDL_GAMECONTROLLERCONFIG_FILE` (`COLO_CONTROLLER_DB`),
  `pm_platform_helper` and `pm_finish`. `gptokeyb` is not used: the `retrogame_joypad` pad is read
  through SDL_GameController. (observed: `port/portmaster/Colosseum.sh`, `XD.sh`)
- Package metadata: `port.json` (version 4, `items`, `attr.title`, `porter: ["ancleto"]`,
  `arch: ["aarch64"]`, `availability: free`, declared `reqs`) and `gameinfo.xml`; 640×480
  screenshot and per-package licences. (observed: `port/portmaster/colosseum/port.json`,
  `port/portmaster/xd/port.json`)

## Orre Launcher (private dependency, outside the repository)

- **Local link**: the launcher listens on `127.0.0.1` and passes `COLO_LINK=port:token`; the game
  connects at boot and greets with `hello link=1 token=... game=colosseum|xd caps=...`. Text-line
  protocol `verb key=value\n` with `bytes=N` for data. `COLO_LINK_FILE` re-links to a new launcher.
  Everything runs on the game thread (`port/host/vi.c` → `colo_launcher_frame`). (declared:
  `port/host/launcherlink.h`, `port/host/launcherlink.c`)
- **Online battle room** (launcher): carries the lines between games and spectators; the battle
  version travels in the room (`colosseum-battle-N`, `xd-battle-N`, `cross-battle-N`, per the
  launcher's `src/online.js`). Without the launcher, this repo provides
  `port/tools/online_relay.py` as a local substitute. (declared: `port/host/battleversion.h`)

## Network (online battles inside the port)

- Non-blocking UDP socket, dual stack IPv6/IPv4 where the system allows it
  (`port/host/mp_socket.cpp/.h`, `port/host/mp_net.cpp`); it listens on loopback only by default
  because the launcher forwards the other players' packets. (observed)
- Each choice carries the battle's random state (`CHECK`) and a digest of what the battle shows
  (`d=`: HP, status, items, stat stages, conditions, weather; `port/host/onlinedigest.c`); a
  divergence ends the battle as out of sync. (declared: `port/docs/DEVELOPMENT.md`)
- Host cookies use SipHash-2-4 with a secret key held in memory; it is not a versioned secret.
  (observed)

## Decompilations and upstream (build dependencies)

| Origin | Use | Pin / reference |
| --- | --- | --- |
| `chasem-dev/pkmn-colosseum` | Colosseum game source; the build patches it with `port/patches/series/` and `pkmn-colosseum-port.patch` | base commit `c2684d5dfc059603c7cb4c0063a9c383b5de8111` (`port/patches/pkmn-colosseum-base.txt`, `README.md`) |
| `chasem-dev/Pokemon-XD-Decomp` | XD game source; configured with its `configure.py`, no game files needed | `919b71308ac76bf788b5ad8b67c8f7830793eaf1` |
| `chasem-dev/sms-pc-port` (`ext/sms_gx`, `port_headers`) | GX/GD renderer over Vulkan and its headers | `port_headers` at `40f26ac7ce5addba299ce817f636d0eca677162c`; see `README.md` |
| `chasem-dev/sms-english` (Dolphin SDK/THP) | `dolphin_sdk` headers and THP decoders (`port/ext/sms_thp`) | `967436b8c623834d38a57d34923775f45eca8861` (CC0) |
| mGBA (`port/ext/mgba`, via `port/ext/gba_link`) | GBA core for the GBA link (`port/host/gba.c`) | `port/tools/vendor_mgba.sh` |
| `tools/pbr2pkx` | Conversion of Pokémon Battle Revolution models/effects; includes `downloads.json` | `port/tools/pbr2pkx/README.md` |
| `nothings/stb`, `mackron/dr_libs`, glslang, Vulkan-Headers/VMA/volk, adrenotools, Inter font | Third-party components with their own licence inside `port/ext/` | `README.md`, `port/ext/*/README.md` |
| SDL_GameControllerDB | Controller database used by PortMaster | `README.md` |

## External development tools

- **Dolphin with memory trace** (modified `dolphin-emu/dolphin`) as oracle: `DOLPHIN_ORACLE`
  (default `~/dolphin-oracle`); compares the retail game's memory against the port.
  (declared: `port/docs/DEVELOPMENT.md`, `port/tools/oracle/oracle.py`)
- **GitLab CI**: image `ubuntu:24.04`, installs `build-essential cmake git python3
  python3-venv rsync ca-certificates libsdl2-dev libegl-dev file` and publishes
  `build/colosseum-linux-x86_64.tar.gz` / `build/xd-linux-x86_64.tar.gz` as artifacts; runs only
  on the default branch. It does not build the RG DS aarch64 binary. (observed:
  `port/.gitlab-ci.yml`, `port/tools/ci/linux-build.sh`)
- **Downloads at build time**: `port/tools/env.sh` fetches `llvm-mingw-20250114` (Windows) or
  `zig 0.14.1` (macOS/Linux) into `port/build/deps/` with `sha256sum` verification;
  `port/tools/ios_deps.sh` and `port/tools/macos_deps.sh` do the same for other targets.
  (observed)
