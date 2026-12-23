# Tasks: Corregir cierre de Colosseum al iniciar New Game en un save nuevo

> Change creado en explore (2026-12-23). Decisiones en `proposal.md` (`## Decisiones`) en
> `Estado: propuesto`; **no implementar** hasta aprobar.

## Fase 0 — Definición

- [x] 0.1 Revisar y aprobar el diagnóstico y las decisiones de `proposal.md` (fix por rebuild con shims de varargs, release nueva `0.0.4-untested`, preservar tags anteriores).
- [x] 0.2 Confirmar el tag/nombre de la release nueva (`0.0.4-untested`) y que se publica con ambos zips (`colosseum.zip` + `xd.zip`).

## Fase 1 — Diagnóstico confirmado y build

- [x] 1.1 Recompilar `port/build/colosseum` con el toolchain Linux arm64 actual y el host/linker del repo (`host/sdk.c`, `host/crash.c`, `tools/link_macos.py`), sin cambios de código del juego. Verificar en `port/build/link/va_shims.s` y `host_imports.s` que `colo_GSlogWrite` (y `OSPanic` si aplica) usan `colo_va_colo_GSlogWrite`/`colo_va_OSPanic`; no incluir datos del juego. Verificado: `variadic imports shimmed: OSReport colo_GSlogWrite colo_log printf sprintf`; `host_imports.s` apunta `colo_GSlogWrite` a `colo_va_colo_GSlogWrite`; `build/colosseum` nuevo SHA-256 `8c428217…1b361c0`.
- [x] 1.2 Reproducir en el dispositivo el New Game → slot nuevo con el binario reconstruido (reporte arm64 corregido): confirmar que el crash desaparece; si persiste, leer el stack completo (`Machine.r[32]` + `/proc/self/mem`) y aislar/corregir el call site o shim faltante antes de seguir. Validado: `ColosseumTest.sh` con `COLO_SAVES_PICK=0` e input scripted; el selector mostró slot 2 nuevo + slot 1 guardado, tomó row 0 y llegó a `OUTSKIRT STAND` (floor 1), `rc=0`, panfrost restaurado, sin crash; `[game]` GSlog se imprime correctamente.
- [x] 1.3 Regenerar `colosseum.zip` con `port/portmaster/build_zip.sh colosseum` y verificar que no incluye ISOs/datos del juego, que conserva metadata/screenshot/licencias/launcher y que el binario nuevo tiene el hash esperado. Generado `port/build/colosseum.zip` final (29,977,606 B, SHA-256 `176798b78e38c7053c14ff3cba42c7a3305d8f838b314a09dcc9bcd3aa167e66`), 11 entradas sin ISO/datos, binario interno SHA-256 `8c428217…1b361c0`; rehecho tras actualizar el README del paquete.

## Fase 2 — Validación en la RG DS

- [x] 2.1 Instalar el `colosseum.zip` nuevo en `/data/roms/ports/` preservando la ISO de Colosseum, la ISO/binario de XD y los saves existentes (`card-a`, `card-a-2`, `xd/`); verificar hashes. Instalado en device: `colosseum.zip` final SHA-256 `176798b7…167e66`, `Colosseum.sh` `99e73571…99e06`, binario `8c428217…1b361c0`; ISOs y `xd/` preservados (tamaños/fechas), backup previo en `/data/home/colo-port-backup-pre-0.0.4.tar.gz` y local; al final se restauraron los saves reales al estado previo.
- [x] 2.2 Validar **New Game con slot nuevo** con el selector de save slots (slot 1 ocupado + slot 2 nuevo): usar `COLO_SAVES_PICK=0` y además confirmar con input real; verificar que llega al campo (`OUTSKIRT STAND`, floor 1) sin SIGSEGV ni `rc=139`, con audio 48000 Hz, `rc=0` y panfrost restaurado. Validado de las dos formas: con `COLO_SAVES_PICK=0` y con input de pad (sin `COLO_SAVES_PICK`, A/Start scripted) el selector tomó row 0 y llegó a `OUTSKIRT STAND` (floor 1), `rc=0`, panfrost restaurado, sin crash.
- [x] 2.3 Validar **New Game sin saves previos** (tarjeta vacía o `COLO_NOCARD`/slot libre según corresponda) hasta campo, sin crash. Validado con `XDG_DATA_HOME=/data/home/colo-test-empty` (sin saves): sin picker, New Game llegó a `OUTSKIRT STAND` (floor 1), `rc=0`, panfrost restaurado.
- [x] 2.4 Validar **Continue/save**: cargar el save existente de slot 1 (y auto-save si existe), guardar/recargar y confirmar que los slots/saves de Colosseum y los de XD quedan intactos. Validado en copias temporales de `colo-port`: Continue cargó el auto-save de slot 1 (`card-a/auto/00000011`) a `PYRITE TOWN` (floor 15); `COLO_TEST_SAVE=1901` escribió `pokemon_colosseum.dat` + auto `00000001`; una corrida siguiente de Continue recargó el save y entró a `PYRITE TOWN` (floor 15), `rc=0`. Los saves reales (`card-a`) y `xd/` no se modificaron en estas pruebas.
- [x] 2.5 Revalidar el perfil objetivo (30 fps en campo/batalla, 1×, 4:3, audio) y que el lanzamiento desde el shelf vuelve con `pm_finish`/panfrost restaurado; registrar los FPS reales. Validado con `XDG_DATA_HOME=/data/home/colo-test-perf`: campo `PYRITE TOWN` (floor 15) **30.3 fps** sostenidos (retraces 3000–4200) y batalla `PYRITE COLOSSEUM` (floor 35, `SNAGEM HEAD LEINE`) **30.3 fps** sostenidos (retraces 3600–4200), audio 48000 Hz, `rc=0`, panfrost restaurado. Launcher productivo `Colosseum.sh` intacto.

## Fase 3 — Documentación, release y cierre

- [x] 3.1 Actualizar `README.md` raíz, `port/portmaster/colosseum/README.md`, `port/docs/BANANAOS-RGDS.md` y notas de release con el fix y la validación (sin datos del juego). Actualizados los tres README/docs y las notas de `0.0.4-untested`; `colosseum.zip` rehecho con el README nuevo.
- [x] 3.2 Publicar la release nueva (`0.0.4-untested`) con `colosseum.zip`, `xd.zip` y sus `.sha256`; verificar tag/commit y hashes; no modificar `0.0.1-untested`, `0.0.2-untested` ni `0.0.3-untested`. Publicada `0.0.4-untested` con `colosseum.zip` (29,977,606 B, SHA-256 `176798b7…167e66`), `xd.zip` (30,569,626 B, SHA-256 `a1b61199…41b0f3b`) y sus `.sha256`; tags anteriores intactos.
- [x] 3.3 Actualizar `proposal.md`/`tasks.md`/delta spec con resultados reales.
- [x] 3.4 Cerrar el change con `/cleto-archive` al finalizar (pendiente de invocar el archive). Archivado 2026-12-23.

E2E web no aplica: es un port nativo sobre hardware RG DS/BananaOS; la validación es en dispositivo y no hay suite web/Playwright declarada.
