# Pokémon XD: Gale of Darkness — native port for BananaOS (Anbernic RG DS)

This package runs the native aarch64 rebuild of **Pokémon XD: Gale of Darkness (USA, GXXE01)**
on BananaOS, using the device's **EasyPSP Mali Vulkan** runtime with a DRM/KMS own swapchain
(640×480 on the upper panel). The port is based on the OrreDROID/Orre Launcher native port
and the Pokemon-XD-Decomp decompilation.

This is the separate XD package (`xd.zip`). The Colosseum package (`colosseum.zip`) can be
installed side by side; each keeps its own ISO, binary and saves.

## Requirements

- Anbernic RG DS running BananaOS (RK3568, 4× Cortex-A55, Mali-G52 2EE, 3 GB RAM).
- EasyPSP Mali runtime installed at `/data/banana/easypsp` (provides `mali_kbase.ko`,
  `libMaliVulkan.so.1`, `libvulkan.so.1`, `mali.json`). Without EasyPSP Vulkan, the DRM/KMS
  output cannot start; the launcher logs a clear error instead of booting a black screen.
- Your own **Pokémon XD: Gale of Darkness (USA, GXXE01)** ISO placed at
  `xd/gamedata/GXXE01.iso`. No game data is included in this package.
- Audio uses the device's ALSA output; no external SDL or GPU drivers are bundled.

## Regional ROM support

This package runs the **USA** XD release (`GXXE01`) only. European/PAL images (`GXXP01`,
En/Fr/De/Es/It) are not supported by this build: `host/dvd.c` rejects the disc ID before
boot, and the compiled game code/DOL/REL layout is for the USA release. If only a
`GXXP01` ISO is present in `gamedata/`, `XD.sh` prints a specific unsupported
European/PAL message and exits non-zero; it never renames or modifies the ISO. European
languages on the USA disc are a separate `COLO_LANGUAGE` language-pack feature (no
official XD packs yet), not European-ROM support.

## Game Boy Advance link (RG DS)

The launcher automatically detects user-supplied GBA files in
`/data/roms/ports/xd/gamedata/gba/` (none are bundled or committed):

- `gba2.sav` — Gen 3 save (Ruby/Sapphire/Emerald/FireRed/LeafGreen): virtual save-only GBA
  on controller socket 2 (no Game Pak, BIOS, or GBA picture; controller 1 drives the GBA
  side in trades).
