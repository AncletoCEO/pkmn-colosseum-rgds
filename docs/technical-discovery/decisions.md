---
node: decisions
kind: decisions
read_when: knowing the rules, contracts, risks, debt and coupling that condition technical changes
generatedAt: '2026-12-23T16:29:00.677Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Decisions, rules and risks

## Contract rules (non-negotiable)

1. **Where each change goes** (declared: `port/docs/DEVELOPMENT.md`):
   - Decompilation bug → in the decompilation fork (`chasem-dev/pkmn-colosseum`), proven because
     `ninja` still reproduces all 26 original binaries; the fork keeps byte-matching
     (`build/GC6E01/main.dol` and every REL keep their hashes).
   - PC-only change (forms clang needs, 64-bit host adaptations) → `port/patches/series/` (one
     patch, one purpose, with a comment saying why). **A patch never changes what the game does**:
     if it would, it is a decomp bug or a feature.
   - Hardware/SDK emulation → `port/host/` (OS, DVD, VI, audio, pads); graphics emulation →
     `port/ext/sms_gx/`.
   - Features retail does not have (widescreen, battle speed, HD text/models) → code in
     `port/host/` plus a few chosen calls, each one a named patch.
   - `port/tools/befix.py` is a compiler pass with no per-function heuristics.
2. **Target RG DS profile**: `COLO_FPS=30`, `SMS_GX_SCALE=1`, `COLO_WIDESCREEN=4:3`, HD/FXAA/MSAA/
   aniso off, audio on, 640×480 on the upper panel. Fixed by the launcher
   (`port/portmaster/Colosseum.sh`, `XD.sh`) and written as a requirement in
   `aspec/specs/colosseum-rgds/spec.md` and `aspec/specs/pokemon-xd-rgds/spec.md`. Sustaining
   30 fps in field and battle is Colosseum's acceptance criterion; XD does not meet it (declared
   limitation: field ~24–27, battle ~18–23). (declared)
3. **Isolation between packages**: Colosseum and XD share neither saves nor caches — Colosseum
   `$HOME/.local/share/colo-port`, XD `$HOME/.local/share/colo-port/xd`; `XD.sh` also exports
   `XDG_CACHE_HOME=$HOME/.cache/xd-port` (`XD_CACHE_HOME`). Installing XD touches no Colosseum
   file, save or ISO. (declared: `README.md`, `port/portmaster/xd/README.md`,
   `port/portmaster/XD.sh`)
4. **Packaging**: `build_zip.sh` requires the PortMaster layout (`Colosseum.sh` + `colosseum/`, or
   `XD.sh` + `xd/`), binary names `colosseum.aarch64` / `xd.aarch64`, no symlinks, no game data,
   no SDL or drivers; fixed zip timestamps (`2026-01-01 00:00:00`) and 755/644 permissions make the
   package reproducible. (observed: `port/portmaster/build_zip.sh`)
5. **Distribution**: the packages are self-distributed in PortMaster format and are not submitted
   to the official repositories (Nintendo decomp/recomp policy). (declared: `README.md`)
6. **Battle version rule**: any change that could make a battle go differently (effects, damage,
   turn order, random draws, Generation 4 rules and tables, crossplay, online lines, timers,
   spectating, decomp/patch pin or compiler flag) requires bumping `COLO_BATTLE_VERSION` in the
   same commit. (declared: `port/host/battleversion.h`; see `units/online-battles.md`)
7. **Release rule**: a fix ships as a new tagged release carrying both zips and their `.sha256`;
   already published tags (`0.0.1-untested` … `0.0.3-untested`) are never rewritten or moved.
   (declared: `README.md`, `aspec/changes/archive/2026-12-23-fix-colosseum-new-save-crash/proposal.md`)
8. **Licences**: the port and its launchers are MIT (`LICENSE`,
   `port/portmaster/*/licenses/LICENSE` is the OrreDROID/Orre Launcher MIT licence); each
   `port/ext/` component keeps its own licence (mGBA MPL 2.0, inter OFL, dolphin_sdk CC0,
   port_headers MIT, adrenotools BSD, stb public domain/MIT, glslang and others permissive,
   `tools/pbr2pkx` GPL 3.0); SDL2 and the EasyPSP Mali runtime are not redistributed. (declared:
   `README.md`, `port/portmaster/*/licenses/THIRD-PARTY.md`)
9. **Spec-driven flow and language**: scope-uncertain changes get artifacts in
   `aspec/changes/<name>/` and are archived with `/cleto-archive`; artifacts are English
   (`AGENTS.md` LOCKED `artifacts-language`, `.ancletorc` `language: en`). All three changes in this
   repository are archived (`aspec/changes/archive/`). (observed)

## Platform and ABI contracts (high impact)

