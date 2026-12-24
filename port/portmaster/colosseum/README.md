# Pokémon Colosseum — native port for BananaOS (Anbernic RG DS)

This package runs the native aarch64 rebuild of **Pokémon Colosseum (USA, GC6E01)** on
BananaOS, using the device's **EasyPSP Mali Vulkan** runtime with a DRM/KMS own swapchain
(640×480 on the upper panel). The port is based on the OrreDROID/Orre Launcher native port
and the pkmn-colosseum decompilation.

## Fixed in this build (0.0.4-untested)

- **New Game on a new save slot crash fixed:** choosing New Game → the new-save row (for
  example with slot 1 already saved) used to close the game with a SIGSEGV in `libc`
  (`strlen(0x53)`) right after the save-slot picker. The game code is unchanged; the binary
  was rebuilt with the shared Apple-arm64 vararg shims (`colo_v_GSlogWrite` /
  `colo_va_colo_GSlogWrite`) and the arm64 crash-report fixes. Validated on the RG DS:
  New Game → new slot (with pad input and with `COLO_SAVES_PICK`), New Game on an empty
  card, Continue + save/reload, and field/battle at 30.3 fps, with audio and `rc=0`.

## Requirements

- Anbernic RG DS running BananaOS (RK3568, 4× Cortex-A55, Mali-G52 2EE, 3 GB RAM).
- EasyPSP Mali runtime installed at `/data/banana/easypsp` (provides `mali_kbase.ko`,
  `libMaliVulkan.so.1`, `libvulkan.so.1`, `mali.json`). Without EasyPSP Vulkan, the DRM/KMS
  output cannot start; the launcher logs a clear error instead of booting a black screen.
- Your own **Pokémon Colosseum (USA, GC6E01)** ISO placed at
  `colosseum/gamedata/GC6E01.iso`. No game data is included in this package.
- Audio uses the device's ALSA output; no external SDL or GPU drivers are bundled.

## Regional ROM support

This package runs the **USA** Colosseum release (`GC6E01`) only. European/PAL images
(`GC6P01`, En/Fr/De/Es/It) are not supported by this build: `host/dvd.c` rejects the
disc ID before boot, and the compiled game code/DOL/REL layout is for the USA release.
If only a `GC6P01` ISO is present in `gamedata/`, `Colosseum.sh` prints a specific
unsupported European/PAL message and exits non-zero; it never renames or modifies the
ISO. European languages on the USA disc are a separate `COLO_LANGUAGE` language-pack
feature, not European-ROM support.

## Game Boy Advance link (RG DS)

The launcher automatically detects user-supplied GBA files in
`/data/roms/ports/colosseum/gamedata/gba/` (none are bundled or committed):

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
  for the Trade Center (default trades anytime). A Colosseum trade needs the GBA save to
  have been saved in a Pokémon Center.
- No physical Game Boy Advance hardware backend is provided.

Validated on the RG DS in this change: save-only virtual startup, backup, and a complete
Trade Center virtual trade (save written); mGBA startup and lower-screen DSI-1 acquisition.
Registration, Poké Coupon exchange, mGBA/lower-screen trade run, and performance numbers
are still pending (see `port/docs/BANANAOS-RGDS.md`).

## Install (manual / zip)

1. Copy this package (`Colosseum.sh` and the `colosseum/` folder) into
   `/data/roms/ports/` (PortMaster installs `colosseum.zip` the same way).
2. Put your ISO at `/data/roms/ports/colosseum/gamedata/GC6E01.iso`.
3. Launch **Pokémon Colosseum** from the Ports shelf. The game switches panfrost to
   `mali_kbase`, sets the GPU to 800 MHz and the CPU to `performance`, and restores the
   original governors and panfrost when it exits.

## Controls

The port reads the RG DS `retrogame_joypad` natively through SDL; the PortMaster
`control.txt` / `mod_BananaOS.txt` helpers provide the controller mapping. gptokeyb is not
needed. GameCube controls follow the game's normal mapping on the handheld pad.

## Saves and logs

- Saves, settings and auto saves: `$HOME/.local/share/colo-port` (`/data/home/.local/share/colo-port`).
- Shader cache: `$HOME/.cache/sms-port`.
- Run log: `/data/home/colo-run.log`.

## Performance profile

Target profile (fixed by the launcher and validated on the RG DS): 30 fps, internal
resolution 1×, 4:3, 640×480 upper panel, HD models/text/extra textures off, FXAA/MSAA/aniso
off, audio enabled. Measured sustained rates on the final build: field **30.1–30.3 fps**,
battle **30.3 fps** (revalidated at 30.3 fps field and battle in 0.0.4-untested); boot/title
exceed 30. The DRM page flip is queued and presented one
frame later so the GPU wait overlaps the next frame; `sms_gx` and the host are built with
`-O3 -mcpu=cortex-a55`.

## Building

The binary is built from `port/` with the Linux arm64 cross toolchain; see
`port/docs/BANANAOS-RGDS.md` in the source tree for the exact environment, patches
(`272-fps-120.patch`), and the audio/DRM fixes. The packaging script
`port/portmaster/build_zip.sh` copies the compiled `port/build/colosseum` into
`colosseum/colosseum.aarch64` and creates `colosseum.zip`.

## Licences and credits

See `licenses/` in this folder. The port is MIT-licensed and includes third-party components
listed in `licenses/THIRD-PARTY.md`; the EasyPSP Mali runtime and the game image are not
redistributed here. Pokémon Colosseum is © Nintendo / Creatures / GAME FREAK; this port is
not affiliated with or endorsed by them.
