---
node: units/batalla-online
kind: dossier
read_when: preguntas sobre las batallas online entre Colosseum y XD, su versión y cómo probarlas sin launcher
covers: [batalla online, versión de batalla, sincronización, relay local, espectadores]
sources: ["port/host/online.c", "port/host/xd/online.c", "port/host/mp_socket.cpp", "port/host/mp_net.cpp", "port/host/onlinedigest.c", "port/host/battleversion.h", "port/tools/online_relay.py"]
sourcesSha: 6353a64908ac2e73
generatedAt: '2026-12-23T15:01:25.326Z'
pluginVersion: '0.44.0'
skillVersion: '2.3'
---

# Batallas online

## Propósito

Permitir batallas entre dos (o tres, con espectador) instancias del port —Colosseum, XD o cruzada—
sin enviar el estado de la batalla: **ambos juegos ejecutan la batalla completa y solo cruzan las
elecciones de los jugadores**. La sala vive en el Orre Launcher (fuera del repositorio); el port
solo implementa el protocolo y la comprobación de sincronización. (declarado:
`port/docs/DEVELOPMENT.md`, `port/host/battleversion.h`)

## Recorrido relevante

1. El launcher abre la sala y pasa al juego las líneas `config`, `start`, `rules` y las de cada
   jugador; el juego conecta a la sala (o a `port/tools/online_relay.py` en pruebas locales, con
   `COLO_ONLINE=<puerto>`). (declarado)
2. Transporte: socket UDP no bloqueante, doble pila IPv6/IPv4 cuando el sistema lo permite, con
   `loopbackOnly` porque el launcher reenvía los paquetes de los demás jugadores.
   (observado: `port/host/mp_socket.h`)
3. Cada elección (`act`) y cada cambio de último recurso (`irekae`) viaja con el estado aleatorio de
   la batalla (`CHECK`) y un digest de lo mostrado (`d=`: HP, estado, objetos, cambios de stats,
   condiciones, clima; `port/host/onlinedigest.c`). Una diferencia en cualquiera de los dos termina
   la batalla como desincronizada. (declarado)
4. Un tercer juego que se conecta después recibe `config 2` y todas las líneas de ambos jugadores
   como `from SIDE LINE`, primero el historial y luego en vivo; su log muestra `catching up` →
   `caught up` y debe registrar `CHECK agrees` y `state agrees` para cada línea. (declarado)
5. Los timers de la sala vuelven como registro de reglas (`turn=SECONDS battle=MINUTES`), de modo
   que la cuenta de elección y el reloj de batalla son los propios del juego; el final de la batalla
   se decide en la primera vuelta tras el mayor de los dos relojes. (declarado)

## Reglas, contratos y riesgos

- **Versión de batalla (`COLO_BATTLE_VERSION`, `port/host/battleversion.h`)**: la sala empareja los
  juegos por este número (`colosseum-battle-N`, `xd-battle-N`, `cross-battle-N`, generado por el
  launcher en `src/online.js`), no por build exacto. Debe subirse en el mismo commit que cualquier
  cambio que pueda hacer que una batalla transcurra de otro modo: efectos, daño, precisión, orden de
  turno, mensajes con espera, formación de Pokémon, sorteos aleatorios, reglas/tablas de Gen 4,
  crossplay, líneas online y reglas, pantalla de elección, timers, espectadores o repeticiones, pin
  de decomp o parche en código de batalla, o cambio de compilador/flag que afecte resultados. No
  hace falta para gráficos, widescreen, sonido, menús fuera de batalla, historia, campo, saves,
  texturas, Pokédex, cheats o ajustes que no llegan a la batalla. Un número para ambos juegos. Ante
  la duda, subirlo: una subida solo estrecha el emparejamiento. (declarado)
- **Contrato de protocolo**: el relay del repo (`port/tools/online_relay.py PORT [LEVEL [SIZE]]`)
  reproduce la sala: el primero que conecta hospeda y el segundo se une; `START`, `RULES`, `MEMBERS`
  y `LOOKS` del entorno ajustan las líneas; una batalla Colosseum↔XD necesita `MEMBERS` porque cada
  juego arma un Pokémon distinto a partir de la semilla. (observado)
- **Riesgo**: las veces que se modificó `online.c` o `battleversion.h` sin subir la versión provocan
  batallas que "se desincronizan"; el arreglo es una versión nueva, no relajar `CHECK`. (declarado)
- **Riesgo**: el comportamiento real de la sala launcher no es verificable desde este repositorio
  (dependencia privada); solo el relay local lo es. (inferido; ver `unknowns.md`)
- Las cookies de sala usan SipHash-2-4 con clave secreta en memoria del host; no es un secreto
  versionado. (observado)

## Paths clave

| Path | Rol |
| --- | --- |
| `port/host/online.c` | Protocolo y lógica online de Colosseum (una elección = `act`/`irekae` + `CHECK` + `d=`) |
| `port/host/xd/online.c` | Variante XD del mismo protocolo |
| `port/host/onlinedigest.c` / `.h` | Digest de lo mostrado por la batalla para detectar desincronización |
| `port/host/battleversion.h` | `COLO_BATTLE_VERSION`: contrato de compatibilidad entre versiones y juegos |
| `port/host/mp_socket.cpp` / `.h`, `port/host/mp_net.cpp` | Socket UDP dual-stack no bloqueante y red común |
| `port/host/mp_wire.h` | Formato de las líneas del protocolo |
| `port/host/crossplay.c` | Conjunto compartido de una sala Colosseum↔XD |
| `port/tools/online_relay.py` | Sala sustituta local para pruebas (incluye espectadores) |
| `port/docs/DEVELOPMENT.md` (sección *Online battles*) | Procedimiento de prueba y checklist de la versión |
