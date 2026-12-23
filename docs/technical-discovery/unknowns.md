---
node: unknowns
kind: unknowns
read_when: knowing which claims could not be verified and where the evidence limits are
generatedAt: '2026-12-23T16:29:00.677Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Evidence limits

## Pack coverage (one single global run)

- The compressed pack (`%TEMP%\ancleto-pack-1798043282765.txt`, ~4,798,836 tokens, 19.2 MB)
  contains **1,285 files** with content; the discovery state registers **22,305 files** in the
  repository. Binaries and files ignored by `.gitignore` or by the exclusions are not in the pack
  content, only in its directory structure. (observed: `docs/technical-discovery/.discovery-state.json`,
  the pack's `<directory_structure>` section)
- **Outside the pack content**: `ROM/*.iso`, `port/build/` (including `port/build/colosseum` at
  81 MB and `port/build/colosseum.zip` at 30 MB), `*.png`/`*.jpg`/`*.svg`/`*.ico` (per
  `config.exclude`), `port/manifest.json` (ignored by `port/.gitignore`), `port/mod*` and
  `.mcp.json`. (observed)
- Of the package manifest only `port/portmaster/*/port.json`, `gameinfo.xml` and `README.md` were
  read; the package licences were read only as far as `THIRD-PARTY.md` and `LICENSE`.
- `.ancletorc` is present in the pack but was neither used as evidence nor edited; the
  configuration applied is the one returned by `ancleto discovery --check`. (declared)

## Verifications not performed

- **There is no RG DS device in this environment**: every performance figure (30.3 fps in field
  and battle for Colosseum; 24–27/18–23 fps for XD), boot, save, audio and `panfrost` restoration
  datum comes from the repository documentation (`README.md`, `port/docs/BANANAOS-RGDS.md`,
  `port/portmaster/*/README.md`, `aspec/changes/archive/**`) and remains **declared**, not
  observed.
- No build, test or regression run was executed; it was not validated that `port/build.sh`,
  `port/portmaster/build_zip.sh` or `port/tools/regress/regress.py` work in this environment.
- The contents of `port/patches/pkmn-colosseum-port.patch` (2.2 MB) and of the individual patches
  in `port/patches/series*/` were not verified; only their names were listed.
- The contents of `port/ext/**` were not verified beyond their purpose and declared licence.
- `port/docs/PC-PORT.md` (64 KB) and `port/docs/pbr-particles.md` (36 KB) were not read; their
  content is the PC port and particles and may describe behaviour that does not apply to the RG DS.
- The decompilation pins were taken from `README.md`; `port/patches/pkmn-colosseum-base.txt` and
  `port/patches/pkmn-xd-base.txt` were not read to transcribe the full hash.
- `aspec/changes/archive/2026-12-22-port-pokemon-colosseum-rgds/*` was read only partially; the
  other two archived changes were read in full.

## Conflicts detected

- **Project commands**: `PRODUCT.md` → `## Project Commands` declares `npm run dev`, `npm test`,
  `npm run build`, `npm run lint`; there is no `package.json` and no TypeScript stack in the
  repository. `PRODUCT.md` is still unfilled template text (now in English), while `AGENTS.md`
  restricts validations to whatever `PRODUCT.md` declares. (conflicting)
- **Shader cache paths**: `README.md` says `$HOME/.cache/sms-port` (Colosseum) and
  `$HOME/.cache/xd-port/sms-port` (XD, via `XDG_CACHE_HOME`); `port/run.sh` sets
  `SMS_GX_SHADER_CACHE=$HOME/.cache/colo-port/gx-programs.bin`; `port/portmaster/XD.sh` exports
  `XDG_CACHE_HOME=${XD_CACHE_HOME:-$HOME/.cache/xd-port}`; `port/docs/BANANAOS-RGDS.md` mentions
  `$HOME/.cache/xd-port/sms-port`. There is no single source of truth for the desktop run.
  (conflicting)
- **Root vs `port/`**: the root `README.md`, `AGENTS.md` and `PRODUCT.md` describe this project;
  `port/README.md` and `port/docs/PC-PORT.md` describe OrreDROID/Orre Launcher for Android/PC, a
  legacy tree that may not reflect RG DS behaviour. (conflicting/unknown)
- `port/patches/series/` contains patches with duplicated numeric prefixes (`270-*`, `43-*`,
  `701-*`) and numbering up to `930`; the effective application order and whether all of them are
  active was not verified. (unknown)
- `aspec/config.yaml` keeps a Spanish generation comment (`Generado por @ancleto/spec`) while the
  specs and changes themselves are English; it is a tool-owned comment, not content. (observed)

## Version and frontmatter

- The `ancleto discovery --check` report received **does not include a `pluginVersion` field**; the
  CLI version (`ancleto 0.46.0`, from `.ancleto/machine-env.md` and `ancleto --version`) was used
  as `pluginVersion`. `skillVersion` is `'2.3'` per the skill templates.
- The report does not list `generatedAt` either; `generatedAt` is the instant this generation's
  pack was produced (`2026-12-23T16:29:00.677Z`, from `.discovery-state.json`).
- `ancleto discovery --compress` does not print the pack path on Windows: the pack was located as
  `%TEMP%\ancleto-pack-*.txt` (`ancleto-pack-1798043282765.txt`).
- `sourcesSha` of the three dossiers does **not** come from a CLI API (the `--check` report exposes
  no per-glob hashes): it was derived from `fileHashes` in
  `docs/technical-discovery/.discovery-state.json`, taking the files that match each dossier's
  `sources` globs (`units/rgds-launcher`: 86 files, `units/build-and-link`: 27,
  `units/online-battles`: 7) and computing SHA-256 over the sorted `path:hash` lines (16 hex). If
  the tool expects its own hash format, this value must be recomputed. (observed/inferred)
- `--ignore` received the resolved `config.exclude` list; the CLI merged it with its own
  exclusions and with `.gitignore` (the pack's `<notes>` section shows the duplicated list).
  (observed)
- Dossier identifiers changed with this English regeneration: the previous Spanish-named nodes
  (`units/batalla-online`, `units/compilacion-enlace`, `units/lanzador-rgds`) were replaced by
  `units/online-battles`, `units/build-and-link` and `units/rgds-launcher`; the old files were
  removed from `docs/technical-discovery/units/`.

## Secrets

- The pack was searched for credential patterns with no findings. `COLO_LINK=port:token` is an
  ephemeral launcher value; there are no versioned tokens. (observed)
