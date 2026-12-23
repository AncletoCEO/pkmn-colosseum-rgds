---
node: units/build-and-link
kind: dossier
read_when: questions about how the game image is compiled and linked, and about the Apple→AAPCS variadic ABI contract
covers: [build chain, image linking, pointer fixups, varargs ABI, arm64 crash reporting]
sources: ["port/tools/link.py", "port/tools/link_macos.py", "port/build.sh", "port/host/sdk.c", "port/host/crash.c", "port/host/main.c", "port/port_src/**", "port/port_include/**"]
sourcesSha: 15c2013174868803
generatedAt: '2026-12-23T16:29:00.677Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Compilation, linking and ABI contract

## Purpose

Produce a host executable that maps the decompiled game units at their retail addresses and runs
them with the SDK/OS/renderer emulation; on RG DS additionally with the Apple AArch64 ABI in the
game units and with the fixes the host and the game need in order to understand each other.
(declared: `README.md`, `port/docs/DEVELOPMENT.md`, `port/docs/BANANAOS-RGDS.md`)

## Relevant journey

1. `port/build.sh` sources the environment from `port/tools/env.sh` (`COLO_PORT`/`P`, `DECOMP`,
   `PY`, `JOBS`, `WIN`/`MAC`, `GAME_ID`, `GB`).
2. Preparation: `tools/cflags.py`; for XD, the decomp's `configure.py` if `objdiff.json` is
   missing; `tools/colo-tools/manifest.py` (Colosseum only); `tools/symbols.py`; `tools/rels.py`;
   `tools/units.py`; `tools/unit_cache.py id`; `tools/decomp_patch.py apply`;
   `tools/gen_build.py`; `ninja -C "$GB" game`. (observed)
3. Call check: `tools/check_calls.py`. (observed)
4. `ext/sms_gx` and `ext/gba_link` are configured with CMake+Ninja; then `tools/link.py` builds
   the game image and links the host. (observed)
5. Linking: the image is mapped at the guest base; static pointers are corrected with 44 Colosseum
   *fixups* (`__start_colo_fixups`/`__stop_colo_fixups`; XD declares `fixups: 170`). Without
   exporting those weak symbols, `ntscModes`/`GSgfxVideoVsyncRate` stayed zero and boot froze on a
   black screen. (declared)
6. Variadics: the host exposes `colo_v_GSlogWrite` and `colo_v_OSPanic` (`port/host/sdk.c`) and
   `port/tools/link_macos.py` maps the redefined imports (`colo_GSlogWrite` ← `GSlogWrite`) to the
   `va_shims.s` thunks (`port/build/link/va_shims.s`, generated), which translate the Apple
   convention (variadic arguments on the stack) into the AAPCS `va_list` the host uses. The
   `redefine.txt`/`host_imports.s` mapping is produced by the same step. (declared)
7. Boot and failures: `port/host/main.c` + `port/host/crash.c` report crashes; on arm64
   `Machine.r[32]` was fixed (it stored 16 registers, truncating them) and a `/proc/self/mem`
   fallback was added because `process_vm_readv` returns `ENOSYS` on the BananaOS kernel.
   (declared)
8. The New Game startup crash (Colosseum `0.0.4-untested`, XD `0.0.3-untested`): `SIGSEGV` in
   `libc` inside `strlen` because it read `x1` (an integer, `5` or `0x53`) as a format pointer;
   solved by the shims, with no change to game code. (declared:
   `aspec/changes/archive/2026-12-23-fix-colosseum-new-save-crash/proposal.md`)

## Rules, contracts and risks

- **Compilers**: the game units are compiled by the downloaded `clang 19` (`llvm-mingw` 20250114 on
  Windows, `zig 0.14.1` on macOS/Linux); the host uses the system compiler or the one `tools/link.py`
  resolves. `befix.py` reads that clang's IR: changing the compiler is a contract change.
  (declared: `port/tools/env.sh`, `port/docs/DEVELOPMENT.md`)
- **Per-component flags (RG DS)**: `sms_gx` and the host use `-O3 -mcpu=cortex-a55` (host flags are
  appended after `-O2`, so the last flag wins); game units keep the decompilation's `-O2`;
  rebuilding the game units with `-O3` is not required for the 30 fps gate. (declared:
  `port/docs/BANANAOS-RGDS.md`)
- **PAC**: `port/patches/series/272-fps-120.patch` avoids ARMv8.3 PAC instructions; the device
  binary only keeps them in host/crt. (declared)
- **Change rule**: a patch in `port/patches/series*` never changes the game behaviour; decomp fixes
  go to the fork and must keep the 26 binaries at the same hash. The proof for a game-code change
  is comparing each unit's IR on Linux and `--win64`. (declared: `port/docs/DEVELOPMENT.md`, see
  `decisions.md`)
- **Risk**: host and image share layout assumptions (guest base, retail addresses, ABI); changing
  `port/tools/link.py`, `link_macos.py` or the host flags can break boot without CI noticing (CI
  only builds desktop Linux x86_64). (inferred)
- **Risk**: IR and linking depend on the clang version and the decompilation pin; the patch series
  has context and may stop applying (use `port/tools/rebase_series.py`). (declared)
- **Risk**: a missing variadic shim appears as a `strlen(small integer)` crash inside `libc`; the
  rebuild step is expected to print the shimmed imports
  (`variadic imports shimmed: …`). (declared)

## Key paths

| Path | Role |
| --- | --- |
| `port/build.sh` / `port/build.cmd` | Orchestrate the whole desktop build (Windows through MSYS2) |
| `port/tools/env.sh` | Resolves `DECOMP`, `COLO_GAME`, the compiler (`COLO_CLANG`), `GB`, `JOBS` |
| `port/tools/gen_build.py`, `port/tools/units.py`, `port/tools/symbols.py`, `port/tools/rels.py` | Generate the build graph, the unit list, symbols and RELs |
| `port/tools/decomp_patch.py`, `port/patches/series*/` | Apply the patch series to the decompilation |
| `port/tools/link.py` | Links host + game image; exports the fixup symbols |
| `port/tools/link_macos.py` | Maps redefined variadic imports to the `va_shims.s` Apple→AAPCS thunks |
| `port/host/sdk.c` | Implements the SDK: `colo_GSlogWrite`/`colo_v_GSlogWrite`, `OSPanic`/`colo_v_OSPanic` |
| `port/host/crash.c` | arm64 crash report (`Machine.r[32]`, `/proc/self/mem` fallback) |
| `port/host/main.c` | Host entry point |
| `port/port_src/` (`va_shims.s`, `os_alloc*.c`), `port/port_include/` (`crt/stdarg.h`, `stdarg.h`, `colo_compat.h`, `xd_compat.h`) | ABI thunks, allocator and compatibility headers |
| `port/docs/DEVELOPMENT.md` | Where each kind of change goes and how it is proven |
| `port/docs/BANANAOS-RGDS.md` | Device build flags, environment and findings |
