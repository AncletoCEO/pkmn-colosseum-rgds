---
node: units/lanzador-rgds
kind: dossier
read_when: preguntas sobre el launcher de la RG DS, el cambio de driver GPU, el perfil de rendimiento y el empaquetado PortMaster
covers: [launcher, driver GPU, perfil 30 fps, empaquetado PortMaster, aislamiento de saves y cachés]
sources: ["port/portmaster/**", "port/ext/sms_gx/**"]
sourcesSha: 61a03efb9a1f4387
generatedAt: '2026-12-23T15:57:34.296Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Lanzador RG DS y empaquetado PortMaster

## Propósito

Arrancar el binario nativo en BananaOS con el runtime Vulkan de Mali y una salida DRM/KMS propia,
fijar el perfil objetivo (30 fps, 1× interno, 4:3, 640×480) y devolver el sistema (driver y
gobernadores) a su estado original al salir. Cada juego tiene su paquete y su launcher para poder
instalarse en paralelo sin compartir saves ni cachés. (declarado: `README.md`,
`port/portmaster/*/README.md`)

## Recorrido relevante

1. El Ports shelf ejecuta `Colosseum.sh` (o `XD.sh`) desde `/data/roms/ports/`.
2. Se fijan `HOME=/data/home` y los `XDG_*`; `XD.sh` además exporta
   `XDG_CACHE_HOME=${XD_CACHE_HOME:-$HOME/.cache/xd-port}`. Toda la salida va al log
   `$HOME/colo-run.log` (`$HOME/xd-run.log` en XD). (observado)
3. Se busca la carpeta PortMaster y se cargan `control.txt` y `mod_${CFW_NAME}.txt` (BananaOS);
   `get_controls` arma el mapeo del pad (`SDL_GAMECONTROLLERCONFIG` y `COLO_CONTROLLER_DB`), se llama
   `pm_platform_helper` y, al salir, `pm_finish`. `gptokeyb` no se inicia. (observado)
4. Validaciones duras: si falta el binario `$GAMEDIR/colosseum.aarch64` / `xd.aarch64`, o la ISO
   `gamedata/GC6E01.iso` / `GXXE01.iso`, se sale con código 1 y mensaje. (observado)
5. Driver: se desmonta `panfrost` y se carga `mali_kbase.ko` del runtime EasyPSP
   (`/data/banana/easypsp/runtime/<ver>`, con la versión leída de `/data/banana/easypsp/current`);
   si falta el runtime se aborta (no se presenta pantalla negra). Con `MALI_ACTIVE=1` se exportan
   `LD_LIBRARY_PATH`, `VK_ICD_FILENAMES` y `VK_DRIVER_FILES` y se fijan `governor=performance`,
   `max_freq=800 MHz`, `power_policy=coarse_demand` y CPU `performance`. (observado)
6. Perfil exportado: `SMS_GX_BACKEND=vulkan`, `SMS_VK_DRM=1`, `COLO_FPS=30`, `SMS_GX_SCALE=1`,
   `COLO_WIDESCREEN=4:3`, `COLO_HD_MODELS=0`, `COLO_HD_TEXT=0`, `SMS_ANISO=0`,
   `SMS_TEXTURE_PACK_MB=0`, `COLO_FPS_LOG=1`, `COLO_DISC=$ISO`, `SDL_VIDEODRIVER=offscreen`,
   `SDL_KMSDRM_FIRST=${BANANA_TOP:-DSI-2}`. (observado)
7. `cd "$GAMEDIR"` y `exec` del binario con la ISO como argumento; se registra `rc`, se llama
   `pm_finish` y se sale con ese `rc`. El trap `restore_gpu` (EXIT/INT/TERM/HUP) restaura gobernadores,
   `max_freq`, descarga `mali_kbase` y recarga `panfrost`. (observado)
