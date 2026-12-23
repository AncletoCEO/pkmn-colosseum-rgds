## ADDED Requirements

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
