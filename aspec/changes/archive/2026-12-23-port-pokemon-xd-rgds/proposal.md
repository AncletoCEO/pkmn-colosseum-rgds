# Proposal: Pokémon XD: Gale of Darkness on RG DS (second package/release)

## Problem

The native Pokémon Colosseum port is already functional on the Anbernic RG DS with BananaOS and was published as `0.0.1-untested` (`colosseum.zip`). The user supplied the **Pokémon XD: Gale of Darkness (USA, GXXE01)** ISO at `ROM/Pokemon XD - Gale of Darkness (USA).iso` and wants to evaluate whether the same port can be extended to play XD and distribute a **second zip** in the releases.

The `port/` tree already contains XD support (host `host/xd/`, patches `patches/series-xd/`, `COLO_GAME=xd` build in `build/xd-game`, binary `build/xd`, and 550 units in `tools/xd_units.json`), but the XD binary had not been built or validated on the RG DS, and the current package/release only covers Colosseum. XD is not just another ISO: it uses another game ID (`GXXE01`), another binary and another decomp (`chasem-dev/Pokemon-XD-Decomp`, pinned commit `919b713…`), with 124 series patches and 1291 known shader programs versus Colosseum's 1099.

## Proposed change

Build and validate Pokémon XD with the same native arm64 port and the same RG DS render/audio/DRM stack, and package it as a second PortMaster zip in the releases:

### Implementation result (2026-12-23)

- XD arm64/Linux build validated (decomp `919b713…`, 550 units/554 objects, `build/xd` ELF64 AArch64 81 MB), `xd.zip` package with full title and real screenshot, isolated cache and saves in `$HOME/.local/share/colo-port/xd`.
- Opening ship scene crash (`floor 0x182`) diagnosed and fixed in host/linker (`colo_v_GSlogWrite`/`colo_v_OSPanic`, `va_shims.s` shims for redefined imports) + arm64 crash-report fixes; validated New Game without `COLO_SKIP_MOVIES` → opening scene → field `POKéMON HQ LAB` (141) → battle `LOSTEN` (549), `rc=0`.
- Releases: `0.0.2-untested` (first XD), `0.0.3-untested` (XD crash fix, root README with both games, technical explanation and attributions) and `0.0.4-untested` (same `xd.zip`, SHA-256 `a1b61199…41b0f3b`, alongside the Colosseum fix).
- Documented limitations: XD performance below 30 fps (field ~24–27, battle ~18–23) and XD Continue/load not validated; untested/prerelease quality.
- Implementation/validation/release tasks complete; administrative closure in 4.4 (`/cleto-archive`).

```text
Release (new)
├─ colosseum.zip
│  ├─ Colosseum.sh
│  └─ colosseum/{colosseum.aarch64, gamedata/GC6E01.iso, port.json, gameinfo.xml, ...}
└─ xd.zip
   ├─ XD.sh (or PokemonXD.sh)
   └─ xd/{xd.aarch64, gamedata/GXXE01.iso, port.json, gameinfo.xml, screenshot.png, README.md, licenses/}
```

- **Build:** compile `COLO_GAME=xd` with the same Linux arm64 toolchain, `sms_gx`/host `-O3 -mcpu=cortex-a55`, and the XD decomp at commit `919b713…` (without game data); verify ELF64 AArch64, fixups, and absence of PAC instructions.
- **Shared renderer/audio:** reuse EasyPSP Mali Vulkan + DRM/KMS swapchain, queued/pipelined page flip, clipping fallback, and the `SDL_GetDefaultAudioInfo` fix; do not create a parallel renderer.
- **Target profile:** same profile as Colosseum (`COLO_FPS=30`, `SMS_GX_SCALE=1`, 4:3, 640×480, no HD/FXAA/MSAA/aniso, audio enabled), with sustained 30 fps in field and battle as the gate.
- **Data/saves:** the XD launcher reads the player's own `xd/gamedata/GXXE01.iso` directly (without extracting or bundling data); XD saves already use `$XDG_DATA_HOME/colo-port/xd/card-a`, separate from Colosseum; isolate the XD shader/pipeline cache so it does not mix with Colosseum's.
- **Validation:** title, field, and battle on device using XD test aids (`COLO_XD_WARP`, etc.), audio, save/Continue, clean shader cache (1291 programs), `rc=0` exit, and panfrost/governor restoration on returning to the shelf.
- **Release:** publish a new release/tag with `colosseum.zip` and `xd.zip` as assets (without rewriting the already published `0.0.1-untested` tag), with notes/SHA-256 and licenses; document the EasyPSP Mali requirement and that there is no GLES fallback.

## Scope

