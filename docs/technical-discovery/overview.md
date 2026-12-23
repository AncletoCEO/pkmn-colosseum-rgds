---
node: overview
kind: overview
read_when: understanding the repository's purpose, its architecture, components and main journeys
generatedAt: '2026-12-23T16:29:00.677Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Overview

## Purpose

Native port of **Pokémon Colosseum (USA, GC6E01)** and **Pokémon XD: Gale of Darkness (USA,
GXXE01)** for the Anbernic RG DS (RK3568, 4× Cortex-A55, Mali-G52 2EE, 3 GB) running BananaOS,
on the **EasyPSP Mali Vulkan** runtime with its own DRM/KMS swapchain on the upper 640×480 panel,
ALSA audio, and two separate PortMaster packages (`colosseum.zip`, `xd.zip`). (declared:
`README.md`)

Starting point: the PC/Android port **OrreDROID / Orre Launcher** and the decompilations
`chasem-dev/pkmn-colosseum` (base pinned at `c2684d5dfc059603c7cb4c0063a9c383b5de8111`) and
`chasem-dev/Pokemon-XD-Decomp` (pin `919b71308ac76bf788b5ad8b67c8f7830793eaf1`). (declared:
`README.md`, `port/docs/BANANAOS-RGDS.md`)

State of the two packages (current release **`0.0.4-untested`**, containing both zips and their
`.sha256`): Colosseum is the validated 30 fps package — the New Game on a new save slot crash was
fixed in `0.0.4-untested`; XD is marked *untested/prerelease* and does not reach 30 fps (field
~24–27, battle ~18–23); its opening ship scene crash was fixed in `0.0.3-untested`. Older tags
(`0.0.1`–`0.0.3-untested`) are never rewritten. (declared: `README.md`,
`port/docs/BANANAOS-RGDS.md`, `aspec/changes/archive/2026-12-23-fix-colosseum-new-save-crash/proposal.md`)

## Architecture

The port **keeps console memory at its retail addresses**: the decompiled game code is compiled
with the Apple AArch64 ABI and linked into an image the host maps at its guest base; the host
replaces SDK/OS/audio/pads, and `ext/sms_gx` implements the GX/GD API over Vulkan. (declared:
`README.md`, `port/docs/DEVELOPMENT.md`)

| Component | Role | Key paths |
| --- | --- | --- |
| Decompilation (external) | Game source; this repo only pins the base commits and the patches | `port/patches/pkmn-colosseum-base.txt`, `port/patches/pkmn-xd-base.txt` |
| Host (C/C++ harness) | OS, DVD, VI, audio, pads, saves, port-only features (widescreen, battle speed, HD text/models) | `port/host/` (entry `port/host/main.c`) |
| Port-owned code | Replacements/extensions that belong to neither game nor SDK: `hsd_class_extra`, `os_alloc*`, `pbrfx`, `megafx`, `shadowaura` | `port/port_src/`, `port/port_include/` |
| Renderer | `sms_gx`: GX/GD API over Vulkan; on RG DS adds the DRM/KMS swapchain and the one-frame pipelined present | `port/ext/sms_gx/` |
| Port patches | Patch series applied to the decompilation, one purpose per patch | `port/patches/series/` (Colosseum), `port/patches/series-xd/` (XD), `port/patches/pkmn-colosseum-port.patch` (frozen) |
| Build tooling | Config/units/symbols, `befix.py`, `gen_build.py`, `link.py`, `link_macos.py`, rels, unit cache | `port/tools/` |
| Packaging and launchers | `build_zip.sh`, `Colosseum.sh`, `XD.sh`, `colosseum/` and `xd/` with `port.json`/`gameinfo.xml`/licences | `port/portmaster/` |
| Third-party extensions | mGBA (GBA core), dolphin_sdk/port_headers, THP, stb, audio_decoders, glslang/Vulkan, inter, adrenotools | `port/ext/` |
| Product specs | `aspec/specs/colosseum-rgds/spec.md`, `aspec/specs/pokemon-xd-rgds/spec.md` and three archived changes | `aspec/` |
| Operations docs | Developer guide, RG DS build/validation notes, PC-port notes, particle notes | `port/docs/DEVELOPMENT.md`, `port/docs/BANANAOS-RGDS.md`, `port/docs/PC-PORT.md`, `port/docs/pbr-particles.md` |

`aspec/` uses `schema: spec-driven-development` (`aspec/config.yaml`); the specs and archived
proposals/tasks are written in English with the `Requirement`/`Scenario`/`SHALL`/`WHEN`-`THEN`
keywords (observed).

## Main journeys

1. **Desktop build (Linux/macOS/Windows)**: `port/build.sh` (or `port/build.cmd` via MSYS2
   MINGW64) → `tools/env.sh` resolves compiler/zig/llvm-mingw → `cflags.py`, (XD: `configure.py`),
   `colo-tools/manifest.py`, `symbols.py`, `rels.py`, `units.py`, `unit_cache.py`, `decomp_patch.py
   apply`, `gen_build.py` → `ninja` of the game units → `check_calls.py` → CMake+Ninja of
   `ext/sms_gx` and `ext/gba_link` → `tools/link.py`. (observed)
2. **Device build (RG DS)**: same tree with a Linux arm64 cross toolchain and
   `-O3 -mcpu=cortex-a55` for `sms_gx` and the host; game units keep the decomp-matched `-O2`.
   Detail in `port/docs/BANANAOS-RGDS.md`. (declared)
3. **Packaging**: `port/portmaster/build_zip.sh all|colosseum|xd` copies the binary to
   `colosseum/colosseum.aarch64` or `xd/xd.aarch64`, rejects symlinks, and writes
   `port/build/colosseum.zip` / `xd.zip` with no game data and no drivers. (observed)
4. **Boot on device**: Ports shelf → `Colosseum.sh` or `XD.sh` → PortMaster helpers (`control.txt`,
   `mod_BananaOS.txt`, `get_controls`, `pm_platform_helper`, `pm_finish`) → `panfrost` →
   `mali_kbase` switch and the 30 fps / 1× / 4:3 profile → `exec` of the binary with the player's
   ISO → driver and governors restored on exit. Detail: `units/rgds-launcher.md`. (observed)
5. **ABI/varargs flow**: game objects use the Apple AArch64 ABI (variadic arguments on the stack);
   the host exposes `colo_v_GSlogWrite`/`colo_v_OSPanic` and `tools/link_macos.py` maps redefined
   imports to the `va_shims.s` thunks. Detail: `units/build-and-link.md`. (declared)
6. **Online battles**: both games run the whole battle and only the players' choices cross the
   network; `CHECK` and the digest in `host/onlinedigest.c` detect desynchronisation; the battle
   version (`COLO_BATTLE_VERSION`) travels in the room. Detail: `units/online-battles.md`.
   (declared)

## Language and documentation conventions

`AGENTS.md` (guardrails, project memory in `.ancleto/memory.db`, aspec flow, validations limited to
the commands declared in `PRODUCT.md`) is written in English; `PRODUCT.md` is still the
unfilled ancleto template (Node/TypeScript stack and `npm run *` commands that do not exist in
this repository — see `decisions.md` and `unknowns.md`). `aspec` artifacts are English.
