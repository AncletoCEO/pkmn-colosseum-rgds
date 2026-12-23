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

## Validation evidence

### Procedure and template

- Record each matrix row with: game, region, disc ID, language, binary/package hash,
  invocation, log excerpt, exit code, boot/title/New Game/field/battle/audio/save/Continue,
  clean exit/panfrost restoration, and files changed/cleanup state.
- Use user-owned ISOs from the gitignored `ROM/` directory and temporary device copies;
  use temporary `XDG_DATA_HOME`/save directories, never commit/rename/modify/package ISOs,
  and clean up temporary files while restoring any device state.
- Mark each row `PASS`, `FAIL expected unsupported`, or `BLOCKED (reason)`.

### Local validation (host, pre-device)

| Game | Image | Header | Size | Local evidence | Result |
| --- | --- | --- | --- | --- | --- |
| Colosseum | USA | `GC6E01` | 1,459,978,240 B | DOL offset `0x1ec00`; FST `0x3b9900` len `0xfa9c`, 1875 files; DOL text section 0 size `0x2633a0` | RG DS baseline PASS: fresh title/movies → New Game → `OUTSKIRT STAND` (floor 1); `PYRITE TOWN` (floor 15) and `PYRITE COLOSSEUM` (floor 35, `SNAGEM HEAD LEINE`) at 30.3 fps; save test wrote `.dat`/`.boxes`/`.stat` + auto save; Continue loaded `PYRITE TOWN` at 30.3 fps; audio 48000 Hz; `rc=0`; panfrost restored; updated-launcher smoke PASS |
| Colosseum | Europe (`En,Fr,De,Es,It`) | `GC6P01` | 1,459,978,240 B | FST `0x406f00` len `0x10e83`, 2009 files; DOL text section 0 size `0x267f80` (differs from USA); localized entries such as `cb_menu_fr.fsys`, `cb_menu_ge.fsys` | RG DS launch test: `host/dvd.c` rejects 1 MiB header-preserving EUR copy with `is not GC6E01 (GC6P01)`, `rc=1`, no boot; launcher detection `rc=1`; all PAL languages rejected before language selection |
| XD | USA | `GXXE01` | 1,459,978,240 B | DOL offset `0x20300`; FST `0x442100` len `0x15958`, 2565 files; DOL text section 0 size `0x2e6f80` | RG DS baseline PASS: fresh title/opening ship (`0x182`, without `COLO_SKIP_MOVIES`); with `COLO_SKIP_MOVIES=1`, title → New Game → `POKéMON HQ LAB` (floor 141) → battle `LOSTEN` (floor 549) at 30.3–30.4 fps; Continue loaded slot 1/auto-save from a copied save (`saves: slot 1 loaded`, `card: played on from the auto save`), `rc=0`; audio 48000 Hz; panfrost restored; updated-launcher smoke PASS |
| XD | Europe (`En,Fr,De,Es,It`) | `GXXP01` | 1,459,978,240 B | FST `0x47cc00` len `0x16374`, 2636 files; DOL text section 0 size `0x2e8ee0` (differs from USA); localized entries such as `battle_disk_doc_fr.fsys` | RG DS launch test: `host/dvd.c` rejects 1 MiB header-preserving EUR copy with `is not GXXE01 (GXXP01)`, `rc=1`, no boot; launcher detection `rc=1`; all PAL languages rejected before language selection |

- **Build metadata:** `port/tools/game.py`, `port/tools/env.sh`, `port/tools/cflags.py`,
  and `port/tools/rels.py` offer only `GC6E01` (Colosseum) and `GXXE01` (XD); the pinned
  decompilations expose no `GC6P01`/`GXXP01` PAL configuration. `host/dvd.c` compares the
  first six disc bytes against `GAME_ID` and rejects other IDs. Bypassing the check cannot
  fix the USA-address/REL-layout mismatch shown above.
- **Launcher baseline (HEAD launcher):** with a temporary test dir containing only
  `GC6P01.iso` (or `GXXP01.iso`), the old `Colosseum.sh`/`XD.sh` printed the generic
  `missing ISO .../GC6E01.iso` (or `GXXE01.iso`) and exited `rc=1` without starting the
  binary.
- **New launcher detection (local):** with stub headers and real USA/EUR symlinked images,
  `GC6P01`/`GXXP01` print the specific unsupported European/PAL message and exit `rc=1`;
  unknown IDs print an unsupported-disc message and exit `rc=1`; missing ISO keeps the
  existing message; when the USA ISO is present the existing launch path runs with
  `rc=0` even if a European ISO is also present. `bash -n` passes for both scripts;
  tests did not modify files.
- **Execution results:** after the RG DS reboot, the device baseline and EUR rejection tests were executed
  on the RG DS. The EUR launch test used byte-exact 1 MiB header-preserving copies of the user-owned
  EUR ISOs (the full images were not copied to the device; `host/dvd.c` reads 0x440 and rejects before
  any other disc access). The final updated packages were installed preserving the USA ISOs
  (`GC6E01.iso`/`GXXE01.iso`, 1,459,978,240 B each), real saves and user files; temporary test
  files were removed. Two exploratory test-aid sequences (`COLO_TEST_STORY` from the menu and test
  battle from a fresh field state) exited `rc=139`; the safe fresh→field→story→battle route and all
  baseline checks passed, with no binary/game-code changes, and the test-only crash reports were
  removed. Final package zips: `colosseum.zip` 29,978,077 B (`89b0f234…cd2e4462`) and `xd.zip`
  30,570,168 B (`6571e422…feddb6df`); both were installed on the device and verified. Published
  tag/release `0.0.5-untested` at commit `b440e1f` with those zips and their `.sha256` assets:
  https://github.com/AncletoCEO/pkmn-colosseum-rgds/releases/tag/0.0.5-untested ; earlier tags
  `0.0.1-untested` through `0.0.4-untested` were left untouched.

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
  **Estado:** aprobado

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
  **Estado:** aprobado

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
  **Estado:** aprobado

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
  **Estado:** aprobado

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
  **Estado:** aprobado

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
  **Estado:** aprobado
