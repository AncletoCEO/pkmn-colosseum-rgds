---
node: decisions
kind: decisions
read_when: conocer reglas, contratos, riesgos, deuda y acoplamientos que condicionan cambios técnicos
generatedAt: '2026-12-23T15:01:25.326Z'
pluginVersion: '0.44.0'
skillVersion: '2.3'
---

# Decisiones, reglas y riesgos

## Reglas de contrato (no negociables)

1. **Dónde va cada cambio** (declarado: `port/docs/DEVELOPMENT.md`):
   - Bug de decompilación → en el fork de la decompilación (`chasem-dev/pkmn-colosseum`), probado
     porque `ninja` reproduce los 26 binarios originales; el fork mantiene el *byte-matching*.
   - Cambio solo-PC (formas que clang necesita, adaptación a host de 64 bits) → `port/patches/series/`
     (un parche, un propósito, con comentario del porqué). **Un parche nunca cambia lo que hace el
     juego**: si lo haría, es bug de decomp o feature.
   - Emulación de hardware/SDK → `port/host/`; emulación gráfica → `port/ext/sms_gx/`.
   - Features que retail no tiene (widescreen, velocidad de batalla, texto HD) → código en
     `port/host/` más llamadas puntuales, cada una en un parche con nombre.
   - `port/tools/befix.py` es un pase de compilador sin heurísticas por función.
2. **Perfil objetivo RG DS**: `COLO_FPS=30`, `SMS_GX_SCALE=1`, `COLO_WIDESCREEN=4:3`, HD/FXAA/MSAA/
   aniso off, audio on, 640×480 en el panel superior. Fijado por el launcher
   (`port/portmaster/Colosseum.sh`, `XD.sh`) y recogido como requisito en
   `aspec/specs/colosseum-rgds/spec.md` y `aspec/specs/pokemon-xd-rgds/spec.md`. Sostener 30 fps en
   campo y batalla es el criterio de aceptación de Colosseum; XD lo incumple. (declarado)
3. **Aislamiento entre paquetes**: Colosseum y XD no comparten saves ni cachés — Colosseum
   `$HOME/.local/share/colo-port` y XD `$HOME/.local/share/colo-port/xd`; `XD.sh` además exporta
   `XDG_CACHE_HOME=$HOME/.cache/xd-port`. Instalar XD no toca archivos, saves ni ISO de Colosseum.
   (declarado: `README.md`, `port/portmaster/xd/README.md`, `port/portmaster/XD.sh`)
4. **Empaquetado**: `build_zip.sh` exige layout PortMaster (`Colosseum.sh` + `colosseum/`, o `XD.sh`
   + `xd/`), nombres de binario `colosseum.aarch64` / `xd.aarch64`, sin symlinks, sin datos de juego,
   sin SDL ni drivers. (observado)
5. **Distribución**: los paquetes son autodistribuidos en formato PortMaster y no se envían a los
   repositorios oficiales (política de decomp/recomp de Nintendo). (declarado: `README.md`)
6. **Regla de versión de batalla**: cualquier cambio que pueda alterar una batalla (efectos, daño,
   orden de turno, sorteos aleatorios, reglas Gen 4, crossplay, líneas online, timers, espectadores,
   pin de decomp/parche o flag de compilador) exige subir `COLO_BATTLE_VERSION` en el mismo commit.
   (declarado: `port/host/battleversion.h`; ver `units/batalla-online.md`)
7. **Licencias**: el port y sus launchers son MIT; cada componente de `port/ext/` conserva su
   licencia (mGBA MPL 2.0, inter OFL, dolphin_sdk CC0, port_headers MIT, adrenotools BSD, stb
   dominio público/MIT, glslang y otros permisivos, `tools/pbr2pkx` GPL 3.0); no se redistribuyen
   SDL2 ni el runtime EasyPSP Mali. (declarado: `README.md`, `port/portmaster/*/licenses/`)

## Contratos de plataforma y ABI (alto impacto)

- **ABI de variádicos**: las unidades de juego se compilan con el ABI Apple AArch64 (variádicos en
  la pila) mientras el host lee `va_list` con AAPCS. Sin los shims el juego muere en `libc`
  (`strlen(5)` en XD, `strlen(0x53)` en Colosseum al estrenar slot de guardado). El contrato se
  mantiene en `port/host/sdk.c` (`colo_v_GSlogWrite`, `colo_v_OSPanic`), `port/port_src/` (thunks
  `va_shims.s`) y el mapeo de `port/tools/link_macos.py`. Detalle: `units/compilacion-enlace.md`.
  (declarado)
