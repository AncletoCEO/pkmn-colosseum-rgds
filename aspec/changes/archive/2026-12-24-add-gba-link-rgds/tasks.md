# Tasks: Add GBA link support to the RG DS ports (Colosseum and XD)

> Change approved for implementation (`proposal.md` decisions `Estado: aprobado`).
> Status after implementation and device validation on 2026-12-23/24: core GBA link
> implementation is in place; virtual Colosseum trade and mGBA/lower-screen startup were
> validated on the RG DS. XD trade completion, mGBA trade/registration/coupon flows,
> performance measurements, and release/archive remain pending and are recorded below.

## Phase 0 — Definition and probes

- [x] 0.1 Review and approve the decisions in `proposal.md`. Recorded six
  `Estado: aprobado` decisions.
- [x] 0.2 DRM/KMS probe on the RG DS (read-only): `/sys/class/drm` shows `card0-DSI-1` and
  `card0-DSI-2` both `connected`, `enabled`, `DPMS On`, 640x480. A custom read-only libdrm
  probe without taking master confirmed two independent CRTCs: DSI-1 connector 74/encoder
  73/CRTC 71 (`possible_crtcs=0x1`) and DSI-2 connector 76/encoder 75/CRTC 72
  (`possible_crtcs=0x2`), both 640x480@60. `modetest` is not installed. Lower-screen
  decision remains valid.
- [x] 0.3 Controller mapping probe: the PortMaster `retrogame_joypad` SDL mapping includes
  `back:b8` for `PAD_BACK`; A/B/X/Y/Start/LB/RB/DPAD are present. No packaged
  `bindings.txt`/`COLO_BINDINGS` override is required.
- [x] 0.4 Confirmed per-package data paths and validation procedure:
  `$GAMEDIR/gamedata/gba/{gba2.sav,gba2.gba,gba_bios.bin}`; test files are copied to
  temporary device paths/XDG dirs and never committed or packaged. No decision change.

## Phase 1 — Launcher, data layout, and input implementation

- [x] 1.1 Implemented GBA auto-detection in `port/portmaster/Colosseum.sh` and
  `port/portmaster/XD.sh`: socket 2 only (`COLO_GBA2`/`COLO_GBA2_SAVE`), mGBA when
  `gba2.gba` exists, virtual when only `gba2.sav` exists, disabled when neither exists,
  `COLO_GBA_BIOS` only when `gba_bios.bin` exists and no explicit override, preserves
  explicit `COLO_GBA2`/`COLO_GBA2_SAVE`/`COLO_GBA_BIOS`, quotes paths, logs mode/paths,
  never sets `COLO_GBA1`, and does not create/copy/delete files. Device logs confirmed
  virtual and mGBA detection paths.
- [x] 1.2 No input override needed (task 0.3); existing default `PAD_BACK` binding verified.
- [x] 1.3 Launcher auto-detection/virtual path verified on the RG DS with temporary
  `XDG_DATA_HOME`; ISO paths and existing environment preserved; no package data created by
  the launcher. Explicit override preservation was verified by code inspection (not part of
  the device runs); remaining regression checks are tracked in 2.5.

## Phase 2 — Virtual save-only GBA validation

- [x] 2.1 Verified on the RG DS: only `gba2.sav` starts virtual GBA
  (`[gba] 2: virtual, from the save: TIGER's Emerald`), no mGBA/BIOS startup, no GBA
  screen/presenter.
- [ ] 2.2 Host GBA-core test `port/tools/gba_link_test/run.sh` was not run in this
  session (arm64 relink changed the host object build; a clean host-core test build is
  still pending).
- [ ] 2.3 Colosseum virtual validation: **trade completed on RG DS** using the Trade
  Center floor `0x394` (`gbaTradeRun`): `0x99` trainer/party upload, `0x55` trade upload,
  `traded: party slot 0 gets species 197 (No. 197)` (Mewtwo → Umbreon), `the save is
  written`, GBA backup preserved and `.sav` SHA-256 changed. `COLO_DEBUG_GBA=1` command/
  reply logs verified. The test save was a temporary copy with `POKECENTER_SAVEWARP` set
  (the game requires the GBA save saved at a Pokémon Center). **Still pending:** Colosseum
  Battle GBA team registration, Poké Coupon exchange, and a device comparison of
  `COLO_GBA_TRADE_ANYTIME=0` vs default (base flag logic retained; floor 119 clerk route
  not completed).
