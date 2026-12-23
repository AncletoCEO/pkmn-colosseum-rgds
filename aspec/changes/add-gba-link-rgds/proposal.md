# Proposal: Add GBA link support to the RG DS ports (Colosseum and XD)

## Problem

The PC/Android base carried by this repository already implements the Game Cube–Game Boy Advance
link (`port/host/gba.c`, `port/host/gba_virtual.c`, `port/host/gbatrade.c`,
`port/host/xd/gbatrade.c`, `port/host/xd/gbalink.c`, `port/ext/gba_link`, `port/ext/mgba`,
and the GBA patches in `port/patches/series/` and `port/patches/series-xd/`). Both
`port/build/colosseum` and `port/build/xd` include the GBA symbols (`colo_gba_*`,
`colo_mgba_*`, `GXPC_GBAScreen`, `GXPC_GBAState`), and `port/docs/PC-PORT.md` documents the
two supported GBA kinds:

- **Virtual save-only GBA** (`COLO_GBA2_SAVE=path` without `COLO_GBA2`): `host/gba_virtual.c`
  answers from a Gen 3 `.sav` (Ruby/Sapphire/Emerald/FireRed/LeafGreen), without a Game Pak or
  BIOS. It supports team/party data, Poké Coupons/PC items, trades, and XD's flags. In a trade,
  controller 1 plays the GBA side.
- **mGBA Game Pak** (`COLO_GBA2=path`): `ext/gba_link` runs mGBA on a thread in step with the
  game clock; its screen is drawn by `sms_gx` (`gx_gba_overlay.cpp`), its audio is mixed by
  `host/audio.c`, and `host/pad.cpp` maps the controls.

The game features already wired by the base are:

- **Colosseum:** registering a GBA team for Colosseum Battle, trading in the Trade Center under
  Phenac City's Pokémon Center (floor 119), and the Poké Coupon exchange. With
  `COLO_GBA_TRADE_ANYTIME` unset or set to `1` (the base default), the Trade Center is
  available before the story ends; `=0` keeps the original story gating.
- **XD:** trading in the Trade Center under Gateon Port's Pokémon Center (floor `0x66`) and the
  Battle Mode link; XD has no Poké Coupons. XD's virtual mode uses `xd_flags` (Game Pak version,
  Hall of Fame/game-clear flags).

However, the RG DS packages do not expose any of this:

- `port/portmaster/Colosseum.sh` and `port/portmaster/XD.sh` export no `COLO_GBA*` variables,
  do not look for GBA files under `$GAMEDIR/gamedata/`, and have no `bindings.txt`/`COLO_BINDINGS`
  for the RG DS controller.
- The package READMEs and `port/docs/BANANAOS-RGDS.md` do not describe GBA files, modes,
  controls, backups, or limitations.
- The RG DS has two 640×480 panels, but `port/ext/sms_gx/src/vk/glvk_device.cpp` opens one DRM
  output and hardcodes `DSI-2` (upper panel) with a single CRTC and swapchain. The lower panel
  (`DSI-1`) is not used; `port/docs/BANANAOS-RGDS.md` records “The second display stays off.”
- Virtual GBA is documented as tested in Colosseum (registration, coupon prize, and trade
  byte-for-byte against Emerald), but neither mode is validated on the RG DS for both games.

There is no physical-GBA backend in the base: the game's GBA library is answered locally by the
virtual GBA or mGBA. Connecting a real Game Boy Advance over a cable/adapter would require a new
transport backend and is not part of this change.

## Proposed change

Expose the existing GBA link support in both RG DS PortMaster packages, with the launcher,
data layout, input, display, documentation, and device validation required to use it. Do not
change game code or add GBA data to the repository or packages.