- **Direcciones y fixups**: la imagen se mapea en las direcciones de retail y aplica fixups de
  punteros estáticos (`__start_colo_fixups`/`__stop_colo_fixups` débiles exportados por
  `port/tools/link.py`; sin ellos `ntscModes`/`GSgfxVideoVsyncRate` quedaban en cero y el arranque
  se congelaba en negro). (declarado: `port/docs/BANANAOS-RGDS.md`)
- **PAC/ARMv8.3**: `port/patches/series/272-fps-120.patch` evita instrucciones PAC que el
  Cortex-A55 no soporta. (declarado)
- **CRC/versión de compilación**: la build de CI es Linux x86_64 de escritorio; el binario de
  dispositivo (aarch64) se produce fuera de CI. Cambiar `port/build.sh` o el toolchain sin revalidar
  en dispositivo deja el paquete sin cobertura automática. (observado + inferido)

## Riesgos, deuda y acoplamientos

| Riesgo | Evidencia | Impacto |
| --- | --- | --- |
| `PRODUCT.md`, `AGENTS.md` y `README.md` raíz describen un stack Node/TypeScript con comandos `npm run *` que no existe (no hay `package.json`) | `PRODUCT.md`, `AGENTS.md`; `glob` sin resultados | Confusión de agentes y CI; tratar `PRODUCT.md` como plantilla |
| `port/` es un fork de OrreDROID: `port/README.md` y `port/docs/PC-PORT.md` describen Android/PC (APK, Orre Launcher, Turnip), no la RG DS | `port/README.md` | Documentación engañosa si se lee sin contexto |
| Rutas de caché de shaders declaradas de tres formas distintas: `$HOME/.cache/sms-port` (`README.md`), `$HOME/.cache/colo-port/gx-programs.bin` (`port/run.sh`), `$HOME/.cache/xd-port/sms-port` (`port/docs/BANANAOS-RGDS.md`) | ver `unknowns.md` | Riesgo de compartir caché entre paquetes o de borrar la equivocada (conflictivo) |
| Acoplamiento fuerte a BananaOS/EasyPSP Mali: sin runtime el launcher aborta; sin GLES de respaldo | `port/portmaster/Colosseum.sh`, `port/docs/BANANAOS-RGDS.md` | Cualquier cambio de versión de runtime o de kernel puede romper el arranque |
| El launcher cambia módulos del kernel y gobernadores (`rmmod panfrost`, `insmod mali_kbase`, frecuencias CPU/GPU) | `port/portmaster/Colosseum.sh` | Si el proceso muere de forma no capturable, el sistema puede quedar con `mali_kbase` y `performance` |
| El puerto depende de un launcher externo no presente en el repo para enlace/online (`COLO_LINK`, room de batallas, `src/online.js` del launcher) | `port/host/launcherlink.h`, `port/host/battleversion.h` | Cambios de protocolo no verificables solo con este repo (dependencia privada) |
| Parche congelado `port/patches/pkmn-colosseum-port.patch` (2,2 MB) sensible al contexto de la decomp | `port/docs/DEVELOPMENT.md` | Mover cambios a la decomp puede romper su aplicación; usar `tools/rebase_series.py` |
| ISOs en `ROM/` presentes en el árbol de trabajo local, ignorados por Git | `.gitignore`, `git ls-files ROM` vacío | Nunca deben commitearse; el pack los listó como estructura, no como contenido |
| `port/build/` (incluye `colosseum` 81 MB y `colosseum.zip` 30 MB) existe local y está ignorado | `port/.gitignore`, `.discovery-state.json` | No se versiona; sin valor para revisar el código |
| `XD` no validado en Continue/load y por debajo de 30 fps; su paquete se publica como *untested* | `README.md`, `port/portmaster/xd/README.md` | Expectativa de rendimiento y soporte limitada (declarado) |
| Suite de regresión con baseline dependiente de Mesa llvmpipe y de hashes de memoria | `port/docs/DEVELOPMENT.md` | Falsos positivos/negativos si cambia Mesa o el layout de pila |

## Secretos

No se encontró ningún valor de credencial en el pack (búsqueda de patrones `api_key`, `secret`,
`password`, `BEGIN`). Las credenciales de enlace (`COLO_LINK=port:token`) las genera el launcher en
tiempo de ejecución y no viven en el repo. (observado)