- `gba2.gba` — Game Pak dump for mGBA (takes precedence over save-only); uses `gba2.sav`
  and optional `gba_bios.bin` (otherwise mGBA's built-in BIOS).
- `Back` (`PAD_BACK`) switches game/GBA focus; hold ~1 second to power the GBA on/off.
  A/B/Start/L/R/D-pad or stick and Z/X/Y Select work the GBA. `COLO_GBA_VOLUME` sets mGBA
  volume; `COLO_DEBUG_GBA=1` logs the link.
- `COLO_GBA_SCREEN=bottom` opts into showing the mGBA picture on the lower 640×480 panel
  (`DSI-1`) while the game remains on the upper panel; without it, or if unavailable, the
  upper-screen GBA overlay is used. Virtual save-only mode never starts the lower output.
- Saves are backed up before first GBA power-on under
  `$XDG_DATA_HOME/colo-port/gba-backups/` (max 20 per save); explicit `COLO_GBA2*`/`COLO_GBA_BIOS`
  overrides are preserved. `COLO_GBA_TRADE_ANYTIME=0` restores the original story gating
  for the Trade Center (default trades anytime). XD's GBA trade program expects the
  Game Pak version, Hall of Fame/game-clear flags, and (for FRLG) Network Machine flags
  that `host/gba_virtual.c` derives from the supplied save.
- No physical Game Boy Advance hardware backend is provided.

RG DS validation status in this change: launcher auto-detection and virtual save mode were
confirmed, the XD save loads to `POKéMON HQ LAB`, and the XD test trade opened its trade
screen; completing the XD GBA trade, Battle Mode link, and mGBA/lower-screen XD flows are
still pending (see `port/docs/BANANAOS-RGDS.md`).

## Install (manual / zip)

1. Copy this package (`XD.sh` and the `xd/` folder) into `/data/roms/ports/`
   (PortMaster installs `xd.zip` the same way). Existing `colosseum/` and `Colosseum.sh`
   are left untouched.
2. Put your ISO at `/data/roms/ports/xd/gamedata/GXXE01.iso`.
3. Launch **Pokémon XD: Gale of Darkness** from the Ports shelf. The game switches panfrost
   to `mali_kbase`, sets the GPU to 800 MHz and the CPU to `performance`, and restores the
   original governors and panfrost when it exits.

## Controls

The port reads the RG DS `retrogame_joypad` natively through SDL; the PortMaster
`control.txt` / `mod_BananaOS.txt` helpers provide the controller mapping. gptokeyb is not
needed. GameCube controls follow the game's normal mapping on the handheld pad.

## Saves, cache and logs

- Saves, settings and auto saves for XD: `$HOME/.local/share/colo-port/xd` (`/data/home/.local/share/colo-port/xd`).
  Colosseum's saves stay in `$HOME/.local/share/colo-port/card-a`.
- XD shader/pipeline cache: `$HOME/.cache/xd-port/sms-port` (isolated from Colosseum's cache).
- Run log: `/data/home/xd-run.log`.

## Performance profile

Target profile (fixed by the launcher): 30 fps, internal resolution 1×, 4:3, 640×480 upper
panel, HD models/text/extra textures off, FXAA/MSAA/aniso off, audio enabled. The launcher
reuses the Colosseum RG DS DRM/KMS pipeline and CPU/GPU tuning.

Measured on the RG DS in this untested build: title/menu ~60 fps; field (`POKéMON HQ LAB`)
~24–27 fps; battle (`LOSTEN`) ~18–23 fps sustained. The 30 fps gate is **not** met in this
build; see `port/docs/BANANAOS-RGDS.md` in the source tree for the profile breakdown.

## Fixed in this build

- **New Game opening ship scene crash fixed:** entering the opening ship scene (floor
  `0x182`) without `COLO_SKIP_MOVIES` used to end with a SIGSEGV in `libc.so.6`. The game
  objects use the arm64 Apple vararg ABI (variadic arguments on the stack), while
  `colo_GSlogWrite`/`OSPanic` read them with AAPCS `va_list`; `colo_v_GSlogWrite` +
  `colo_v_OSPanic` and the `va_shims.s` import shims fix it. Validated on the RG DS:
  New Game → opening ship scene → field `POKéMON HQ LAB` (floor 141) → battle `LOSTEN`
  (floor 549), with `rc=0`.

## Known issues (untested build)

- **Performance below the 30 fps target:** battle ~18–23 fps and field ~24–27 fps.
- **Continue/load in XD:** validated on the RG DS by loading a copied slot 1 / auto-save in a
  temporary card (`saves: slot 1 loaded`, `card: played on from the auto save`, `rc=0`); a
  complete post-load story route was not part of this baseline pass.
- This build is marked **untested/prerelease**; Colosseum's package and saves are not
  modified by installing/using this XD package.

## Building

The XD binary is built from `port/` with `COLO_GAME=xd` and the Linux arm64 cross toolchain;
see `port/docs/BANANAOS-RGDS.md` for the exact environment, XD decomp pin (`919b713…`), patches
and validation notes. The packaging script `port/portmaster/build_zip.sh xd` copies the
compiled `port/build/xd` into `xd/xd.aarch64` and creates `xd.zip`.

## Licences and credits

See `licenses/` in this folder. The port is MIT-licensed and includes third-party components
listed in `licenses/THIRD-PARTY.md`; the EasyPSP Mali runtime and the game image are not
redistributed here. Pokémon XD: Gale of Darkness is © Nintendo / Creatures / GAME FREAK; this
port is not affiliated with or endorsed by them.