**In:**
- Build and validate the XD arm64/Linux binary on the RG DS with the target profile.
- Create the PortMaster `xd.zip` launcher/package with its metadata, real screenshot, and licenses.
- Document the XD build/validation and publish a release with both zips.
- Keep compatibility with the Colosseum package and saves.

**Out:**
- Modify Colosseum's behavior or already-published package except extracting/reusing shared helpers.
- Include ISO, game assets, SDL2, or Mali/EasyPSP drivers in the repository or zip.
- Publish to the official PortMaster repository or provide primary support for other CFWs/stock Android.
- Implement a GLES 3.1 fallback or a GameCube emulator.

## Risks

- **Insufficient XD performance (gate not met, paused):** the XD arm64 build works (title 60 fps, field `POKéMON HQ LAB` and battle `LOSTEN` rendering with audio), but the preliminary measurement on the RG DS gives sustained battle ~18–23 fps (44–56 ms/frame) and field ~24–27 fps; the `SMS_GX_STATS=120` profile shows `sms_gx` CPU cost (17–23 ms/frame: copies ~6 ms, vertex decode 7–8 ms, batches ~5 ms) plus game logic, with GPU wait ~4 ms. Work was paused before packaging/publishing to decide additional optimization (e.g. `-O3 -mcpu=cortex-a55` on game units, sms_gx tuning) vs. documented limit.
- **Opening ship scene crash (`floor 0x182`) (resolved):** without `COLO_SKIP_MOVIES`, new game entered floor 0x182 and crashed with SIGSEGV in `libc.so.6+0x9d588`. Diagnosed with the full stack: `peopleWaitSyncMotion` calls `GSlogWrite("[%s]...", __FUNCTION__, ...)` with the Apple ABI (varargs on the stack), while `colo_GSlogWrite` read them as AAPCS `va_list` (`x1=5` → `strlen(5)`). Fixed with `colo_v_GSlogWrite`/`colo_v_OSPanic` + `va_shims.s` shims for imports redefined in `link_macos.py`; validated New Game without `COLO_SKIP_MOVIES` → floor 182 → field 141 → battle 549, `rc=0`. The arm64 crash report was also fixed (`Machine.r[32]` and `/proc/self/mem` fallback).
- **XD Linux arm64 build:** validated in the spike (pinned decomp `919b713…`, ELF64 AArch64, 81 MB, fixups 170, C++ ctors 23, 1108 ninja steps); performance tuning remains pending (does not block the untested build).
- **Pinned decomp and patches:** `patches/series-xd/` has 124 patches on top of `919b713…`; do not move the pin without rebasing and verifying.
- **Shared cache between games:** the shader/pipeline cache uses a common path; isolate XD's cache (`XDG_CACHE_HOME` or its own name) and validate it does not break Colosseum.
- **XD ISO only local in `ROM/`:** there is 24.4 GB free on `/data` on the device, but the 1.4 GB ISO must be transferred for testing; do not version or include it.
- **Simultaneous names/packages:** `xd.zip` must use its own `XD.sh`/`xd/` root and `port.json`/`gameinfo.xml` to coexist with `colosseum.zip`/`colosseum/` without collision.
- **Tag already published:** `0.0.1-untested` does not include XD code; create a new release/tag with both zips instead of moving the existing tag.
- **Licenses/legal:** do not include game data or drivers; keep MIT/component licenses and the non-affiliation notice.

## Decisions

- **memory_key:** colosseum-xd-package-separate-zip
  **Choice:** Distribute XD as a second independent PortMaster package (`xd.zip`, with `XD.sh` + `xd/`) alongside `colosseum.zip`.
  **Discarded:** Putting XD inside the Colosseum zip or using a single binary for both games.
  **Justification:** Colosseum and XD have different game IDs, binaries (`COLO_GAME=xd`), decombinations, ISOs, and metadata; separate packages let one be installed/updated without touching the other and match the request for a second zip.
  **Refs:** `port/tools/game.py` ; `port/host/game.h` ; `port/portmaster/` ; `aspec/specs/colosseum-rgds/spec.md`
  **Status:** approved

- **memory_key:** colosseum-xd-build-reuse
  **Choice:** Reuse the existing arm64 port (host `host/xd/`, patches `patches/series-xd/`, renderer `sms_gx`, DRM/KMS, audio, and `-O3 -mcpu=cortex-a55` tuning) and build XD with `COLO_GAME=xd` from the `chasem-dev/Pokemon-XD-Decomp` decomp at `919b713…`.
  **Discarded:** Creating a separate backend/renderer or fork for XD; updating the decomp outside the pinned commit.
  **Justification:** The tree and CI already account for XD with the same host/renderer and only 550 game units; reusing the shared fixes reduces risk and keeps the package coherent.
  **Refs:** `port/tools/ci/linux-build.sh` ; `port/tools/xd_units.json` ; `port/patches/series-xd/` ; https://github.com/chasem-dev/Pokemon-XD-Decomp
  **Status:** approved

