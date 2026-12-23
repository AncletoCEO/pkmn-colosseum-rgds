# Proposal: Pokémon XD: Gale of Darkness en RG DS (segundo paquete/release)

## Problem

El port nativo de Pokémon Colosseum ya está funcional en la Anbernic RG DS con BananaOS y se publicó como `0.0.1-untested` (`colosseum.zip`). El usuario aportó la ISO de **Pokémon XD: Gale of Darkness (USA, GXXE01)** en `ROM/Pokemon XD - Gale of Darkness (USA).iso` y quiere evaluar si el mismo port puede extenderse para jugar XD y distribuir un **segundo zip** dentro de las releases.

El árbol de `port/` ya contiene soporte XD (host `host/xd/`, parches `patches/series-xd/`, build `COLO_GAME=xd` en `build/xd-game`, binario `build/xd` y 550 unidades en `tools/xd_units.json`), pero el binario XD no fue compilado ni validado en la RG DS, y el paquete/release actual solo cubre Colosseum. XD no es solo otra ISO: usa otro ID de juego (`GXXE01`), otro binario y otro decomp (`chasem-dev/Pokemon-XD-Decomp`, commit pineado `919b713…`), con 124 parches de serie y 1291 programas de shader conocidos frente a 1099 de Colosseum.

## Proposed change

Compilar y validar Pokémon XD con el mismo port nativo arm64 y la misma pila de render/audio/DRM del RG DS, y empaquetarlo como un segundo zip PortMaster en las releases:

### Resultado de la implementación (2026-12-23)

- Build XD arm64/Linux validado (decomp `919b713…`, 550 unidades/554 objetos, `build/xd` ELF64 AArch64 81 MB), paquete `xd.zip` con título completo y screenshot real, caché aislada y saves en `$HOME/.local/share/colo-port/xd`.
- Crash de opening ship scene (`floor 0x182`) diagnosticado y corregido en host/linker (`colo_v_GSlogWrite`/`colo_v_OSPanic`, shims `va_shims.s` para imports redefinidos) + fixes arm64 de crash report; validado New Game sin `COLO_SKIP_MOVIES` → opening scene → campo `POKéMON HQ LAB` (141) → batalla `LOSTEN` (549), `rc=0`.
- Releases: `0.0.2-untested` (primer XD), `0.0.3-untested` (fix del crash XD, README raíz con ambos juegos, explicación técnica y atribuciones) y `0.0.4-untested` (mismo `xd.zip`, SHA-256 `a1b61199…41b0f3b`, junto al fix de Colosseum).
- Limitaciones documentadas: performance XD por debajo de 30 fps (campo ~24–27, batalla ~18–23) y Continue/carga XD sin validar; calidad untested/prerelease.
- Tareas de implementación/validación/release completas; cierre administrativo en 4.4 (`/cleto-archive`).

```text
Release (nueva)
├─ colosseum.zip
│  ├─ Colosseum.sh
│  └─ colosseum/{colosseum.aarch64, gamedata/GC6E01.iso, port.json, gameinfo.xml, ...}
└─ xd.zip
   ├─ XD.sh (o PokemonXD.sh)
   └─ xd/{xd.aarch64, gamedata/GXXE01.iso, port.json, gameinfo.xml, screenshot.png, README.md, licenses/}
```

