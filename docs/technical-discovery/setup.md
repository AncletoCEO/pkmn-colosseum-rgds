---
node: setup
kind: setup
read_when: preparing the environment or running the main build, run, packaging and test commands
generatedAt: '2026-12-23T16:29:00.677Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Setup

## Prerequisites (observed / declared)

- **Desktop build**: POSIX shell, `cmake`, `ninja`, Python 3; the script downloads the `clang 19`
  that compiles the game (llvm-mingw 20250114 on Windows, zig 0.14.1 on macOS/Linux) into
  `port/build/deps/`. Windows uses MSYS2 MINGW64 (`port/build.cmd`, `MSYS2_ROOT` default
  `C:\msys64`). (declared: `port/tools/env.sh`, `port/build.sh`, `port/build.cmd`)
- **Decompilation**: sibling checkout of the decomp (`../pkmn-colosseum` by default, `DECOMP`);
  Colosseum needs `orig/GC6E01` and `ninja build.ninja` run once; XD uses its own `configure.py`.
  (declared: `port/build.sh`, `port/tools/env.sh`)
- **Device build**: Linux arm64 cross toolchain (cross-root in WSL/Ubuntu plus zig's `clang 19`);
  there is no device build script in the repository. (declared: `port/docs/BANANAOS-RGDS.md`)
- **Desktop run**: requires a player-owned ISO (default `rom/GC6E01.iso`). (declared:
  `port/run.sh`, `port/run.cmd`)

## Main commands

| Goal | Command | Source |
| --- | --- | --- |
| Desktop build (Linux/macOS/WSL) | `port/build.sh` | `port/build.sh` |
| Desktop build (Windows, MSYS2) | `port/build.cmd` | `port/build.cmd` |
| Re-run a single build step | `source port/tools/env.sh`, then the script under `port/tools/` | `port/tools/env.sh` |
| Run on desktop with the HD profile | `port/run.sh [path/GC6E01.iso]` · `port/run.cmd` | `port/run.sh`, `port/run.cmd` |
| Package both PortMaster zips | `port/portmaster/build_zip.sh all` | `port/portmaster/build_zip.sh` |
| Package only Colosseum / only XD | `port/portmaster/build_zip.sh colosseum` · `xd` | `port/portmaster/build_zip.sh` |
| Regression (quick, no frames) | `port/tools/regress/regress.py --no-frames quick` | `port/tools/regress/regress.py`, `port/docs/DEVELOPMENT.md` |
| Full regression (frame/audio/log hashes) | `port/tools/regress/regress.py all` | `port/tools/regress/regress.py`, `port/docs/DEVELOPMENT.md` |
| Oracle against Dolphin | `port/tools/oracle/oracle.py RUN` (needs `DOLPHIN_ORACLE`) | `port/tools/oracle/oracle.py`, `port/docs/DEVELOPMENT.md` |
| Local online-battle relay | `port/tools/online_relay.py PORT [LEVEL [SIZE]]` | `port/tools/online_relay.py`, `port/docs/DEVELOPMENT.md` |
| CI (Linux x86_64, default branch only) | `port/.gitlab-ci.yml` → `port/tools/ci/linux-build.sh` | `port/.gitlab-ci.yml` |

The two CI jobs artefact `build/colosseum-linux-x86_64.tar.gz` and (with `COLO_GAME=xd`)
`build/xd-linux-x86_64.tar.gz`; neither builds the RG DS aarch64 binary. (observed:
`port/.gitlab-ci.yml`)

`PRODUCT.md` → `## Project Commands` declares `npm run dev` / `npm test` / `npm run build` /
`npm run lint`, but there is **no `package.json` and no npm runner in the repository**: those
commands do not apply; use the table above. (conflicting; see `unknowns.md`)

## Environments and variables

Only names are recorded; no credential value was found in the repository.

| Variable | Purpose | Reference |
| --- | --- | --- |
| `COLO_PORT` / `P` | Root of the port checkout, required by `env.sh` | `port/tools/env.sh` |
| `DECOMP` | Path to the decompilation (default `../pkmn-colosseum` or `../pkmn-xd`) | `port/tools/env.sh` |
| `COLO_GAME` | `colosseum` (default) or `xd`; selects `GAME_ID`, the build directory (`GB`) and the decomp | `port/tools/env.sh`, `port/build.sh` |
| `COLO_CLANG` / `COLO_CLANG_INC` | Compiler used for the game units | `port/tools/env.sh` |
| `COLO_ARCH` | `arm64`/`x86_64` on Apple silicon or Linux arm64 builds | `port/tools/env.sh` |
| `JOBS`, `PYTHON` | Parallelism and the Python used by the scripts | `port/tools/env.sh` |
| `COLO_UNIT_CACHE` | Directory caching compiled game units | `port/build.sh`, `port/tools/unit_cache.py` |
| `COLO_CMAKE_ARGS`, `COLO_LLD` | Extra CMake arguments and an alternative `ld.lld` | `port/build.sh`, `port/tools/env.sh` |
| `COLO_TARGET`, `COLO_HOST_CFLAGS` | Windows target and host flags (on RG DS: `-O3 -mcpu=cortex-a55`) | `port/tools/env.sh`, `port/docs/BANANAOS-RGDS.md` |
| `MACOSX_DEPLOYMENT_TARGET` (default `11.0`), `COLO_CI_DEPS` | macOS build and CI dependency cache | `port/tools/env.sh`, `port/.gitlab-ci.yml` |
| `SMS_GX_BACKEND`, `SMS_GX_SCALE`, `SMS_GX_SHADER_CACHE`, `SMS_GX_STATS`, `SMS_GX_SHADER_KEYS` | Vulkan/Metal backend, internal scale, shader cache/warm-up, statistics | `port/run.sh`, `port/docs/DEVELOPMENT.md` |
| `SMS_ANISO`, `SMS_TEXTURE_PACK_MB`, `SMS_TEXTURE_PACKS`, `SMS_VK_DRM`, `SMS_HEADLESS` | Anisotropic filtering, texture memory, HD packs, DRM swapchain, headless mode | `port/run.sh`, `port/portmaster/Colosseum.sh`, `port/docs/DEVELOPMENT.md` |
| `COLO_FPS`, `COLO_WIDESCREEN`, `COLO_HD_MODELS`, `COLO_HD_TEXT`, `COLO_DISC`, `COLO_BINDINGS` | Output profile (RG DS: 30/4:3/HD off), ISO path, bindings file | `port/run.sh`, `port/portmaster/Colosseum.sh`, `port/bindings.txt` |
| `COLO_MALI`, `COLO_GPU_MAX`, `COLO_GAMEDIR`, `COLO_LOG`, `BANANA_TOP` | Driver-switch control, GPU max frequency, directories and log | `port/portmaster/Colosseum.sh`, `port/portmaster/XD.sh` |
| `HOME`, `XDG_DATA_HOME`, `XDG_CONFIG_HOME`, `XDG_RUNTIME_DIR`, `XDG_CACHE_HOME`, `XD_CACHE_HOME` | Save/cache paths on the device | `port/portmaster/Colosseum.sh`, `port/portmaster/XD.sh` |
| `COLO_CONTROLLER_DB`, `SDL_GAMECONTROLLERCONFIG`, `SDL_GAMECONTROLLERCONFIG_FILE`, `SDL_VIDEODRIVER`, `SDL_KMSDRM_FIRST` | Pad mapping and SDL output on the device | `port/portmaster/Colosseum.sh` |
| `COLO_DETERMINISTIC`, `COLO_STATE_DUMP`, `COLO_TEST_STORY`, `COLO_TEST_BATTLE`, `COLO_TEST_SAVE`, `COLO_SAVES_PICK`, `COLO_NOCARD`, `COLO_SKIP_MOVIES`, `COLO_EXIT_AT`, `COLO_FPS_LOG` | Suite determinism, memory dumps and scripted test routes | `port/docs/DEVELOPMENT.md`, `port/docs/BANANAOS-RGDS.md`, `aspec/changes/archive/**` |
| `COLO_BOOT_FLOOR`, `COLO_PRESENCE_FLOORS`, `COLO_XD_WARP`, `COLO_XD_WARP_START` | Floor-change scripts for shader warm-up lists | `port/docs/DEVELOPMENT.md` |
| `COLO_ONLINE`, `COLO_INPUT`, `COLO_BATTLE_SPEED`, `COLO_LINK`, `COLO_LINK_FILE` | Online battles, scripted input, launcher link | `port/docs/DEVELOPMENT.md`, `port/host/launcherlink.h` |
| `DOLPHIN_ORACLE`, `COLO_NO_VALUE` | Dolphin oracle path and the "no value" marker for decomp arguments | `port/docs/DEVELOPMENT.md`, `port/tools/oracle/oracle.py` |

`COLO_LINK` carries a session `token` generated by the launcher at run time: a private value,
never a versioned secret (see `integrations.md`).

## Operational conventions

- Line endings and attributes: `port/.gitattributes`; `port/.gitignore` excludes `build/`,
  `*.iso`, `*.zip`, `manifest.json`, `mods/`, `rom/`, `__pycache__/`, `.ci-deps/`, `item-sprites/`
  and `ios/launcher/node_modules/`; the root `.gitignore` excludes `ROM/`, `*.iso`, `.commandcode/`,
  `.opencode/`, `.mcp.json` and `.ancleto/machine-env.md`. (observed)
- Packages are produced in `port/build/*.zip` and the Colosseum binary in `port/build/colosseum`
  (81 MB, not versioned in the pack). (observed: `port/portmaster/build_zip.sh`)
- Game data and ISOs are never committed; the player supplies their own image. (declared:
  `README.md`)
