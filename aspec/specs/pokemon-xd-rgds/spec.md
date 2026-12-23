# pokemon-xd-rgds

## Purpose
Port nativo de Pokémon XD: Gale of Darkness (USA, GXXE01) para la Anbernic RG DS con BananaOS, sobre el runtime EasyPSP Mali Vulkan y una swapchain DRM/KMS propia, con audio ALSA y empaquetado PortMaster.

## Requirements

### Requirement: Native XD build and rendering on BananaOS
El binario XD SHALL compilarse con `COLO_GAME=xd` para Linux arm64 y SHALL ejecutarse en la Anbernic RG DS con BananaOS usando el runtime EasyPSP Mali Vulkan y la swapchain DRM/KMS en la pantalla superior 640×480, renderizando título, campo y batalla sin crashes.

#### Scenario: Arranque hasta título
- **WHEN** el jugador lanza el port XD desde el shelf de Ports con una ISO GXXE01 válida y el runtime EasyPSP disponible
- **THEN** el port aplica los fixups del juego, reproduce las películas iniciales, muestra el título en la pantalla superior y no ejecuta instrucciones PAC no soportadas por el Cortex-A55

#### Scenario: Campo y batalla
- **WHEN** el juego entra al campo o a una batalla con la ISO XD cargada
- **THEN** el port renderiza la escena, HUD y texto mediante Vulkan DRM/KMS y permite salir limpiamente con `rc=0`

### Requirement: XD audio and save integration
El port XD SHALL reproducir el audio del juego a través de ALSA con audio habilitado por defecto y SHALL guardar/cargar en la tarjeta propia de XD sin modificar los saves de Colosseum.

#### Scenario: Inicio con audio y saves separados
- **WHEN** el port XD arranca con la configuración por defecto y ya existe datos de Colosseum en `$XDG_DATA_HOME/colo-port`
- **THEN** abre una salida de 48000 Hz convirtiendo los bloques de 32000 Hz, no falla en `soundInit`, usa `$XDG_DATA_HOME/colo-port/xd/card-a` para sus saves y mantiene intacto `card-a` de Colosseum

#### Scenario: Guardar y continuar
- **WHEN** el jugador guarda o genera un auto-save en XD y luego elige Continue
- **THEN** el port carga la partida XD desde `$XDG_DATA_HOME/colo-port/xd/card-a` sin depender de datos incluidos en el paquete

### Requirement: XD target performance profile
El port XD SHALL mantener el perfil objetivo (`COLO_FPS=30`, `SMS_GX_SCALE=1`, 4:3, 640×480, sin HD/FXAA/MSAA/aniso, audio habilitado) con 30 fps sostenidos en campo y batalla, aislando su caché de shaders/pipelines de la de Colosseum.

#### Scenario: Campo y batalla sostenidos
- **WHEN** el jugador permanece en campo o en una batalla XD con el perfil objetivo y audio habilitado
- **THEN** el port sostiene 30 fps o más, registra los FPS reales y usa una caché de shaders/pipelines separada de la de Colosseum con los 1291 programas XD compilando en background sin crash

### Requirement: XD PortMaster package and release asset
El port XD SHALL distribuirse como un paquete PortMaster `xd.zip` independiente con `XD.sh` y carpeta `xd/`, leer la ISO propia del jugador en `xd/gamedata/GXXE01.iso` directa, restaurar panfrost/gobernadores al salir y publicarse como segundo zip junto a `colosseum.zip` en una release nueva, sin incluir datos del juego ni drivers.

#### Scenario: Instalación y convivencia con Colosseum
- **WHEN** el jugador instala `xd.zip` en `/data/roms/ports/` y coloca su ISO en `xd/gamedata/GXXE01.iso`
- **THEN** `XD.sh` configura el mapping del pad vía `control.txt`/`mod_BananaOS`, cambia panfrost a `mali_kbase`, lanza `xd.aarch64` con audio, conserva el paquete/saves de Colosseum, vuelve al menú con `pm_finish` y restaura el sistema

#### Scenario: Assets de release
- **WHEN** se publica la nueva release con la validación aprobada
- **THEN** la release contiene `colosseum.zip` y `xd.zip` con notas/SHA-256/licencias y sin reescribir el tag `0.0.1-untested` ya publicado