- **Build:** compilar `COLO_GAME=xd` con el mismo toolchain Linux arm64, `sms_gx`/host `-O3 -mcpu=cortex-a55` y el decomp XD en el commit `919b713…` (sin datos del juego); verificar ELF64 AArch64, fixups y ausencia de instrucciones PAC.
- **Renderer/audio compartidos:** reutilizar EasyPSP Mali Vulkan + swapchain DRM/KMS, page flip encolado/pipeline, fallback de clipping y el fix de `SDL_GetDefaultAudioInfo`; no crear un renderer paralelo.
- **Perfil objetivo:** mismo perfil que Colosseum (`COLO_FPS=30`, `SMS_GX_SCALE=1`, 4:3, 640×480, sin HD/FXAA/MSAA/aniso, audio habilitado), con 30 fps sostenidos en campo y batalla como gate.
- **Datos/saves:** el launcher XD lee la ISO propia `xd/gamedata/GXXE01.iso` directo (sin extraer ni empaquetar datos); los saves XD ya usan `$XDG_DATA_HOME/colo-port/xd/card-a`, separados de Colosseum; aislar la caché de shaders/pipelines de XD para no mezclarla con la de Colosseum.
- **Validación:** título, campo y batalla en device usando los test aids XD (`COLO_XD_WARP`, etc.), audio, save/Continue, caché de shaders limpia (1291 programas), salida `rc=0` y restauración de panfrost/gobernadores al volver al shelf.
- **Release:** publicar una nueva release/tag con `colosseum.zip` y `xd.zip` como assets (sin reescribir el tag `0.0.1-untested` ya publicado), con notas/SHA-256 y licencias; documentar el requisito de EasyPSP Mali y que no hay fallback GLES.

## Scope

**In:**
- Compilar y validar el binario XD arm64/Linux en la RG DS con el perfil objetivo.
- Crear el launcher/paquete PortMaster `xd.zip` y su metadata, screenshot real y licencias.
- Documentar el build/validación XD y publicar una release con los dos zips.
- Mantener compatibilidad con el paquete y los saves de Colosseum.

**Out:**
- Modificar el comportamiento de Colosseum o su paquete ya publicado salvo extraer/reutilizar helpers comunes.
- Incluir ISO, assets del juego, SDL2 o drivers Mali/EasyPSP en el repositorio o zip.
- Publicar en el repositorio oficial de PortMaster o dar soporte primario a otras CFWs/Android stock.
- Implementar fallback GLES 3.1 o emulador de GameCube.

## Risks

- **Rendimiento XD insuficiente (gate no cumplido, pausa):** el build arm64 XD funciona (título 60 fps, campo `POKéMON HQ LAB` y batalla `LOSTEN` renderizando con audio), pero la medición preliminar en la RG DS da batalla ~18–23 fps sostenidos (44–56 ms/frame) y campo ~24–27 fps; el perfil `SMS_GX_STATS=120` muestra el costo en CPU de `sms_gx` (17–23 ms/frame: copies ~6 ms, vertex decode 7–8 ms, batches ~5 ms) más lógica del juego, con GPU wait ~4 ms. Se pausa antes de empaquetar/publicar para decidir optimización adicional (p. ej. `-O3 -mcpu=cortex-a55` en unidades de juego, tuning de sms_gx) vs. límite documentado.
- **Crash en opening ship scene (`floor 0x182`) (resuelto):** sin `COLO_SKIP_MOVIES`, el new game entraba al floor 0x182 y crasheaba con SIGSEGV en `libc.so.6+0x9d588`. Diagnosticado con stack completo: `peopleWaitSyncMotion` llama `GSlogWrite("[%s]...", __FUNCTION__, ...)` con el ABI Apple (varargs en stack), pero `colo_GSlogWrite` leía `va_list` AAPCS (`x1=5` → `strlen(5)`). Corregido con `colo_v_GSlogWrite`/`colo_v_OSPanic` + shims `va_shims.s` para imports redefinidos en `link_macos.py`; validado New Game sin `COLO_SKIP_MOVIES` → floor 182 → campo 141 → batalla 549, `rc=0`. Se corrigió también el reporte de crash arm64 (`Machine.r[32]` y fallback `/proc/self/mem`).
- **Build Linux arm64 de XD:** validado en el spike (decomp pineado `919b713…`, ELF64 AArch64, 81 MB, fixups 170, C++ ctors 23, 1108 pasos ninja); queda pendiente el tuning de rendimiento (no bloquea la build untested).
- **Decomp y parches pineados:** `patches/series-xd/` tiene 124 parches sobre `919b713…`; no mover el pin sin rebasear y verificar.
- **Caché compartida entre juegos:** el cache de shaders/pipelines usa un path común; aislar la caché de XD (`XDG_CACHE_HOME` o nombre propio) y validar que no rompe a Colosseum.
- **ISO XD solo local en `ROM/`:** hay 24.4 GB libres en `/data` del device, pero hay que transferir la ISO de 1.4 GB para probar; no versionarla ni incluirla.
- **Nombres/paquetes simultáneos:** `xd.zip` debe usar raíz `XD.sh`/`xd/` y `port.json`/`gameinfo.xml` propios para convivir con `colosseum.zip`/`colosseum/` sin colisión.
- **Tag ya publicado:** `0.0.1-untested` no incluye el código XD; crear una release/tag nueva con ambos zips en vez de mover el tag existente.
- **Licencias/legal:** no incluir datos del juego ni drivers; mantener licencias MIT/componentes y aviso de no afiliación.

