---
node: overview
kind: overview
read_when: entender el propósito del repositorio, su arquitectura, componentes y recorridos principales
generatedAt: '2026-12-23T15:57:34.296Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Vista general

## Propósito

Port nativo de **Pokémon Colosseum (USA, GC6E01)** y **Pokémon XD: Gale of Darkness (USA, GXXE01)**
para la Anbernic RG DS (RK3568, 4× Cortex-A55, Mali-G52 2EE, 3 GB) con BananaOS, sobre el runtime
**EasyPSP Mali Vulkan** con swapchain DRM/KMS propia en el panel superior 640×480, audio ALSA y dos
paquetes PortMaster separados (`colosseum.zip`, `xd.zip`). (declarado: `README.md`)

Punto de partida: el port de PC/Android **OrreDROID / Orre Launcher** y las decompilaciones
`chasem-dev/pkmn-colosseum` (base fijada en `c2684d5dfc059603c7cb4c0063a9c383b5de8111`) y
`chasem-dev/Pokemon-XD-Decomp` (pin `919b71308ac76bf788b5ad8b67c8f7830793eaf1`). (declarado:
`README.md`, `port/docs/BANANAOS-RGDS.md`)

Estado de las dos variantes: Colosseum es el paquete validado a 30 fps; XD está marcado
*untested/prerelease* y no alcanza los 30 fps (campo ~24–27, batalla ~18–23). (declarado: `README.md`)

## Arquitectura

El port mantiene **la memoria de la consola en sus direcciones de retail**: el código de juego
decompilado se compila con el ABI Apple AArch64 y se enlaza en una imagen que el host mapea en su
base de invitado; el host sustituye SDK/SO/audio/pads y `ext/sms_gx` implementa GX/GD sobre Vulkan.
(declarado: `README.md`, `port/docs/DEVELOPMENT.md`)

| Componente | Rol | Paths clave |
| --- | --- | --- |
| Decompilación (externa) | Fuente del código de juego; el repo solo fija el pin y los parches | `port/patches/pkmn-colosseum-base.txt`, `port/patches/pkmn-xd-base.txt` |
| Host (harness C/C++) | SO, DVD, VI, audio, pads, guardado, features propias del port (widescreen, velocidad de batalla, texto HD) | `port/host/` (entrada `port/host/main.c`) |
| Código propio del port | Reemplazos/extensiones que no son del juego: `hsd_class_extra`, `os_alloc*`, `pbrfx`, `megafx`, `shadowaura` | `port/port_src/`, `port/port_include/` |
| Renderer | `sms_gx`: API GX/GD sobre Vulkan; en RG DS añade swapchain DRM/KMS y present en pipeline de 1 frame | `port/ext/sms_gx/` |
| Parches de port | Series de patches aplicados a la decompilación, uno por propósito | `port/patches/series/` (Colosseum), `port/patches/series-xd/` (XD), `port/patches/pkmn-colosseum-port.patch` (congelado) |
| Tooling de build | Config/units/símbolos, `befix.py`, `gen_build.py`, `link.py`, `link_macos.py`, rels, caché de unidades | `port/tools/` |
| Empaquetado y launchers | `build_zip.sh`, `Colosseum.sh`, `XD.sh`, `colosseum/`, `xd/` con `port.json`/`gameinfo.xml`/licencias | `port/portmaster/` |
| Extensiones de terceros | mGBA (núcleo GBA), dolphin_sdk/port_headers, THP, stb, audio_decoders, glslang/Vulkan, inter, adrenotools | `port/ext/` |
| Especificaciones de producto | `aspec/specs/colosseum-rgds/spec.md`, `aspec/specs/pokemon-xd-rgds/spec.md` y changes archivados | `aspec/` |
| Documentación de operación | Guía de desarrollador, notas de build/validación en RG DS, port de PC | `port/docs/DEVELOPMENT.md`, `port/docs/BANANAOS-RGDS.md`, `port/docs/PC-PORT.md` |

`aspec/` usa `schema: spec-driven-development` (`aspec/config.yaml`) y specs en español con
keywords `Requirement`/`Scenario`/`SHALL`/`WHEN`-`THEN` (observado).

## Recorridos principales

1. **Build de escritorio (Linux/macOS/Windows)**: `port/build.sh` (o `port/build.cmd` vía MSYS2
   MINGW64) → `tools/env.sh` resuelve compilador/zig/llvm-mingw → `cflags.py`, `manifest.py`,
   `symbols.py`, `rels.py`, `units.py`, `decomp_patch.py apply`, `gen_build.py` → `ninja` de las
   unidades de juego → `check_calls.py` → CMake+Ninja de `ext/sms_gx` y `ext/gba_link` →
   `tools/link.py`. (observado)
2. **Build de dispositivo (RG DS)**: mismo árbol con toolchain cruzada Linux arm64 y
   `-O3 -mcpu=cortex-a55` para `sms_gx` y host; las unidades de juego mantienen `-O2`. Detalle en
   `port/docs/BANANAOS-RGDS.md`. (declarado)
3. **Empaquetado**: `port/portmaster/build_zip.sh all|colosseum|xd` copia el binario a
   `colosseum/colosseum.aarch64` o `xd/xd.aarch64`, rechaza symlinks y genera
   `port/build/colosseum.zip` / `xd.zip` sin datos de juego ni drivers. (observado)
4. **Arranque en dispositivo**: Ports shelf → `Colosseum.sh` o `XD.sh` → helpers PortMaster
   (`control.txt`, `mod_BananaOS.txt`, `get_controls`, `pm_platform_helper`, `pm_finish`) → cambio
   `panfrost` → `mali_kbase` y perfil 30 fps/1×/4:3 → `exec` del binario con la ISO del jugador →
   restauración de drivers y gobernadores al salir. Detalle: `units/lanzador-rgds.md`. (observado)
5. **Flujo ABI/varargs**: los objetos de juego usan el ABI Apple AArch64 (variádicos en la pila);
   el host expone `colo_v_GSlogWrite`/`colo_v_OSPanic` y `tools/link_macos.py` mapea los imports
   redefinidos a los thunks `va_shims.s`. Detalle: `units/compilacion-enlace.md`. (declarado)
6. **Batallas online**: ambas copias corren la batalla completa y solo cruzan las elecciones;
   `CHECK` y digest (`host/onlinedigest.c`) detectan desincronización; la versión de batalla
   (`COLO_BATTLE_VERSION`) viaja en el room. Detalle: `units/batalla-online.md`. (declarado)

## Convenciones de idioma y documentación

`AGENTS.md` (guardrails, memoria en `.ancleto/memory.db`, flujo aspec) y `PRODUCT.md` son contexto
de agentes; `PRODUCT.md` conserva texto de plantilla y comandos npm inexistentes (ver
`decisions.md` y `unknowns.md`).
