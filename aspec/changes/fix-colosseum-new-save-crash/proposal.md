# Proposal: Corregir cierre de Pokémon Colosseum al iniciar New Game en un save nuevo

## Problem

En la RG DS, al elegir **New Game** en Pokémon Colosseum con un **save nuevo** (slot vacío) el juego se cierra solo. El fallo es reproducible y deja un crash report; no es un cierre normal del launcher ni un timeout.

### Estado verificado en el dispositivo (2026-12-23)

- Binario instalado: `/data/roms/ports/colosseum/colosseum.aarch64`, SHA-256
  `1d95e1712824f4cc512a8921147ca636c370f0344c8b16ddd828745631e3ce0e` (78 MB).
- Este binario es el mismo que el de `colosseum.zip` publicado en `0.0.1-untested` /
  `0.0.2-untested` / `0.0.3-untested` (SHA-256 `93d4301c…a361f`): fue compilado **antes**
  del commit compartido `e6611a0` que corrigió los varargs Apple→AAPCS en XD.
- Reproducción: dos corridas consecutivas (crash reports
  `/data/home/.local/state/colo-port/crashes/crash-20261223-100043.log` y
  `crash-20261223-100106.log`) con la misma firma:
  - `SIGSEGV`, fault address `0x50`, `pc libc.so.6+0x9d588` (`strlen` SIMD),
    `x0=0x53`, `x1=0x50`.
  - `GS thread: fn_80021624 (0x80021624)` → `titleMenuMain` (hilo del menú de título).
  - El reporte se corta en `x15` porque el `colosseum.aarch64` viejo tiene el bug de
    `Machine.r[16]` en `host/crash.c` (ya corregido a `r[32]` en `e6611a0`).
- Secuencia del log (`/data/home/colo-run.log`) inmediatamente previa al crash:
  ```text
  saves: new game row 0: slot 2 new save, empty
  saves: new game row 1: slot 1 (in use), saved
  saves: new game: row 0
  card: save slot 2 (/data/home/.local/share/colo-port/card-a-2)
  saves: slot 2 in use, no save on it (memory card task 1: 0)
  saves: the new game goes on slot 2
  fps: 59.7 (retrace 1200)
  ... crash report ...
  COLO: exit rc=139
  ```
- El binario instalado **no** contiene el arreglo de varargs de `e6611a0`:
  - `nm` del binario: solo `colo_GSlogWrite`, no existe `colo_v_GSlogWrite`.
  - `port/build/link/va_shims.s` de esa build: shims para `OSReport`, `colo_log`,
    `printf` y `sprintf`, pero **no** `colo_va_colo_GSlogWrite` ni `colo_va_OSPanic`.
- La firma es la misma que el crash de XD corregido en `e6611a0` (`libc+0x9d588` /
  `strlen` con un puntero pequeño): los objetos de juego se compilan con la ABI Apple
  arm64 (todos los varargs en el stack) y `colo_GSlogWrite` / `OSPanic` los leían con
  `va_list` AAPCS, por lo que un `GSlogWrite("%s...", ...)` del juego consume un entero
  basura como puntero.
- La ruta de validación anterior de Colosseum (documentada en
  `port/docs/BANANAOS-RGDS.md`: `START|A` hasta Outskirt Stand) pudo no haber pasado por
  el mismo caso (por ejemplo, sin otro save ocupado no hay selector de slots y
  `colo_saves_new_game()` devuelve antes de elegir un slot nuevo). A confirmar en apply
  con el crash report corregido.

### Hipótesis y alcance del diagnóstico

La causa más probable es el mismo mismatch de ABI de varargs que XD, no un bug del código
del juego: el binario de Colosseum quedó atrás del fix compartido de `host/sdk.c` y
`tools/link_macos.py`. Al recompilarlo con el árbol actual, `redefine.txt` mapea
`GSlogWrite → colo_GSlogWrite`, `link_macos.py` ahora reconoce el import redefinido y
genera `colo_va_colo_GSlogWrite`, que lee los varargs del stack y llama a
`colo_v_GSlogWrite`. Si al reconstruir y reproducir con el crash report corregido
`Machine.r[32]` + `/proc/self/mem` el crash persistiera o apareciera otro variádico sin
shim, el stack completo identificará el call site exacto para corregirlo en el mismo
change.

