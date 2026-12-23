---
node: integrations
kind: integrations
read_when: entender los sistemas externos, contratos observables y dependencias privadas del port
generatedAt: '2026-12-23T15:57:34.296Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Integraciones y dependencias externas

## Dispositivo (RG DS / BananaOS)

| Sistema | Contrato observable | Paths |
| --- | --- | --- |
| EasyPSP Mali Vulkan | Runtime en `/data/banana/easypsp/runtime/<ver>` (launcher lee `/data/banana/easypsp/current`) con `mali_kbase.ko`, `libMaliVulkan.so.1`, `libvulkan.so.1`, `mali.json`; se inyecta por `LD_LIBRARY_PATH`, `VK_ICD_FILENAMES` y `VK_DRIVER_FILES`. Ausente ⇒ el launcher registra el error y sale con código 1 (no pantalla negra). | `port/portmaster/Colosseum.sh`, `port/portmaster/XD.sh`, `port/docs/BANANAOS-RGDS.md` |
| Módulos de kernel / DVFS | `rmmod panfrost` → `insmod mali_kbase.ko`; `governor=performance`, `max_freq=800000000`, `power_policy=coarse_demand` en `/sys/class/devfreq/fde60000.gpu` y `scaling_governor=performance` en CPU policy0; todo se restaura al salir (trap `EXIT`). | `port/portmaster/Colosseum.sh`, `port/portmaster/XD.sh` |
| DRM/KMS | Swapchain propia en `sms_gx`: toma DRM master, conector 76 / CRTC 72 (DSI-2, 640×480), 3 dumb buffers importados como dma-buf lineal, `drmModeAddFB2WithModifiers`, page flip diferido y present en pipeline de 1 frame; `VK_KHR_display` no enumera displays y `vkGetMemoryFdKHR` crashea en `libmali`. SDL corre con `SDL_VIDEODRIVER=offscreen` solo para eventos/input. | `port/ext/sms_gx/src/vk/glvk_device.cpp`, `port/portmaster/Colosseum.sh` |
| Capability `shaderClipDistance=0` | Fallback `v_clip` + `discard` y `early_fragment_tests` desactivado en esos shaders para evitar el crash de `libmali` con `gl_ClipDistance` (`+0x1ca3cd0`). | `port/ext/sms_gx/src/gx_shader.cpp` |
| Audio ALSA/SDL2 2.32.10 | Bloques de 32 kHz del juego remuestreados a 48 kHz; workaround en `port/host/audio.c` para el `name` NULL de `SDL_GetDefaultAudioInfo`. Los paquetes no incluyen SDL2 ni drivers. | `port/host/audio.c`, `port/portmaster/Colosseum.sh` |
| Panel / pantalla | Salida 640×480 en el panel superior (`BANANA_TOP`, por defecto `DSI-2`); el segundo panel queda apagado, sin fallback GLES. | `port/portmaster/Colosseum.sh`, `README.md` |

## PortMaster (integración de launcher)

- El launcher busca `PortMaster` en `/opt/system/Tools/PortMaster/`, `/opt/tools/PortMaster/`,
  `$XDG_DATA_HOME/PortMaster/`, `$SELF/PortMaster`, `/data/roms/ports/PortMaster/`,
  `/roms/ports/PortMaster/`; carga `control.txt` y `mod_${CFW_NAME}.txt` (BananaOS), y usa
  `get_controls`, `sdl_controllerconfig`/`SDL_GAMECONTROLLERCONFIG_FILE` (`COLO_CONTROLLER_DB`),
  `pm_platform_helper` y `pm_finish`. `gptokeyb` no se usa: el pad `retrogame_joypad` se lee con
  SDL_GameController. (observado: `port/portmaster/Colosseum.sh`, `XD.sh`)
- Metadatos de paquete: `port.json` (versión 4, `items`, `attr.title`, `porter: ["ancleto"]`,
  `arch: ["aarch64"]`, `availability: free`, requisitos declarados) y `gameinfo.xml`; captura
  640×480 y licencias por paquete. (observado: `port/portmaster/colosseum/port.json`,
  `port/portmaster/xd/port.json`)

## Orre Launcher (dependencia privada, fuera del repositorio)

- **Enlace local**: el launcher escucha en `127.0.0.1` y pasa `COLO_LINK=port:token`; el juego
  conecta al arrancar y saluda con `hello link=1 token=... game=colosseum|xd caps=...`. Protocolo de
  líneas de texto `verbo key=value\n`, con `bytes=N` para datos. `COLO_LINK_FILE` permite relinkear a
  un launcher nuevo. Todo corre en el hilo del juego (`host/vi.c` → `colo_launcher_frame`).
  (declarado: `port/host/launcherlink.h`, `port/host/launcherlink.c`)