```text
$GAMEDIR/gamedata/gba/
  gba2.sav        Gen 3 battery save (user-supplied)
  gba2.gba        optional Game Pak dump (user-supplied)
  gba_bios.bin    optional GBA BIOS dump (user-supplied)

launcher auto-detection -> COLO_GBA2 / COLO_GBA2_SAVE / COLO_GBA_BIOS
  |-- save only: gba_virtual.c (no mGBA core, no BIOS, no GBA picture)
  `-- Game Pak:  mGBA core -> GXPC_GBAScreen
                               |-- upper-screen overlay (fallback/current)
                               `-- DSI-1 lower panel via secondary DRM output (mGBA, opt-in)
```

### Phase 1 — Virtual save-only GBA (first delivery)

1. **Launcher auto-detection.** In both `Colosseum.sh` and `XD.sh`, detect user files in
   `$GAMEDIR/gamedata/gba/` without creating, copying, or deleting them:
   - `gba2.gba` present → mGBA mode: export `COLO_GBA2=$GAMEDIR/gamedata/gba/gba2.gba` and
     `COLO_GBA2_SAVE=$GAMEDIR/gamedata/gba/gba2.sav`;
   - otherwise `gba2.sav` present → virtual mode: export only
     `COLO_GBA2_SAVE=$GAMEDIR/gamedata/gba/gba2.sav`;
   - otherwise leave the GBA link disabled and preserve the current launch exactly;
   - if `gba_bios.bin` exists, export `COLO_GBA_BIOS`; otherwise leave the built-in mGBA BIOS;
   - never set `COLO_GBA1`, which maps to controller 1; use socket 2 (`COLO_GBA2`);
   - preserve explicit user overrides from the environment instead of replacing them;
   - log the selected GBA mode/path without printing save contents.
2. **Save protection.** Keep the base behavior: copy an existing GBA save to
   `$XDG_DATA_HOME/colo-port/gba-backups` (or `COLO_GBA_BACKUPS`) before the GBA first powers on
   in a session, keep at most 20 backups per save, and never delete or rewrite user files during
   installation/update. Preserve the base's atomic virtual-save write and mGBA save flush.
3. **Trade Center and features.** Keep the existing default trade-anytime behavior in both
   games and document `COLO_GBA_TRADE_ANYTIME=0` as the opt-out; no game-code change.
4. **Input.** Use the existing defaults (`GBA = G` / `PAD_BACK`, hold ~1 s to toggle power;
   GBA A/B/Start/L/R/D-pad/stick and Z/X/Y Select). Verify the RG DS pad mapping and add a
   package-level `bindings.txt`/`COLO_BINDINGS` override only if the RG DS mapping leaves
   `PAD_BACK` unusable. Virtual mode must work with auto power and need no GBA screen; its
   trade side is controlled with controller 1.
5. **Validation (virtual).** On the RG DS, using user-owned test `.sav` files (not committed),
   validate Colosseum (register/trade/coupons) and XD (Trade Center/Battle Mode) with
   `COLO_DEBUG_GBA=1`; verify backups, save writes, no changes to the other game's saves/ISO,
   audio, clean exit (`rc=0`), panfrost restoration, and unchanged behavior when no GBA files
   are present.

### Phase 2 — mGBA Game Pak and lower screen (after the DRM probe)

1. **mGBA path.** Enable `gba2.gba` via `COLO_GBA2` + save, with optional `gba_bios.bin`; use
   the existing `host/gba.c` thread, mGBA screen overlay, mixed audio, power/focus controls, and
   save backups. Validate both games with user-owned test ROM/save files (not committed).
