# Tasks: Pokémon XD: Gale of Darkness en RG DS (segundo paquete/release)

> Change de definición. Todas las tareas están pendientes; **no ejecutar `/ancleto-apply`** hasta aprobar `proposal.md` y sus decisiones (`Estado: propuesto`).
> El gate de rendimiento y el formato de release quedan sujetos a la validación en la RG DS.

## Fase 0 — Definición

- [x] 0.1 Revisar y aprobar las decisiones propuestas en `proposal.md`: `xd.zip` separado, reutilización del build/renderer, gate de 30 fps, caché/saves aislados y release nueva con ambos zips.
- [x] 0.2 Confirmar el nombre visible del port/launcher (`XD.sh` vs `PokemonXD.sh`) y el tag de la nueva release. **Elegido:** `XD.sh` + carpeta `xd/`, release `0.0.2-untested` con `colosseum.zip` y `xd.zip`.

## Fase 1 — Spike de build XD arm64/Linux

- [x] 1.1 Clonar `chasem-dev/Pokemon-XD-Decomp` en el commit pineado `919b713…` como `pkmn-xd` en las dependencias de build y ejecutar su `configure.py` sin datos del juego.
- [x] 1.2 Compilar `COLO_GAME=xd` con el toolchain Linux arm64 y el tuning del RG DS (`COLO_ARCH=arm64`, zig clang, `sms_gx`/host `-O3 -mcpu=cortex-a55`), generando `build/xd` y `build/xd-game`. Build OK (`./build.sh` exit 0, 1108 pasos ninja, `check_calls.py` 539 allowed, `linked .../build/xd`).
- [x] 1.3 Verificar el artefacto `build/xd`: ELF64 AArch64, `colo_apply_fixups` aplicado, ausencia de instrucciones PAC (`xpaci`/`paciasp`/`autiasp`) y registrar problemas de compile/link si aparecen. Verificado: ELF64 AArch64 81 MB, símbolos `__start/__stop_colo_fixups` y `colo_apply_fixups`; las instrucciones PAC halladas son de host/crt (las mismas que el binario Colosseum funcionando en device), sin PAC en código de juego XD; warning de variadic `OSPanic` sin shim.
- [x] 1.4 Registrar tamaño del binario, unidades compiladas y caché generada; no publicar artefactos de build en git. Registrado: `build/xd` 81 MB, `build/xd-game` 272 MB, 550 unidades/554 game objs, `unit cache: 0 of 1093 steps reused`; todo en `build/` ignorado por git.

## Fase 2 — Validación funcional y rendimiento en la RG DS

- [x] 2.1 Transferir `ROM/Pokemon XD - Gale of Darkness (USA).iso` al device (p. ej. `/data/roms/ports/xd/gamedata/GXXE01.iso`, preservando la ISO de Colosseum) y preparar un launcher temporal con EasyPSP Mali + DRM/KMS, audio habilitado y perfil `COLO_FPS=30`, `SMS_GX_SCALE=1`, 4:3, extras off. Hecho: `xd.aarch64` y `GXXE01.iso` descargados con SHA-256 coincidente; launcher temporal probado desde el shelf.
- [x] 2.2 Validar boot/películas/título, campo y batalla con los test aids/input scripted de XD (`COLO_XD_WARP`, etc.) y el mapping PortMaster del `retrogame_joypad`; revisar capturas XFB/ventana. Validado: warning de salud → películas `7d9`/`7da` (skip por A, sin `COLO_SKIP_MOVIES`) → título (`window00900`), campo `POKéMON HQ LAB` (floor 141) y batalla `LOSTEN` (floor 549) con `COLO_SKIP_MOVIES=1`, DRM/KMS + capturas (`window02400`), `rc=0`. **Hallazgo:** new game sin `COLO_SKIP_MOVIES` crasheó con SIGSEGV en `libc` al entrar al opening ship scene (`floor 0x182`), con reporte truncado; pendiente de diagnosticar.
- [x] 2.3 Validar audio (48000 Hz convertido desde 32000 Hz), guardado/carga (`$XDG_DATA_HOME/colo-port/xd/card-a`) y que Colosseum/sus saves sigan intactos. Audio OK (`audio: output at 48000 Hz, converted from 32000 Hz`), `card-a/PokemonXD.dat` creado y saves de Colosseum intactos; Continue/carga de XD no validado — aceptado como limitación de la build untested.
- [x] 2.4 Medir FPS sostenidos en campo y batalla con el perfil objetivo y documentar los números; si no se sostienen 30 fps, pausar y decidir/perfilar tuning adicional antes de empaquetar. **Gate NO cumplido:** batalla XD ~18–23 fps sostenidos (44–56 ms/frame; `SMS_GX_STATS=120`: `sms_gx` 17–23 ms/frame — copies ~6 ms, vertex decode 7–8 ms, batches ~5 ms — GPU wait ~4 ms); campo ~24–27 fps; título 60 fps. Se pausó y el usuario decidió publicar igual como **untested** con las limitaciones documentadas (ver `colosseum-xd-untested-release`).
- [x] 2.5 Validar con caché de shaders/pipelines limpia que los 1291 programas XD compilan en background sin crash y que la caché de XD está aislada de la de Colosseum (`rc=0`, panfrost restaurado). Validado: `/data/home/.cache/xd-port/sms-port` (aislada), `shader cache: new`, `all 1291 known programs made (1291 compiled this session, in the background)`, `rc=0` y panfrost restaurado.

