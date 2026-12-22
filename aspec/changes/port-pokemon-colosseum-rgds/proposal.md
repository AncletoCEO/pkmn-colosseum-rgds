# Proposal: Port nativo de Pokémon Colosseum para Anbernic RG DS (BananaOS + PortMaster)

## Problem

El objetivo es ejecutar **Pokémon Colosseum (USA, GC6E01)** de forma nativa en una **Anbernic RG DS no-Plus (3 GB de RAM)** con **BananaOS** y lanzarlo desde el ecosistema de **PortMaster**. El emulador de GameCube no es viable en este hardware, y el repositorio todavía está vacío: solo existe `ROM/Pokemon Colosseum (USA).iso` (sin trackear).

### Estado verificado

- **ROM:** `1,459,978,240` bytes, cabecera `GC6E01`, SHA-256 `78c4074429fa598b97bfac296bf8e0f7e93f5cb6d8679f8d2653ca902820f6c5` (dump USA GC6E01 rev 0 esperado por los proyectos de Colosseum).
- **Dispositivo:** RG DS no-Plus, 3 GB RAM, Rockchip **RK3568** (4× Cortex-A55 @2.0 GHz), GPU **Mali-G52 2EE**, dos pantallas 640×480.
- **BananaOS:** Buildroot aarch64 + glibc; Mesa 25.0.7 **Panfrost** con **OpenGL ES 3.1 / GL 3.1** y **sin Vulkan** (`-Dvulkan-drivers=`); SDL2 2.32.10 del sistema con **KMSDRM + OpenGL ES** (Buildroot lo compila con `--disable-video-vulkan`); sin compositor.
- **PortMaster en BananaOS:** se instala desde la App Store; `run-port` ejecuta los `.sh` de `roms/ports` con la pantalla superior (`DSI-2`), `HOME=/data/home`, `PYSDL2_DLL_PATH=/usr/lib`, y aporta `mod_BananaOS.txt` con el mapeo del mando.
- **Repositorio:** `aspec/` no tiene changes previos ni specs; no hay `PRODUCT.md`, `.ancletorc` ni `package.json`.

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

El port nativo usa `sms_gx`, que hoy es **OpenGL 3.3 core (GLSL 330)**, con backend opcional **Vulkan** y Metal. En BananaOS no hay Vulkan (ni en Mesa ni en SDL2), así que la ruta natural es **OpenGL ES 3.1 sobre Panfrost + SDL2 KMSDRM del sistema**. Requiere adaptar el renderer (contexto/loader GLES, shaders GLSL ES 310 y fallbacks para features ausentes), pero evita empaquetar drivers o SDL.

## Proposed change

Port nativo aarch64 Linux de Pokémon Colosseum pensado para la RG DS con BananaOS, empaquetado en **formato PortMaster** para instalación local/auto-distribuida:

```
BananaOS (RK3568, aarch64, glibc)
└─ Ports shelf → run-port (SDL_KMSDRM_FIRST=DSI-2, HOME=/data/home)
   └─ Colosseum.sh (PortMaster header + gptokeyb2 + pm_finish)
      └─ colosseum.aarch64 (host + código decompilado AOT, arm64)
         ├─ SDL2 sistema (KMSDRM + OpenGL ES) → EGL/Panfrost (GLES 3.1)
         ├─ ALSA sistema
         ├─ gptokeyb2 / SDL pad → PAD
         └─ lee gamedata/GC6E01.iso (ISO del jugador; sin datos en el paquete)
```