- [ ] 2.4 XD virtual validation: RG DS reached `POKéMON HQ LAB` (floor 0x8d/141) from a
  temporary copy of the real XD save and the XD test trade opened its trade screen
  (`test trade: after 31 frames`, `window 0x52`). Completed XD Trade Center trade, Battle
  Mode link, and XD-specific flag verification remain pending (GCI saves in `ROM/` were
  not loadable by the USA build; XD GCI is PAL `GXXP01`; the real USA card save copy loaded
  by Continue).
- [ ] 2.5 Full regression matrix pending: no-GBA launch equivalency, missing/invalid virtual
  save error handling, and install/update preservation of ISOs/saves/GBA files on device.

## Phase 3 — mGBA Game Pak and lower screen

- [x] 3.1 mGBA launcher path implemented (same auto-detection: `gba2.gba` + `gba2.sav`,
  optional `gba_bios.bin`, explicit overrides, logs mode/ROM/save/BIOS without contents).
- [x] 3.2 Conditional lower-screen output implemented: `gx_gba_bottom.cpp` uses the
  existing DRM master (`glvk::drmMasterFd()`), selects DSI-1 connector 74/CRTC 71, creates
  a CPU dumb buffer (`XRGB8888`, `drmModeAddFB2`), renders 2×/letterboxed 240×160 GBA
  images plus caption/status, updates on CRTC 71 with `drmModeSetCrtc`, and restores the
  previous CRTC/mode at `GXPC_Shutdown`/`releaseGlThread`. It is gated by
  `COLO_GBA_SCREEN=bottom` + mGBA, never runs for virtual mode, and falls back to the
  existing upper overlay on unavailable DSI-1/CRTC/DRM fd. Device log confirmed
  `[sms_gx] GBA bottom: DSI-1 connector 74 crtc 71 640x480` with no errors.
- [x] 3.3 Lower-screen caption/state handling implemented via `gx::overlayText` band
  (`GBA 2 ...` focus/on/off/controls hint) and `GXPC_GBAState`; upper overlay remains as
  fallback. GBA-screen focus still uses the base pad behavior.
- [ ] 3.4 mGBA device validation incomplete: startup, save backup, Game Pak title
  (`[gba] 2: Game Pak ... POKEMON EMERRE`), and lower-screen initialization were confirmed;
  full mGBA upper/lower trade/registration/coupon flows, GBA focus/power/button/audio
  checks, and normal-exit DB restore log (COLO_EXIT_AT uses `_exit`) remain pending.
- [ ] 3.5 Performance measurements pending (virtual baseline vs mGBA vs mGBA+bottom FPS,
  audio health, CPU cost). Not recorded; target profile unchanged.

## Phase 4 — Documentation, package, release, and closure

- [x] 4.1 Updated English documentation: root `README.md`, both package READMEs,
  `port/docs/BANANAOS-RGDS.md` (GBA files, virtual/mGBA, controls, backups,
  `COLO_GBA_TRADE_ANYTIME`, lower-screen details/limitations, no physical GBA, validation
  results and pending items). `port/docs/PC-PORT.md` already documents the base GBA link.
- [x] 4.2 Rebuilt and verified packages with `port/portmaster/build_zip.sh`:
  - `port/build/colosseum.zip` — 30,017,999 B — SHA-256
    `8977f1ddd9b24891305d2c94429f7d8c8136133a50454ead9221d31bfe1ab1d7` (11 entries;
    launcher `Colosseum.sh`; no `.gba`/`.sav`/`.iso`/`.gcm`/`.bios` or GBA/game data).
  - `port/build/xd.zip` — 30,612,297 B — SHA-256
    `5e5c918d56a977467e7f19c4a118f0f476ea202fa5b14eb035ddb28b8c9cacc6` (11 entries;
    launcher `XD.sh`; no GBA/game data).
  - Metadata/licenses and existing package layout retained (including mGBA MPL-2.0).
- [ ] 4.3 Release/tag not published: zips rebuilt locally; pushing/tagging awaits user
  confirmation. Task list/change notes recorded instead of publishing assets.
- [ ] 4.4 Archive not closed: `/cleto-archive` not run (release/remaining validation and
  memory/archive requirements pending).

E2E no viable: native handheld RG DS port; the change does not affect web behavior and no
web test tool or runnable web app is declared.