## Proposed change

Recompilar, validar y empaquetar Pokémon Colosseum con el host/linker actuales para
incorporar el fix de varargs Apple→AAPCS y el fix de reporte de crash arm64, sin tocar el
código del juego ni el comportamiento de los save slots:

### Resultado de la implementación (2026-12-23)

- Recompilado `port/build/colosseum` con `variadic imports shimmed: OSReport
  colo_GSlogWrite colo_log printf sprintf` (`colo_va_colo_GSlogWrite` en `va_shims.s`,
  SHA-256 del binario `8c428217…1b361c0`); sin cambios de código del juego.
- Validado en RG DS: New Game con slot nuevo (slot 2 nuevo + slot 1 guardado) con
  `COLO_SAVES_PICK=0` y con input de pad, New Game sin saves previos, Continue de
  auto-save de slot 1 y save/reload (`COLO_TEST_SAVE=1901` + Continue) en copias temporales,
  campo `PYRITE TOWN` (floor 15) y batalla `PYRITE COLOSSEUM` (floor 35) a **30.3 fps**
  sostenidos cada uno, audio 48000 Hz, `rc=0` y panfrost restaurado. Saves reales y XD
  intactos; temporales limpiados del device.
- `colosseum.zip` final: 29,977,606 B, SHA-256 `176798b78e38c7053c14ff3cba42c7a3305d8f838b314a09dcc9bcd3aa167e66`.

```text
Nuevo build Colosseum (mismo código de juego)
  ├─ host/sdk.c actual: colo_GSlogWrite + colo_v_GSlogWrite, OSPanic + colo_v_OSPanic
  ├─ tools/link_macos.py actual: reconoce imports redefinidos y genera
  │    va_shims.s → colo_va_colo_GSlogWrite / colo_va_OSPanic
  ├─ host/crash.c actual: Machine.r[32] + fallback /proc/self/mem
  └─ colosseum.zip actualizado (misma metadata, licencias y launcher)
       └─ validación en RG DS: New Game con slot nuevo (slot 1 ocupado),
          tarjeta sin saves, Continue/save, campo/batalla a 30 fps, audio, rc=0
```

- **Build:** recompilar `port/build/colosseum` con el toolchain Linux arm64 actual y
  confirmar en `va_shims.s`/`host_imports.s` que `colo_GSlogWrite` (y `OSPanic` si
  corresponde) usan los shims; no incluir datos del juego ni cambios de decomp.
- **Paquete:** regenerar `colosseum.zip` con `port/portmaster/build_zip.sh colosseum`,
  conservando `Colosseum.sh`, `port.json`, `gameinfo.xml`, screenshot y licencias.
- **Validación en RG DS:** instalar el zip preservando ISO de Colosseum, ISO/binary de
  XD y saves existentes; reproducir **New Game → slot nuevo** con el selector de save
  slots (slot 1 ocupado + slot 2 nuevo) y en tarjeta sin saves; verificar que llega al
  campo (`OUTSKIRT STAND`, floor 1) sin SIGSEGV ni `rc=139`, con audio a 48000 Hz,
  `rc=0`, panfrost restaurado y sin romper Continue/save de slot 1. Repetir la medición
  de 30 fps en campo/batalla para descartar regresiones.
- **Release y docs:** actualizar README del repo y del paquete, docs de BananaOS y notas
  de release; publicar una release nueva (`0.0.4-untested`) con `colosseum.zip` +
  `xd.zip` y sus `.sha256` sin reescribir tags anteriores (`0.0.1`–`0.0.3`).

## Scope

**In:**
- Recompilar Colosseum con el host/linker actuales y verificar los shims de varargs.
- Reproducir y validar New Game con save nuevo (con y sin saves previos), Continue y
  convivencia con XD/saves existentes en la RG DS.