2. **Lower-screen GBA picture.** First run a read-only DRM/KMS probe on the RG DS to confirm
   `DSI-1` exists, has a 640×480 mode, has an independently usable CRTC/possible_crtcs, and how
   BananaOS expects both panels restored on exit. If confirmed, add an opt-in secondary
   DRM/KMS output (`COLO_GBA_SCREEN=bottom`) in the same process:
   - keep the game on `DSI-2`; render the mGBA `240×160` frame, scaled/letterboxed, on `DSI-1`
     using a CPU dumb-buffer presenter (avoid a second Vulkan swapchain because libmali cannot
     export memory and `VK_KHR_display` enumerates no displays on this device);
   - feed it from the existing `GXPC_GBAScreen` path; update only when the GBA is on and has a
     new frame; keep a caption/focus indicator; restore the previous CRTC/mode of both outputs
     on exit;
   - if `DSI-1` is unavailable or not independently drivable, do not enable the lower output:
     keep the current upper-screen overlay/status and record the limitation (and amend the
     decision before implementation);
   - in virtual save-only mode there is no GBA picture; leave the lower panel off (or show
     status only if the approved scope asks for it).
3. **Performance.** The virtual path must not start an mGBA core or the lower-screen presenter.
   Measure field/battle FPS with mGBA and the lower screen enabled for both games (XD is already
   below the 30 fps target), check audio health and CPU cost, and record results before release;
   keep the feature opt-in and fall back to the upper overlay if the lower output is disabled.

### Phase 3 — Packaging, docs, and release

- Update root `README.md`, both package READMEs, `port/docs/BANANAOS-RGDS.md`, and
  `port/docs/PC-PORT.md` (if needed) with file locations, modes, controls, backups,
  `COLO_GBA_TRADE_ANYTIME`, lower-screen behavior/limitations, and the no-physical-GBA note.
- Rebuild `colosseum.zip` and `xd.zip` with `port/portmaster/build_zip.sh`; verify no GBA
  ROM/save/BIOS, ISO, or other game data is included and existing metadata/licenses (including
  mGBA MPL-2.0) remain.
- Publish a new release/tag with both zips and `.sha256` files, leaving all already-published
  tags/assets untouched; document the untested status and validation results.

## Scope

**In:**

- Launcher auto-detection and `COLO_GBA*` configuration for both Colosseum and XD packages.
- User-provided GBA save/ROM/BIOS under `$GAMEDIR/gamedata/gba/`; no data bundled.
- Save-only virtual GBA and mGBA Game Pak modes, including trade/coupon/registration/Battle Mode
  features already supported by the base, trade-anytime default, backups, controls, and audio.
- RG DS controller binding verification/override for GBA focus, power, and buttons.
- Opt-in lower-screen (`DSI-1`) mGBA picture via a secondary DRM/KMS output, subject to the DRM
  probe, with the upper overlay as fallback.
- Device validation for both games, performance measurement, documentation, package rebuild,
  and a new release preserving old tags.

**Out:**

- A physical GBA link backend (real hardware, cable/adapter/USB/Bluetooth/network transport).
- Bundling or committing GBA ROMs, saves, BIOS dumps, ISOs, or other game data.
- Game-code/decomp changes or changes to the game's GBA protocol unless validation finds a
  base bug; any such fix is evaluated separately.
- New game features not present in the base (for example e-Reader card UI on RG DS, a
  configuration menu, touch controls, or general lower-screen UI).
- General performance optimization of the game port or changing the target profile; only the
  GBA impact is measured and documented.
- Official PortMaster repository submission, GLES fallback, or supporting other CFWs.

## Risks

- **DRM topology is not confirmed yet:** `glvk_device.cpp` only has evidence for `DSI-2` and one
  CRTC; `DSI-1` may not be independently drivable or may be left disabled by BananaOS. Mitigation:
  run the Phase 0 read-only DRM probe first; if there is no independent CRTC, keep the upper
  overlay and document the limitation instead of promising a lower panel.
- **mGBA CPU cost on RK3568:** Colosseum is near the 30 fps gate and XD is already below it.
  Mitigation: deliver virtual save-only first (no mGBA core), keep mGBA auto-powered only during
  links, measure field/battle FPS with the lower presenter, and keep the lower screen opt-in.
- **RG DS controller mapping unknown:** `PAD_BACK` may not map to a usable RG DS button.
  Mitigation: inspect the PortMaster/SDL controller mapping on device, provide a
  `bindings.txt`/`COLO_BINDINGS` override if needed, and ensure virtual mode works with automatic
  power and controller 1 in trades.
