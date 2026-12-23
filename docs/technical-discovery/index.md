---
node: index
kind: router
read_when: elegir el documento de la semilla que responde una pregunta sobre este repositorio
generatedAt: '2026-12-23T15:01:25.326Z'
pluginVersion: '0.44.0'
skillVersion: '2.3'
---

# Semilla técnica — enrutador

Este repositorio **no** es una app web ni una API: es un port nativo en C/C++ (aarch64) de Pokémon
Colosseum (GC6E01) y Pokémon XD: Gale of Darkness (GXXE01) para la Anbernic RG DS con BananaOS,
más su cadena de compilación, parches y empaquetado PortMaster (`README.md`, `port/README.md`).
Arquetipo observado: *ops-tooling / port nativo con toolchain propia* (inferido; no coincide con
`spa`, `api-layered`, `monorepo` ni `service-legacy`).

| Si la pregunta es sobre… | Leé |
| --- | --- |
| Qué hace el repo, su arquitectura, componentes y recorridos principales | `overview.md` |
| Cómo preparar el entorno, compilar, empaquetar, probar o qué variable de entorno usar | `setup.md` |
| Reglas de negocio/contrato, riesgos, deuda y acoplamiento que condicionan cambios | `decisions.md` |
| Sistemas externos (runtime Mali, DRM/KMS, PortMaster, enlace con el launcher, batallas online, Dolphin) | `integrations.md` |
| Qué unidad existe, cuál es su entry point y si tiene dossier | `units/_map.md` |
| Qué no se pudo verificar o dónde la evidencia es parcial | `unknowns.md` |
| Qué directorios/globs cubre la semilla | `inventory.md` |
| El launcher de la RG DS, el perfil de rendimiento y el empaquetado PortMaster | `units/lanzador-rgds.md` |
| La compilación, el enlace y el contrato ABI de varargs Apple→AAPCS | `units/compilacion-enlace.md` |
| Las batallas online, su versión y el relay local | `units/batalla-online.md` |

Nota de alcance: `ROM/` contiene ISOs locales ignorados por Git (ver `unknowns.md`); no hay datos
del juego en el repositorio versionado (`README.md`).
