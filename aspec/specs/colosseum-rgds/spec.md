# colosseum-rgds

## Purpose
Native port of Pokémon Colosseum (USA, GC6E01) for the Anbernic RG DS with BananaOS, on the EasyPSP Mali Vulkan runtime with a custom DRM/KMS swapchain, ALSA audio, and PortMaster packaging.

## Requirements

### Requirement: Native boot and rendering on BananaOS
The port SHALL start Pokémon Colosseum (USA, GC6E01) on the RG DS with BananaOS using the EasyPSP Mali Vulkan runtime and DRM/KMS presentation on the upper 640×480 screen, rendering title, field, and battle.

#### Scenario: Boot to title
- **WHEN** the player launches the port from the Ports shelf with a valid GC6E01 ISO and the EasyPSP runtime available
- **THEN** the port applies the game's fixups, plays the intro movies, and shows the title screen on the upper panel without crashes

#### Scenario: Field and battle
- **WHEN** the game enters the field or a battle
- **THEN** the port renders the scene, HUD, and text in 640×480 through Vulkan DRM/KMS and allows a clean exit with `rc=0`

### Requirement: Audio playback
The port SHALL play the game's audio through ALSA with audio enabled by default, without failing in `soundInit`.

#### Scenario: Startup with audio
- **WHEN** the port starts with default configuration
- **THEN** it opens a 48000 Hz output converting the game's 32000 Hz blocks and plays without SIGSEGV

### Requirement: Target performance profile
The port SHALL maintain the target profile (`COLO_FPS=30`, `SMS_GX_SCALE=1`, 4:3, HD/FXAA/MSAA/aniso extras off) with sustained 30 fps in field and battle.

#### Scenario: Sustained field and battle
- **WHEN** the player stays in the Pyrite Town field or in a battle with the target profile and audio enabled
- **THEN** the port sustains 30 fps or more (measured 30.1–30.2 in field and 30.3 in battle) and logs the real FPS

### Requirement: PortMaster package and player data
The package SHALL install in PortMaster format into `/data/roms/ports/` and SHALL read the player's own GC6E01 ISO from `colosseum/gamedata/GC6E01.iso`, without including game data or drivers, storing saves in `$XDG_DATA_HOME/colo-port` and restoring panfrost/governors on exit.

#### Scenario: Installation and launch from the shelf
- **WHEN** the player installs `colosseum.zip` and places the ISO at the indicated path
- **THEN** the launcher configures the pad mapping, switches panfrost to `mali_kbase`, launches the game with audio, saves/loads through the memory card, and restores the system on returning to the Ports menu

### Requirement: New Game on a new save slot without crashes
The Pokémon Colosseum port SHALL allow starting a new game from the title by choosing a new save slot (including when other slots are occupied) without closing or crashing, reaching the field with audio and a clean exit.

#### Scenario: New Game with a new slot and another occupied slot
- **WHEN** the player has at least one existing save in another slot and chooses New Game → the new save row in the slot picker
- **THEN** the port selects that slot, starts the new game, and reaches the field (`OUTSKIRT STAND`, floor 1) without SIGSEGV or unexpected close

#### Scenario: New Game with no previous saves
- **WHEN** there are no existing saves on the card
- **THEN** New Game starts the new game in the active slot without going through a crash and preserves normal save/load

#### Scenario: Coexistence with existing saves and XD
- **WHEN** the player installs the updated package with Colosseum saves and the XD package already present
- **THEN** the port preserves Colosseum saves/slots and XD data, and allows playing New Game, Continue, and saving without corruption
