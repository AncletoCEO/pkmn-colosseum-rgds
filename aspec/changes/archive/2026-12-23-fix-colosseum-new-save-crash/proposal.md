# Proposal: Fix Pokémon Colosseum closing when starting New Game on a new save

## Problem

On the RG DS, choosing **New Game** in Pokémon Colosseum with a **new save** (empty slot) closes the game by itself. The failure is reproducible and leaves a crash report; it is not a normal launcher exit or timeout.

### Verified state on the device (2026-12-23)

- Installed binary: `/data/roms/ports/colosseum/colosseum.aarch64`, SHA-256
  `1d95e1712824f4cc512a8921147ca636c370f0344c8b16ddd828745631e3ce0e` (78 MB).
- This binary is the same as the one in `colosseum.zip` published in `0.0.1-untested` /
  `0.0.2-untested` / `0.0.3-untested` (SHA-256 `93d4301c…a361f`): it was built **before**
  shared commit `e6611a0`, which fixed Apple→AAPCS varargs in XD.
- Reproduction: two consecutive runs (crash reports
  `/data/home/.local/state/colo-port/crashes/crash-20261223-100043.log` and
  `crash-20261223-100106.log`) with the same signature:
  - `SIGSEGV`, fault address `0x50`, `pc libc.so.6+0x9d588` (`strlen` SIMD),
    `x0=0x53`, `x1=0x50`.
  - `GS thread: fn_80021624 (0x80021624)` → `titleMenuMain` (title menu thread).
  - The report cuts off at `x15` because the old `colosseum.aarch64` has the
    `Machine.r[16]` bug in `host/crash.c` (already fixed to `r[32]` in `e6611a0`).
- Log sequence (`/data/home/colo-run.log`) immediately before the crash:
  ```text
  saves: new game row 0: slot 2 new save, empty
  saves: new game row 1: slot 1 (in use), saved
  saves: new game: row 0
  card: save slot 2 (/data/home/.local/share/colo-port/card-a-2)
  saves: slot 2 in use, no save on it (memory card task 1: 0)
  saves: the new game goes on slot 2
  fps: 59.7 (retrace 1200)
  ... crash report ...
  COLO: exit rc=139
  ```
- The installed binary **does not** contain the varargs fix from `e6611a0`:
  - binary `nm`: only `colo_GSlogWrite`, no `colo_v_GSlogWrite`.
  - that build's `port/build/link/va_shims.s`: shims for `OSReport`, `colo_log`,
    `printf`, and `sprintf`, but **not** `colo_va_colo_GSlogWrite` or `colo_va_OSPanic`.
- The signature matches the XD crash fixed in `e6611a0` (`libc+0x9d588` /
  `strlen` with a small pointer): game objects are compiled with the Apple arm64 ABI
  (all varargs on the stack) and `colo_GSlogWrite` / `OSPanic` read them with AAPCS
  `va_list`, so a game `GSlogWrite("%s...", ...)` consumes a garbage integer as a pointer.
- Colosseum's previous validation path (documented in `port/docs/BANANAOS-RGDS.md`:
  `START|A` to Outskirt Stand) may not have gone through the same case (for example,
  without another occupied save there is no slot picker and `colo_saves_new_game()`
  returns before choosing a new slot). To be confirmed in apply with the fixed crash report.

### Hypothesis and diagnostic scope

The most likely cause is the same varargs ABI mismatch as XD, not a game-code bug:
Colosseum's binary lagged behind the shared `host/sdk.c` and `tools/link_macos.py` fix.
When rebuilding with the current tree, `redefine.txt` maps `GSlogWrite → colo_GSlogWrite`,
`link_macos.py` now recognizes the redefined import, and generates
`colo_va_colo_GSlogWrite`, which reads varargs from the stack and calls
`colo_v_GSlogWrite`. If, after rebuilding and reproducing with the fixed crash report
(`Machine.r[32]` + `/proc/self/mem`), the crash persisted or another variadic without a
shim appeared, the full stack would identify the exact call site to fix in the same change.

## Proposed change

Rebuild, validate, and package Pokémon Colosseum with the current host/linker to include
the Apple→AAPCS varargs fix and the arm64 crash-report fix, without touching game code or
save-slot behavior:

### Implementation result (2026-12-23)

- Rebuilt `port/build/colosseum` with `variadic imports shimmed: OSReport
  colo_GSlogWrite colo_log printf sprintf` (`colo_va_colo_GSlogWrite` in `va_shims.s`,
  binary SHA-256 `8c428217…1b361c0`); no game-code changes.
- Validated on RG DS: New Game with a new slot (new slot 2 + saved slot 1) with
  `COLO_SAVES_PICK=0` and with pad input, New Game with no previous saves, Continue of the
  slot 1 auto-save, and save/reload (`COLO_TEST_SAVE=1901` + Continue) in temporary copies,
  field `PYRITE TOWN` (floor 15) and battle `PYRITE COLOSSEUM` (floor 35) at **30.3 fps**
  each, 48000 Hz audio, `rc=0`, and panfrost restored. Real saves and XD intact; temporary
  files cleaned from the device.
- Final `colosseum.zip`: 29,977,606 B, SHA-256 `176798b78e38c7053c14ff3cba42c7a3305d8f838b314a09dcc9bcd3aa167e66`.

