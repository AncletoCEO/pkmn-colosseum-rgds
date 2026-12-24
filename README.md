# Pokémon Colosseum + Pokémon XD: Gale of Darkness — native ports for Anbernic RG DS (BananaOS)

Native aarch64 ports of **Pokémon Colosseum (USA, GC6E01)** and **Pokémon XD: Gale of
Darkness (USA, GXXE01)** for the Anbernic RG DS running BananaOS. Both games are rebuilt
from their decompilations, run on the device's EasyPSP Mali Vulkan runtime with a direct
DRM/KMS scanout swapchain on the upper 640×480 panel, and are distributed as separate
PortMaster packages so they can be installed side by side without sharing saves or caches.

No game data is included in this repository or in the packages — including extracted
language packs. You must supply your own legally owned ISO images (and any optional
user-generated language packs must be made from your own legally owned European disc).

## Packages

| Game | Release asset | Launcher | ISO path on device | Status |
| --- | --- | --- | --- | --- |
| Pokémon Colosseum (USA, GC6E01) | `colosseum.zip` | `Colosseum.sh` + `colosseum/` | `colosseum/gamedata/GC6E01.iso` | Validated on RG DS: title/New Game/field/battle 30.3 fps, save/Continue, audio, `rc=0`; launcher reports unsupported EUR IDs |
| Pokémon XD: Gale of Darkness (USA, GXXE01) | `xd.zip` | `XD.sh` + `xd/` | `xd/gamedata/GXXE01.iso` | Untested/prerelease: playable title/opening/field/battle, Continue load validated; performance below 30 fps in heavy scenes; launcher reports unsupported EUR IDs |

