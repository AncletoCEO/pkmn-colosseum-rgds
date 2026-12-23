---
node: setup
kind: setup
read_when: preparar el entorno o ejecutar los comandos principales de compilación, ejecución, empaquetado y pruebas
generatedAt: '2026-12-23T15:57:34.296Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Setup

## Requisitos previos (observado / declarado)

- **Build de escritorio**: shell POSIX, `cmake`, `ninja`, Python 3; el script descarga el `clang 19`
  que compila el juego (llvm-mingw 20250114 en Windows, zig 0.14.1 en macOS/Linux) en
  `port/build/deps/`. En Windows se usa MSYS2 MINGW64 (`port/build.cmd`, `MSYS2_ROOT` por defecto
  `C:\msys64`). (declarado: `port/tools/env.sh`, `port/build.sh`, `port/build.cmd`)
- **Decompilación**: checkout hermano de la decomp (`../pkmn-colosseum` por defecto, `DECOMP`);
  para Colosseum debe tener `orig/GC6E01` y `ninja build.ninja` ejecutado una vez; XD usa su
  `configure.py`. (declarado: `port/build.sh`, `port/tools/env.sh`)
- **Build de dispositivo**: toolchain cruzada Linux arm64 (cross-root en WSL/Ubuntu y `clang 19`
  de zig); no hay script de build de dispositivo en el repo. (declarado: `port/docs/BANANAOS-RGDS.md`)
- **Ejecución de escritorio**: requiere una ISO propia del jugador (por defecto `rom/GC6E01.iso`).
  (declarado: `port/run.sh`, `port/run.cmd`)

## Comandos principales

| Objetivo | Comando | Fuente |
| --- | --- | --- |
| Build de escritorio (Linux/macOS/WSL) | `port/build.sh` | `port/build.sh` |
| Build de escritorio (Windows, MSYS2) | `port/build.cmd` | `port/build.cmd` |
| Re-ejecutar un paso del build | `source port/tools/env.sh` y luego el script de `port/tools/` | `port/tools/env.sh` |
| Ejecutar en escritorio con perfil HD | `port/run.sh [ruta/GC6E01.iso]` · `port/run.cmd` | `port/run.sh`, `port/run.cmd` |
| Empaquetar ambos zips PortMaster | `port/portmaster/build_zip.sh all` | `port/portmaster/build_zip.sh` |
| Empaquetar solo Colosseum / solo XD | `port/portmaster/build_zip.sh colosseum` · `xd` | `port/portmaster/build_zip.sh` |
| Regresión (rápida, sin frames) | `port/tools/regress/regress.py --no-frames` | `port/docs/DEVELOPMENT.md` |
| Regresión completa (hash de frames/audio/log) | `port/tools/regress/regress.py all` | `port/docs/DEVELOPMENT.md` |
| Oráculo contra Dolphin | `port/tools/oracle/oracle.py RUN` (requiere `DOLPHIN_ORACLE`) | `port/docs/DEVELOPMENT.md` |
| Relay local de batallas online | `port/tools/online_relay.py PORT` | `port/tools/online_relay.py`, `port/docs/DEVELOPMENT.md` |
| CI (Linux x86_64, solo rama por defecto) | `gitlab-ci.yml` → `port/tools/ci/linux-build.sh` | `port/.gitlab-ci.yml` |

`PRODUCT.md` → `## Project Commands` declara `npm run dev` / `npm test` / `npm run build` /
`npm run lint`, pero **no existe `package.json` ni runner npm en el repo**: esos comandos no
aplican; usar la tabla anterior. (conflictivo; ver `unknowns.md`)

## Entornos y variables

Solo se registran nombres; ningún valor de credencial fue encontrado en el repositorio.

