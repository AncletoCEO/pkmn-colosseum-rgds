# Proposal: Validate USA and European ROMs on the RG DS ports (Colosseum and XD)

## Problem

Both RG DS packages are built and documented around the USA releases only:

| Game | USA disc ID | European/PAL disc ID |
| --- | --- | --- |
| Pokémon Colosseum | `GC6E01` | `GC6P01` |
| Pokémon XD: Gale of Darkness | `GXXE01` | `GXXP01` |

The port enforces the USA IDs at several layers, not only in the docs:

- `port/host/game.h` compiles `GAME_ID` as `GC6E01` (Colosseum) or `GXXE01` (XD).
  `port/host/dvd.c` rejects any disc whose first six bytes differ from that ID
  (`disc: <path> is not GC6E01 (GC6P...)`) before the game starts.
- `port/portmaster/Colosseum.sh` and `port/portmaster/XD.sh` look for only
  `colosseum/gamedata/GC6E01.iso` and `xd/gamedata/GXXE01.iso`; package READMEs,
  `port.json`/`gameinfo.xml`, the root `README.md`, and `port/docs/BANANAOS-RGDS.md`
  document only the USA discs.
- The build targets are USA-only: `port/tools/game.py`, `port/tools/env.sh`,
  `port/tools/cflags.py`, and `port/tools/rels.py` use `GC6E01`/`GXXE01`, the decomp
  configuration/REL layout, and the retail addresses of the USA game. `port/host/rel.c`
  validates the module layout loaded from the disc; a different region's DOL/REL files
  do not match the USA-linked addresses and module checks.
- The decompilations used by the port do not provide a PAL build: the Colosseum
  decompilation has only `config/GC6E01`; the XD decompilation has `config/GXXE01` and
  `config/NXXJ01` (Japan), with no `GXXP01` PAL configuration. The port has no region
  selector in `COLO_GAME` or the build scripts.

Consequently, an unmodified European ISO is expected to fail at the disc-ID check today.
Renaming a `GC6P01`/`GXXP01` image to `GC6E01.iso`/`GXXE01.iso` would not make the USA
build execute it: the compiled game code, DOL addresses, and REL checks still correspond
to the USA releases.

There is already a separate European language path, but it is not European-ROM support:
`port/host/language.c` (`COLO_LANGUAGE`) installs language packs made from the European
discs (`GC6P01`/`GXXP01`) onto the **USA** disc (French, German, Spanish, Italian;
`port/docs/PC-PORT.md`); official XD packs do not exist yet. Some host tables also carry
PAL-aware data (PAL menu item fits, resource IDs), but there is no PAL build or runtime
support.

The user wants a change to validate USA and European ROMs, covering both regions; Japan
is explicitly out of scope for now.

## Proposed change

Create a validation-focused change for both games and both regions (Colosseum USA/EUR
and XD USA/EUR), using user-owned disc images and existing RG DS binaries. This change
does **not** attempt to add PAL runtime support, a PAL decompilation, or a new region
build.

1. **Validation matrix and evidence.**
   - Use the user's own USA ISOs (`GC6E01.iso`, `GXXE01.iso`) and European ISOs
     (`GC6P01`/`GXXP01`) from the gitignored local `ROM/` directory; never commit or
     package them.
   - Cover both games, both regions, the languages offered by the European releases
     (English/French/German/Spanish/Italian where present), and the same core checks:
     disc acceptance/rejection, boot/title, New Game, field, battle, audio, save/Continue,
     clean exit, and panfrost restoration on the RG DS.
   - Record the exact ID, command/launcher invocation, log fragment, exit code, and
     outcome for each entry. For the current USA binaries, record the expected European
     disc-ID rejection and do not claim European support.
   - Keep the existing USA validation baseline as the reference and check that USA
     behavior is unchanged.
2. **Explicit unsupported-region reporting in the launchers (small follow-up
   implementation, subject to approval).**
   - When the expected USA ISO is absent, inspect candidate ISO headers in
     `$GAMEDIR/gamedata/`; if a known European ID (`GC6P01`/`GXXP01`) is found, print a
     clear “European/PAL disc is not supported by this build; use the USA `GC6E01`/
     `GXXE01` ISO” message and exit non-zero instead of the generic missing-ISO error.
   - Keep the existing USA launch path unchanged; if the USA ISO is present, launch as
     before even when other ISO files exist.
   - Do not rename, copy, delete, or modify any user ISO, and do not bypass the host disc
     ID check.