- **Base:** OrreDROID (fuente completa del port nativo) adaptando el PR #681 de Linux arm64; podar Android/iOS/launcher y dejar el port + renderer.
- **Renderer:** añadir backend GLES 3.1 a `sms_gx` (pedir contexto ES en SDL, cargar entry points GLES, emitir GLSL ES 310, fallbacks para geometry shaders —ya existe patrón en `glvk`/`glmtl`—, `gl_ClipDistance`, `glDrawElementsBaseVertex`, `ARB_shader_image_load_store` —ya hay fallback early-Z—, caché de programas y targets float).
- **Configuración objetivo:** 30 fps (rate original), `SMS_GX_SCALE=1`, 4:3, 640×480 en la pantalla superior, sin HD text/models/texturas/FXAA/MSAA/aniso.
- **Datos del juego:** nunca se versionan ni se empaquetan; el jugador aporta su ISO GC6E01 en `gamedata/`. Guardados en `$XDG_DATA_HOME/colo-port` (bajo `/data/home`).
- **Fases propuestas:** definición de alcance → spike de build arm64/rendimiento en dispositivo → backend GLES → empaquetado PortMaster → validación, tuning y documentación. El detalle está en `tasks.md`.
- **Esta iteración es de definición:** no se implementa código todavía, no se crean `specs/` hasta acordar el alcance definitivo y todas las decisiones quedan con `Estado: propuesto`. El change definitivo (o el apply) refina alcance y, si corresponde, agrega delta specs.

## Scope

**In:**
- Registrar la investigación y las decisiones propuestas para definir el change definitivo.
- Planificar los spikes y la secuencia de implementación (arm64 Linux, GLES 3.1, empaquetado PortMaster).
- Fijar restricciones del dispositivo, de BananaOS y de PortMaster.

**Out:**
- Implementar código en esta iteración (el usuario pidió no implementar nada).
- Publicar en el repositorio oficial de PortMaster (restricciones de política para decomps Nintendo / decomp con IA); solo formato PortMaster auto-distribuido.
- Distribuir ROM/ISO, assets, texturas o datos del juego.
- Soportar RG DS Plus u otras CFWs/dispositivos como objetivo primario.
- Ruta Vulkan + PanVK o Android (solo se contemplan como optimización/fallback opcional).

## Risks