- **memory_key:** colosseum-xd-performance-gate
  **Choice:** Apply the same gate as Colosseum: sustained 30 fps in field and battle with `COLO_FPS=30`, 1×, 4:3, audio enabled, and extras disabled; if not met, pause and decide tuning/limitation before publishing.
  **Discarded:** Publishing XD just because it boots without measuring sustained performance or lowering the profile without approval.
  **Justification:** XD performance on RK3568 is the main unknown; the RG DS goal remains sustained 30 fps gameplay.
  **Refs:** `port/docs/BANANAOS-RGDS.md` ; `port/docs/PC-PORT.md` ; `port/ext/sms_gx/src/vk/glvk_device.cpp`
  **Status:** amended

- **memory_key:** colosseum-xd-cache-and-data-boundary
  **Choice:** Read `xd/gamedata/GXXE01.iso` directly, store XD saves in `$XDG_DATA_HOME/colo-port/xd/card-a`, and isolate XD's shader/pipeline cache from Colosseum's.
  **Discarded:** Extracting the ISO, sharing the shader/pipeline cache file between both games, or bundling data/drivers.
  **Justification:** Avoids duplicating 1.4 GB, respects the player-data rule, and prevents XD's 1291 programs from polluting Colosseum's cache (1099); saves are already separated in `host/card.c`.
  **Refs:** `ROM/Pokemon XD - Gale of Darkness (USA).iso` ; `port/host/card.c` ; `port/host/xd/shader_keys.inc` ; `port/host/shader_keys.inc`
  **Status:** approved

- **memory_key:** colosseum-xd-release-flow
  **Choice:** Create a new release/tag with `colosseum.zip` and `xd.zip` as assets and notes/SHA-256; do not move or rewrite the `0.0.1-untested` tag.
  **Discarded:** Rewriting the existing `0.0.1-untested` tag/release or publishing only the asset without the corresponding source code in the tag.
  **Justification:** The published tag must remain reproducible and the new release must contain the XD launcher/package code; both zips come from the same validated commit.
  **Refs:** `aspec/changes/archive/2026-12-22-port-pokemon-colosseum-rgds/proposal.md` ; `port/portmaster/`
  **Status:** approved

- **memory_key:** colosseum-xd-untested-release
  **Choice:** Publish Pokémon XD: Gale of Darkness as a second zip (`xd.zip`) in release `0.0.2-untested` alongside `colosseum.zip`, with the full title and a real 640×480 screenshot in the package, documenting the opening ship scene crash (`floor 0x182`) and FPS below 30 as known issues.
  **Discarded:** Blocking publication until the crash is fixed and performance optimized; publishing it as a stable version.
  **Justification:** The user tested the build, explicitly asked to keep it **untested** for now, and requested the full game title and a screenshot like Colosseum; the build works in title/field/battle with `COLO_SKIP_MOVIES=1`, audio, and a 1291-shader cache, with the limitations documented in README/release notes.
  **Refs:** `port/portmaster/xd/README.md` ; `port/portmaster/xd/screenshot.png` ; `port/docs/BANANAOS-RGDS.md`
  **Status:** approved

- **memory_key:** colosseum-xd-opening-crash-fix
  **Choice:** Fix the opening ship scene crash in host/linker (`colo_v_GSlogWrite`, `colo_v_OSPanic`, Apple→AAPCS shims in `va_shims.s` for redefined imports) and fix the arm64 crash report (`Machine.r[32]`, `/proc/self/mem` fallback), keeping performance below 30 fps as a documented limitation until device testing.
  **Discarded:** Depending on `COLO_SKIP_MOVIES` to play, touching game code, or rebuilding the 554 game units with `-O3` (invalidated the 3270-step IR cache).
  **Justification:** The full stack showed the crash was a varargs ABI mismatch between the game (Apple arm64) and `colo_GSlogWrite` (AAPCS), not a game bug; the shim reuses the existing `tools/link_macos.py` mechanism and also fixes `OSPanic`. The validated run went title → opening scene → field `POKéMON HQ LAB` → battle `LOSTEN` with `rc=0`. It was published as `0.0.3-untested` alongside `colosseum.zip` and a root README with both games, technical explanation, and attributions.
  **Refs:** `port/host/sdk.c` ; `port/tools/link_macos.py` ; `port/host/crash.c` ; `port/portmaster/xd/README.md` ; `port/docs/BANANAOS-RGDS.md`
  **Status:** approved
