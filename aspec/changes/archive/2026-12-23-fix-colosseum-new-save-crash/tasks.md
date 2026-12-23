# Tasks: Fix Colosseum closing when starting New Game on a new save

> Change created in explore (2026-12-23). Decisions in `proposal.md` (`## Decisions`) in
> `Status: proposed`; **do not implement** until approved.

## Phase 0 — Definition

- [x] 0.1 Review and approve the diagnosis and decisions in `proposal.md` (fix by rebuilding with varargs shims, new release `0.0.4-untested`, preserve previous tags).
- [x] 0.2 Confirm the new release tag/name (`0.0.4-untested`) and that it is published with both zips (`colosseum.zip` + `xd.zip`).

## Phase 1 — Confirmed diagnosis and build

- [x] 1.1 Rebuild `port/build/colosseum` with the current Linux arm64 toolchain and the repo's host/linker (`host/sdk.c`, `host/crash.c`, `tools/link_macos.py`), with no game-code changes. Verify in `port/build/link/va_shims.s` and `host_imports.s` that `colo_GSlogWrite` (and `OSPanic` if applicable) use `colo_va_colo_GSlogWrite`/`colo_va_OSPanic`; do not include game data. Verified: `variadic imports shimmed: OSReport colo_GSlogWrite colo_log printf sprintf`; `host_imports.s` points `colo_GSlogWrite` to `colo_va_colo_GSlogWrite`; new `build/colosseum` SHA-256 `8c428217…1b361c0`.
- [x] 1.2 Reproduce New Game → new slot on the device with the rebuilt binary (fixed arm64 report): confirm the crash disappears; if it persists, read the full stack (`Machine.r[32]` + `/proc/self/mem`) and isolate/fix the call site or missing shim before continuing. Validated: `ColosseumTest.sh` with `COLO_SAVES_PICK=0` and scripted input; the picker showed new slot 2 + saved slot 1, took row 0, and reached `OUTSKIRT STAND` (floor 1), `rc=0`, panfrost restored, no crash; `[game]` GSlog prints correctly.
- [x] 1.3 Regenerate `colosseum.zip` with `port/portmaster/build_zip.sh colosseum` and verify it includes no ISOs/game data, preserves metadata/screenshot/licenses/launcher, and the new binary has the expected hash. Generated final `port/build/colosseum.zip` (29,977,606 B, SHA-256 `176798b78e38c7053c14ff3cba42c7a3305d8f838b314a09dcc9bcd3aa167e66`), 11 entries without ISO/data, internal binary SHA-256 `8c428217…1b361c0`; rebuilt after updating the package README.

## Phase 2 — RG DS validation

- [x] 2.1 Install the new `colosseum.zip` in `/data/roms/ports/` preserving Colosseum's ISO, XD's ISO/binary, and existing saves (`card-a`, `card-a-2`, `xd/`); verify hashes. Installed on device: final `colosseum.zip` SHA-256 `176798b7…167e66`, `Colosseum.sh` `99e73571…99e06`, binary `8c428217…1b361c0`; ISOs and `xd/` preserved (sizes/dates), previous backup at `/data/home/colo-port-backup-pre-0.0.4.tar.gz` and locally; at the end real saves were restored to the previous state.
- [x] 2.2 Validate **New Game with a new slot** with the save-slot picker (slot 1 occupied + new slot 2): use `COLO_SAVES_PICK=0` and also confirm with real input; verify it reaches the field (`OUTSKIRT STAND`, floor 1) without SIGSEGV or `rc=139`, with 48000 Hz audio, `rc=0`, and panfrost restored. Validated both ways: with `COLO_SAVES_PICK=0` and with pad input (without `COLO_SAVES_PICK`, scripted A/Start), the picker took row 0 and reached `OUTSKIRT STAND` (floor 1), `rc=0`, panfrost restored, no crash.
- [x] 2.3 Validate **New Game with no previous saves** (empty card or `COLO_NOCARD`/free slot as applicable) to the field, without a crash. Validated with `XDG_DATA_HOME=/data/home/colo-test-empty` (no saves): no picker, New Game reached `OUTSKIRT STAND` (floor 1), `rc=0`, panfrost restored.
- [x] 2.4 Validate **Continue/save**: load the existing slot 1 save (and auto-save if present), save/reload, and confirm Colosseum and XD slots/saves remain intact. Validated in temporary `colo-port` copies: Continue loaded the slot 1 auto-save (`card-a/auto/00000011`) to `PYRITE TOWN` (floor 15); `COLO_TEST_SAVE=1901` wrote `pokemon_colosseum.dat` + auto `00000001`; a following Continue run reloaded the save and entered `PYRITE TOWN` (floor 15), `rc=0`. Real saves (`card-a`) and `xd/` were not modified by these tests.
- [x] 2.5 Revalidate the target profile (30 fps in field/battle, 1×, 4:3, audio) and that launch from the shelf returns with `pm_finish`/panfrost restored; record the real FPS. Validated with `XDG_DATA_HOME=/data/home/colo-test-perf`: field `PYRITE TOWN` (floor 15) **30.3 fps** sustained (retraces 3000–4200) and battle `PYRITE COLOSSEUM` (floor 35, `SNAGEM HEAD LEINE`) **30.3 fps** sustained (retraces 3600–4200), 48000 Hz audio, `rc=0`, panfrost restored. Production `Colosseum.sh` launcher intact.

## Phase 3 — Documentation, release, and closure

- [x] 3.1 Update root `README.md`, `port/portmaster/colosseum/README.md`, `port/docs/BANANAOS-RGDS.md`, and release notes with the fix and validation (no game data). Updated the three README/docs and the `0.0.4-untested` notes; rebuilt `colosseum.zip` with the new README.
- [x] 3.2 Publish the new release (`0.0.4-untested`) with `colosseum.zip`, `xd.zip`, and their `.sha256`; verify tag/commit and hashes; do not modify `0.0.1-untested`, `0.0.2-untested`, or `0.0.3-untested`. Published `0.0.4-untested` with `colosseum.zip` (29,977,606 B, SHA-256 `176798b7…167e66`), `xd.zip` (30,569,626 B, SHA-256 `a1b61199…41b0f3b`), and their `.sha256`; previous tags intact.
- [x] 3.3 Update `proposal.md`/`tasks.md`/delta spec with real results.
- [x] 3.4 Close the change with `/cleto-archive` when done (pending invocation of the archive). Archived 2026-12-23.

Web E2E does not apply: this is a native port on RG DS/BananaOS hardware; validation is on device and no web/Playwright suite is declared.