```text
New Colosseum build (same game code)
  ├─ current host/sdk.c: colo_GSlogWrite + colo_v_GSlogWrite, OSPanic + colo_v_OSPanic
  ├─ current tools/link_macos.py: recognizes redefined imports and generates
  │    va_shims.s → colo_va_colo_GSlogWrite / colo_va_OSPanic
  ├─ current host/crash.c: Machine.r[32] + /proc/self/mem fallback
  └─ updated colosseum.zip (same metadata, licenses, and launcher)
       └─ RG DS validation: New Game with new slot (slot 1 occupied),
          card with no saves, Continue/save, 30 fps field/battle, audio, rc=0
```

- **Build:** rebuild `port/build/colosseum` with the current Linux arm64 toolchain and
  confirm in `va_shims.s`/`host_imports.s` that `colo_GSlogWrite` (and `OSPanic` if
  applicable) use the shims; do not include game data or decomp changes.
- **Package:** regenerate `colosseum.zip` with `port/portmaster/build_zip.sh colosseum`,
  preserving `Colosseum.sh`, `port.json`, `gameinfo.xml`, screenshot, and licenses.
- **RG DS validation:** install the zip preserving Colosseum's ISO, XD's ISO/binary, and
  existing saves; reproduce **New Game → new slot** with the save-slot picker (slot 1
  occupied + new slot 2) and on a card with no saves; verify it reaches the field
  (`OUTSKIRT STAND`, floor 1) without SIGSEGV or `rc=139`, with 48000 Hz audio, `rc=0`,
  panfrost restored, and without breaking slot 1 Continue/save. Repeat the 30 fps
  field/battle measurement to rule out regressions.
- **Release and docs:** update the repo and package READMEs, BananaOS docs, and release
  notes; publish a new release (`0.0.4-untested`) with `colosseum.zip` + `xd.zip` and
  their `.sha256` without rewriting previous tags (`0.0.1`–`0.0.3`).

## Scope

**In:**
- Rebuild Colosseum with the current host/linker and verify the varargs shims.
- Reproduce and validate New Game with a new save (with and without previous saves),
  Continue, and coexistence with XD/existing saves on the RG DS.
- Repackage `colosseum.zip` and publish a new release with both games.
- Update docs, tasks, and delta spec; archive the change when done.

**Out:**
- Change game code (decomp/patches) unless the diagnosis shows a game bug; in that case it
  will be evaluated separately.
- Disable the save-slot picker (`COLO_SAVE_SLOTS=0`) or remove the new-save option as a
  workaround.
- Change the performance profile or publish to the official PortMaster repository.
- Include ISOs, game data, SDL, or drivers in git or the zips.

## Risks

- **Rebuilding changes the binary and `colosseum.zip` hash:** even though game code does not
  change, boot, New Game, Continue/save, audio, 30 fps field/battle, and clean exit must be
  revalidated on the RG DS; README/release notes and hashes must be updated.
- **There may be more than one variadic without a shim:** the `link_macos.py` fix already
  covers redefined imports and `colo_v_*`; the fixed arm64 crash report will show the full
  stack if another call site appears or if the crash has a second cause.
- **The exact call-site trigger is not yet confirmed:** the signature and absence of shims
  in the old binary were verified; task 1.2 confirms the call site with the new report
  before considering the fix closed.
- **Save slots and existing saves:** the slot picker (`host/saveslots.c`) handles
  `card-a`/`card-a-2`; validation must preserve slot 1's save, not corrupt slots, and not
  affect XD (XD's `card-a` and its binary/ISO).
- **Release/tags:** a new tag is created; `0.0.1-untested`, `0.0.2-untested`, and
  `0.0.3-untested` are not moved.

## Decisions

- **memory_key:** colosseum-new-save-crash-vararg-shim
  **Choice:** Fix the close by rebuilding Colosseum with the shared Apple→AAPCS varargs fix (`host/sdk.c`, `tools/link_macos.py`, `va_shims.s`) and the current arm64 crash report; keep game code and the save-slot picker intact.
  **Discarded:** Launcher workarounds (`COLO_SAVE_SLOTS=0`, hiding New Game, or requiring a card without saves); patching the decomp without evidence; keeping the old binary from `0.0.1`–`0.0.3`.
  **Justification:** The crash is `strlen` with a small pointer at `libc+0x9d588`, the same signature as the XD crash fixed in `e6611a0`; Colosseum's binary lacks `colo_v_GSlogWrite` and the `colo_va_colo_GSlogWrite` shim. Rebuilding reuses the fix already proven in XD and does not change game logic.
  **Refs:** `port/host/sdk.c` ; `port/tools/link_macos.py` ; `port/host/crash.c` ; `port/build/link/va_shims.s` ; `port/portmaster/xd/README.md` ; `port/docs/BANANAOS-RGDS.md`
  **Status:** approved

- **memory_key:** colosseum-new-save-crash-release-flow
  **Choice:** Package the fixed `colosseum.zip` and publish a new release (`0.0.4-untested`) with `colosseum.zip` + `xd.zip` + `.sha256`, updating README/docs; do not rewrite assets or tags from `0.0.1`–`0.0.3`.
  **Discarded:** Replacing the `0.0.3-untested` asset or leaving the fix only on the device without a reproducible release.
  **Justification:** The repository already publishes releases with both games and a reproducible tag per milestone; keeping previous tags stable allows returning to earlier builds and lets the fix reach whoever downloads the package.
  **Refs:** `port/portmaster/build_zip.sh` ; `README.md` ; `port/portmaster/colosseum/README.md` ; `port/docs/BANANAOS-RGDS.md`
  **Status:** approved
