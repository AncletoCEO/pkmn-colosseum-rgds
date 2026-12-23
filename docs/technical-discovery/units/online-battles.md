---
node: units/online-battles
kind: dossier
read_when: questions about online battles between Colosseum and XD, their version and how to test them without the launcher
covers: [online battles, battle version, synchronisation, local relay, spectators]
sources: ["port/host/online.c", "port/host/xd/online.c", "port/host/mp_socket.cpp", "port/host/mp_net.cpp", "port/host/onlinedigest.c", "port/host/battleversion.h", "port/tools/online_relay.py"]
sourcesSha: bbc1c66e71930fb6
generatedAt: '2026-12-23T16:29:00.677Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Online battles

## Purpose

Allow battles between two (or three, with a spectator) instances of the port — Colosseum, XD or
cross-play — without sending the battle state: **both games run the whole battle and only the
players' choices cross the network**. The room lives in the Orre Launcher (outside this
repository); the port only implements the protocol and the synchronisation check. (declared:
`port/docs/DEVELOPMENT.md`, `port/host/battleversion.h`)

## Relevant journey

1. The launcher opens the room and passes the game the `config`, `start` and `rules` lines plus
   each player's lines; the game connects to the room (or to `port/tools/online_relay.py` in local
   tests, with `COLO_ONLINE=<port>`). (declared)
2. Transport: non-blocking UDP socket, dual stack IPv6/IPv4 where the system allows it, with
   `loopbackOnly` because the launcher forwards the other players' packets. (observed:
   `port/host/mp_socket.h`)
3. Each choice (`act`) and each last-resort switch (`irekae`) travels with the battle's random
   state (`CHECK`) and a digest of what the battle shows (`d=`: HP, status, items, stat stages,
   conditions, weather; `port/host/onlinedigest.c`). A difference in either ends the battle as out
   of sync. (declared)
4. A third game that joins later receives `config 2` and all lines from both players as
   `from SIDE LINE`, history first and then live; its log shows `catching up` → `caught up` and
   must record `CHECK agrees` and `state agrees` for every line. (declared)
5. The room's timers come back as a rules record (`turn=SECONDS battle=MINUTES`), so the choice
   countdown and the battle clock are the game's own; the battle ends on the first turn after the
   later of the two clocks. (declared)

## Rules, contracts and risks

- **Battle version (`COLO_BATTLE_VERSION`, `port/host/battleversion.h`)**: the room pairs games by
  this number (`colosseum-battle-N`, `xd-battle-N`, `cross-battle-N`, produced by the launcher in
  `src/online.js`), not by exact build. It must be bumped in the same commit as any change that
  could make a battle go otherwise: effects, damage, accuracy, turn order, messages with wait,
  Pokémon setup, random draws, Generation 4 rules/tables, crossplay, online lines and rules, pick
  screen, timers, spectators or replays, a decomp or battle-code patch pin, or a compiler/flag
  change that affects results. It is not needed for graphics, widescreen, sound, menus outside
  battle, story, field, saves, textures, Pokédex, cheats or settings that never reach a battle. One
  number for both games. When in doubt, bump it: a bump only narrows pairing. (declared)
- **Protocol contract**: the repo's relay (`port/tools/online_relay.py PORT [LEVEL [SIZE]]`)
  reproduces the room: the first to connect hosts and the second joins; `START`, `RULES`, `MEMBERS`
  and `LOOKS` environment variables adjust the lines; a Colosseum↔XD battle needs `MEMBERS`
  because each game builds a different Pokémon from the seed. (observed)
- **Risk**: edits to `online.c` or `battleversion.h` without bumping the version produce battles
  that "go out of sync"; the fix is a new version, not relaxing `CHECK`. (declared)
- **Risk**: the real behaviour of the launcher's room cannot be verified from this repository
  (private dependency); only the local relay can. (inferred; see `unknowns.md`)
- Room cookies use SipHash-2-4 with a secret key in host memory; it is not a versioned secret.
  (observed)

## Key paths

| Path | Role |
| --- | --- |
| `port/host/online.c` | Colosseum online protocol and logic (one choice = `act`/`irekae` + `CHECK` + `d=`) |
| `port/host/xd/online.c` | XD variant of the same protocol |
| `port/host/onlinedigest.c` / `.h` | Digest of what the battle shows, to detect desynchronisation |
| `port/host/battleversion.h` | `COLO_BATTLE_VERSION`: compatibility contract between versions and games |
| `port/host/mp_socket.cpp` / `.h`, `port/host/mp_net.cpp` | Non-blocking dual-stack UDP socket and shared network code |
| `port/host/mp_wire.h` | Wire format of the protocol lines |
| `port/host/crossplay.c` | Shared set of a Colosseum↔XD room |
| `port/tools/online_relay.py` | Local room substitute for tests (spectators included) |
| `port/docs/DEVELOPMENT.md` (section *Online battles*) | Test procedure and the version checklist |
