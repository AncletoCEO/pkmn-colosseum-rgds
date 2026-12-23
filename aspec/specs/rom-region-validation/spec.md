# Spec: rom-region-validation

## Purpose

TBD

## Requirements

### Requirement: USA and European ROM validation matrix

The RG DS port validation SHALL cover Pokémon Colosseum and Pokémon XD with both USA and European/PAL disc images, using user-owned test files, and SHALL record the actual result for each game, region, and available European language without claiming unsupported regions as supported.

#### Scenario: USA baseline validation
- **WHEN** validation runs with the USA Colosseum (`GC6E01`) and XD (`GXXE01`) images on the current RG DS packages
- **THEN** the results confirm the existing USA baseline (title/New Game, field, battle, audio, saves/Continue, clean exit, and panfrost restoration) and record the binary/package hashes used

#### Scenario: European baseline validation
- **WHEN** validation runs with the European Colosseum (`GC6P01`) and XD (`GXXP01`) images against the current USA binaries
- **THEN** the results record the expected host `dvd.c` disc-ID rejection and absence of boot for both games, and do not represent the European images as supported

#### Scenario: Test files and evidence boundary
- **WHEN** validation uses USA or European disc images
- **THEN** the images remain user-owned files in a gitignored local directory or temporary device copies, are not committed or packaged, are not renamed to USA filenames, and the evidence records disc IDs, languages, invocations, logs, exit codes, and cleanup state

### Requirement: Unsupported-region launcher reporting

The Colosseum and XD RG DS launchers SHALL detect known European/PAL disc IDs (`GC6P01`/`GXXP01`) present in `$GAMEDIR/gamedata/` when the expected USA ISO is absent and SHALL report a clear unsupported-region message instead of the generic missing-ISO error, without renaming, modifying, or bypassing the disc image and without changing the USA launch path.

#### Scenario: European ISO present without USA ISO
- **WHEN** the expected USA ISO is absent and a candidate ISO in `$GAMEDIR/gamedata/` has a known European disc ID (`GC6P01` for Colosseum or `GXXP01` for XD)
- **THEN** the launcher prints a clear message naming the unsupported European/PAL region and the required USA disc ID, exits non-zero, and does not start the game

#### Scenario: USA ISO present
- **WHEN** the expected USA ISO is present
- **THEN** the launcher follows the existing USA launch path unchanged, even when other ISO files are present in `gamedata`, and does not modify or rename any file

#### Scenario: Missing or unknown disc
- **WHEN** neither the expected USA ISO nor a known European disc ID is present
- **THEN** the launcher keeps the existing missing-ISO behavior or reports the unknown disc clearly, does not guess a different file, and exits non-zero

### Requirement: Regional validation documentation and release boundary

The project SHALL document the USA/EUR validation matrix, evidence, and limitations in the repository and packages, SHALL distinguish European language packs from European-ROM support, and SHALL keep all game data out of the repository and packages.

#### Scenario: Documentation update
- **WHEN** the validation is completed
- **THEN** the root README, package READMEs, BananaOS RG DS documentation, and PC-port documentation as applicable record the USA/EUR results, the current USA-build rejection reason, the separate `COLO_LANGUAGE` language-pack path, and that Japan and PAL runtime support are out of scope for this change

#### Scenario: Package and release boundary
- **WHEN** the launcher or packaged documentation changes and the updated packages are released
- **THEN** a new release/tag publishes updated `colosseum.zip` and `xd.zip` with `.sha256` files and notes, preserves all already-published tags/assets, contains no ISOs or other game data, and preserves user files and existing saves during installation