- **Variadic ABI**: game units are compiled with the Apple AArch64 ABI (variadic arguments on the
  stack) while the host reads `va_list` with AAPCS. Without the shims the game dies in `libc`
  (`strlen(5)` in XD, `strlen(0x53)` in Colosseum when starting New Game on a new save slot). The
  contract lives in `port/host/sdk.c` (`colo_v_GSlogWrite`, `colo_v_OSPanic`), `port/port_src/`
  (`va_shims.s` thunks) and the mapping in `port/tools/link_macos.py`. Detail:
  `units/build-and-link.md`. (declared)
- **Addresses and fixups**: the image is mapped at retail addresses and applies static-pointer
  fixups (`__start_colo_fixups`/`__stop_colo_fixups` weak symbols exported by `port/tools/link.py`;
  without them `ntscModes`/`GSgfxVideoVsyncRate` stayed zero and boot froze on a black screen).
  (declared: `port/docs/BANANAOS-RGDS.md`)
- **PAC/ARMv8.3**: `port/patches/series/272-fps-120.patch` avoids the PAC instructions the
  Cortex-A55 does not support. (declared)
- **Crash reporting**: the arm64 report stores 32 registers (`Machine.r[32]`, it used to truncate
  at 16) with a `/proc/self/mem` fallback because the BananaOS kernel returns `ENOSYS` for
  `process_vm_readv`. (declared: `port/host/crash.c`, `port/docs/DEVELOPMENT.md`)
- **Build/CI gap**: the CI build is desktop Linux x86_64; the aarch64 device binary is produced
  outside CI. Changing `port/build.sh` or the toolchain without revalidating on the device leaves
  the package with no automated coverage. (observed + inferred)

## Risks, debt and coupling

| Risk | Evidence | Impact |
| --- | --- | --- |
| `PRODUCT.md` is still the ancleto template: a Node/TypeScript stack, a `src/components/features/services` layout and `npm run *` commands that do not exist (there is no `package.json`); `AGENTS.md` (locked `validation-commands` block) restricts validations to what `PRODUCT.md` declares, so the declared validations are unimplementable as written | `PRODUCT.md`, `AGENTS.md` | Agent confusion: treat `PRODUCT.md` as a template and use the real commands in `setup.md` |
| `port/` is a fork of OrreDROID: `port/README.md` and `port/docs/PC-PORT.md` describe Android/PC (APK, Orre Launcher, Turnip), not the RG DS | `port/README.md`, `port/docs/PC-PORT.md` | Misleading documentation if read without context |
| Shader cache paths are described in several ways: `README.md` and `port/docs/BANANAOS-RGDS.md` use `$HOME/.cache/sms-port` (Colosseum) and `$HOME/.cache/xd-port/sms-port` (XD), while `port/run.sh` overrides `SMS_GX_SHADER_CACHE` to `$HOME/.cache/colo-port/gx-programs.bin` | see `unknowns.md` | Risk of sharing a cache between packages or deleting the wrong one (conflicting) |
| Hard coupling to BananaOS/EasyPSP Mali: without the runtime the launcher aborts; there is no GLES fallback | `port/portmaster/Colosseum.sh`, `port/docs/BANANAOS-RGDS.md` | Any runtime or kernel version change can break boot |
| The launcher swaps kernel modules and governors (`rmmod panfrost`, `insmod mali_kbase`, CPU/GPU frequencies) | `port/portmaster/Colosseum.sh` | A termination the trap cannot catch may leave `mali_kbase` and `performance` active |
| The port depends on an external launcher not present in this repo for linking/online play (`COLO_LINK`, battle room, the launcher's `src/online.js`) | `port/host/launcherlink.h`, `port/host/battleversion.h` | Protocol changes cannot be verified from this repo alone (private dependency) |
| The frozen patch `port/patches/pkmn-colosseum-port.patch` (2.2 MB) is context-sensitive to the decompilation | `port/docs/DEVELOPMENT.md` | Moving changes into the decomp can break its application; use `tools/rebase_series.py` |
| Player ISOs exist under `ROM/` in the local working tree, ignored by Git | `.gitignore` | Must never be committed; the pack lists them only as structure, not as content |
| `port/build/` (including `colosseum` at 81 MB and `colosseum.zip` at 30 MB) exists locally and is ignored | `port/.gitignore`, `.discovery-state.json` | Not versioned; no value for code review |
| XD Continue/load was not validated and XD is below 30 fps; its package is published as *untested* | `README.md`, `port/portmaster/xd/README.md` | Limited performance and support expectations (declared) |
| The regression suite baseline depends on Mesa llvmpipe and on memory hashes that move with stack layout | `port/docs/DEVELOPMENT.md` | False positives/negatives if Mesa or the stack layout changes |
| Validation surface mismatch: `AGENTS.md` expects validation through `PRODUCT.md` commands, while the real proof lives in the decomp build, the IR comparison, the regression suite and manual device runs | `AGENTS.md`, `port/docs/DEVELOPMENT.md` | A change can be "validated" by the letter of the rule and not at all in practice; record the omission explicitly |

## Secrets

No credential value was found in the pack (search for `api_key`, `secret`, `password`, `BEGIN`).
The link token (`COLO_LINK=port:token`) is generated by the launcher at run time and does not
live in the repository. (observed)