3. **Documentation, package, and release.**
   - Update the root README, both package READMEs, `port/docs/BANANAOS-RGDS.md`, and
     `port/docs/PC-PORT.md` where appropriate with the USA/EUR compatibility matrix,
     the validation evidence, the reason the current USA build rejects EUR discs, and
     the note that European language packs (`COLO_LANGUAGE`) are separate from European
     ROM support.
   - If the launcher or packaged documentation changes, rebuild `colosseum.zip` and
     `xd.zip`, verify no ISO/ROM/game data is included, and publish a new release/tag
     with `.sha256` files and notes while leaving all existing tags/assets untouched.

```text
USA inputs                    EUR inputs (user-owned)
GC6E01.iso / GXXE01.iso       GC6P01 / GXXP01
        |                              |
        v                              v
 current RG DS binaries        current RG DS binaries
        |                              |
        +--> validation matrix: disc open, boot/title, New Game,
             field, battle, audio, saves, exit, panfrost
             (expected EUR result today: rejected at host/dvd.c ID check)

if USA ISO absent and EUR ISO detected:
  launcher -> clear "European/PAL disc not supported" message (no bypass/rename)
```

## Scope

**In:**

- Validation of Colosseum and XD with USA and European/PAL ISOs, including all
  languages available on the European disc, on the RG DS and/or host where applicable.
- Evidence collection and a documented USA/EUR compatibility matrix; confirmation that
  current USA behavior is unchanged.
- Small launcher detection and clear error message for known unsupported EUR IDs
  (subject to decision approval), without changing the USA launch flow.
- Documentation updates and package/release updates if the launcher/package content
  changes; no game data in git or zips.
- Closure through the aspec workflow after validation and (if packaged) release.

**Out:**

- Implementing PAL/EUR runtime support, a PAL decompilation/configuration, a PAL
  address/REL layout, or a multi-region game build (a separate change/spike if desired).
- Japanese releases (`GC6J01`, `NXXJ01`, and any other JP variant), explicitly excluded
  for this change.
- Treating `COLO_LANGUAGE` language packs as European-ROM support or producing official
  XD language packs.
- Bundling, committing, or publishing game ISOs, ROMs, saves, or other game data.
- Modifying ISOs (including renaming them to USA IDs) or bypassing `host/dvd.c`.
- Performance optimization, new game features, physical GBA hardware support, or
  official PortMaster submission.

## Risks

- **Validation-only may be mistaken for EUR support:** make the distinction explicit
  in the proposal, tasks, READMEs, and release notes; if PAL support is wanted later,
  open a separate change and do not claim it here.
- **European ISO availability and variants:** EUR ISOs are user-owned and not in the
  repo; the exact PAL disc IDs/languages must be confirmed from the supplied images.
  If the inputs are unavailable, keep the validation tasks blocked and report what
  could not be verified instead of assuming behavior.
- **Renaming a EUR ISO to a USA filename:** would only bypass the header check while
  the DOL/REL layout and compiled code still mismatch; prohibit this in the test
  procedure and document the expected failure.
- **Launcher scanning mistakes:** inspecting disc headers must not alter files,
  change the USA path, or confuse an unknown ISO with a supported one; test with
  controlled dummy headers and with real images, and keep the change small.
- **Language-pack confusion:** `COLO_LANGUAGE` packs are built from European discs for
  the USA release; keep them out of the EUR-ROM validation result and document the
  distinction.
- **Save/data contamination:** run tests with temporary `XDG_DATA_HOME`/save copies and
  restore/clean device files; preserve the user's real saves, ISOs, and credentials.
- **Release/tag handling:** if packages are rebuilt, publish a new tag/release and
  leave `0.0.1-untested` through `0.0.4-untested` untouched; verify zips contain no
  game data.

## Decisiones

- **memory_key:** validate-usa-eur-roms-scope
  **Elección:** Validate only USA and European/PAL Colosseum and XD ROMs (`GC6E01`/
  `GC6P01`, `GXXE01`/`GXXP01`); keep this change validation-focused and leave PAL
  runtime/decomp support for a separate change if it is later wanted.
  **Descartado:** Including Japan; implementing a PAL decompilation or multi-region
  runtime in this change; silently presenting a validation result as support.
  **Justificación:** The user explicitly limited the scope to USA and EUR without Japan,
  and the current port/decompilations only build USA addresses/layouts; PAL support needs
  a separate decompilation/porting effort. Validation can proceed now with user-owned
  ISOs and document the concrete result.
  **Refs:** `port/host/game.h` ; `port/host/dvd.c` ; `port/tools/game.py` ;
  `port/docs/PC-PORT.md`
  **Estado:** propuesto

