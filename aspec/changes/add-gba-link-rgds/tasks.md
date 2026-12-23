# Tasks: Add GBA link support to the RG DS ports (Colosseum and XD)

> Change created in explore. Decisions in `proposal.md` (`## Decisiones`) are `Estado: propuesto`;
> **do not implement** until Phase 0 approval is complete.

## Phase 0 — Definition and probes

- [ ] 0.1 Review and approve the decisions in `proposal.md` (GBA modes and delivery order, per-package `gamedata/gba/` data layout, socket 2, trade-anytime default, conditional lower-screen output, input policy, validation/release flow). Record approval in `proposal.md` before implementation.
- [ ] 0.2 Run a read-only DRM/KMS probe on the RG DS: list `/sys/class/drm` and the modes/connection state of `DSI-1` and `DSI-2`, inspect CRTCs and `possible_crtcs` (for example with `modetest -c -p -r`) and BananaOS's expected state on return to the Ports shelf. Record the result in `proposal.md`/`tasks.md`; if `DSI-1` lacks an independently usable CRTC or mode, amend the lower-screen decision and scope before Phase 3.
- [ ] 0.3 Run a read-only controller-mapping probe on the RG DS: inspect the PortMaster/SDL `retrogame_joypad` mapping produced by `control.txt`/`mod_BananaOS.txt`/`get_controls`, verify `PAD_BACK`, the GBA face/Select buttons, and a usable binding for `GBA`/`GBA_POWER`. Record whether a package `bindings.txt`/`COLO_BINDINGS` override is required.
- [ ] 0.4 Confirm the per-package GBA data paths (`$GAMEDIR/gamedata/gba/gba2.sav`, optional `gba2.gba`, optional `gba_bios.bin`) and the device validation procedure using temporary save copies and user-owned test files that are never committed or packaged; record any path changes in the decisions before implementation.

## Phase 1 — Launcher, data layout, and input implementation

- [ ] 1.1 Implement GBA auto-detection in `port/portmaster/Colosseum.sh` and `port/portmaster/XD.sh`: use socket 2 only (`COLO_GBA2`/`COLO_GBA2_SAVE`), select mGBA when `gba2.gba` exists, virtual mode when only `gba2.sav` exists, leave the GBA link disabled when neither exists, export `COLO_GBA_BIOS` only if `gba_bios.bin` exists, preserve explicit environment overrides, handle paths with spaces, and log the selected mode/path without creating, copying, or deleting user files. Never set `COLO_GBA1`.
- [ ] 1.2 Implement the RG DS input override only if task 0.3 requires it: add the minimal packaged `bindings.txt` or launcher `COLO_BINDINGS` mapping for `GBA`/`GBA_POWER` (and confirm Select/focus controls), keeping the existing defaults for all other bindings.
- [ ] 1.3 Verify launcher quoting, `XDG_DATA_HOME`/backup paths, and preservation of existing game environment variables/flags on the RG DS; confirm the launcher does not create package data or alter the ISO paths.

## Phase 2 — Virtual save-only GBA validation

- [ ] 2.1 Verify on device that a package with only `gba/gba2.sav` starts a virtual GBA (`[gba] 2: virtual, from the save: ...`), does not start mGBA or require a BIOS, and does not expose a GBA screen.
- [ ] 2.2 Run the existing host GBA-core test `port/tools/gba_link_test/run.sh` (no game files) and confirm the repository's GBA wrapper/mGBA build still links and passes the JOY Bus smoke test; record the command/result.
- [ ] 2.3 Validate Colosseum on the RG DS with a user-owned Gen 3 test save (temporary copy): register a team for Colosseum Battle, complete a Trade Center trade (floor 119), and exercise the Poké Coupon exchange; verify the GBA save backup and write, `COLO_DEBUG_GBA=1` command/reply logs, and `COLO_GBA_TRADE_ANYTIME=0` vs default behavior.
- [ ] 2.4 Validate XD on the RG DS with a user-owned Gen 3 test save at the required progress/flags: complete a Trade Center trade (floor `0x66`) and exercise the Battle Mode link; verify XD-specific flags, GBA save backup/write, and that Colosseum saves/ISO are untouched.
- [ ] 2.5 Validate regressions: with no GBA files or overrides the game launches/renders/plays audio and exits `rc=0` as before; with a missing/invalid save the port reports an error without corrupting the file; existing ISOs, Colosseum/XD saves, and installed GBA files survive package install/update.

## Phase 3 — mGBA Game Pak and lower screen

- [ ] 3.1 Implement the mGBA launcher path for `gba2.gba` + `gba2.sav` (with optional `gba_bios.bin` and explicit environment overrides), logging the mode, ROM/save paths, and BIOS choice without printing save contents.
- [ ] 3.2 Implement the conditional lower-screen output: add an opt-in `COLO_GBA_SCREEN=bottom` secondary DRM/KMS output in the same process, using `DSI-1` and an independent CRTC only if confirmed by task 0.2; feed a CPU dumb-buffer presenter from the existing `GXPC_GBAScreen` frame, scale/letterbox the `240×160` picture for the 640×480 panel, update only while the GBA is on, restore both outputs' previous CRTC/mode on exit, and fall back to the existing upper overlay if the lower output is unavailable or disabled. Do not use a second Vulkan swapchain and do not start the presenter for virtual save-only mode.
- [ ] 3.3 Implement the lower-screen state/caption and focus handling (GBA on/off/focus, controls hint, fallback caption on the upper panel); keep the upper-screen overlay available when the lower output is disabled or unavailable.
- [ ] 3.4 Validate mGBA on the RG DS using user-owned test ROM/save files (not committed): upper overlay and lower-screen modes, GBA focus/power controls, GBA buttons/Select, mixed audio, save flush/backup, Colosseum (registration/trade/coupons) and XD (Trade Center/Battle Mode) flows, clean `rc=0` exit, panfrost restoration, and return to the Ports shelf; verify the fallback when the lower output is disabled/unavailable.
- [ ] 3.5 Measure field/battle FPS and audio health with mGBA and the lower-screen presenter enabled for both games (virtual baseline vs mGBA vs mGBA+bottom), record the results, and approve the final opt-in default or document the limitation in the proposal/README without changing the existing target profile.

## Phase 4 — Documentation, package, release, and closure

- [ ] 4.1 Update root `README.md`, `port/portmaster/colosseum/README.md`, `port/portmaster/xd/README.md`, `port/docs/BANANAOS-RGDS.md`, and `port/docs/PC-PORT.md` if needed: document the `gamedata/gba/` files, virtual vs mGBA modes, controls, backups, `COLO_GBA_TRADE_ANYTIME`, lower-screen behavior/limitations, no physical GBA support, and the no-game-data rule. Keep all docs in English.
- [ ] 4.2 Rebuild `colosseum.zip` and `xd.zip` with `port/portmaster/build_zip.sh`; verify they contain no GBA ROM/save/BIOS, ISO, or other game data, retain metadata/screenshots/licenses (including mGBA MPL-2.0), and record their sizes/SHA-256.
- [ ] 4.3 Publish a new release/tag with the rebuilt `colosseum.zip` and `xd.zip`, `.sha256` files, and notes documenting the validation/limitations; leave every existing tag/asset untouched; update `proposal.md`, `tasks.md`, and the delta spec with actual results.
- [ ] 4.4 Close the change with `/cleto-archive` after approval, implementation, validation, and release are complete.

E2E no viable: native handheld RG DS port; the change does not affect web behavior and no web test tool or runnable web app is declared.
