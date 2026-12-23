---
node: units/_map
kind: router
read_when: ubicar una unidad del repositorio, su propósito, su entry point y el dossier que la desarrolla
generatedAt: '2026-12-23T15:57:34.296Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Mapa de unidades

| Unidad | Propósito | Entry point | Dossier |
| --- | --- | --- | --- |
| `port/portmaster/` | Launchers PortMaster (`Colosseum.sh`, `XD.sh`), metadatos `port.json`/`gameinfo.xml`, README y licencias por paquete, script de empaquetado `build_zip.sh` | `port/portmaster/build_zip.sh`, `port/portmaster/Colosseum.sh` | `units/lanzador-rgds.md` |
| `port/ext/sms_gx/` | Renderer GX/GD sobre Vulkan compartido con el port de Super Mario Sunshine; en RG DS aporta swapchain DRM/KMS, present en pipeline y fallback de `gl_ClipDistance` | `port/ext/sms_gx/src/vk/glvk_device.cpp`, `port/ext/sms_gx/src/gx_shader.cpp` | `units/lanzador-rgds.md` (solo la parte de dispositivo) |
| `port/tools/` (enlace) | `link.py`, `link_macos.py`, `symbols.py`, `gen_build.py`, `befix.py`; armado de la imagen de juego y contrato ABI de variádicos | `port/tools/link.py`, `port/tools/link_macos.py` | `units/compilacion-enlace.md` |
| `port/host/` (ABI/arranque) | `main.c`, `sdk.c`, `crash.c`, `os.c`, `vi.c`: arranque, llamadas al SDK, reporte de crash y shims `colo_v_*` | `port/host/main.c`, `port/host/sdk.c` | `units/compilacion-enlace.md` |
| `port/host/online.c`, `port/host/xd/online.c`, `port/host/mp_socket.cpp`, `port/host/onlinedigest.c`, `port/host/battleversion.h` | Batallas online entre dos juegos y espectadores, versión de batalla y digest de sincronización | `port/host/online.c` | `units/batalla-online.md` |
| `port/tools/online_relay.py` | Relay TCP local que sustituye al launcher y a la sala para probar batallas online | `port/tools/online_relay.py` | `units/batalla-online.md` |
| `port/host/` (resto) | Emulación de SO/DVD/VI/audio/pads, guardado y autoguardado, features del port (widescreen, velocidad de batalla, texto/modelos HD, cheats, randomizer) | `port/host/audio.c`, `port/host/pad.cpp`, `port/host/settings.c` | sin dossier |
| `port/host/xd/` | Variantes específicas de XD de las piezas del host | `port/host/xd/` | sin dossier |
| `port/port_src/`, `port/port_include/` | Código propio del port no atribuible al juego ni al SDK (`os_alloc*`, `hsd_class_extra`, `pbrfx`, `megafx`, `shadowaura`, shims `va_shims.s`) | `port/port_src/os_alloc.c` | `units/compilacion-enlace.md` (solo `va_shims`) |
| `port/patches/` | Series de parches a la decompilación (`series/` para Colosseum, `series-xd/` para XD), parche congelado `pkmn-colosseum-port.patch`, pins de base | `port/tools/decomp_patch.py`, `port/patches/series/` | sin dossier (reglas en `decisions.md`) |
| `port/ext/mgba/`, `port/ext/gba_link/` | Núcleo mGBA y su wrapper para el enlace GBA del host | `port/ext/gba_link/CMakeLists.txt`, `port/host/gba.c` | sin dossier |
| `port/ext/sms_thp/`, `port/ext/dolphin_sdk/`, `port/ext/port_headers/` | Decodificadores THP y headers del SDK de Dolphin | `port/ext/sms_thp/README.md` | sin dossier |
| `port/ext/audio_decoders/`, `port/ext/stb/`, `port/ext/inter/`, `port/ext/adrenotools/` | Terceros con licencia propia (MP3/FLAC/WAV, stb, fuente Inter, AdrenoTools) | `port/ext/*/README.md` | sin dossier |
| `port/tools/regress/`, `port/tools/oracle/` | Suite de regresión determinista con baseline y oráculo contra Dolphin | `port/tools/regress/regress.py`, `port/tools/oracle/oracle.py` | sin dossier (ver `setup.md`) |
| `port/tools/colo-tools/`, `port/tools/colo-texall/`, `port/tools/pbr2pkx/`, `port/tools/gen4/`, `port/tools/gen6/`, `port/tools/gen7/`, `port/tools/sets/` | Extractor/analizador de disco y texturas, conversión de modelos PBR, generación de tablas de datos por generación y de sets de entrenadores | `port/tools/colo-tools/manifest.py`, `port/tools/pbr2pkx/README.md` | sin dossier |
| `port/tools/ci/`, `port/.gitlab-ci.yml` | Build Linux x86_64 de escritorio y artefactos de CI (incluye `aarch64-linux-gnu.cmake` y `linux-arm64-cross.sh`) | `port/.gitlab-ci.yml`, `port/tools/ci/linux-build.sh` | sin dossier |
| `aspec/` | Specs de producto de ambos ports (`aspec/specs/`), changes archivados con propuesta/spec/tasks y configuración spec-driven | `aspec/specs/colosseum-rgds/spec.md`, `aspec/specs/pokemon-xd-rgds/spec.md` | sin dossier (reglas en `decisions.md`) |
| `port/docs/` | Guía de desarrollo, notas de build/validación en RG DS, notas del port de PC y de partículas | `port/docs/DEVELOPMENT.md`, `port/docs/BANANAOS-RGDS.md` | fuente de evidencia de todo el seed |
| `ROM/`, `port/build/` | ISOs locales del jugador y artefactos de build | — | no cubiertos (ignorados por Git; ver `unknowns.md`) |

Toda unidad sin dossier se describe aquí con propósito y entry point; para confirmar un detalle
concreto, leé el path citado en la tabla.
