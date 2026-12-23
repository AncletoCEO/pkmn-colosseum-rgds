# Proposal: Port nativo de Pokémon Colosseum para Anbernic RG DS (BananaOS + PortMaster)

## Problem

El objetivo es ejecutar **Pokémon Colosseum (USA, GC6E01)** de forma nativa en una **Anbernic RG DS no-Plus (3 GB de RAM)** con **BananaOS** y lanzarlo desde el ecosistema de **PortMaster**. El emulador de GameCube no es viable en este hardware, y el repositorio todavía está vacío: solo existe `ROM/Pokemon Colosseum (USA).iso` (sin trackear).

### Estado verificado

- **ROM:** `1,459,978,240` bytes, cabecera `GC6E01`, SHA-256 `78c4074429fa598b97bfac296bf8e0f7e93f5cb6d8679f8d2653ca902820f6c5` (dump USA GC6E01 rev 0 esperado por los proyectos de Colosseum).
- **Dispositivo:** RG DS no-Plus, 3 GB RAM, Rockchip **RK3568** (4× Cortex-A55 @2.0 GHz), GPU **Mali-G52 2EE**, dos pantallas 640×480.
- **BananaOS:** Buildroot aarch64 + glibc; Mesa 25.0.7 **Panfrost** con **OpenGL ES 3.1 / GL 3.1** y **sin Vulkan del sistema** (`-Dvulkan-drivers=`); SDL2 2.32.10 del sistema con **KMSDRM + OpenGL ES** (Buildroot lo compila con `--disable-video-vulkan`); sin compositor.
- **Verificado en la RG DS (spike):**
  - SDL2 KMSDRM entrega **OpenGL ES 3.1 (Mesa 25.0.7 Panfrost)** aun pidiendo GL 3.3 core; `sms_gx` GL falla porque emite GLSL `#version 330 core` (`GLSL 3.30 is not supported`).
  - SDL2 KMSDRM no crea superficies Vulkan (`No dynamic Vulkan support in current SDL video driver`); el runtime **EasyPSP 0.0.5** (`/data/banana/easypsp/runtime/0.0.5`) provee `mali_kbase.ko`, `libMaliVulkan.so.1`, `libvulkan.so.1` y `mali.json` → **Mali-G52 Vulkan 1.3.303**. Se usa con `rmmod panfrost; insmod mali_kbase.ko`, `LD_LIBRARY_PATH=$EB_LIB`, `VK_ICD_FILENAMES/VK_DRIVER_FILES=$EB_LIB/mali.json`, y se restaura panfrost al salir.
  - El panel superior es **connector 76 / CRTC 72** (DSI-2), 640×480, formatos DRM `AB24`/`AR24`, pitch 2560. `VK_KHR_display` enumera **0 displays**; `vkGetMemoryFdKHR` (export Vulkan→dma-buf) hace segfault en `libmali`. La ruta estable es **dumb buffer DRM → `drmPrimeHandleToFD` → import en Vulkan (`VkImportMemoryFdInfoKHR`, modifier LINEAR) → `drmModeAddFB2WithModifiers` → page flip**.
  - El clang con target Darwin `arm64-apple-macos11.0-elf` emite `xpaci x30` (ARMv8.3 PAC) para `__builtin_return_address(0)`, que el Cortex-A55 no soporta (SIGILL en `GSgetFrameStepF`); se reemplazó por la lectura del frame record (`__builtin_frame_address(0)`), sin instrucciones PAC.
  - El driver Mali reporta **`shaderClipDistance=0`**; los pipelines con VS que usan `gl_ClipDistance` hacen segfault en `libmali` durante `vkCreateGraphicsPipelines` (offset `+0x1ca3cd0`). Fallback implementado en `gx_shader.cpp`: cuando el backend Vulkan no soporta clip distance, el VS pasa `v_clip` (vec2) como varying y el FS hace `discard` si `v_clip.x < 0` o `v_clip.y < 0` (el GS de líneas lo propaga); en drivers compatibles se mantiene `gl_ClipDistance`. Con este fallback el juego presentó frames por DRM y terminó limpio (`COLO_EXIT_AT=300`, `rc=0`, `exit at retrace 300`).
  - **Link arm64 / fixups:** `tools/link.py` no incluía los símbolos indefinidos weak (`w`) en `hu`, así que `__start_colo_fixups`/`__stop_colo_fixups` no se exportaban a `game_exports.s`; el host los enlazaba como null y `colo_apply_fixups` aplicaba `fixups: 0`. Las tablas estáticas de punteros del juego (`ntscModes`, etc.) quedaban en cero: `fn_800D37D4` devolvía 0, `GSgfxVideoVsyncRate` quedaba en 0, y el primer `fadeDaemon` hacía `0/0 = NaN` (`fade.elapsed=nan`), congelando `fadeCheck(1)` en una pantalla negra. Corregido en `tools/link.py` tratando `w` como indefinido; ahora `game_exports.s` exporta ambos símbolos, `colo_apply_fixups` aplica **44 fixups**, `vsync=60`, el fade completa y el boot sigue (`movie/tpc.thp`, `gs_logo.thp`, título, campo y batalla).
  - **Validación funcional (2026-12-22/23):** con `COLO_FPS=30`, 1×, 4:3 y la ruta Vulkan DRM/KMS, el juego alcanza título (`PRESS START`), campo (`PYRITE TOWN`, floor 15 con `COLO_TEST_STORY=1300:1027`) y batalla (`PYRITE COLOSSEUM`, floor 35, `SNAGEM HEAD LEINE` / `ZIGZAGOON`, con `COLO_TEST_BATTLE=2800:1`), renderiza correctamente (capturas XFB/ventana verificadas) y sale limpio (`rc=0`) sin crashes. El input scripted (`START|A` cada 30 reads) recorrió título → nueva partida → `OUTSKIRT STAND` (floor 1), y los auto-saves se escribieron en `/data/home/.local/share/colo-port/card-a/auto/`.
  - **Audio resuelto:** el crash de `soundInit` era una escritura nula dentro de `SDL_GetDefaultAudioInfo(NULL, &own, 0)` en la `libSDL2` 2.32.10 de BananaOS (escribe en `*name` sin chequear NULL, aunque la doc lo permite; `str x0,[x23]` con `x23=0`). En `host/audio.c` se pasa un `char *default_name` real y se libera; con audio habilitado el boot y el juego corren sin crash (`audio: output at 48000 Hz, converted from 32000 Hz`), y ya no se usa `COLO_AUDIO=0`.
  - **Rendimiento resuelto:** el gate se cumplió optimizando el present DRM y el build: page flip encolado (espera del flip pendiente al inicio del present siguiente), present en pipeline de un frame (se presenta la imagen anterior tras esperar su serial de GPU, ocultando `waitSerial`), `sms_gx`/host con `-O3 -mcpu=cortex-a55`, GPU a 800 MHz y gobernador CPU `performance` (restaurados al salir). FPS medidos con perfil objetivo y audio: boot/título 44–60.7, campo 30.1–30.2, batalla 30.3; gate de 30 fps sostenidos **cumplido** en campo y batalla.
  - **Paquete PortMaster:** `port/portmaster/` contiene `Colosseum.sh` (control.txt/mod_BananaOS/get_controls, EasyPSP Mali, perfil 30/1×/4:3, audio, `pm_finish`), `port.json`, `gameinfo.xml`, `README.md`, screenshot real 640×480, `licenses/` y `build_zip.sh`. `colosseum.zip` se instaló en el device preservando el ISO, se lanzó desde el shelf de Ports, llegó al título con audio, salió `rc=0` y restauró panfrost.
  - El lanzamiento desde BananaUI se dispara con `/run/banana/launch` (con un input para despertar la UI); `run-port` coordina el DRM master con BananaUI.