| Variable | Propósito | Referencia |
| --- | --- | --- |
| `COLO_PORT` / `P` | Raíz del checkout del port, requerida por `env.sh` | `port/tools/env.sh` |
| `DECOMP` | Ruta de la decompilación (por defecto `../pkmn-colosseum` o `../pkmn-xd`) | `port/tools/env.sh` |
| `COLO_GAME` | `colosseum` (por defecto) o `xd`; selecciona `GAME_ID`, directorio de build (`GB`) y decomp | `port/tools/env.sh`, `port/build.sh` |
| `COLO_CLANG` / `COLO_CLANG_INC` | Compilador que compila las unidades de juego | `port/tools/env.sh` |
| `COLO_ARCH` | `arm64`/`x86_64` en builds de Apple silicon / Linux arm64 | `port/tools/env.sh` |
| `JOBS`, `PYTHON` | Paralelismo y Python usado por los scripts | `port/tools/env.sh` |
| `COLO_UNIT_CACHE` | Directorio de caché de unidades compiladas | `port/build.sh`, `port/tools/unit_cache.py` |
| `COLO_CMAKE_ARGS`, `COLO_LLD` | Argumentos extra de CMake y `ld.lld` alternativo | `port/build.sh`, `port/tools/env.sh` |
| `COLO_TARGET`, `COLO_HOST_CFLAGS` | Target Windows y flags del host (en RG DS: `-O3 -mcpu=cortex-a55`) | `port/tools/env.sh`, `port/docs/BANANAOS-RGDS.md` |
| `MACOSX_DEPLOYMENT_TARGET` (por defecto `11.0`), `COLO_CI_DEPS` | Build macOS y caché de dependencias de CI | `port/tools/env.sh`, `port/.gitlab-ci.yml` |
| `SMS_GX_BACKEND`, `SMS_GX_SCALE`, `SMS_GX_SHADER_CACHE`, `SMS_GX_STATS`, `SMS_GX_SHADER_KEYS` | Backend Vulkan/Metal, escala interna, caché/warm-up de shaders, estadísticas | `port/run.sh`, `port/docs/DEVELOPMENT.md` |
| `SMS_ANISO`, `SMS_TEXTURE_PACK_MB`, `SMS_TEXTURE_PACKS`, `SMS_VK_DRM`, `SMS_HEADLESS` | Filtrado anisótropo, memoria de texturas, packs HD, swapchain DRM, modo headless | `port/run.sh`, `port/portmaster/Colosseum.sh`, `port/docs/DEVELOPMENT.md` |
| `COLO_FPS`, `COLO_WIDESCREEN`, `COLO_HD_MODELS`, `COLO_HD_TEXT`, `COLO_DISC` | Perfil de salida (RG DS: 30/4:3/HD off) y ruta de la ISO | `port/run.sh`, `port/portmaster/Colosseum.sh` |
| `COLO_MALI`, `COLO_GPU_MAX`, `COLO_GAMEDIR`, `COLO_LOG`, `BANANA_TOP` | Control del cambio de driver, frecuencia GPU tope, directorios y log | `port/portmaster/Colosseum.sh`, `port/portmaster/XD.sh` |
| `HOME`, `XDG_DATA_HOME`, `XDG_CONFIG_HOME`, `XDG_RUNTIME_DIR`, `XDG_CACHE_HOME`, `XD_CACHE_HOME` | Rutas de saves/cachés en dispositivo | `port/portmaster/Colosseum.sh`, `port/portmaster/XD.sh` |
| `COLO_CONTROLLER_DB`, `SDL_GAMECONTROLLERCONFIG`, `SDL_GAMECONTROLLERCONFIG_FILE`, `SDL_VIDEODRIVER`, `SDL_KMSDRM_FIRST` | Mapeo del pad y salida SDL en dispositivo | `port/portmaster/Colosseum.sh` |
| `COLO_DETERMINISTIC`, `COLO_STATE_DUMP`, `COLO_TEST_STORY`, `COLO_TEST_BATTLE`, `COLO_SAVES_PICK`, `COLO_SKIP_MOVIES`, `COLO_FPS_LOG` | Determinismo de la suite, volcado de memoria y rutas de prueba guionadas | `port/docs/DEVELOPMENT.md`, `port/docs/BANANAOS-RGDS.md` |
| `COLO_ONLINE`, `COLO_INPUT`, `COLO_BATTLE_SPEED`, `COLO_LINK`, `COLO_LINK_FILE` | Batallas online, entrada guionada, enlace con el launcher | `port/docs/DEVELOPMENT.md`, `port/host/launcherlink.h` |

`COLO_LINK` transporta un `token` de sesión generado por el launcher en tiempo de ejecución: es un
valor privado, nunca un secreto versionado (ver `integrations.md`).

## Convenciones operativas

- Líneas de fin de archivo y atributos: `port/.gitattributes`; `port/.gitignore` excluye `build/`,
  `*.iso`, `*.zip`, `manifest.json`, `mods/`, `rom/`, `__pycache__/`, `.ci-deps/`, `item-sprites/`
  y `ios/launcher/node_modules/`; el `.gitignore` raíz excluye `ROM/`, `*.iso`, `.commandcode/`,
  `.opencode/`, `.mcp.json` y `.ancleto/machine-env.md`. (observado)
- Los paquetes se generan en `port/build/*.zip` y el binario de Colosseum en `port/build/colosseum`
  (81 MB, no versionado en el pack). (observado: `port/portmaster/build_zip.sh`)
- No se commitean datos de juego ni ISOs; el jugador aporta su propia imagen. (declarado: `README.md`)