- Reempaquetar `colosseum.zip` y publicar una release nueva con ambos juegos.
- Actualizar documentación, tareas y delta spec; archivar el change al cerrar.

**Out:**
- Cambiar el código del juego (decomp/parches) salvo que el diagnóstico demuestre un bug
  propio del juego; en ese caso se evaluará aparte.
- Deshabilitar el selector de save slots (`COLO_SAVE_SLOTS=0`) o eliminar la opción de
  save nuevo como workaround.
- Cambiar el perfil de rendimiento o publicar en el repositorio oficial de PortMaster.
- Incluir ISOs, datos del juego, SDL o drivers en git o en los zips.

## Risks

- **Recompilar cambia el binario y el hash de `colosseum.zip`:** aunque el código del
  juego no cambie, hay que revalidar boot, New Game, Continue/save, audio, 30 fps en
  campo/batalla y salida limpia en la RG DS; actualizar README/release notes y hashes.
- **Puede haber más de un variádico sin shim:** el fix de `link_macos.py` ya cubre los
  imports redefinidos y `colo_v_*`; el crash report arm64 corregido permitirá ver el
  stack completo si aparece otro call site o si el crash tiene una segunda causa.
- **El disparador exacto del call site aún no está confirmado:** se verificó la firma y
  la ausencia de shims en el binario viejo; la tarea 1.2 confirma el call site con el
  reporte nuevo antes de dar el fix por cerrado.
- **Save slots y saves existentes:** el selector de slots (`host/saveslots.c`) maneja
  `card-a`/`card-a-2`; la validación debe preservar el save de slot 1, no corromper
  slots y no afectar a XD (`card-a` de XD y su binary/ISO).
- **Release/tags:** se crea un tag nuevo; no se mueven `0.0.1-untested`,
  `0.0.2-untested` ni `0.0.3-untested`.

## Decisiones

- **memory_key:** colosseum-new-save-crash-vararg-shim
  **Elección:** Corregir el cierre recompilando Colosseum con el fix compartido de varargs Apple→AAPCS (`host/sdk.c`, `tools/link_macos.py`, `va_shims.s`) y el crash report arm64 actual; mantener intacto el código del juego y el selector de save slots.
  **Descartado:** Workarounds en el launcher (`COLO_SAVE_SLOTS=0`, ocultar New Game o exigir una tarjeta sin saves); parchear el decomp sin evidencia; seguir usando el binario viejo de `0.0.1`–`0.0.3`.
  **Justificación:** El crash es `strlen` con puntero chico en `libc+0x9d588`, la misma firma que el crash de XD corregido en `e6611a0`; el binario de Colosseum no tiene `colo_v_GSlogWrite` ni shim `colo_va_colo_GSlogWrite`. Recompilar reutiliza el fix ya probado en XD y no cambia la lógica del juego.
  **Refs:** `port/host/sdk.c` ; `port/tools/link_macos.py` ; `port/host/crash.c` ; `port/build/link/va_shims.s` ; `aspec/changes/port-pokemon-xd-rgds/proposal.md` ; `port/docs/BANANAOS-RGDS.md`
  **Estado:** aprobado (implementado y validado 2026-12-23)

- **memory_key:** colosseum-new-save-crash-release-flow
  **Elección:** Empaquetar el `colosseum.zip` corregido y publicar una release nueva (`0.0.4-untested`) con `colosseum.zip` + `xd.zip` + `.sha256`, actualizando README/docs; no reescribir assets ni tags de `0.0.1`–`0.0.3`.
  **Descartado:** Reemplazar el asset de `0.0.3-untested` o dejar el fix solo en el dispositivo sin release reproducible.
  **Justificación:** El repositorio ya publica releases con ambos juegos y tag reproducible por milestone; mantener los tags anteriores estables permite volver a builds previas y que el fix llegue a quien descargue el paquete.
  **Refs:** `port/portmaster/build_zip.sh` ; `README.md` ; `port/portmaster/colosseum/README.md` ; `port/docs/BANANAOS-RGDS.md`
  **Estado:** aprobado (release `0.0.4-untested` con ambos zips)