- **Sala de batallas online** (launcher): transporta las líneas entre juegos y espectadores; el
  número de versión de batalla viaja en el room (`colosseum-battle-N`, `xd-battle-N`,
  `cross-battle-N`, según `src/online.js` del launcher). Sin el launcher, el repo trae
  `port/tools/online_relay.py` como sustituto local. (declarado: `port/host/battleversion.h`)

## Red (batallas online dentro del port)

- Socket UDP no bloqueante, doble pila IPv6/IPv4 cuando el sistema lo permite
  (`port/host/mp_socket.cpp/.h`, `port/host/mp_net.cpp`); por defecto escucha solo en loopback porque
  el launcher reenvía los paquetes de los demás. (observado)
- Cada elección lleva el estado aleatorio (`CHECK`) y un digest de lo mostrado (`d=`:
  HP, estado, objetos, niveles de stats, condiciones, clima; `port/host/onlinedigest.c`); una
  divergencia termina la batalla como desincronizada. (declarado: `port/docs/DEVELOPMENT.md`)
- Cookies del host con SipHash-2-4 y clave secreta en memoria; no es un secreto versionado.
  (observado)

## Decompilaciones y upstream (dependencias de build)

| Origen | Uso | Pin / referencia |
| --- | --- | --- |
| `chasem-dev/pkmn-colosseum` | Fuente del juego Colosseum; el build la parchea con `port/patches/series/` y `pkmn-colosseum-port.patch` | base commit `c2684d5dfc059603c7cb4c0063a9c383b5de8111` (`port/patches/pkmn-colosseum-base.txt`, `README.md`) |
| `chasem-dev/Pokemon-XD-Decomp` | Fuente de XD; se configura con su `configure.py`, sin archivos de juego | `919b71308ac76bf788b5ad8b67c8f7830793eaf1` |
| `chasem-dev/sms-pc-port` (`ext/sms_gx`, `port_headers`) | Renderer GX/GD sobre Vulkan y headers | `port_headers` en `40f26ac7ce5addba299ce817f636d0eca677162c`; ver `README.md` |
| `chasem-dev/sms-english` (Dolphin SDK/THP) | Headers `dolphin_sdk` y decodificadores THP (`port/ext/sms_thp`) | `967436b8c623834d38a57d34923775f45eca8861` (CC0) |
| mGBA (`port/ext/mgba`, vía `port/ext/gba_link`) | Núcleo GBA para el enlace GBA (`port/host/gba.c`) | `port/tools/vendor_mgba.sh` |
| `tools/pbr2pkx` | Conversión de modelos/efectos de Pokémon Battle Revolution; incluye `downloads.json` | `port/tools/pbr2pkx/README.md` |
| `nothings/stb`, `mackron/dr_libs`, glslang, Vulkan-Headers/VMA/volk, adrenotools, fuente Inter | Componentes de terceros con licencia propia dentro de `port/ext/` | `README.md`, `port/ext/*/README.md` |
| SDL_GameControllerDB | Base de mandos usada por PortMaster | `README.md` |

## Herramientas de desarrollo externas

- **Dolphin con traza de memoria** (`dolphin-emu/dolphin` modificado) como oráculo: `DOLPHIN_ORACLE`
  (por defecto `~/dolphin-oracle`); compara memoria del juego retail contra el port.
  (declarado: `port/docs/DEVELOPMENT.md`, `port/tools/oracle/oracle.py`)
- **CI GitLab**: imagen `ubuntu:24.04`, instala `build-essential cmake git python3 libsdl2-dev
  libegl-dev` y publica `build/colosseum-linux-x86_64.tar.gz` / `build/xd-linux-x86_64.tar.gz`
  como artefactos; solo corre en la rama por defecto. No construye el binario aarch64 de la RG DS.
  (observado: `port/.gitlab-ci.yml`, `port/tools/ci/linux-build.sh`)
- **Descargas en build**: `port/tools/env.sh` descarga `llvm-mingw-20250114` (Windows) o `zig 0.14.1`
  (macOS/Linux) a `port/build/deps/` con verificación `sha256sum`; `port/tools/ios_deps.sh` y
  `port/tools/macos_deps.sh` hacen lo propio para otros targets. (observado)
