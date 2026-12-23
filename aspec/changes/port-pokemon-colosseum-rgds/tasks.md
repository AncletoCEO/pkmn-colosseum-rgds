# Tasks: Port nativo de Pokémon Colosseum para Anbernic RG DS (definición, spike y port)

> Change definitivo. Fase 0 acordada; decisiones en `proposal.md` (`## Decisiones`, `Estado: aceptado`).
> Ruta de render vigente (2026-12-22): **Vulkan DRM/KMS propio sobre EasyPSP Mali** (`colosseum-renderer-vulkan-drm`); la ruta GLES 3.1 original quedó reemplazada.
> `specs/` no se crea: el comportamiento funcional es el del juego original; el contrato del dispositivo/paquete está en `proposal.md` y `port/docs/BANANAOS-RGDS.md`.

## Fase 0 — Definición

- [x] 0.1 Confirmar si este change se convierte en el change definitivo o se reemplaza al hacer apply.
- [x] 0.2 Decidir base de código (OrreDROID + PR #681 vs otro fork del port) y backend de render (GLES 3.1 recomendado vs Vulkan + PanVK/KMS).
- [x] 0.3 Definir criterio de aceptación de rendimiento (30 fps sostenidos en campo y batalla, 30 fps/1x/4:3) y fallback si no se alcanza (Android OrreDROID / optimizaciones).
- [x] 0.4 Definir distribución (zip PortMaster-format personal, licencias/créditos), manejo de la ISO (lectura directa vs extracción), controles (gptokeyb2 vs pad SDL) y uso/estado de la segunda pantalla; confirmar que no se busca PR upstream.

## Fase 1 — Spike de viabilidad (arm64 Linux + rendimiento)

- [x] 1.1 Preparar un build aarch64 Linux del port nativo adaptando el PR #681 (OrreDROID/port), sin datos del juego; verificar el binario resultante (ELF64 AArch64, `libSDL2`/`libEGL`/`libdrm`, imagen del juego embebida).
- [x] 1.2 Ejecutar en la RG DS con BananaOS y la ISO en `gamedata/`; medir arranque y fps en campo y batalla con `COLO_FPS=30`, `SMS_GX_SCALE=1`, 4:3 y sin extras; registrar resultados contra el criterio 0.3.
  - Verificado en device: ISO SHA-256 `78c40744…`; DRM master, swapchain DRM (3 FBs 640×480, pitch 2560), Mali Vulkan 1.3.303, `drmModeSetCrtc` inicial + `drmModePageFlip`; fallback de clipping (2.4) y fix de fixups weak (2.6) habilitan el boot real (`movie/tpc.thp`, `gs_logo.thp`, título, campo y batalla) sin crashes y con salida limpia (`rc=0`).
  - Validación visual/funcional: título (`PRESS START`) renderiza; `COLO_TEST_STORY=1300:1027` lleva a `PYRITE TOWN` (floor 15); `COLO_TEST_BATTLE=2800:1` inicia batalla en `PYRITE COLOSSEUM` (floor 35, `SNAGEM HEAD LEINE` / `ZIGZAGOON`) con HUD y texto correctos; capturas XFB/ventana revisadas.
  - FPS finales con perfil objetivo (`COLO_FPS=30`, 1×, 4:3, **audio habilitado**): boot/título 44–60.7, campo **30.1–30.2**, batalla **30.3**. **Gate 0.3 de 30 fps sostenidos en campo/batalla: CUMPLIDO.**
  - Audio habilitado sin crashes: `audio: output at 48000 Hz, converted from 32000 Hz` (fix de 1.4).
- [ ] 1.3 (Opcional) Probar el APK de OrreDROID en el Android 14 stock de la RG DS si el driver Mali soporta Vulkan 1.1 + dynamic rendering + timeline semaphores, como referencia de rendimiento o fallback. **No requerida:** el gate 0.3 se cumplió en el port nativo; queda solo como comparación opcional.
- [x] 1.4 Diagnosticar/corregir el crash de audio (`soundInit` → `libSDL2` SIGSEGV) que obligaba a `COLO_AUDIO=0` en las corridas del port. Causa: `SDL_GetDefaultAudioInfo(NULL, &own, 0)` en la SDL 2.32.10 de BananaOS escribe en `*name` sin chequear NULL (`libSDL2+0xcc260`, `str x0,[x23]`, `x23=0`). Fix en `port/host/audio.c`: pasar `char *default_name` real y liberarlo con `SDL_free`; el launcher ya no fuerza `COLO_AUDIO=0`.

## Fase 2 — Renderer Vulkan DRM/KMS en `sms_gx` (ruta aceptada 2026-12-22)

> Reemplaza las tareas originales de backend GLES 3.1 (2.1–2.3). Las tareas 2.3–2.8 reflejan los hallazgos del driver Mali y el tuning del spike.

- [x] 2.1 Implementar la base del renderer/presentación DRM/KMS en `sms_gx` para EasyPSP Mali: adquirir DRM master antes de inicializar Vulkan, elegir connector/CRTC (DSI-2: connector 76 / CRTC 72), crear imágenes desde dumb buffers DRM importadas como dma-buf (`VkImportMemoryFdInfoKHR`, modifier LINEAR), `drmModeAddFB2WithModifiers`, SetCrtc inicial, page flip, restauración de CRTC y ventana SDL `offscreen` para input/eventos. Implementado; validación funcional en 1.2.
- [x] 2.2 Ajustar el build arm64 para Cortex-A55: evitar instrucciones PAC (`xpaci`). Se reemplazó `__builtin_return_address(0)` por la lectura del frame record en `GSgetFrameStepF` (`patches/series/272-fps-120.patch`) y se verificó el `game.elf` completo sin instrucciones PAC (`xpaci`/`paciasp`/`autiasp`/etc.: 0 coincidencias).
- [x] 2.3 Identificar el crash de `libmali` al compilar pipelines (offset `+0x1ca3cd0`): se reprodujo en un probe aislado y corresponde a pipelines cuyo VS usa `gl_ClipDistance` con `shaderClipDistance=0`; resuelto con el fallback de 2.4.
- [x] 2.4 Implementar el fallback de clipping para drivers sin `shaderClipDistance` (Mali): el VS emite `v_clip` (vec2) como varying, el FS descarta (`discard`) si `v_clip.x < 0` o `v_clip.y < 0` y el GS de líneas propaga el varying; se desactiva `early_fragment_tests` en esos shaders. En drivers con soporte se mantiene `gl_ClipDistance`. Verificado en device: el juego presenta frames y sale limpio sin crash.
- [x] 2.5 Revalidar con `SMS_VK_COMPILE_THREADS`/`SMS_VK_RECIPES` por defecto (sin las variables de diagnóstico) y con caché de shaders limpia; medir el impacto en arranque y fps. Verificado: con `/data/home/.cache/sms-port` vacía, `shader cache: new`, `1099 known programs` y `all 1099 known programs made (compiled this session, in the background)` sin crash; boot hasta título y salida limpia (`rc=0`).
- [x] 2.6 Corregir el link Linux arm64 para exportar símbolos weak undefined (`__start_colo_fixups`/`__stop_colo_fixups`): `tools/link.py` los incluye en `hu` (`w`), `game_exports.s` los exporta al host y `colo_apply_fixups` aplica **44 fixups**. Sin esto las tablas estáticas de punteros (`ntscModes`, etc.) quedaban en cero, `fn_800D37D4` devolvía 0, `GSgfxVideoVsyncRate=0` y `fadeDaemon` quedaba en `NaN`, trabando el boot en negro.
- [x] 2.7 Optimizar el present DRM (`glvk_device.cpp`): page flip encolado (esperar el flip pendiente al inicio del present siguiente en vez de esperar el actual), present en pipeline de un frame (se envía el frame actual y se presenta la imagen anterior tras esperar su serial de GPU), espera del flip pendiente antes de reutilizar imagen. Verificado sin `EBUSY`/timeouts; subió campo y batalla al gate de 30 fps.
- [x] 2.8 Aplicar el tuning de rendimiento: `sms_gx` y host con `-O3 -mcpu=cortex-a55`; launcher con GPU a 800 MHz (`fde60000.gpu`), `coarse_demand` y gobernador CPU `performance`, restaurando gobernadores/max_freq originales y panfrost al salir. Documentado en `port/docs/BANANAOS-RGDS.md`.

## Fase 3 — Integración BananaOS + empaquetado PortMaster

- [x] 3.1 Escribir el script de lanzamiento estilo PortMaster (`control.txt`, `mod_${CFW_NAME}.txt`, `get_controls`, `pm_finish`) con switch GPU EasyPSP Mali (panfrost→mali_kbase→restaurar), `VK_ICD_FILENAMES`/`LD_LIBRARY_PATH`, panel superior 640×480, SDL `offscreen`, audio habilitado y variables de rendimiento (30 fps, 1x, 4:3, extras off). Implementado en `port/portmaster/Colosseum.sh`; usa el mapping SDL generado por `mod_BananaOS`/`get_controls` (`/tmp/gamecontrollerdb.txt` con el `retrogame_joypad`) y lee el pad nativo por SDL_GameController (no arranca gptokeyb). Validado por el shelf de Ports (`/run/banana/launch`), con `pm_finish` y retorno al menú.
- [x] 3.2 Armar el paquete PortMaster-format (`port.json`, `gameinfo.xml`, `README.md`, screenshot real 640×480, `licenses/`) sin symlinks, sin datos del juego y sin SDL2/drivers empaquetados; documentar el requisito del runtime EasyPSP Mali del device y la falta de fallback. Implementado en `port/portmaster/` con `build_zip.sh` → `port/build/colosseum.zip` (29.9 MB); instalado en device preservando el ISO.
- [x] 3.3 Configurar guardados en `$XDG_DATA_HOME/colo-port` (bajo `/data/home`) y carga de `gamedata/GC6E01.iso`. La extracción única se descartó (decisión `colosseum-game-data-boundary` revisada): se lee la ISO directa, validada a 30 fps; los auto-saves se escriben en `/data/home/.local/share/colo-port/card-a/auto/`. Instalación manual/zip probada en BananaOS preservando el ISO, salida limpia (`rc=0`), panfrost restaurado y retorno al menú.

## Fase 4 — Validación, rendimiento y cierre

- [x] 4.1 Validar en RG DS: título, Nueva Partida, campo, batalla, guardado/carga, retorno desde Ports; registrar problemas.
  - Título y movies (`tpc.thp`, `gs_logo.thp`) renderizados con audio.
  - Input scripted `START|A` cada 30 reads: título → nueva partida → `OUTSKIRT STAND` (field floor 1).
  - Campo (`PYRITE TOWN`, floor 15) y batalla (`PYRITE COLOSSEUM`, floor 35) renderizados y estables.
  - Guardado/carga: auto-saves escritos en `card-a/auto/` (p. ej. `00000010`, `00000011`); desde el título, Continue cargó el auto-save (`save anywhere: continue at floor 0xf (from 0x384)`), entró a `PYRITE TOWN` (floor 15).
  - Retorno desde Ports: lanzado vía `/run/banana/launch` (shelf), `COLO: exit rc=0`, `COLO: restoring panfrost`, `pm_finish`.
  - Nota: el pad físico se validó por el mapping PortMaster generado (`retrogame_joypad` en `/tmp/gamecontrollerdb.txt`); la pulsación física queda a confirmación del usuario en el dispositivo.
- [x] 4.2 Perfilar y ajustar (flags Cortex-A55/-O3, opciones visuales, threading) hasta cumplir 0.3; documentar fps reales y limitaciones.
  - Medido en device con perfil objetivo (30 fps, 1×, 4:3, audio on): campo **30.1–30.2 fps**, batalla **30.3 fps**, boot/título 44–60.7. Gate 0.3 cumplido; sin necesidad de fallback Android (tarea 1.3 opcional).
  - Resultados y limitaciones en `port/docs/BANANAOS-RGDS.md`.
- [ ] 4.3 Actualizar `## Decisiones` con lo resuelto, documentar licencias/créditos y no-soporte de PortMaster upstream; cerrar con `/cleto-archive`.
  - Documentación/decisiones/licencias **listas**: `proposal.md` actualizado (renderer, perf, audio, paquete, boundary de la ISO); `port/docs/BANANAOS-RGDS.md` creado; `licenses/` del paquete con MIT + componentes; `specs/` omitido (comportamiento del juego original).
  - **Archive pendiente (no se movió el change):** la tarea opcional 1.3 queda sin marcar y el skill `ancleto-archive` exige confirmación explícita por tareas incompletas; además este change no tiene `specs/` ni cita `spec:<capability>#<requirement>` para su validación fail-closed, y el CLI `ancleto` no ejecuta en el WSL actual (Node 18 sin `node:sqlite`). Reintentar `/cleto-archive` con Node ≥22 y decisión del usuario sobre 1.3/cita.

E2E web no aplica: el cambio es un port nativo sobre hardware (RG DS/BananaOS), validado con corridas en dispositivo y capturas; no hay suite web declarada.