- **GBA save corruption or accidental overwrite:** the virtual path writes the same `.sav` the
  player supplies. Mitigation: backup before first power, atomic save replacement, use temporary
  save copies for validation, preserve user files during package install, and report invalid
  saves without substituting another file.
- **XD virtual-mode flags may reject a save:** XD trades need Game Pak version and Hall of
  Fame/game-clear flags (and FRLG Network Machine for some trades). Mitigation: validate with
  appropriate user-owned test saves and `COLO_DEBUG_GBA=1`; document save-progress requirements.
- **Second DRM output stability:** two CRTCs/page flips in one process can conflict with DRM
  master, the existing single-flip event handling, or `pm_finish`/panfrost restoration.
  Mitigation: probe first, keep the secondary output isolated behind an opt-in flag, restore both
  old CRTC/modes on exit, and test the return to the Ports shelf.
- **Scope or package creep:** adding GBA files or a new UI could collide with existing ISOs,
  saves, or package updates. Mitigation: use the per-package `gamedata/gba/` directory, keep
  decisions proposed until approved, and verify zips contain no copyrighted data.

## Decisiones

- **memory_key:** gba-link-rgds-modes
  **Elección:** Expose both existing GBA paths in Colosseum and XD: deliver the save-only virtual
  GBA first (no Game Pak/BIOS, no GBA picture), then the mGBA Game Pak path with screen, audio,
  and controls.
  **Descartado:** Implementing only mGBA or only virtual mode; adding a physical-GBA transport
  backend; touching game code.
  **Justificación:** The base already implements both paths and the game features; virtual
  mode covers registration, trades, coupons, and Battle Mode from a `.sav` with minimal CPU
  cost, while mGBA is only needed for a real Game Pak picture/UI. A physical GBA backend does
  not exist in the tree and is a separate project.
  **Refs:** `port/host/gba.c` ; `port/host/gba_virtual.c` ; `port/host/xd/gbalink.c` ;
  `port/ext/gba_link/colo_gba.h` ; `port/docs/PC-PORT.md`
  **Estado:** propuesto

- **memory_key:** gba-link-rgds-data-layout
  **Elección:** Use per-package user-supplied files in `$GAMEDIR/gamedata/gba/`: `gba2.sav` for a
  Gen 3 save-only virtual GBA, optional `gba2.gba` for an mGBA Game Pak (with `gba2.sav`), and
  optional `gba_bios.bin`. Launchers auto-detect them, preserve explicit environment overrides,
  use socket 2 (`COLO_GBA2*`), keep backups in `$XDG_DATA_HOME/colo-port/gba-backups`, and never
  ship or modify user files during installation.
  **Descartado:** Bundling GBA ROM/save/BIOS data; a global shared GBA folder across packages;
  using controller 1 (`COLO_GBA1`); a custom configuration UI instead of files/env.
  **Justificación:** This follows the existing player-supplied `gamedata/<game>.iso` boundary
  and separate package layout (`colosseum/` and `xd/`), avoids controller 1 conflicts, keeps
  the base's backup/save behavior, and lets users override paths with the existing `COLO_GBA*`
  variables.
  **Refs:** `port/portmaster/Colosseum.sh` ; `port/portmaster/XD.sh` ;
  `port/portmaster/build_zip.sh` ; `port/host/gba.c` ; `port/docs/BANANAOS-RGDS.md`
  **Estado:** propuesto

- **memory_key:** gba-link-rgds-trade-anytime
  **Elección:** Keep the base default that makes the Trade Center available before the story ends
  in both games (`COLO_GBA_TRADE_ANYTIME` unset or `1`), and document `=0` to restore the
  original story gating.
  **Descartado:** Changing the default to story-gated or removing the existing hook.
  **Justificación:** `port/host/gbatrade.c` and `port/host/xd/gbatrade.c` already implement this
  port feature; keeping it makes the GBA trade flow usable and testable without completing the
  story, while the environment variable preserves the retail behavior for players who want it.
  **Refs:** `port/host/gbatrade.c` ; `port/host/xd/gbatrade.c` ; `port/docs/PC-PORT.md`
  **Estado:** propuesto