## Decisiones

- **memory_key:** colosseum-xd-package-separate-zip
  **Elección:** Distribuir XD como un segundo paquete PortMaster independiente (`xd.zip`, con `XD.sh` + `xd/`) junto a `colosseum.zip`.
  **Descartado:** Meter XD dentro del zip de Colosseum o usar un único binario para ambos juegos.
  **Justificación:** Colosseum y XD tienen distinto ID de juego, binario (`COLO_GAME=xd`), decomp, ISO y metadata; paquetes separados permiten instalar/actualizar uno sin tocar el otro y encajan con el pedido de un segundo zip.
  **Refs:** `port/tools/game.py` ; `port/host/game.h` ; `port/portmaster/` ; `aspec/specs/colosseum-rgds/spec.md`
  **Estado:** aprobado

- **memory_key:** colosseum-xd-build-reuse
  **Elección:** Reutilizar el port arm64 existente (host `host/xd/`, parches `patches/series-xd/`, renderer `sms_gx`, DRM/KMS, audio y tuning `-O3 -mcpu=cortex-a55`) y compilar XD con `COLO_GAME=xd` desde el decomp `chasem-dev/Pokemon-XD-Decomp` en `919b713…`.
  **Descartado:** Crear un backend/renderer o fork separado para XD; actualizar el decomp fuera del commit pineado.
  **Justificación:** El árbol y el CI ya contemplan XD con el mismo host/renderer y solo 550 unidades de juego; reutilizar los fixes compartidos reduce riesgo y mantiene el paquete coherente.
  **Refs:** `port/tools/ci/linux-build.sh` ; `port/tools/xd_units.json` ; `port/patches/series-xd/` ; https://github.com/chasem-dev/Pokemon-XD-Decomp
  **Estado:** aprobado

- **memory_key:** colosseum-xd-performance-gate
  **Elección:** Aplicar el mismo gate que Colosseum: 30 fps sostenidos en campo y batalla con `COLO_FPS=30`, 1×, 4:3, audio habilitado y extras desactivados; si no se cumple, pausar y decidir tuning/limitación antes de publicar.
  **Descartado:** Publicar XD solo por “bootea” sin medir rendimiento sostenido o bajar el perfil sin aprobación.
  **Justificación:** El rendimiento de XD en RK3568 es el principal desconocido; el objetivo de la RG DS sigue siendo jugabilidad sostenida a 30 fps.
  **Refs:** `port/docs/BANANAOS-RGDS.md` ; `port/docs/PC-PORT.md` ; `port/ext/sms_gx/src/vk/glvk_device.cpp`
  **Estado:** enmendado