- **Rendimiento insuficiente en RK3568 (< 30 fps):** spike de rendimiento en dispositivo antes de comprometer el resto; ajustar 30 fps/1x/4:3 y evaluar optimizaciones de compilación; fallback opcional a OrreDROID en Android stock si el driver expone Vulkan compatible.
- **Complejidad del backend GLES 3.1:** auditar primero las brechas GL/GLSL contra lo que expone Panfrost; validar incrementalmente renderer/selftests en dispositivo; dejar Vulkan+PanVK como ruta posterior.
- **Soporte Linux arm64 no mergeado upstream (PR #681 draft):** incorporar/adaptar el parche en el repo y verificar build/link aarch64 antes de integrar el renderer.
- **Particularidades de BananaOS (sin compositor, SDL KMSDRM 640×480, SDL sin Vulkan, pantalla superior, glibc):** usar SDL2/GLES/ALSA del sistema y probar en el dispositivo; el script de PortMaster fija panel y variables.
- **Política de PortMaster:** no es aceptable en el repo oficial; distribuir como zip PortMaster-format personal, con licencias y créditos por componente.
- **Manejo de ISO y revisión:** hash verificado; mantener `ROM/` fuera de git; definir si se lee directo o se extrae una vez.
- **Licencias/legal:** el código decompilado es MIT (con aviso de textos originales del juego); no incluir datos del juego; incluir licencias de componentes (Inter, mGBA, etc.) si se empaquetan.

## Decisiones

- **memory_key:** colosseum-port-base
  **Elección:** Port nativo arm64 basado en la decompilación `pkmn-colosseum` (OrreDROID/OrreLauncher + PR #681 Linux arm64).
  **Descartado:** Recompilación estática DolRecomp + ModernGekko y emulador de GameCube.
  **Justificación:** La decomp es 100% matching; el port existe y corre en ARM64 (Android/macOS, PR de Linux arm64); la recomp no alcanza 30 fps en ARM, exige Vulkan y PortMaster no acepta recompilaciones precompiladas.
  **Refs:** https://github.com/dougchansan/pkmn-colosseum ; https://github.com/ThConMan/OrreDROID ; https://github.com/chasem-dev/orre-launcher/pull/681
  **Estado:** propuesto

- **memory_key:** colosseum-renderer-gles
  **Elección:** Backend OpenGL ES 3.1 en `sms_gx` usando SDL2 KMSDRM + Mesa Panfrost del sistema.
  **Descartado:** Ruta Vulkan (PanVK empaquetado + superficie KMS/DRM propia).
  **Justificación:** BananaOS expone GLES 3.1 con Panfrost y su SDL2 viene con KMSDRM + OpenGL ES, pero sin Vulkan (`-Dvulkan-drivers=`) y con `--disable-video-vulkan`; GLES evita empaquetar drivers/SDL y encaja con PortMaster.
  **Refs:** https://docs.mesa3d.org/drivers/panfrost.html ; https://github.com/Banalinux/BananaLinux ; https://github.com/buildroot/buildroot/blob/master/package/sdl2/sdl2.mk
  **Estado:** propuesto

- **memory_key:** colosseum-distribution-portmaster-personal
  **Elección:** Empaquetar en formato PortMaster para instalación propia/auto-distribuida, sin PR al repo oficial.
  **Descartado:** Enviar el port a PortMaster-New o PortMaster-MV como contribución oficial.
  **Justificación:** Las decomps de Nintendo van a multiverse y las reglas de PortMaster rechazan decomps/recomps generadas por IA o no vetadas; el repo de la decomp se describe como AI decompilation.
  **Refs:** https://github.com/PortsMaster/PortMaster-New/blob/main/CONTRIBUTING.md ; https://github.com/PortsMaster-MV/PortMaster-MV-New/blob/main/AGENTS.md ; https://github.com/dougchansan/pkmn-colosseum
  **Estado:** propuesto

- **memory_key:** colosseum-target-profile
  **Elección:** RG DS no-Plus (3 GB) + BananaOS; 30 fps, `SMS_GX_SCALE=1`, 4:3, 640×480 en pantalla superior, sin HD/models/texturas/FXAA/MSAA.
  **Descartado:** 60 fps/4× como en el port de PC, uso de la segunda pantalla y soporte primario de otras CFWs.
  **Justificación:** El hardware es Cortex-A55 + Mali-G52; el perfil del port de PC es demasiado pesado y el rendimiento es el principal riesgo.
  **Refs:** https://www.notebookcheck.net/Anbernic-RG-DS-Global-pricing-and-complete-specs-emerge-before-official-release.1150554.0.html ; https://github.com/Banalinux/BananaLinux
  **Estado:** propuesto

- **memory_key:** colosseum-perf-spike-gate
  **Elección:** Hacer un spike de build Linux arm64 + rendimiento en dispositivo antes de la implementación completa; usar su resultado como compuerta de decisión.
  **Descartado:** Implementar el backend y el empaquetado completos antes de medir fps.
  **Justificación:** La incógnita principal es si el port nativo sostiene 30 fps en RK3568; conviene medirlo con el mínimo trabajo posible y definir fallback si falla.
  **Refs:** https://github.com/chasem-dev/orre-launcher/pull/681 ; https://github.com/dougchansan/pkmn-colosseum-recomp/blob/main/docs/pi4-performance-2026-08-20.md
  **Estado:** propuesto

- **memory_key:** colosseum-game-data-boundary
  **Elección:** El port lee la ISO propia del jugador en `gamedata/` (GC6E01 rev 0, SHA-256 verificado); nunca se versionan ni distribuyen datos del juego.
  **Descartado:** Incluir la ROM/ISO o assets extraídos en el repositorio o en el paquete del port.
  **Justificación:** Evita redistribución de datos comerciales y respeta la regla de PortMaster de que el jugador aporta sus propios datos.
  **Refs:** `ROM/Pokemon Colosseum (USA).iso` ; https://github.com/PortsMaster/PortMaster-New/blob/main/CONTRIBUTING.md
  **Estado:** propuesto