- **memory_key:** gba-link-rgds-bottom-screen
  **Elección:** After a DRM probe, use the lower `DSI-1` panel for the mGBA picture while the game
  stays on `DSI-2`, through an opt-in secondary DRM/KMS dumb-buffer output (`COLO_GBA_SCREEN=bottom`)
  in the same process; fall back to the current upper-screen overlay if `DSI-1` or an independent
  CRTC is unavailable. Virtual save-only mode has no GBA picture and keeps the upper caption.
  **Descartado:** A second Vulkan swapchain (libmali cannot export memory and `VK_KHR_display`
  enumerates no displays on this device); a separate helper process (DRM master conflict);
  swapping the game to the lower panel instead of showing both (loses the main view); forcing
  the lower panel on when the hardware cannot drive it independently.
  **Justificación:** The RG DS has two 640×480 panels and the existing DRM code already owns the
  master and uses dumb buffers; a CPU-scaled `240×160` GBA frame is small and avoids another
  Vulkan surface. An opt-in flag and upper-overlay fallback preserve the validated single-screen
  path if the hardware/DRM topology cannot support two independent outputs.
  **Refs:** `port/ext/sms_gx/src/vk/glvk_device.cpp` ;
  `port/ext/sms_gx/src/gx_gba_overlay.cpp` ; `port/host/gba.c` ;
  `port/host/pad.cpp` ; `port/docs/BANANAOS-RGDS.md`
  **Estado:** propuesto

- **memory_key:** gba-link-rgds-input
  **Elección:** Preserve the base GBA controls (`GBA = G` / `PAD_BACK`, hold about one second to
  toggle power; A/B/Start/L/R/D-pad/stick and Z/X/Y Select while focused), verify the RG DS pad
  mapping, and add a package `bindings.txt`/`COLO_BINDINGS` override only if needed; virtual
  trades use controller 1 for the GBA side.
  **Descartado:** Hardcoding a new RG DS-only button before probing the mapping; requiring a
  keyboard; adding a custom settings screen for GBA controls.
  **Justificación:** `host/pad.cpp` already maps controller buttons and the RG DS exposes a
  native SDL controller; virtual mode needs no GBA focus for automatic linking and uses
  controller 1 in trades. Reusing the existing binding mechanism is the smallest change.
  **Refs:** `port/host/pad.cpp` ; `port/host/gba_virtual.c` ;
  `port/portmaster/Colosseum.sh` ; `port/portmaster/XD.sh`
  **Estado:** propuesto

- **memory_key:** gba-link-rgds-validation-release
  **Elección:** Validate virtual mode first and then mGBA/lower screen on the RG DS with
  user-owned test save/ROM files that are never committed or packaged; verify both games, save
  backups, controls, audio, performance impact, clean exit, and restoration; publish a new
  release/tag with updated `colosseum.zip` and `xd.zip` plus `.sha256`, preserving all existing
  tags and assets.
  **Descartado:** Publishing without RG DS validation; bundling test ROM/save/BIOS files;
  rewriting already-published releases or tags.
  **Justificación:** The remaining unknowns (DRM topology, controller mapping, mGBA CPU cost,
  audio, save writes, and panfrost cleanup) can only be verified on the hardware; the repository
  already follows immutable tags and player-supplied data for each release.
  **Refs:** `port/tools/gba_link_test/run.sh` ; `port/portmaster/build_zip.sh` ;
  `port/docs/BANANAOS-RGDS.md` ; `aspec/changes/add-gba-link-rgds/tasks.md`
  **Estado:** propuesto
