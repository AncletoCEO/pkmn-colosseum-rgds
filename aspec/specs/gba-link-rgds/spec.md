# Spec: gba-link-rgds

## Purpose

TBD

## Requirements

### Requirement: GBA link activation from user-provided files

The Colosseum and XD RG DS launchers SHALL activate GBA link support on controller socket 2 from user-provided files under `$GAMEDIR/gamedata/gba/`, using `gba2.sav` for a Gen 3 save-only virtual GBA and `gba2.gba` with a save for an mGBA Game Pak, without bundling ROM, save, or BIOS data in the packages.

#### Scenario: Save-only virtual GBA
- **WHEN** `$GAMEDIR/gamedata/gba/gba2.sav` exists, `gba2.gba` does not exist, and no explicit `COLO_GBA2` override is set
- **THEN** the launcher sets `COLO_GBA2_SAVE` to that save, leaves `COLO_GBA2` unset, and the game uses a virtual GBA on socket 2 without a Game Pak or BIOS

#### Scenario: mGBA Game Pak
- **WHEN** `$GAMEDIR/gamedata/gba/gba2.gba` exists
- **THEN** the launcher sets `COLO_GBA2` to the ROM and `COLO_GBA2_SAVE` to `$GAMEDIR/gamedata/gba/gba2.sav` (exporting `COLO_GBA_BIOS` only when `gba_bios.bin` exists) and the game runs the Game Pak with mGBA on socket 2

#### Scenario: No GBA files
- **WHEN** no GBA files or explicit `COLO_GBA*` overrides are present
- **THEN** the launcher leaves the GBA link disabled and the game's existing launch, saves, performance profile, and package behavior are unchanged

#### Scenario: Explicit override
- **WHEN** the player sets an explicit `COLO_GBA*` environment variable
- **THEN** the launcher preserves the override instead of replacing it and never sets `COLO_GBA1` for the socket 2 GBA

### Requirement: GBA connectivity features in both games

The RG DS ports SHALL support the GBA link features already wired by the base port in Colosseum and XD through the configured GBA on socket 2, without game-code changes.

#### Scenario: Colosseum GBA features
- **WHEN** the player uses the GBA link in Colosseum with the configured virtual or mGBA GBA
- **THEN** the port supports GBA team registration for Colosseum Battle, Trade Center trades (floor 119), and the Poké Coupon exchange

#### Scenario: XD GBA features
- **WHEN** the player uses the GBA link in XD with the configured virtual or mGBA GBA
- **THEN** the port supports Trade Center trades (floor `0x66`) and the Battle Mode link with XD's GBA flags, and does not expose Colosseum's Poké Coupons

#### Scenario: Trade-anytime opt-out
- **WHEN** `COLO_GBA_TRADE_ANYTIME=0` is set
- **THEN** Trade Center availability keeps the game's original story gating; with the variable unset or equal to `1`, both games keep the port's trade-anytime behavior

### Requirement: GBA save protection and backups

The port SHALL protect the player's GBA save by backing it up before first use and by writing updates without corrupting the user-supplied file.

#### Scenario: Save backup before first use
- **WHEN** a configured GBA save exists and the GBA is first powered on in a session
- **THEN** the port copies the save to `$XDG_DATA_HOME/colo-port/gba-backups/` (or `COLO_GBA_BACKUPS`) before changing it and retains at most the 20 newest backups per save

#### Scenario: Trade or upload writes the save
- **WHEN** the game completes a trade or item/coupon upload with the virtual GBA
- **THEN** the virtual GBA writes the updated Gen 3 save to the alternate save slot atomically and the game receives the saved confirmation

#### Scenario: Invalid or missing virtual save
- **WHEN** the configured virtual `.sav` is missing or is not a valid Gen 3 battery save
- **THEN** the port reports the error, does not corrupt the file, and does not silently substitute another save

### Requirement: RG DS GBA controls and audio

The port SHALL let the RG DS controller operate the GBA and SHALL mix GBA audio into the game's audio output.

#### Scenario: GBA focus and power
- **WHEN** the player taps the configured `GBA` binding or holds it for about one second
- **THEN** the port switches input focus between the game and the GBA, or turns the GBA on or off respectively, using the documented RG DS binding

#### Scenario: Virtual GBA trade input
- **WHEN** a trade runs with the save-only virtual GBA
- **THEN** controller 1 supplies the GBA side's input and the player needs no GBA focus or GBA screen

#### Scenario: GBA audio
- **WHEN** an mGBA Game Pak is powered on and produces sound
- **THEN** the port mixes the GBA audio into the game's audio output (respecting `COLO_GBA_VOLUME` when set) without breaking the game's audio playback

### Requirement: Lower-screen GBA picture for mGBA

The port SHALL support showing the mGBA Game Pak picture on the RG DS lower 640×480 panel while the game remains visible on the upper panel, using an opt-in secondary DRM/KMS output when the hardware exposes an independent lower-panel CRTC, and SHALL fall back to the existing upper-screen overlay otherwise.

#### Scenario: Lower-screen mGBA picture
- **WHEN** mGBA mode is active, the lower-screen output is enabled, and the lower panel is independently available
- **THEN** the port renders the scaled/letterboxed GBA `240×160` picture on the lower panel while the game remains on the upper panel, and restores the lower panel's previous CRTC and mode on exit

#### Scenario: Lower-screen fallback
- **WHEN** the lower panel is unavailable, is not independently controllable, or the lower-screen option is disabled
- **THEN** the port keeps the existing upper-screen GBA overlay/status, launches without failing, and exits normally

#### Scenario: Virtual GBA has no picture
- **WHEN** the save-only virtual GBA is active
- **THEN** the port does not start mGBA or a GBA picture presenter on the lower panel and keeps any GBA status/caption on the upper overlay

### Requirement: GBA packaging, performance, and release boundary

The GBA link support SHALL ship in `colosseum.zip` and `xd.zip` without GBA ROM, save, BIOS, or other game data, preserve user files and existing saves/ISOs during install/update, and document the GBA performance impact before release.

#### Scenario: Package content and user files
- **WHEN** the updated packages are installed over existing Colosseum and XD installs
- **THEN** they contain no GBA ROM/save/BIOS or game data, preserve existing ISOs, game saves, and installed GBA user files, and include updated English documentation and mGBA attribution/licenses

#### Scenario: Virtual GBA performance overhead
- **WHEN** the save-only virtual GBA is configured
- **THEN** no mGBA core or lower-screen GBA presenter is started and the existing game target profile is not knowingly degraded

#### Scenario: mGBA performance measurement
- **WHEN** mGBA mode and the lower-screen GBA display are used on the RG DS
- **THEN** validation records field and battle FPS, audio health, CPU impact, clean exit, and panfrost restoration for both games before release

#### Scenario: New release
- **WHEN** validation completes and the change is released
- **THEN** a new tag/release publishes updated `colosseum.zip` and `xd.zip` with `.sha256` files and notes, leaving all already-published tags and assets unchanged