- **memory_key:** colosseum-xd-cache-and-data-boundary
  **Elección:** Leer `xd/gamedata/GXXE01.iso` directo, guardar XD en `$XDG_DATA_HOME/colo-port/xd/card-a` y aislar la caché de shaders/pipelines de XD de la de Colosseum.
  **Descartado:** Extraer la ISO, compartir el archivo de caché de shaders/pipelines entre ambos juegos o empaquetar datos/drivers.
  **Justificación:** Evita duplicar 1.4 GB, respeta la regla de datos del jugador y evita que los 1291 programas de XD contaminen la caché de Colosseum (1099); los saves ya están separados en `host/card.c`.
  **Refs:** `ROM/Pokemon XD - Gale of Darkness (USA).iso` ; `port/host/card.c` ; `port/host/xd/shader_keys.inc` ; `port/host/shader_keys.inc`
  **Estado:** aprobado

- **memory_key:** colosseum-xd-release-flow
  **Elección:** Crear una release/tag nueva con `colosseum.zip` y `xd.zip` como assets y notas/SHA-256; no mover ni reescribir el tag `0.0.1-untested`.
  **Descartado:** Reescribir el tag/release `0.0.1-untested` existente o publicar solo el asset sin el código fuente correspondiente en el tag.
  **Justificación:** El tag publicado debe seguir siendo reproducible y el nuevo release debe contener el código del launcher/paquete XD; ambos zips salen del mismo commit validado.
  **Refs:** `aspec/changes/archive/2026-12-22-port-pokemon-colosseum-rgds/proposal.md` ; `port/portmaster/`
  **Estado:** aprobado

- **memory_key:** colosseum-xd-untested-release
  **Elección:** Publicar Pokémon XD: Gale of Darkness como segundo zip (`xd.zip`) en la release `0.0.2-untested` junto a `colosseum.zip`, con nombre completo y screenshot real 640×480 en el paquete, documentando el crash de la opening ship scene (`floor 0x182`) y los FPS por debajo de 30 como known issues.
  **Descartado:** Bloquear la publicación hasta corregir el crash y optimizar; publicarlo como versión estable.
  **Justificación:** El usuario probó la build, pidió explícitamente dejarla **untested** por ahora y solicitaron el nombre completo del juego y una captura como Colosseum; el build funciona en título/campo/batalla con `COLO_SKIP_MOVIES=1`, audio y caché de 1291 shaders, con las limitaciones documentadas en README/release notes.
  **Refs:** `port/portmaster/xd/README.md` ; `port/portmaster/xd/screenshot.png` ; `port/docs/BANANAOS-RGDS.md`
  **Estado:** aprobado

- **memory_key:** colosseum-xd-opening-crash-fix
  **Elección:** Corregir el crash del opening ship scene en host/linker (`colo_v_GSlogWrite`, `colo_v_OSPanic`, shims Apple→AAPCS en `va_shims.s` para imports redefinidos) y arreglar el reporte de crash arm64 (`Machine.r[32]`, fallback `/proc/self/mem`), manteniendo la performance por debajo de 30 fps como limitación documentada hasta la prueba en device.
  **Descartado:** Depender de `COLO_SKIP_MOVIES` para jugar, tocar el código del juego o recompilar las 554 unidades de juego con `-O3` (invalidaba la caché IR de 3270 pasos).
  **Justificación:** El stack completo mostró que el crash era un mismatch de ABI de varargs entre el juego (Apple arm64) y `colo_GSlogWrite` (AAPCS), no un bug del juego; el shim reutiliza el mecanismo existente de `tools/link_macos.py` y corrige también `OSPanic`. La corrida validada llegó de título → opening scene → campo `POKéMON HQ LAB` → batalla `LOSTEN` con `rc=0`. Se publicó como `0.0.3-untested` junto con `colosseum.zip` y un README raíz con ambos juegos, explicación técnica y atribuciones.
  **Refs:** `port/host/sdk.c` ; `port/tools/link_macos.py` ; `port/host/crash.c` ; `port/portmaster/xd/README.md` ; `port/docs/BANANAOS-RGDS.md`
  **Estado:** aprobado
