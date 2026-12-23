---
node: index
kind: router
read_when: choosing which seed document answers a question about this repository
generatedAt: '2026-12-23T16:29:00.677Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Technical seed — router

This repository is **not** a web app or an API: it is a native C/C++ port (aarch64) of Pokémon
Colosseum (GC6E01) and Pokémon XD: Gale of Darkness (GXXE01) for the Anbernic RG DS running
BananaOS, plus its build chain, its patch series and its PortMaster packaging (`README.md`,
`port/README.md`). Observed archetype: *ops-tooling / native port with its own toolchain*
(inferred; it matches none of `spa`, `api-layered`, `monorepo` or `service-legacy`).

The seed is written in English, following the repository's own English artifacts (`AGENTS.md`,
`PRODUCT.md`, `README.md`, `aspec/specs/**`) and the `language: en` configured in `.ancletorc`.

| If the question is about… | Read |
| --- | --- |
| What the repo does, its architecture, components and main journeys | `overview.md` |
| Preparing the environment, building, packaging, testing, or which environment variable to set | `setup.md` |
| Business/contract rules, risks, debt and coupling that condition technical changes | `decisions.md` |
| External systems (Mali runtime, DRM/KMS, PortMaster, launcher link, online battles, Dolphin) | `integrations.md` |
| Which unit exists, its entry point and whether it has a dossier | `units/_map.md` |
| What could not be verified, or where the evidence is partial | `unknowns.md` |
| Which directories/globs the seed covers | `inventory.md` |
| The RG DS launcher, the performance profile and the PortMaster packaging | `units/rgds-launcher.md` |
| Compiling and linking the game image, and the Apple→AAPCS varargs ABI contract | `units/build-and-link.md` |
| Online battles, their version gate and the local relay | `units/online-battles.md` |

Scope note: `ROM/` holds local player ISOs ignored by Git (see `unknowns.md`); no game data is in
the versioned repository (`README.md`).