Current release: **`0.0.5-untested`** — fifth experimental release, published at
[`0.0.5-untested`](https://github.com/AncletoCEO/pkmn-colosseum-rgds/releases/tag/0.0.5-untested).
It contains both `colosseum.zip` and `xd.zip` plus their `.sha256` files. `0.0.5-untested`
adds explicit unsupported-region reporting for European/PAL disc IDs in the launchers and
the USA/EUR validation documentation; the game binaries are unchanged from `0.0.4-untested`.
Release history: `0.0.4-untested` fixed the Colosseum New Game on a new save slot crash;
`0.0.3-untested` fixed the XD opening ship scene crash; `0.0.2-untested` was the first XD
release and `0.0.1-untested` the first Colosseum release. All older tags remain untouched.

`0.0.5-untested` assets:

- `colosseum.zip` — 29,978,077 B — SHA-256 `89b0f2346d34a52cc8f3aefbcbc2b381de5ce7f3e1bf54c53ed2b6afcd2e4462`
- `xd.zip` — 30,570,168 B — SHA-256 `6571e422e8c6202ac0aa98d8ad7b685ed5921abe4c13c16063672d86feddb6df`

## Requirements and installation

- Anbernic RG DS (RK3568, 4× Cortex-A55, Mali-G52 2EE, 3 GB RAM) running **BananaOS**.
- **EasyPSP Mali** runtime installed at `/data/banana/easypsp` (`mali_kbase.ko`,
  `libMaliVulkan.so.1`, `libvulkan.so.1`, `mali.json`). Without it the launcher reports the
  missing runtime and exits instead of starting a black screen.
- Your own ISO:
  - `/data/roms/ports/colosseum/gamedata/GC6E01.iso` for Colosseum.
  - `/data/roms/ports/xd/gamedata/GXXE01.iso` for XD.
- Install each zip into `/data/roms/ports/` (PortMaster format) and launch the game from the
  Ports shelf. `XD.sh` uses its own `xd/` folder, shader cache and save directory, so
  installing or running XD does not touch Colosseum's files, saves or ISO.
- Audio uses the device's ALSA output. No SDL, game data or GPU drivers are bundled.

## Regional ROM validation (USA and Europe)

The RG DS packages support only the USA releases listed above. European/PAL disc images
(`GC6P01` for Colosseum and `GXXP01` for XD) are **not supported** by the current USA
builds: the host's `host/dvd.c` checks the six-byte disc ID and rejects any other ID
before boot, and the compiled game code, DOL addresses, and REL layout are for the USA
releases.

| Game | Region | Disc ID | Status |
| --- | --- | --- | --- |
| Pokémon Colosseum | USA | `GC6E01` | Supported and validated on the RG DS |
| Pokémon Colosseum | Europe (En,Fr,De,Es,It) | `GC6P01` | Unsupported; rejected at the disc-ID check before boot |
| Pokémon XD: Gale of Darkness | USA | `GXXE01` | Supported (untested/prerelease package) |
| Pokémon XD: Gale of Darkness | Europe (En,Fr,De,Es,It) | `GXXP01` | Unsupported; rejected at the disc-ID check before boot |

When the expected USA ISO is absent and the launchers find a known European ID in
`gamedata/`, they print a clear “unsupported European/PAL disc image” message naming the
required USA disc ID and exit non-zero instead of the generic missing-ISO error; they never
rename, modify, or bypass an ISO. If the USA ISO is present, the launcher runs the existing
USA path even if a European image is also present. Japan is out of scope for this validation.

### Validation results in `0.0.5-untested`

- **USA baseline revalidated on the RG DS:** Colosseum passed fresh title/movies → New Game
  → `OUTSKIRT STAND` (floor 1), `PYRITE TOWN` (floor 15) + `PYRITE COLOSSEUM` (floor 35,
  `SNAGEM HEAD LEINE`) at 30.3 fps, save/reload + Continue at 30.3 fps, 48000 Hz audio,
  `rc=0`, and panfrost restoration. XD passed title and opening ship (`0x182`) without
  `COLO_SKIP_MOVIES`; with `COLO_SKIP_MOVIES=1`, title → New Game → `POKéMON HQ LAB`
  (floor 141) → battle `LOSTEN` (floor 549) at 30.3–30.4 fps in this validation route.
  Continue loaded a copied slot 1/auto-save (`saves: slot 1 loaded`, `card: played on from
  the auto save`, `rc=0`), with 48000 Hz audio and panfrost restored.
- **European/PAL validation:** against the current USA binaries, `GC6P01` (Colosseum) and
  `GXXP01` (XD) are rejected by `host/dvd.c` with `disc: ... is not GC6E01 (GC6P01)` /
  `is not GXXE01 (GXXP01)`, `rc=1`, and no boot. The RG DS launch tests used byte-exact
  header-preserving copies of the user-owned EUR ISOs for the disc-ID gate; the full
  images cannot proceed past that gate in the USA build.
- **All PAL languages share the same gate:** the European discs expose English, French,
  German, Spanish and Italian content, but the region/ID check happens before language
  selection, so no PAL language can boot in the current USA build.
- **Why it is not a launcher-only problem:** Colosseum USA vs EUR differ in FST/DOL layout
  (1875 vs 2009 files; DOL text section 0 size `0x2633a0` vs `0x267f80`), and XD differs
  too (2565 vs 2636 files; `0x2e6f80` vs `0x2e8ee0`), with localized files present. The
  decompilations/build tools have no `GC6P01`/`GXXP01` PAL configuration, and bypassing
  the ID check would still hit the USA address/REL layout. Supporting European ROMs needs
  a separate PAL build/decompilation effort.

## Game Boy Advance link (user-supplied files)

Both RG DS packages expose the base port's GBA link on **controller socket 2** using
user-supplied files under `$GAMEDIR/gamedata/gba/`. No GBA ROM, save, BIOS, or other game
data is included in the repository or in `colosseum.zip`/`xd.zip`:

```text
colosseum/gamedata/gba/ or xd/gamedata/gba/
  gba2.sav        Gen 3 battery save (virtual GBA; no Game Pak, BIOS, or GBA picture)
  gba2.gba        optional Game Pak dump (mGBA mode; requires a save)
  gba_bios.bin    optional GBA BIOS dump (mGBA; otherwise mGBA's built-in BIOS)
```

- **Virtual save-only GBA:** if only `gba2.sav` exists, the launcher sets only
  `COLO_GBA2_SAVE` (never `COLO_GBA1`). The game answers from the `.sav`; no mGBA core, BIOS,
  or GBA screen is started, and controller 1 works the GBA side in trades.
- **mGBA Game Pak:** if `gba2.gba` exists it takes precedence; the launcher sets
  `COLO_GBA2`, `COLO_GBA2_SAVE` (same `gba2.sav` path), and `COLO_GBA_BIOS` only if
  `gba_bios.bin` exists. Explicit `COLO_GBA2`/`COLO_GBA2_SAVE`/`COLO_GBA_BIOS` environment
  overrides are preserved.
- If neither file exists the launcher leaves the GBA link disabled and the normal launch
  path unchanged.
- **Controls (RG DS `retrogame_joypad`):** `Back` (`PAD_BACK`, mapped as `back:b8`) taps
  between game and GBA focus, and holding it for about one second turns the GBA on or off;
  A/B/Start/L/R/D-pad or stick work the GBA, and Z/X/Y is Select. Virtual mode needs no
  focus or GBA screen.
- **Save protection:** before the GBA first powers on in a session, the port copies the
  save to `$XDG_DATA_HOME/colo-port/gba-backups/` (or `COLO_GBA_BACKUPS`), keeping at most
  20 backups per save. Virtual writes replace the alternate Gen 3 slot atomically; mGBA
  flushes its save on shutdown.
- **Trade Center:** both games keep the port's trade-anytime default; set
  `COLO_GBA_TRADE_ANYTIME=0` to restore the original story gating. The base port requires
  the user's GBA save to have been saved at a Pokémon Center for a Colosseum trade; XD's
  trade program also expects the Hall of Fame/game-clear flags (and FRLG Network Machine)
  carried by the base `gba_virtual.c` logic.
- **Lower screen (mGBA only):** opt in with `COLO_GBA_SCREEN=bottom`. On the RG DS the
  port renders the scaled/letterboxed `240×160` mGBA picture on the lower `DSI-1` panel
  (connector 74, CRTC 71, 640×480) while the game stays on `DSI-2`, using a CPU dumb buffer
  on the existing DRM master; the upper panel keeps the game and a caption/status line. If
  `DSI-1`, an independent CRTC, or the DRM fd is unavailable, or the option is off, the
  existing upper-screen GBA overlay is used. Virtual save-only mode never starts the
  lower presenter. Normal exit restores the lower CRTC/mode before releasing DRM.
- There is no physical-GBA backend (real Game Boy Advance over a cable/adapter): the
  game's GBA library is answered locally by the virtual GBA or mGBA. `COLO_GBA_VOLUME` sets
  the mGBA audio volume; `COLO_DEBUG_GBA=1` logs commands/replies.

RG DS validation in this change: launcher auto-detection and virtual mode (`TIGER's
Emerald`), backup creation, Colosseum Trade Center virtual trade (`0x55`, Mewtwo → Umbreon,
save written, hash changed), and mGBA startup plus lower-screen DSI-1 acquisition were
confirmed on the device. XD save loading to `POKéMON HQ LAB` and the XD test trade screen
opening were reached; completing the XD GBA trade, mGBA trade/screen flows on the lower
panel, registration/Poké Coupon flows, and performance measurements remain pending/known
limitations in `port/docs/BANANAOS-RGDS.md` and `aspec/changes/add-gba-link-rgds/tasks.md`.

## Language packs (not included; user-generated)

The RG DS repository and packages **do not contain language packs** and must not include
them: a pack contains game text, fonts, menu sprites, and archive members extracted from
the European disc (`GC6P01`/`GXXP01`), so it is copyrighted game data under the same rule as
an ISO. Do not commit packs to this repository or add them to `colosseum.zip`/`xd.zip`.

The host/PC port supports language packs on the **USA** disc through `host/language.c`
(`COLO_LANGUAGE=<code>` or a pack folder; see
[`port/docs/PC-PORT.md`](port/docs/PC-PORT.md)). For Colosseum, packs for French, German,
Spanish, and Italian are generated from the user's own European `GC6P01` disc with
`tools/languages/make_language_packs.py` from
[`chasem-dev/pokemon-colosseum-extras`](https://github.com/chasem-dev/pokemon-colosseum-extras);
no official XD packs exist yet (they would need `GXXP01` and the extras tool's template
workflow). Pack files include `text.txt`, `font.bin`, `sprites.txt` and `files/` members
depending on the game/tool; follow the extras README for the current format.

Language packs are a **separate localization feature**, not European-ROM support: they
run on top of the USA ISO, while a European ROM (`GC6P01`/`GXXP01`) is rejected by the USA
build as described above. The RG DS launchers do not ship or manage packs; if you use
user-generated packs locally, keep them in the local device data/`mods/languages/<code>`
location expected by `host/language.c` and set `COLO_LANGUAGE` when launching. Only tooling,
documentation and source references belong in the repository — never generated packs or
extracted game assets.

## What was built (technical overview)

The starting point is the **OrreDROID / Orre Launcher** native port and its game
decompilations (`pkmn-colosseum` for Colosseum; `chasem-dev/Pokemon-XD-Decomp` pinned at
`919b71308ac76bf788b5ad8b67c8f7830793eaf1` for XD). The RG DS work adapts that port to the
RG DS's BananaOS, Mali-G52 and 640×480 DRM/KMS display:

- **Game code and host:** the game's decompiled C/C++ units are compiled for arm64 with
  the Apple AArch64 ABI (`arm64-apple-macos11.0-elf`, as the PC/macOS port does) and linked
  into an image mapped at the port's guest base. A host C/C++ harness supplies the SDK,
  memory mapping, thread switching, input, crash reporting and audio, while the renderer
  (`ext/sms_gx`) implements the GameCube GX/GD API on top of its Vulkan backend.
- **Rendering on RG DS:** EasyPSP Mali Vulkan (`mali_kbase`) with a direct DRM/KMS
  scanout swapchain on the upper panel at 640×480, 4:3, 1× internal resolution. The present
  path queues the page flip and uses a **one-frame pipelined present** (frame N is recorded
  and submitted while frame N−1 is presented), so GPU waits overlap the next frame; a
  clip-distance fallback avoids `libmali` crashes on shaders using `gl_ClipDistance`.
  `sms_gx` and the host are built with `-O3 -mcpu=cortex-a55`; game units keep the
  decomp-matched `-O2` backend.
- **Audio:** the game's 32 kHz blocks are resampled by SDL2/ALSA to 48 kHz. `host/audio.c`
  works around a NULL-pointer bug in the device's SDL 2.32.10
  `SDL_GetDefaultAudioInfo` so audio starts cleanly.
- **Launchers:** PortMaster `control.txt`, `mod_BananaOS.txt`, `get_controls` and
  `pm_finish` integration; the RG DS `retrogame_joypad` is read through SDL (no gptokeyb).
  The launcher switches panfrost to `mali_kbase`, sets the GPU to 800 MHz and CPU governor
  to `performance`, applies the 30 fps / 1× / 4:3 profile, and restores governors and
  panfrost when the game exits.
- **Isolation:** Colosseum saves live in `$HOME/.local/share/colo-port` and use
  `$HOME/.cache/sms-port`; XD saves live in `$HOME/.local/share/colo-port/xd` and use
  `$HOME/.cache/xd-port/sms-port`. XD has 1291 known shader programs (Colosseum: 1099), all
  precompiled in the background.
- **XD crash fix (`0.0.3-untested`):** entering the opening ship scene (`floor 0x182`) after
  New Game used to SIGSEGV in `libc` (`strlen(5)`). The game image uses the arm64 Apple
  variadic ABI (variadic arguments on the stack), while the host's `colo_GSlogWrite` and
  `OSPanic` read them with the AAPCS `va_list` layout; `peopleWaitSyncMotion`'s
  `GSlogWrite("[%s] people[%d,%d]", __FUNCTION__, ...)` therefore read `x1 = 5` instead of
  the format argument. `host/sdk.c` now exposes `colo_v_GSlogWrite` / `colo_v_OSPanic`, and
  `tools/link_macos.py` maps redefined variadic imports (`colo_GSlogWrite` ← `GSlogWrite`)
  to the Apple→AAPCS `va_shims.s` thunks. Crash-report diagnostics for arm64 were also fixed
  (`Machine.r[32]` instead of truncating at 16 registers, and a `/proc/self/mem` fallback
  where the BananaOS kernel returns `ENOSYS` for `process_vm_readv`). Validated on the RG DS:
  New Game → opening ship scene → field `POKéMON HQ LAB` (floor 141) → battle `LOSTEN`
  (floor 549), `rc=0`.
- **Colosseum specifics:** built from `pkmn-colosseum` at the pinned base commit, with the
  RG DS patch series (`port/patches/series/`) including `272-fps-120.patch`; sustained
  30.3 fps in field (`PYRITE TOWN`) and battle (`PYRITE COLOSSEUM`) on the device.
  In `0.0.4-untested`, the binary was rebuilt with the same shared vararg shims and arm64
  crash-report fixes: New Game on a new save slot used to SIGSEGV in `libc` (`strlen(0x53)`)
  after the save-slot picker; the rebuilt binary completes New Game → `OUTSKIRT STAND`,
  New Game on an empty card, Continue/save/reload and the 30 fps field/battle flow without
  crashes.

- **Regional validation (`0.0.5-untested`):** `Colosseum.sh`/`XD.sh` inspect candidate
  `.iso`/`.gcm` headers only when the expected USA ISO is missing; known European IDs
  (`GC6P01`/`GXXP01`) produce a clear unsupported-region message and `rc=1`, while the USA
  path is unchanged and no ISO is renamed or bypassed. The USA/EUR compatibility matrix
  and validation evidence are in this README and `port/docs/BANANAOS-RGDS.md`; game
  binaries are unchanged from `0.0.4-untested`.

The exact build/debug notes are in [`port/docs/BANANAOS-RGDS.md`](port/docs/BANANAOS-RGDS.md),
[`port/docs/PC-PORT.md`](port/docs/PC-PORT.md) and
[`port/docs/DEVELOPMENT.md`](port/docs/DEVELOPMENT.md). The packaging script is
`port/portmaster/build_zip.sh` (run with `all`, `colosseum` or `xd`).

## Known limitations

- **XD performance:** title/menu ~60 fps, field ~24–27 fps, battle ~18–23 fps sustained on
  the RG DS; the 30 fps gate is not met. Game logic and `sms_gx` CPU work dominate (GPU
  wait ~4 ms).
- **XD Continue/load:** validated on the RG DS by loading a copied slot 1 / auto-save in a
  temporary card (`saves: slot 1 loaded`, `card: played on from the auto save`, `rc=0`); the
  baseline did not exercise a full post-load story route.
- **XD is marked untested/prerelease**; Colosseum is the validated 30 fps package.
- **European/PAL ROMs are not supported:** `GC6P01`/`GXXP01` discs are rejected at the
  disc-ID check; see [Regional ROM validation](#regional-rom-validation-usa-and-europe).
  Supporting them would require a separate PAL decompilation/build.
- **Language packs are not included:** packs contain extracted game text/fonts/sprites/
  archive members and must be generated by the user from their own European disc; see
  [Language packs](#language-packs-not-included-user-generated). `COLO_LANGUAGE` packs
  on the USA disc are a separate feature, not European-ROM support.
- The second display stays off; output is 640×480 on the upper panel.
- Requires BananaOS's EasyPSP Mali runtime; there is no GLES fallback. The packages are
  self-distributed in PortMaster format and are not submitted to the official PortMaster
  repositories.

## Licences and attribution

### This port

- **RG DS / BananaOS port, launchers, packaging and documentation:** MIT License,
  Copyright (c) 2026 Ancleto Molinari — see [`LICENSE`](LICENSE) and the per-package
  `licenses/` folders.

### Upstream ports and decompilations

- **OrreDROID / Orre Launcher / OrreiOS** — MIT License, Copyright (c) 2026 the Orre
  Launcher, OrreiOS and OrreDROID contributors. The games' PC port and Orre Launcher are by
  the [Orre Launcher](https://github.com/chasem-dev/orre-launcher) developers: **chasem-dev,
  Chrestopher, ikevik, Count-Sheep** and everyone else in the history. OrreDROID is built on
  their work and on [OrreiOS](https://github.com/ThConMan/OrreiOS).
- **Pokémon Colosseum decompilation:** [dougchansan/pkmn-colosseum](https://github.com/dougchansan/pkmn-colosseum),
  with the port's fork and pinned base at
  [chasem-dev/pkmn-colosseum](https://github.com/chasem-dev/pkmn-colosseum) (base commit
  `c2684d5dfc059603c7cb4c0063a9c383b5de8111`).
- **Pokémon XD: Gale of Darkness decompilation:**
  [chasem-dev/Pokemon-XD-Decomp](https://github.com/chasem-dev/Pokemon-XD-Decomp), pinned at
  commit `919b71308ac76bf788b5ad8b67c8f7830793eaf1`.
- **sms_gx renderer:** from [chasem-dev/sms-pc-port](https://github.com/chasem-dev/sms-pc-port)
  (MIT).
- **Language packs / extras:** [chasem-dev/pokemon-colosseum-extras](https://github.com/chasem-dev/pokemon-colosseum-extras)
  (MIT unless noted there; the RG DS package contains no language packs).
- **THP decoders and Dolphin SDK sources:** the Dolphin SDK's THP decoders from the Super
  Mario Sunshine decompilation (`chasem-dev/sms-english`, a fork of `doldecomp/sms`) with
  `sms-pc-port` host patches (`port/ext/sms_thp`); the `dolphin_sdk` headers/GD sources come
  from `chasem-dev/sms-english` at commit `967436b8c623834d38a57d34923775f45eca8861`
  (CC0), and `port_headers` from `chasem-dev/sms-pc-port` at commit
  `40f26ac7ce5addba299ce817f636d0eca677162c` (MIT).
- **Development/regression tooling references:** the Dolphin emulator
  ([dolphin-emu/dolphin](https://github.com/dolphin-emu/dolphin)) is used as a
  memory-trace oracle for regression checks (`tools/regress`), and the controller database
  comes from [SDL_GameControllerDB](https://github.com/mdqinc/SDL_GameControllerDB).

### Third-party components in the source tree

Each component keeps its own licence; the copies in the tree are authoritative:

- **mGBA** (GBA core, `port/ext/mgba`) — MPL 2.0, Copyright © 2013–2023 Jeffrey Pfau. Its
  bundled components include inih (BSD 3-Clause, Ben Hoyt), LZMA SDK, MurmurHash3 by Austin
  Appleby, getopt for MSVC and SQLite3 (public domain).
- **Inter font** (`port/ext/inter`) — SIL Open Font License 1.1 (see `LICENSE.txt`).
- **dolphin_sdk headers** (`port/ext/dolphin_sdk`) — CC0 1.0.
- **port_headers** (`port/ext/port_headers`) — MIT.
- **stb** (`port/ext/stb`, from [nothings/stb](https://github.com/nothings/stb), by Sean
  Barrett) — public domain / MIT (`stb_truetype`, `stb_vorbis`).
- **audio_decoders** (`port/ext/audio_decoders`, `dr_mp3` / `dr_flac` / `dr_wav` from
  [mackron/dr_libs](https://github.com/mackron/dr_libs) at commit `da35f9d`, by David Reid)
  — public domain / MIT-0 / MIT as stated in each file.
- **glslang, Vulkan headers, THP decoders and other bundled helper sources** — their
  respective permissive licences as recorded in their source folders.
- **AdrenoTools** (`port/ext/adrenotools`, source tree/Android side) — BSD 2-Clause.
- **tools/pbr2pkx** (source tree tooling) — GPL 3.0.
- **SDL2** (`libSDL2-2.0.so.0`) and the **EasyPSP Mali Vulkan runtime** are system/device
  components supplied by BananaOS; they are not redistributed in the packages.

### Game copyrights

Pokémon Colosseum and Pokémon XD: Gale of Darkness, their names, data and any extracted
assets (including language-pack text, fonts, sprites and archive members) are © Nintendo /
Creatures / GAME FREAK / The Pokémon Company. This project is not affiliated with or
endorsed by Nintendo, Creatures, GAME FREAK or The Pokémon Company. No game code or data
is included; you must provide your own legally owned disc images and any generated
language packs must be kept local, not committed or packaged.
