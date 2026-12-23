# Tasks: Validate USA and European ROMs on the RG DS ports (Colosseum and XD)

> Change created in explore. Decisions in `proposal.md` (`## Decisiones`) are `Estado: propuesto`;
> **do not implement** until Phase 0 approval is complete.

## Phase 0 — Definition, approval, and test assets

- [ ] 0.1 Review and approve the decisions in `proposal.md` (USA+EUR validation-only scope, user-owned ISO assets, validation matrix, launcher unsupported-region reporting, language-pack boundary, docs/package/release flow). Record approval in `proposal.md` before any implementation.
- [ ] 0.2 Collect and verify the user-owned test images: Colosseum USA `GC6E01` and EUR `GC6P01`; XD USA `GXXE01` and EUR `GXXP01`. Keep them in the gitignored `ROM/` or temporary test copies, record filenames/sizes/header IDs, and confirm which languages (EN/FR/DE/ES/IT where present) the European discs expose. Do not commit, rename, or package any ISO; Japan is excluded.
- [ ] 0.3 Define the validation evidence template and device procedure: game, region, disc ID, language, binary/package hash, invocation, log excerpt, exit code, boot/title/New Game/field/battle/audio/save/Continue/exit/panfrost results; use temporary `XDG_DATA_HOME`/save copies and a cleanup/restore plan so real saves and ISOs are untouched.

## Phase 1 — Baseline validation with the current binaries

- [ ] 1.1 Reconfirm the USA baseline on the RG DS with the current `colosseum.aarch64`/`xd.aarch64` packages: title/menu, New Game/new-save path, Continue/save, field, battle, audio, clean `rc=0` exit, and panfrost restoration; record the binary/package hashes.
- [ ] 1.2 Run the current USA binaries directly against the European ISOs (for example via `COLO_DISC`/the ISO path argument, without renaming or modifying them) and record the expected `host/dvd.c` rejection (`is not GC6E01` for `GC6P01`, `is not GXXE01` for `GXXP01`), exit code, and absence of boot for both games. No support claim may be made for EUR.
- [ ] 1.3 Record current production-launcher behavior when a EUR ISO is placed in `gamedata` but the USA filename is absent (using temporary test dirs, without editing production files): verify the current generic missing-USA-ISO error and document the gap the launcher reporting change will close.
- [ ] 1.4 Perform read-only inspection of the European images and build metadata: confirm the disc IDs, DOL/REL/file layout differences against the USA build, and that the decomp/build targets still only offer `GC6E01`/`GXXE01` (no PAL `GC6P01`/`GXXP01` build). Record why bypassing the ID check is insufficient; do not implement PAL runtime/decomp support.
- [ ] 1.5 Populate the compatibility matrix with the baseline evidence for both games and all available European languages, distinguishing USA validated behavior, EUR current rejection/unsupported status, the separate `COLO_LANGUAGE` pack path, and Japan as out of scope.

## Phase 2 — Unsupported-region launcher reporting

- [ ] 2.1 Implement minimal reporting in `Colosseum.sh` and `XD.sh` (or a small shared helper): when the expected USA ISO is absent, inspect candidate ISO headers in `$GAMEDIR/gamedata/` for known European IDs (`GC6P01`/`GXXP01`) and print a clear unsupported-region message naming the required USA ID (`GC6E01`/`GXXE01`) before exiting non-zero. Keep the USA launch path and all existing environment/flags unchanged; never rename, copy, delete, or bypass a user ISO; handle paths with spaces.
- [ ] 2.2 Test the launcher detection with controlled dummy ISO headers (`port/tools/blank_disc.py` using `GC6E01`/`GC6P01`/`GXXE01`/`GXXP01` and an unknown ID) and with the real EUR/USA images where available: USA still launches, EUR shows the clear message, missing/unknown cases remain explicit, and no files are changed. Run the relevant cases on the RG DS.

## Phase 3 — Documentation, package, release, and closure

- [ ] 3.1 Update root `README.md`, `port/portmaster/colosseum/README.md`, `port/portmaster/xd/README.md`, `port/docs/BANANAOS-RGDS.md`, and `port/docs/PC-PORT.md` as needed: add the USA/EUR compatibility matrix and evidence, launcher unsupported-region behavior, the current EUR rejection reason (USA-only build/DOL/REL layout), the separate `COLO_LANGUAGE` language-pack note, and the scope exclusions (no PAL support, Japan out of scope, no game data).
- [ ] 3.2 If the launcher or packaged documentation changed, rebuild `colosseum.zip` and `xd.zip` with `port/portmaster/build_zip.sh`; verify the zips contain no ISOs, ROMs, saves, or game data, preserve metadata/screenshots/licenses, and record sizes/SHA-256.
- [ ] 3.3 Install the rebuilt packages (if any) on the RG DS while preserving existing ISOs, saves, and user files; verify the EUR unsupported-region message, confirm the USA launch/exit/panfrost behavior is unchanged, and clean up temporary test files.
- [ ] 3.4 Publish a new release/tag with the rebuilt packages and `.sha256` files/notes if packages changed, leaving all existing tags/assets untouched; update `proposal.md`, `tasks.md`, and the delta spec with actual validation/release results; close with `/cleto-archive` after approval and validation.

E2E no viable: this is a native handheld RG DS port validation; the change does not affect web behavior and no web test tool or runnable web app is declared.
