---
node: inventory
kind: inventory
read_when: verificar el alcance documentado de la semilla
generatedAt: '2026-12-23T15:57:34.296Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Alcance documentado

| Alcance | Documento | Motivo |
| --- | --- | --- |
| `README.md`, `LICENSE`, `AGENTS.md`, `PRODUCT.md` | `overview.md`, `decisions.md`, `setup.md` | Propósito, estado de los paquetes, licencias, guardrails y conflicto de comandos npm |
| `aspec/specs/**`, `aspec/changes/archive/**`, `aspec/config.yaml` | `overview.md`, `decisions.md`, `units/_map.md` | Requisitos de producto de ambos ports y reglas de aceptación (30 fps, aislamiento, ABI) |
| `port/docs/**` | `overview.md`, `decisions.md`, `unknowns.md` | Guía de desarrollo (dónde va cada cambio), notas de build/validación en RG DS, notas de PC |
| `port/build.sh`, `port/build.cmd`, `port/run.sh`, `port/run.cmd`, `port/tools/env.sh` | `setup.md` | Comandos de build/ejecución, toolchain por plataforma y variables |
| `port/tools/ci/**`, `port/.gitlab-ci.yml` | `setup.md`, `integrations.md`, `decisions.md` | Build de CI (solo escritorio Linux x86_64) y artefactos |
| `port/portmaster/**` | `units/lanzador-rgds.md`, `overview.md`, `integrations.md` | Launchers, perfil 30 fps, cambio de driver, empaquetado y metadatos PortMaster |
| `port/patches/**` | `decisions.md`, `units/_map.md` | Series de parches, parche congelado, pins de decompilación y regla "un parche no cambia el juego" |
| `port/host/**`, `port/host/xd/**` | `units/_map.md`, `units/compilacion-enlace.md`, `units/batalla-online.md` | Host/SDK/pads/audio; arranque, `sdk.c`, `crash.c`; batallas online |
| `port/port_src/**`, `port/port_include/**` | `units/_map.md`, `units/compilacion-enlace.md` | Código propio del port (asignador, shims, efectos) y headers de compatibilidad |
| `port/ext/sms_gx/**` | `units/lanzador-rgds.md`, `integrations.md` | Renderer Vulkan, swapchain DRM/KMS y fallback de clip distance |
| `port/ext/mgba/**`, `port/ext/gba_link/**` | `units/_map.md`, `overview.md` | Núcleo GBA y wrapper que usa `port/host/gba.c` |
| `port/ext/**` (resto) | `units/_map.md`, `integrations.md` | Terceros y licencias (THP, Dolphin SDK, stb, dr_libs, inter, adrenotools, glslang/Vulkan) |
| `port/tools/**` | `setup.md`, `units/_map.md`, `units/compilacion-enlace.md` | Enlace (`link.py`/`link_macos.py`), regresión, oráculo, relay online, generadores de datos, tooling iOS/Android |
| `port/.gitignore`, `.gitignore`, `port/.gitattributes` | `setup.md`, `decisions.md`, `unknowns.md` | Qué no se versiona (ISOs, `port/build/`, `manifest.json`, `__pycache__/`) |
| `ROM/**`, `port/build/**` | no cubierto | ISOs del jugador y artefactos de build: locales, ignorados por Git y fuera del contenido del pack |

Esta tabla orienta sobre globs y directorios; no es un listado archivo por archivo. Para el detalle
de un path concreto, consultar el documento indicado o leer el archivo citado.