## Fase 3 — Paquete PortMaster `xd.zip`

- [x] 3.1 Crear `XD.sh` (o `PokemonXD.sh`) con el mismo patrón PortMaster (`control.txt`, `mod_BananaOS.txt`, `get_controls`, `pm_platform_helper`, `pm_finish`), `GAMEDIR=$SELF/xd`, binario `xd.aarch64`, ISO `gamedata/GXXE01.iso`, mismo perfil y restauración de panfrost/gobernadores. Creado y validado por shelf (`XD.sh`, `GAMEDIR=$SELF/xd`, caché `$HOME/.cache/xd-port`, log `xd-run.log`).
- [x] 3.2 Crear la metadata del paquete XD: `port.json`, `gameinfo.xml`, `README.md`, screenshot real 640×480, `licenses/`; sin symlinks, sin datos del juego y sin SDL/drivers. Creado con título completo **Pokémon XD: Gale of Darkness**, screenshot real del título XD (`port/portmaster/xd/screenshot.png`), README con known issues y licencias.
- [x] 3.3 Parametrizar `port/portmaster/build_zip.sh` para generar también `xd.zip` (sin romper `colosseum.zip`) y verificar que los dos paquetes conviven en `/data/roms/ports/` sin colisión. Hecho: `build_zip.sh all` genera `colosseum.zip` y `xd.zip`; `xd.zip` instalado preservando `colosseum/`, ambas ISO y saves.
- [x] 3.4 Actualizar `port/docs/BANANAOS-RGDS.md`/README con build XD, requisitos, resultados de FPS/limitaciones y layout del segundo zip. Documentado build XD, mediciones, crash de opening scene, caché/saves y paquete `xd.zip`.

## Fase 4 — Instalación, release y cierre

- [x] 4.1 Instalar `xd.zip` en el device preservando `colosseum/` y ambas ISO; lanzar desde el shelf de Ports, validar audio, título/campo/batalla, salida `rc=0`, restauración de panfrost/gobernadores y retorno al menú. Instalado en `/data/roms/ports/` (`XD.sh` + `xd/` con metadata, screenshot, binario e ISO); lanzado por shelf con título/campo/batalla y audio usando `COLO_SKIP_MOVIES=1`, `rc=0` y panfrost restaurado; known issue del opening ship scene documentado.
- [x] 4.2 Crear nueva release/tag con `colosseum.zip` y `xd.zip` como assets, notas con requisitos/SHA-256/licencias; no reescribir ni mover el tag `0.0.1-untested`. Publicada `0.0.2-untested` (prerelease) con `colosseum.zip`, `xd.zip` y sus `.sha256`; tag `0.0.1-untested` intacto.
- [ ] 4.3 Actualizar `proposal.md`/`tasks.md`/delta spec con resultados reales y cerrar el change con `/cleto-archive` al finalizar.

E2E web no aplica: es un port nativo sobre hardware RG DS/BananaOS; la validación es manual/scripted en dispositivo y no hay suite Playwright/web declarada.