8. Presentación: el launcher no dibuja; `port/ext/sms_gx/src/vk/glvk_device.cpp` toma DRM master,
   conector 76 / CRTC 72 (DSI-2, 640×480), importa 3 dumb buffers como dma-buf lineal, registra FBs
   con `drmModeAddFB2WithModifiers` y hace page flip diferido con present en pipeline de 1 frame.
   (declarado: `port/docs/BANANAOS-RGDS.md`)

## Reglas, contratos y riesgos

- **Empaquetado** (`port/portmaster/build_zip.sh`): modos `all` (por defecto), `colosseum`, `xd` y la
  forma heredada `<bin> <out.zip>`. Copia el binario a `<juego>/<colosseum|xd>.aarch64`, fija
  permisos (755 directorios/script/binario, 644 archivos), **rechaza symlinks**, y comprime con
  `zipfile` de Python con fechas fijas `2026-01-01 00:00:00` (paquete reproducible). (observado)
- **Metadatos**: `port.json` versión 4 con `items` (`Colosseum.sh`+`colosseum/`, `XD.sh`+`xd/`),
  `attr.porter: ["ancleto"]`, `arch: ["aarch64"]`, `availability: "free"`, requisitos declarados
  (BananaOS con runtime EasyPSP + ISO propia). (observado)
- **Aislamiento**: Colosseum guarda en `$HOME/.local/share/colo-port`; XD en
  `$HOME/.local/share/colo-port/xd/card-a` y su `XDG_CACHE_HOME=$HOME/.cache/xd-port`. Los paquetes no
  incluyen datos de juego, SDL2 ni drivers. (declarado)
- **Riesgo de sistema**: el launcher modifica módulos del kernel y gobernadores; una terminación no
  capturable puede dejar `mali_kbase` cargado y el perfil `performance` activo. (inferido)
- **Dependencia dura**: sin el runtime EasyPSP no hay salida Vulkan y no existe fallback GLES 3.1;
  el segundo panel queda apagado. (declarado: `README.md`)
- **Inconsistencia de caché**: `README.md` documenta `$HOME/.cache/sms-port` para Colosseum, mientras
  `port/run.sh` (escritorio) usa `$HOME/.cache/colo-port/gx-programs.bin` y XD usa
  `$HOME/.cache/xd-port`. Ver `unknowns.md`. (conflictivo)
- **Distribución**: paquetes autodistribuidos en formato PortMaster; no se envían a los repos
  oficiales. (declarado)

## Paths clave

| Path | Rol |
| --- | --- |
| `port/portmaster/Colosseum.sh` | Launcher de Colosseum: driver, perfil y ejecución |
| `port/portmaster/XD.sh` | Launcher de XD: idéntico más `XDG_CACHE_HOME=$HOME/.cache/xd-port` y log propio |
| `port/portmaster/build_zip.sh` | Genera `port/build/colosseum.zip` y `port/build/xd.zip` |
| `port/portmaster/colosseum/port.json`, `port/portmaster/xd/port.json` | Metadatos del paquete (versión 4) |
| `port/portmaster/colosseum/gameinfo.xml`, `port/portmaster/xd/gameinfo.xml` | Metadatos de la Ports shelf |
| `port/portmaster/*/licenses/` | Licencia MIT del port y `THIRD-PARTY.md` |
| `port/portmaster/colosseum/README.md`, `port/portmaster/xd/README.md` | Requisitos, instalación, saves, rendimiento medido |
| `port/ext/sms_gx/src/vk/glvk_device.cpp` | Swapchain DRM/KMS y page flip |
| `port/ext/sms_gx/src/gx_shader.cpp` | Fallback `v_clip`+`discard` cuando `shaderClipDistance=0` |
| `port/host/audio.c` | Workaround de `SDL_GetDefaultAudioInfo` con `name` NULL (SDL 2.32.10) |
| `port/docs/BANANAOS-RGDS.md` | Registro de build/validación y layout en el dispositivo |
