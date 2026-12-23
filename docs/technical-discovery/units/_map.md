---
node: units/_map
kind: router
read_when: locating a repository unit, its purpose, its entry point and the dossier that covers it
generatedAt: '2026-12-23T16:29:00.677Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Unit map

| Unit | Purpose | Entry point | Dossier |
| --- | --- | --- | --- |
| `port/portmaster/` | PortMaster launchers (`Colosseum.sh`, `XD.sh`), `port.json`/`gameinfo.xml` metadata, per-package README and licences, packaging script `build_zip.sh` | `port/portmaster/build_zip.sh`, `port/portmaster/Colosseum.sh` | `units/rgds-launcher.md` |
| `port/ext/sms_gx/` | GX/GD renderer over Vulkan shared with the Super Mario Sunshine port; on RG DS adds the DRM/KMS swapchain, pipelined present and the `gl_ClipDistance` fallback | `port/ext/sms_gx/src/vk/glvk_device.cpp`, `port/ext/sms_gx/src/gx_shader.cpp` | `units/rgds-launcher.md` (device part only) |
| `port/tools/` (linking) | `link.py`, `link_macos.py`, `symbols.py`, `gen_build.py`, `befix.py`; building the game image and the variadic ABI contract | `port/tools/link.py`, `port/tools/link_macos.py` | `units/build-and-link.md` |
| `port/host/` (ABI/boot) | `main.c`, `sdk.c`, `crash.c`, `os.c`, `vi.c`: boot, SDK calls, crash reporting and the `colo_v_*` shims | `port/host/main.c`, `port/host/sdk.c` | `units/build-and-link.md` |
| `port/host/online.c`, `port/host/xd/online.c`, `port/host/mp_socket.cpp`, `port/host/mp_net.cpp`, `port/host/onlinedigest.c`, `port/host/battleversion.h` | Online battles between two games and spectators, battle version and synchronisation digest | `port/host/online.c` | `units/online-battles.md` |
| `port/tools/online_relay.py` | Local TCP relay replacing the launcher and its room to test online battles | `port/tools/online_relay.py` | `units/online-battles.md` |
| `port/host/` (rest) | OS/DVD/VI/audio/pad emulation, saves and auto saves, port features (widescreen, battle speed, HD text/models, cheats, randomizer), shader warm-up key lists | `port/host/audio.c`, `port/host/pad.cpp`, `port/host/settings.c`, `port/host/shader_keys.inc` | no dossier |
| `port/host/xd/` | XD-specific variants of the host pieces (including `shader_keys.inc`) | `port/host/xd/` | no dossier |
| `port/port_src/`, `port/port_include/` | Port-owned code attributable to neither game nor SDK (`os_alloc*`, `hsd_class_extra`, `pbrfx`, `megafx`, `shadowaura`, `va_shims.s` shims) | `port/port_src/os_alloc.c` | `units/build-and-link.md` (`va_shims` only) |
| `port/patches/` | Patch series for the decompilation (`series/` for Colosseum, `series-xd/` for XD), frozen `pkmn-colosseum-port.patch`, base pins and per-game port manifests | `port/tools/decomp_patch.py`, `port/patches/series/` | no dossier (rules in `decisions.md`) |
| `port/ext/mgba/`, `port/ext/gba_link/` | mGBA core and its wrapper for the host's GBA link | `port/ext/gba_link/CMakeLists.txt`, `port/host/gba.c` | no dossier |
| `port/ext/sms_thp/`, `port/ext/dolphin_sdk/`, `port/ext/port_headers/` | THP decoders and Dolphin SDK headers | `port/ext/sms_thp/README.md` | no dossier |
| `port/ext/audio_decoders/`, `port/ext/stb/`, `port/ext/inter/`, `port/ext/adrenotools/` | Third parties with their own licence (MP3/FLAC/WAV, stb, Inter font, AdrenoTools) | `port/ext/*/README.md` | no dossier |
| `port/tools/regress/`, `port/tools/oracle/` | Deterministic regression suite with a baseline and the Dolphin oracle | `port/tools/regress/regress.py`, `port/tools/oracle/oracle.py` | no dossier (see `setup.md`) |
| `port/tools/colo-tools/`, `port/tools/colo-texall/`, `port/tools/pbr2pkx/`, `port/tools/gen4/`, `port/tools/gen6/`, `port/tools/gen7/`, `port/tools/sets/`, `port/tools/gx/` | Disc/texture extractors, PBR model conversion, per-generation data tables and trainer sets, shader-key records | `port/tools/colo-tools/manifest.py`, `port/tools/pbr2pkx/README.md`, `port/tools/gx/shader_keys.py` | no dossier |
| `port/tools/ci/`, `port/.gitlab-ci.yml` | Desktop Linux x86_64 CI build and artifacts (includes `aarch64-linux-gnu.cmake` and `linux-arm64-cross.sh`) | `port/.gitlab-ci.yml`, `port/tools/ci/linux-build.sh` | no dossier |
| `port/tools/ios_*`, `port/tools/android_*` | iOS/Android tooling inherited from the OrreDROID tree | `port/tools/ios_deps.sh`, `port/tools/android_apk.py` | no dossier |
| `aspec/` | Product specs for both ports (`aspec/specs/`), archived changes with proposal/spec/tasks, and spec-driven configuration | `aspec/specs/colosseum-rgds/spec.md`, `aspec/specs/pokemon-xd-rgds/spec.md` | no dossier (rules in `decisions.md`) |
| `port/docs/` | Developer guide, RG DS build/validation notes, PC-port and particle notes | `port/docs/DEVELOPMENT.md`, `port/docs/BANANAOS-RGDS.md` | evidence source for the whole seed |
| `ROM/`, `port/build/` | Player ISOs and build artifacts | — | not covered (ignored by Git; see `unknowns.md`) |

Every unit without a dossier is described here with its purpose and entry point; to confirm a
specific detail, read the path cited in the table.