- **PortMaster en BananaOS:** se instala desde la App Store; `run-port` ejecuta los `.sh` de `roms/ports` con la pantalla superior (`DSI-2`), `HOME=/data/home`, `PYSDL2_DLL_PATH=/usr/lib`, y aporta `mod_BananaOS.txt` con el mapeo del mando.
- **Repositorio:** `aspec/changes/port-pokemon-colosseum-rgds` es el change definitivo; `port/` contiene el árbol OrreDROID adaptado con el parche Linux arm64 y el soporte DRM/KMS Vulkan del spike; `PRODUCT.md` y `.ancletorc` definen comandos y reglas del proyecto.

### Proyectos investigados

| Proyecto | Estado | Veredicto |
|---|---|---|
| [dougchansan/pkmn-colosseum](https://github.com/dougchansan/pkmn-colosseum) | Decompilación 100% matching (MIT; el repo se describe como decomp hecha con IA) | Base real del port nativo |
| [chasem-dev/orre-launcher](https://github.com/chasem-dev/orre-launcher) + [ThConMan/OrreDROID](https://github.com/ThConMan/OrreDROID) | Port nativo desde la decomp (`host/`, `ext/sms_gx`); corre en Android arm64 y macOS arm64; **PR #681 abierto añade Linux arm64** (ELF, `COLO_BASE`, `befix --arm64`) | Mejor candidato |
| [snatcherLeo/OrrePort](https://github.com/snatcherLeo/OrrePort) | Port nativo con Aurora (Vulkan/D3D12), solo Windows | Menos útil |
| [jelle-05/pkmn-colosseum-3ds](https://github.com/jelle-05/pkmn-colosseum-3ds) | Port 3DS temprano (ARM11, big-endian) | Referencia, no camino |
| [dougchansan/pkmn-colosseum-recomp](https://github.com/dougchansan/pkmn-colosseum-recomp) | Recompilación estática (DolRecomp + ModernGekko), verificada en Pi 4 aarch64 con Vulkan V3D: ~12.8 fps base y ~22.8 fps con PGO + dual-core a 1080p | Descartada: requiere Vulkan, rinde por debajo de 30 fps y PortMaster no acepta recompilaciones precompiladas ni decompilaciones generadas por IA |
| [whovian64/pocket-native](https://github.com/whovian64/pocket-native) | Juegos 3DS recompilados; corre en RG DS con BananaOS y trae **PanVK** (`libvulkan_panfrost.so`, ~20 MB) | Precedente útil, no reutilizable directamente |

### El punto crítico: render en BananaOS

El port nativo usa `sms_gx`, que hoy es **OpenGL 3.3 core (GLSL 330)**, con backend opcional **Vulkan** y Metal. En la RG DS, SDL2 KMSDRM entrega **OpenGL ES 3.1** (no GL 3.3) y `sms_gx` GL falla por GLSL 330; además SDL2 KMSDRM no expone superficies Vulkan. La ruta aceptada (2026-12-22) es **usar el runtime Mali/EasyPSP para Vulkan y añadir a `sms_gx` una swapchain DRM/KMS propia** (dumb buffers DRM → dma-buf → import en Vulkan → `drmModeAddFB2WithModifiers` + page flip), con una ventana SDL `offscreen` sólo para input/eventos. El backend Vulkan compila los shaders GLSL 330 a SPIR-V, por lo que no hace falta portar el renderer a GLSL ES 310. El backend GLES 3.1 queda como alternativa no implementada (fallback si no hay EasyPSP o si el gate de rendimiento lo exige).

## Proposed change

Port nativo aarch64 Linux de Pokémon Colosseum pensado para la RG DS con BananaOS, empaquetado en **formato PortMaster** para instalación local/auto-distribuida:

```
BananaOS (RK3568, aarch64, glibc)
└─ Ports shelf → run-port (SDL_KMSDRM_FIRST=DSI-2, HOME=/data/home)
   └─ Colosseum.sh (PortMaster header + gptokeyb2 + pm_finish; conmuta panfrost→EasyPSP mali_kbase y restaura)
      └─ colosseum.aarch64 (host + código decompilado AOT, arm64)
         ├─ EasyPSP Mali Vulkan (mali.json) + swapchain DRM/KMS propia (dumb buffers dma-buf import, page flip)
         ├─ SDL2 sistema en modo offscreen (eventos y gamecontroller; sin superficie Vulkan)
         ├─ ALSA sistema
         ├─ gptokeyb2 / SDL pad → PAD
         └─ lee gamedata/GC6E01.iso (ISO del jugador; sin datos en el paquete)
```

- **Base:** OrreDROID (fuente completa del port nativo) adaptando el PR #681 de Linux arm64; podar Android/iOS/launcher y dejar el port + renderer.
- **Renderer:** backend Vulkan de `sms_gx` con presentación DRM/KMS propia: master DRM antes de inicializar Vulkan, connector/CRTC DSI-2, imágenes desde dumb buffers DRM importadas como dma-buf (modifier LINEAR), `drmModeAddFB2WithModifiers`, SetCrtc inicial y page flip con espera de evento, restauración de CRTC y ventana SDL `offscreen` para input/eventos. El runtime Mali/EasyPSP se carga desde `/data/banana/easypsp/runtime/<versión>/lib` (no se empaqueta en el port).
- **Configuración objetivo:** 30 fps (rate original), `SMS_GX_SCALE=1`, 4:3, 640×480 en la pantalla superior, sin HD text/models/texturas/FXAA/MSAA/aniso.
- **Datos del juego:** nunca se versionan ni se empaquetan; el jugador aporta su ISO GC6E01 en `gamedata/GC6E01.iso`, que se lee directamente (la extracción única se descartó tras validar el rendimiento y evitar duplicar 1.4 GB). Guardados en `$XDG_DATA_HOME/colo-port` (bajo `/data/home`).
- **Fases propuestas:** definición de alcance → spike de build arm64/rendimiento en dispositivo → renderer Vulkan DRM/KMS → empaquetado PortMaster → validación, tuning y documentación. El detalle está en `tasks.md`.
- **Estado (2026-12-22/23):** las decisiones están aceptadas (`## Decisiones`, `Estado: aceptado`); la ruta de render es Vulkan DRM/KMS. Implementación y validación completas: boot/render/audio/input/guardado automático/carga y paquete PortMaster validados en la RG DS; el gate de 30 fps sostenidos se cumple en campo (30.1–30.2) y batalla (30.3). La documentación de build/validación está en `port/docs/BANANAOS-RGDS.md` y el paquete en `port/portmaster/`. `specs/` no se crea: el comportamiento funcional es el del juego original y el contrato del dispositivo/paquete queda documentado en `proposal.md`, `tasks.md` y `docs/BANANAOS-RGDS.md`. El cierre administrativo `/cleto-archive` queda pendiente (tarea opcional 1.3 sin marcar, ausencia de cita `spec:` y CLI `ancleto` no ejecutable en Node 18 del WSL); el change no se movió.

## Scope

**In:**
- Registrar la investigación y las decisiones para definir el change definitivo.
- Implementar el spike Linux arm64 + Vulkan DRM/KMS sobre EasyPSP Mali y medir rendimiento en la RG DS.
- Planificar el empaquetado PortMaster y la secuencia de implementación.
- Fijar restricciones del dispositivo, de BananaOS y de PortMaster.

**Out:**
- Publicar en el repositorio oficial de PortMaster (restricciones de política para decomps Nintendo / decomp con IA); solo formato PortMaster auto-distribuido.
- Distribuir ROM/ISO, assets, texturas o datos del juego.
- Soportar RG DS Plus u otras CFWs/dispositivos como objetivo primario.
- GLES 3.1 como backend primario y ruta Vulkan + PanVK empaquetado (evaluables como fallback si EasyPSP Mali no está disponible o no cumple el gate 0.3).
- Android stock como objetivo primario (solo fallback opcional, tarea 1.3).

## Risks

- **Rendimiento en RK3568 (mitigado, gate cumplido):** el spike inicial daba título ~20 fps, campo ~14.6–26.4 y batalla ~18–20; el page flip diferido, el present en pipeline, `-O3 -mcpu=cortex-a55` en `sms_gx`/host y GPU 800 MHz/CPU performance subieron los FPS sostenidos a campo 30.1–30.2 y batalla 30.3. Queda como margen pequeño (~1–3 ms/frame en campo): futuras escenas más pesadas pueden requerir más tuning o evaluación de fallback en Android stock (tarea 1.3 opcional).
- **Audio (resuelto):** el SIGSEGV de `soundInit` era `SDL_GetDefaultAudioInfo` con `name=NULL` en la SDL 2.32.10 del device; corregido en `host/audio.c`. El launcher usa audio habilitado (`48000 Hz` convertido desde `32000 Hz`) y ya no depende de `COLO_AUDIO=0`.
- **Dependencia del runtime EasyPSP Mali:** el device lo tiene en `/data/banana/easypsp/runtime/0.0.5`; el launcher lo valida al arrancar, lo documenta como requisito y falla con log claro si falta (no se empaqueta en el zip). No hay fallback GLES implementado.
- **Swapchain DRM/KMS propia y convivencia con BananaUI:** validada lanzando desde el shelf vía `run-port`/`/run/banana/launch`: el page flip encolado/pipeline funciona, el CRTC se restaura al salir y el launcher restaura panfrost, gobernadores y max_freq.
- **Particularidades del driver Mali Vulkan:** `VK_KHR_display` enumera 0 displays, `vkGetMemoryFdKHR` (export) crashea en `libmali` (se usa import desde dumb buffer), `shaderClipDistance=0` y los shaders con `gl_ClipDistance` crashean el compilador (resuelto con `v_clip` + `discard`). La compilación en background con caché limpia (1099 programas, `rc=0`) quedó revalidada con el build final.
- **Instrucciones ARMv8.3 en Cortex-A55:** el target Darwin de clang emite `xpaci` para `__builtin_return_address`; se evitó en el patch FPS leyendo el frame record y se verificó el `game.elf` sin instrucciones PAC.
- **Soporte Linux arm64 no mergeado upstream (PR #681 draft):** adaptado en `port/` y verificado el build/link aarch64 en el device.
- **Particularidades de BananaOS (sin compositor, SDL KMSDRM 640×480, pantalla superior, glibc):** validado en la RG DS con SDL offscreen para eventos/input y swapchain DRM propia; `control.txt`/`mod_BananaOS.txt`/`get_controls` proveen el mapping del pad.
- **Política de PortMaster:** no es aceptable en el repo oficial; se distribuye como `colosseum.zip` PortMaster-format personal en `port/portmaster/`, con licencias y créditos por componente, sin symlinks, sin datos del juego y sin SDL/drivers.
- **Manejo de ISO y revisión:** hash verificado; mantener `ROM/` fuera de git; se lee `gamedata/GC6E01.iso` directo (sin extracción) tras validar 30 fps sostenidos y evitar 1.4 GB extra.
- **Licencias/legal:** el código decompilado es MIT (con aviso de textos originales del juego); no se incluyen datos del juego; `licenses/` incluye MIT y el resumen de componentes (mGBA MPL2, Inter OFL, dolphin_sdk CC0, port_headers MIT, etc.) sin redistribuir SDL ni Mali/EasyPSP.

## Decisiones

- **memory_key:** colosseum-port-base
  **Elección:** Port nativo arm64 basado en la decompilación `pkmn-colosseum` (OrreDROID/OrreLauncher + PR #681 Linux arm64).
  **Descartado:** Recompilación estática DolRecomp + ModernGekko y emulador de GameCube.
  **Justificación:** La decomp es 100% matching; el port existe y corre en ARM64 (Android/macOS, PR de Linux arm64); la recomp no alcanza 30 fps en ARM, exige Vulkan y PortMaster no acepta recompilaciones precompiladas.
  **Refs:** https://github.com/dougchansan/pkmn-colosseum ; https://github.com/ThConMan/OrreDROID ; https://github.com/chasem-dev/orre-launcher/pull/681
  **Estado:** aceptado

- **memory_key:** colosseum-renderer-gles
  **Elección:** Backend OpenGL ES 3.1 en `sms_gx` usando SDL2 KMSDRM + Mesa Panfrost del sistema.
  **Descartado:** Ruta Vulkan (PanVK empaquetado + superficie KMS/DRM propia).
  **Justificación:** BananaOS expone GLES 3.1 con Panfrost y su SDL2 viene con KMSDRM + OpenGL ES, pero sin Vulkan (`-Dvulkan-drivers=`) y con `--disable-video-vulkan`; GLES evita empaquetar drivers/SDL y encaja con PortMaster.
  **Refs:** https://docs.mesa3d.org/drivers/panfrost.html ; https://github.com/Banalinux/BananaLinux ; https://github.com/buildroot/buildroot/blob/master/package/sdl2/sdl2.mk
  **Estado:** reemplazado (2026-12-22) por `colosseum-renderer-vulkan-drm`

- **memory_key:** colosseum-renderer-vulkan-drm
  **Elección:** Backend Vulkan de `sms_gx` presentando con una swapchain DRM/KMS propia sobre EasyPSP Mali: master DRM antes de inicializar Vulkan, imágenes desde dumb buffers DRM importadas como dma-buf (`VkImportMemoryFdInfoKHR`, modifier LINEAR), `drmModeAddFB2WithModifiers`, SetCrtc inicial + page flip, ventana SDL `offscreen` para input/eventos.
  **Descartado:** Backend GLES 3.1 en `sms_gx` (requiere portar shaders a GLSL ES 310 y features); `VK_KHR_display` (Mali enumera 0 displays en la RG DS); export vía `vkGetMemoryFdKHR` (crashea en `libmali`); PanVK empaquetado.
  **Justificación:** En el dispositivo SDL2 KMSDRM sólo entrega GLES 3.1 (GLSL 330 falla) y no soporta superficies Vulkan; el runtime EasyPSP 0.0.5 ya provee Mali Vulkan 1.3.303. El backend Vulkan existente compila GLSL 330 a SPIR-V y reutiliza el renderer; importar dumb buffers DRM evita el crash de export de `libmali`. Se validó la swapchain DRM (3 FBs, pitch 2560), Mali Vulkan, page flip encolado y present en pipeline de un frame, el fallback de clipping (varying + discard) y el juego completo en título, campo y batalla a 30 fps sostenidos con audio.
  **Refs:** `/data/banana/easypsp/runtime/0.0.5` ; `port/ext/sms_gx/src/vk/glvk_device.cpp` ; `port/ext/sms_gx/src/gx_platform.cpp` ; `port/patches/series/272-fps-120.patch` ; `port/docs/BANANAOS-RGDS.md`
  **Estado:** aceptado (2026-12-22, cerrado 2026-12-23)

- **memory_key:** colosseum-distribution-portmaster-personal
  **Elección:** Empaquetar en formato PortMaster para instalación propia/auto-distribuida, sin PR al repo oficial.
  **Descartado:** Enviar el port a PortMaster-New o PortMaster-MV como contribución oficial.
  **Justificación:** Las decomps de Nintendo van a multiverse y las reglas de PortMaster rechazan decomps/recomps generadas por IA o no vetadas; el repo de la decomp se describe como AI decompilation.
  **Refs:** https://github.com/PortsMaster/PortMaster-New/blob/main/CONTRIBUTING.md ; https://github.com/PortsMaster-MV/PortMaster-MV-New/blob/main/AGENTS.md ; https://github.com/dougchansan/pkmn-colosseum
  **Estado:** aceptado

- **memory_key:** colosseum-target-profile
  **Elección:** RG DS no-Plus (3 GB) + BananaOS; 30 fps, `SMS_GX_SCALE=1`, 4:3, 640×480 en pantalla superior, sin HD/models/texturas/FXAA/MSAA.
  **Descartado:** 60 fps/4× como en el port de PC, uso de la segunda pantalla y soporte primario de otras CFWs.
  **Justificación:** El hardware es Cortex-A55 + Mali-G52; el perfil del port de PC es demasiado pesado y el rendimiento es el principal riesgo.
  **Refs:** https://www.notebookcheck.net/Anbernic-RG-DS-Global-pricing-and-complete-specs-emerge-before-official-release.1150554.0.html ; https://github.com/Banalinux/BananaLinux
  **Estado:** aceptado

- **memory_key:** colosseum-perf-spike-gate
  **Elección:** Hacer un spike de build Linux arm64 + rendimiento en dispositivo antes de la implementación completa; usar su resultado como compuerta de decisión: exigir 30 fps sostenidos en campo y batalla a 1x y 4:3, y si no se alcanza, pausar y decidir optimizaciones o fallback (incluido el APK OrreDROID en Android stock).
  **Descartado:** Implementar el backend y el empaquetado completos antes de medir fps.
  **Justificación:** La incógnita principal es si el port nativo sostiene 30 fps en RK3568; conviene medirlo con el mínimo trabajo posible y definir fallback si falla.
  **Refs:** https://github.com/chasem-dev/orre-launcher/pull/681 ; https://github.com/dougchansan/pkmn-colosseum-recomp/blob/master/docs/pi4-performance-2026-08-20.md
  **Estado:** aceptado (gate cumplido 2026-12-23: campo 30.1–30.2, batalla 30.3; ver `colosseum-perf-gate-result`)

- **memory_key:** colosseum-perf-gate-result
  **Elección:** Optimizar el port/renderer Vulkan DRM (sin recurrir al fallback Android): page flip encolado, present en pipeline de un frame, `sms_gx`/host con `-O3 -mcpu=cortex-a55`, GPU a 800 MHz y gobernador CPU `performance` restaurados al salir.
  **Descartado:** Evaluar/emigrar al fallback OrreDROID/Android stock para el objetivo principal; dejar el gate por debajo de 30 fps.
  **Justificación:** El spike inicial medía título ~20, campo ~14.6–26.4 y batalla ~18–20 fps; con las optimizaciones el perfil objetivo (30 fps, 1x, 4:3, audio habilitado) sostiene campo 30.1–30.2 fps y batalla 30.3 fps (boot/título 44–60.7), con salida limpia y render correcto. El fallback Android queda solo como tarea opcional 1.3.
  **Refs:** `tasks.md` (1.2, 2.7, 4.2) ; `port/docs/BANANAOS-RGDS.md` ; `port/ext/sms_gx/src/vk/glvk_device.cpp`
  **Estado:** aceptado (2026-12-23)

- **memory_key:** colosseum-audio-sdl-null-name
  **Elección:** Mantener el audio habilitado; corregir en `host/audio.c` el crash de `SDL_GetDefaultAudioInfo` pasando un `char *name` real y liberándolo con `SDL_free`.
  **Descartado:** Dejar `COLO_AUDIO=0` como workaround permanente; parchear la `libSDL2` del sistema.
  **Justificación:** La SDL 2.32.10 de BananaOS escribe en `*name` sin comprobar NULL (aunque la documentación permite NULL), causando SIGSEGV en `soundInit` (`libSDL2+0xcc260`, `str x0,[x23]`, `x23=0`). Con el fix el audio sale a 48000 Hz convirtiendo los bloques de 32 kHz del juego, sin crash.
  **Refs:** `port/host/audio.c` ; `tasks.md` (1.4)
  **Estado:** aceptado (2026-12-23)

- **memory_key:** colosseum-game-data-boundary
  **Elección:** El jugador aporta su ISO GC6E01 rev 0 (SHA-256 verificado) en `colosseum/gamedata/GC6E01.iso` y el port la lee directamente; nunca se versionan ni distribuyen datos del juego. Guardados en `$XDG_DATA_HOME/colo-port`.
  **Descartado:** Incluir la ROM/ISO o assets extraídos en el repositorio o en el paquete del port; extraer la ISO una vez a datos del dispositivo (duplicaría 1.4 GB y no fue necesaria).
  **Justificación:** La lectura directa de la ISO fue validada en la RG DS con 30 fps sostenidos en campo/batalla; evita redistribución de datos comerciales y respeta la regla de PortMaster de que el jugador aporta sus propios datos.
  **Refs:** `ROM/Pokemon Colosseum (USA).iso` ; https://github.com/PortsMaster/PortMaster-New/blob/main/CONTRIBUTING.md ; `port/docs/BANANAOS-RGDS.md`
  **Estado:** aceptado (revisado 2026-12-23)

- **memory_key:** colosseum-portmaster-package
  **Elección:** Paquete PortMaster-format en `port/portmaster/` (`Colosseum.sh` + `colosseum/` con `port.json`, `gameinfo.xml`, `README.md`, screenshot real 640×480, `licenses/`), generado con `build_zip.sh` como `colosseum.zip`; el launcher usa `control.txt`/`mod_BananaOS.txt`/`get_controls` para el mapping del `retrogame_joypad` y el pad se lee nativo por SDL_GameController (sin gptokeyb), cerrando con `pm_finish`.
  **Descartado:** Enviar el port al repositorio oficial de PortMaster; empaquetar SDL2, drivers Mali/EasyPSP o datos del juego; usar gptokeyb para un juego con soporte nativo de gamepad.
  **Justificación:** Cumple el formato PortMaster y las restricciones de distribución (sin symlinks, sin datos del juego, sin drivers empaquetados). Se instaló el zip en el device preservando el ISO y se validó el lanzamiento desde el shelf, audio, título, salida `rc=0`, restauración de panfrost y retorno al menú.
  **Refs:** `port/portmaster/` ; `port/docs/BANANAOS-RGDS.md` ; `tasks.md` (3.1–3.3, 4.1)
  **Estado:** aceptado (2026-12-23)
