# pokemon-xd-rgds

## Purpose
Native port of Pokémon XD: Gale of Darkness (USA, GXXE01) for the Anbernic RG DS with BananaOS, on the EasyPSP Mali Vulkan runtime with a custom DRM/KMS swapchain, ALSA audio, and PortMaster packaging.

## Requirements

### Requirement: Native XD build and rendering on BananaOS
The XD binary SHALL be built with `COLO_GAME=xd` for Linux arm64 and SHALL run on the Anbernic RG DS with BananaOS using the EasyPSP Mali Vulkan runtime and the DRM/KMS swapchain on the upper 640×480 screen, rendering title, field, and battle without crashes.

#### Scenario: Boot to title
- **WHEN** the player launches the XD port from the Ports shelf with a valid GXXE01 ISO and the EasyPSP runtime available
- **THEN** the port applies the game's fixups, plays the intro movies, shows the title screen on the upper panel, and executes no PAC instructions unsupported by the Cortex-A55

#### Scenario: Field and battle
- **WHEN** the game enters the field or a battle with the XD ISO loaded
- **THEN** the port renders the scene, HUD, and text through Vulkan DRM/KMS and allows a clean exit with `rc=0`

### Requirement: XD audio and save integration
The XD port SHALL play the game's audio through ALSA with audio enabled by default and SHALL save/load on XD's own memory card without modifying Colosseum's saves.

#### Scenario: Startup with audio and separate saves
- **WHEN** the XD port starts with default configuration and Colosseum data already exists in `$XDG_DATA_HOME/colo-port`
- **THEN** it opens a 48000 Hz output converting the 32000 Hz blocks, does not fail in `soundInit`, uses `$XDG_DATA_HOME/colo-port/xd/card-a` for its saves, and leaves Colosseum's `card-a` untouched

#### Scenario: Save and continue
- **WHEN** the player saves or generates an auto-save in XD and then chooses Continue
- **THEN** the port loads the XD save from `$XDG_DATA_HOME/colo-port/xd/card-a` without depending on data included in the package

### Requirement: XD target performance profile
The XD port SHALL maintain the target profile (`COLO_FPS=30`, `SMS_GX_SCALE=1`, 4:3, 640×480, no HD/FXAA/MSAA/aniso, audio enabled) with sustained 30 fps in field and battle, isolating its shader/pipeline cache from Colosseum's.

#### Scenario: Sustained field and battle
- **WHEN** the player stays in the XD field or in a battle with the target profile and audio enabled
- **THEN** the port sustains 30 fps or more, logs the real FPS, and uses a shader/pipeline cache separate from Colosseum's with the 1291 XD programs compiling in the background without a crash

### Requirement: XD PortMaster package and release asset
The XD port SHALL be distributed as an independent PortMaster package `xd.zip` with `XD.sh` and an `xd/` folder, read the player's own ISO directly from `xd/gamedata/GXXE01.iso`, restore panfrost/governors on exit, and be published as a second zip alongside `colosseum.zip` in a new release, without including game data or drivers.

#### Scenario: Installation and coexistence with Colosseum
- **WHEN** the player installs `xd.zip` into `/data/roms/ports/` and places the ISO at `xd/gamedata/GXXE01.iso`
- **THEN** `XD.sh` configures the pad mapping through `control.txt`/`mod_BananaOS`, switches panfrost to `mali_kbase`, launches `xd.aarch64` with audio, preserves the Colosseum package/saves, returns to the menu with `pm_finish`, and restores the system

#### Scenario: Release assets
- **WHEN** the new release is published with the approved validation
- **THEN** the release contains `colosseum.zip` and `xd.zip` with notes/SHA-256/licenses and without rewriting the already published `0.0.1-untested` tag