- **memory_key:** validate-usa-eur-roms-assets
  **Elección:** Use user-owned USA and EUR ISOs kept in the gitignored `ROM/` directory
  and temporary copies on the RG DS; never commit, rename, or modify them, and test
  disc IDs/languages from the images themselves.
  **Descartado:** Bundling/downloading ISOs into the repository or packages; renaming a
  EUR ISO to a USA filename; using a spoofed disc header to claim compatibility.
  **Justificación:** The project already requires player-owned ISOs and excludes game
  data from git/zips; renaming would bypass only the header check, not the USA-linked
  DOL/REL layout, so it would produce misleading validation results.
  **Refs:** `.gitignore` ; `README.md` ; `port/host/dvd.c` ; `port/portmaster/build_zip.sh`
  **Estado:** propuesto

- **memory_key:** validate-usa-eur-roms-matrix
  **Elección:** Validate both games across both regions and every language offered by
  the European disc, using the core scenario checklist (disc ID/boot/title, New Game,
  field, battle, audio, save/Continue, clean exit, panfrost restoration), and record the
  current expected European disc-ID rejection in the compatibility matrix.
  **Descartado:** Checking only header bytes; testing only one game or one PAL language;
  assuming USA validation applies to EUR.
  **Justificación:** The change is explicitly a validation change covering both regions;
  each game/region/language combination can fail differently, and the current USA build
  gates every disc on `GAME_ID` in `host/dvd.c`.
  **Refs:** `port/host/dvd.c` ; `port/portmaster/Colosseum.sh` ;
  `port/portmaster/XD.sh` ; `port/docs/BANANAOS-RGDS.md`
  **Estado:** propuesto

- **memory_key:** validate-usa-eur-roms-launcher
  **Elección:** When the expected USA ISO is absent, add small launcher detection for
  known European IDs (`GC6P01`/`GXXP01`) in `$GAMEDIR/gamedata/` and print a clear
  unsupported-region message instead of the generic missing-ISO error, keeping the USA
  launch path unchanged and never modifying or bypassing the ISO.
  **Descartado:** Leaving the generic missing-ISO message; attempting to launch an EUR
  ISO with the USA binary; implementing PAL runtime support in this change.
  **Justificación:** A clear message makes the validation result actionable on the
  handheld, while a small isolated header check avoids confusing users without changing
  the validated USA path or hiding the real host rejection.
  **Refs:** `port/portmaster/Colosseum.sh` ; `port/portmaster/XD.sh` ;
  `port/tools/blank_disc.py` ; `port/host/dvd.c`
  **Estado:** propuesto

- **memory_key:** validate-usa-eur-roms-language-packs
  **Elección:** Treat `COLO_LANGUAGE` language packs (made from European discs for the
  USA release) as a separate localization feature, not as European-ROM validation or
  support; document the distinction and keep pack production/validation out of scope.
  **Descartado:** Presenting language packs as EUR ROM support; substituting pack
  testing for validation of the actual European ISOs.
  **Justificación:** `host/language.c` explicitly targets the US disc and uses EUR
  assets to translate it; the European release still has its own executable/DOL/REL
  layout and IDs that the current USA build rejects.
  **Refs:** `port/host/language.c` ; `port/docs/PC-PORT.md` ;
  `port/host/gba_virtual.c` ; `port/host/randomizer.c`
  **Estado:** propuesto

- **memory_key:** validate-usa-eur-roms-release
  **Elección:** Document the USA/EUR matrix in the root and package READMEs and
  `BANANAOS-RGDS.md`; if the launcher or packaged docs change, rebuild both packages
  and publish a new release/tag with `.sha256` files and notes while preserving all
  existing tags/assets and excluding all game data.
  **Descartado:** Rewriting an existing release/tag; publishing packages without
  validation evidence; leaving package docs inconsistent with the repository docs.
  **Justificación:** Package READMEs travel inside the zips, and the project's release
  flow keeps published tags immutable while distributing validated packages.
  **Refs:** `README.md` ; `port/portmaster/colosseum/README.md` ;
  `port/portmaster/xd/README.md` ; `port/docs/BANANAOS-RGDS.md` ;
  `port/portmaster/build_zip.sh`
  **Estado:** propuesto
