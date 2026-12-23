---
node: unknowns
kind: unknowns
read_when: saber qué afirmaciones no pudieron verificarse y cuáles son los límites de la evidencia
generatedAt: '2026-12-23T15:01:25.326Z'
pluginVersion: '0.44.0'
skillVersion: '2.3'
---

# Límites de evidencia

## Cobertura del pack (una sola ejecución global)

- El pack comprimido (`Temp/ancleto-pack-1798037685746.txt`, ~3.923.670 tokens) contiene **1.271
  archivos de texto**; el estado de discovery registra **22.295 archivos** en el repositorio. Los
  archivos binarios y los ignorados por `.gitignore`/exclusiones no están en el contenido del pack,
  solo en la estructura de directorios. (observado: `docs/technical-discovery/.discovery-state.json`,
  sección `<directory_structure>` del pack)
- Quedan **fuera del contenido** del pack: `ROM/*.iso`, `port/build/` (incluido `port/build/colosseum`
  de 81 MB y `port/build/colosseum.zip` de 30 MB), `*.png`/`*.jpg`/`*.svg`/`*.ico` (por
  `config.exclude`), `port/manifest.json` (ignorado por `port/.gitignore`), `port/mod*` y `.mcp.json`.
  (observado)
- Del manifiesto de paquetes solo se leyó `port/portmaster/*/port.json`; `gameinfo.xml` no se
  inspeccionó en detalle. (desconocido su contenido exacto)
- `.ancletorc` se excluyó deliberadamente del análisis; la configuración usada es la del reporte
  `ancleto discovery --check`. (declarado)

## Verificaciones no realizadas

- **No hay dispositivo RG DS en este entorno**: todo dato de rendimiento (30,3 fps en campo/batalla,
  24–27/18–23 fps en XD), validación de arranque, guardado, audio y restauración de `panfrost`
  proviene de la documentación del repositorio (`README.md`, `port/docs/BANANAOS-RGDS.md`,
  `port/portmaster/*/README.md`) y queda como **declarado**, no observado.
- No se ejecutó ningún build, test ni la suite de regresión; no se validó que `port/build.sh`,
  `port/portmaster/build_zip.sh` ni `port/tools/regress/regress.py` corran en este entorno.
- No se verificó el contenido de `port/patches/pkmn-colosseum-port.patch` (2,2 MB) ni de los parches
  individuales de `port/patches/series*/`; solo se listaron sus nombres.
- No se verificó el contenido de `port/ext/**` más allá de su propósito y licencias declaradas
  (626 archivos empaquetados).
- `port/docs/PC-PORT.md` (64 KB) y `port/docs/pbr-particles.md` (36 KB) no se leyeron; su contenido
  es el port de PC/partículas y puede describir comportamiento no aplicable a la RG DS.
- La versión de la decompilación usada se citó desde `README.md` y
  `port/patches/pkmn-colosseum-base.txt`; no se abrió el archivo base para transcribir el hash
  exacto. (inferido/declarado)

## Conflictos detectados

- **Comandos del proyecto**: `PRODUCT.md` → `## Project Commands` declara `npm run dev`,
  `npm test`, `npm run build`, `npm run lint`; no existe `package.json` ni stack TypeScript en el
  repo. Es texto de plantilla. (conflictivo)
- **Rutas de caché de shaders**: `README.md` dice `$HOME/.cache/sms-port` (Colosseum) y
  `$HOME/.cache/xd-port/sms-port` (XD); `port/run.sh` usa `$HOME/.cache/colo-port/gx-programs.bin`;
  `port/portmaster/XD.sh` exporta `XDG_CACHE_HOME=$HOME/.cache/xd-port`; `port/docs/BANANAOS-RGDS.md`
  menciona `$HOME/.cache/xd-port/sms-port`. No hay una única fuente de verdad en la evidencia
  disponible. (conflictivo)
- **Raíz vs `port/`**: `README.md`, `AGENTS.md` y `PRODUCT.md` de la raíz describen el proyecto;
  `port/README.md` y `port/docs/PC-PORT.md` describen OrreDROID/Orre Launcher para Android/PC, un
  árbol heredado que puede no reflejar el comportamiento en RG DS. (conflictivo/desconocido)
- `port/patches/series/` contiene parches con prefijo numérico duplicado (`270-*`, `43-*`) y una
  numeración hasta `930`; no se verificó el orden efectivo de aplicación ni si todos están activos.
  (desconocido)

## Versión y frontmatter

- El reporte `ancleto discovery --check` recibido **no incluye un campo `pluginVersion`**; se usó la
  versión del CLI (`ancleto 0.44.0`, de `.ancleto/machine-env.md` y `ancleto --version`) como
  `pluginVersion`. `skillVersion` es `'2.3'` según las plantillas de la skill.
- El reporte tampoco listó `pluginVersion` ni `generatedAt`; `generatedAt` es el instante de esta
  generación (`2026-12-23T15:01:25.326Z`).
- `ancleto discovery --compress` no imprime la ruta del pack en Windows: el pack se localizó en
  `%TEMP%\ancleto-pack-*.txt` (archivo `ancleto-pack-1798037685746.txt`).
- `sourcesSha` de los tres dossiers **no** proviene de una API del CLI (el reporte `--check` no
  expone hashes por glob): se derivó de `fileHashes` de
  `docs/technical-discovery/.discovery-state.json`, tomando los archivos que matchean los globs
  `sources` de cada dossier y calculando SHA-256 sobre las líneas `path:hash` ordenadas (16 hex).
  Si la herramienta espera su propio formato de hash, este valor debe recalcularse.
  (observado/inferido)
- El `--ignore` recibió la lista resuelta de `config.exclude`; el CLI la fusionó con sus exclusiones
  y con `.gitignore` (la sección `<notes>` del pack muestra la lista duplicada). (observado)

## Secretos

- Se buscaron patrones de credenciales en el pack sin hallazgos. `COLO_LINK=port:token` es un valor
  efímero del launcher; no hay tokens versionados. (observado)
