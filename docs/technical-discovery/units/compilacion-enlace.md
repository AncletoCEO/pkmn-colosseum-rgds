---
node: units/compilacion-enlace
kind: dossier
read_when: preguntas sobre cómo se compila y enlaza la imagen de juego, y sobre el contrato ABI de variádicos Apple→AAPCS
covers: [cadena de build, enlace de la imagen, fixups de punteros, ABI de varargs, crash reporting arm64]
sources: ["port/tools/link.py", "port/tools/link_macos.py", "port/build.sh", "port/host/sdk.c", "port/host/crash.c", "port/host/main.c", "port/port_src/**", "port/port_include/**"]
sourcesSha: 15c2013174868803
generatedAt: '2026-12-23T15:57:34.296Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Compilación, enlace y contrato ABI

## Propósito

Producir un ejecutable de host que mapea las unidades de juego decompiladas en las direcciones de
retail y las ejecuta con la emulación de SDK/SO/renderer; en RG DS, además, con el ABI Apple
AArch64 en las unidades de juego y las correcciones necesarias para que el host y el juego se
entiendan. (declarado: `README.md`, `port/docs/DEVELOPMENT.md`, `port/docs/BANANAOS-RGDS.md`)

## Recorrido relevante

1. `port/build.sh` obtiene el entorno de `port/tools/env.sh` (`COLO_PORT`/`P`, `DECOMP`, `PY`,
   `JOBS`, `WIN`/`MAC`, `GAME_ID`, `GB`).
2. Preparación: `tools/cflags.py`; para XD, `configure.py` de la decomp si falta `objdiff.json`;
   `tools/colo-tools/manifest.py` (solo Colosseum); `tools/symbols.py`; `tools/rels.py`;
   `tools/units.py`; `tools/unit_cache.py id`; `tools/decomp_patch.py apply`;
   `tools/gen_build.py`; `ninja -C "$GB" game`. (observado)
3. Control de llamadas: `tools/check_calls.py`. (observado)
4. `ext/sms_gx` y `ext/gba_link` se configuran con CMake+Ninja; después `tools/link.py` arma la
   imagen del juego y enlaza el host. (observado)
5. Enlace: la imagen se mapea en la base de invitado; los punteros estáticos se corrigen con 44
   *fixups* de Colosseum (`__start_colo_fixups`/`__stop_colo_fixups`; XD declara `fixups: 170`).
   Sin exportar esos símbolos débiles, `ntscModes`/`GSgfxVideoVsyncRate` quedaban en cero y el
   arranque se congelaba en negro. (declarado)
6. Variádicos: el host expone `colo_v_GSlogWrite` y `colo_v_OSPanic` (`port/host/sdk.c`) y
   `port/tools/link_macos.py` mapea los imports redefinidos (`colo_GSlogWrite` ← `GSlogWrite`) a los
   thunks `va_shims.s` (`port/build/link/va_shims.s`, generado), que traducen la convención Apple
   (argumentos variádicos en la pila) a la `va_list` AAPCS que usa el host. (declarado)
7. Arranque y fallos: `port/host/main.c` + `port/host/crash.c` reportan el crash; en arm64 se
   corrigió `Machine.r[32]` (antes 16, truncaba registros) y se añadió el fallback `/proc/self/mem`
   cuando `process_vm_readv` devuelve `ENOSYS` en el kernel de BananaOS. (declarado)
8. Crash de arranque de partida nueva (Colosseum 0.0.4 y XD 0.0.3): `SIGSEGV` en `libc` dentro de
   `strlen` por leer `x1` (un entero, `5` o `0x53`) como puntero de formato; resuelto por los shims,
   sin cambios en el código de juego. (declarado)

## Reglas, contratos y riesgos

- **Compiladores**: las unidades de juego las compila el `clang 19` descargado (`llvm-mingw`
  20250114 en Windows, `zig 0.14.1` en macOS/Linux); el host usa el compilador del sistema o el que
  resuelve `tools/link.py`. `befix.py` lee la IR de ese clang: cambiar de compilador es un cambio de
  contrato. (declarado: `port/tools/env.sh`, `port/docs/DEVELOPMENT.md`)
- **Flags por componente (RG DS)**: `sms_gx` y host con `-O3 -mcpu=cortex-a55` (los flags del host se
  agregan después de `-O2`, gana el último); las unidades de juego mantienen el `-O2` de la
  decompilación; no se requiere reconstruir las unidades de juego a `-O3` para llegar a 30 fps.
  (declarado: `port/docs/BANANAOS-RGDS.md`)
- **PAC**: `port/patches/series/272-fps-120.patch` evita instrucciones ARMv8.3 PAC; el binario de
  dispositivo solo las conserva en host/crt. (declarado)
- **Regla de cambio**: un parche de `port/patches/series*` nunca cambia el comportamiento del juego;
  los cambios de decompilación van al fork y deben mantener los 26 binarios con el mismo hash. La
  prueba de un cambio de código de juego es comparar la IR de cada unidad en Linux y `--win64`.
  (declarado: `port/docs/DEVELOPMENT.md`, ver `decisions.md`)
- **Riesgo**: el host y la imagen comparten supuestos de layout (base de invitado, direcciones de
  retail, ABI); cambiar `port/tools/link.py`, `link_macos.py` o las banderas del host puede romper
  el arranque sin que la CI lo detecte (la CI solo construye Linux x86_64 de escritorio). (inferido)
- **Riesgo**: la IR y el enlazado dependen de la versión de clang y del pin de la decompilación; la
  serie de parches tiene contexto y puede dejar de aplicar (usar `port/tools/rebase_series.py`).
  (declarado)

## Paths clave

| Path | Rol |
| --- | --- |
| `port/build.sh` / `port/build.cmd` | Orquestan el build completo de escritorio (Windows vía MSYS2) |
| `port/tools/env.sh` | Resuelve `DECOMP`, `COLO_GAME`, compilador (`COLO_CLANG`), `GB`, `JOBS` |
| `port/tools/gen_build.py`, `port/tools/units.py`, `port/tools/symbols.py`, `port/tools/rels.py` | Generan el grafo de build, la lista de unidades, símbolos y RELs |
| `port/tools/decomp_patch.py`, `port/patches/series*/` | Aplican las series de parches a la decompilación |
| `port/tools/link.py` | Enlaza host + imagen de juego; exporta los símbolos de fixups |
| `port/tools/link_macos.py` | Mapea imports variádicos redefinidos a `va_shims.s` (Apple→AAPCS) |
| `port/host/sdk.c` | Implementa el SDK: `colo_GSlogWrite`/`colo_v_GSlogWrite`, `OSPanic`/`colo_v_OSPanic` |
| `port/host/crash.c` | Reporte de crash arm64 (`Machine.r[32]`, fallback `/proc/self/mem`) |
| `port/host/main.c` | Punto de entrada del host |
| `port/port_src/` (`va_shims.s`, `os_alloc*.c`), `port/port_include/` (`crt/stdarg.h`, `stdarg.h`, `colo_compat.h`, `xd_compat.h`) | Thunks de ABI, asignador y headers de compatibilidad |
| `port/docs/DEVELOPMENT.md` | Dónde va cada tipo de cambio y cómo se prueba |
| `port/docs/BANANAOS-RGDS.md` | Flags, entorno y hallazgos del build de dispositivo |
