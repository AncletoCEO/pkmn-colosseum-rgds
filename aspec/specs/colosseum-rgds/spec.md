# colosseum-rgds

## Purpose
Port nativo de Pokémon Colosseum (USA, GC6E01) para la Anbernic RG DS con BananaOS, sobre el runtime EasyPSP Mali Vulkan y una swapchain DRM/KMS propia, con audio ALSA y empaquetado PortMaster.

## Requirements

### Requirement: Native boot and rendering on BananaOS
El port SHALL iniciar Pokémon Colosseum (USA, GC6E01) en la RG DS con BananaOS usando el runtime EasyPSP Mali Vulkan y presentación DRM/KMS en la pantalla superior 640×480, renderizando título, campo y batalla.

#### Scenario: Boot hasta título
- **WHEN** el jugador lanza el port desde el shelf de Ports con una ISO GC6E01 válida y el runtime EasyPSP disponible
- **THEN** el port aplica los fixups del juego, reproduce las películas iniciales y muestra el título en la pantalla superior sin crashes

#### Scenario: Campo y batalla
- **WHEN** el juego entra al campo o a una batalla
- **THEN** el port renderiza la escena, HUD y texto en 640×480 mediante Vulkan DRM/KMS y permite salir limpiamente con `rc=0`

### Requirement: Audio playback
El port SHALL reproducir el audio del juego a través de ALSA con audio habilitado por defecto, sin fallar en `soundInit`.

#### Scenario: Inicio con audio
- **WHEN** el port arranca con la configuración por defecto
- **THEN** abre una salida de 48000 Hz convirtiendo los bloques de 32000 Hz del juego y reproduce sin SIGSEGV

### Requirement: Target performance profile
El port SHALL mantener el perfil objetivo (`COLO_FPS=30`, `SMS_GX_SCALE=1`, 4:3, extras HD/FXAA/MSAA/aniso off) con 30 fps sostenidos en campo y batalla.

#### Scenario: Campo y batalla sostenidos
- **WHEN** el jugador permanece en el campo de Pyrite Town o en una batalla con el perfil objetivo y audio habilitado
- **THEN** el port sostiene 30 fps o más (medido 30.1–30.2 en campo y 30.3 en batalla) y registra los FPS reales

### Requirement: PortMaster package and player data
El paquete SHALL instalarse en formato PortMaster en `/data/roms/ports/` y SHALL leer la ISO GC6E01 propia del jugador desde `colosseum/gamedata/GC6E01.iso`, sin incluir datos del juego ni drivers, guardando saves en `$XDG_DATA_HOME/colo-port` y restaurando panfrost/gobernadores al salir.

#### Scenario: Instalación y lanzamiento desde el shelf
- **WHEN** el jugador instala `colosseum.zip` y coloca su ISO en la ruta indicada
- **THEN** el launcher configura el mapeo del pad, cambia panfrost a `mali_kbase`, lanza el juego con audio, guarda/carga mediante la memoria de la tarjeta y restaura el sistema al volver al menú de Ports

### Requirement: New Game on a new save slot without crashes
El port de Pokémon Colosseum SHALL permitir iniciar una partida nueva desde el título eligiendo un slot de save nuevo (incluido cuando existen otros slots ocupados) sin cerrarse ni crashear, alcanzando el campo con audio y salida limpia.

#### Scenario: New Game con slot nuevo y otro slot ocupado
- **WHEN** el jugador tiene al menos un save existente en otro slot y elige New Game → la fila de save nuevo en el selector de slots
- **THEN** el port selecciona ese slot, inicia la partida nueva y llega al campo (`OUTSKIRT STAND`, floor 1) sin SIGSEGV ni cierre inesperado

#### Scenario: New Game sin saves previos
- **WHEN** no hay saves existentes en la tarjeta
- **THEN** New Game inicia la partida nueva en el slot activo sin pasar por un crash y conserva el guardado/carga normal

#### Scenario: Convivencia con saves existentes y XD
- **WHEN** el jugador instala el paquete actualizado con saves de Colosseum y el paquete de XD ya presentes
- **THEN** el port conserva los saves/slots de Colosseum y los datos de XD, y permite jugar New Game, Continue y guardar sin corrupción
