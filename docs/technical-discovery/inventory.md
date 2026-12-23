---
node: inventory
kind: inventory
read_when: verifying the seed's documented scope
generatedAt: '2026-12-23T16:29:00.677Z'
pluginVersion: '0.46.0'
skillVersion: '2.3'
---

# Documented scope

| Scope | Document | Why |
| --- | --- | --- |
| `README.md`, `LICENSE`, `AGENTS.md`, `PRODUCT.md` | `overview.md`, `decisions.md`, `setup.md` | Purpose, package status, licences, agent guardrails and the unfilled `PRODUCT.md` template |
| `aspec/specs/**`, `aspec/changes/archive/**`, `aspec/config.yaml` | `overview.md`, `decisions.md`, `units/_map.md` | Product requirements for both ports, acceptance rules (30 fps, isolation, ABI, new-save fix) and archived change history |
| `port/docs/**` | `overview.md`, `decisions.md`, `unknowns.md` | Developer guide (where each change goes, how it is proven), RG DS build/validation notes, PC-port and particle notes |
| `port/build.sh`, `port/build.cmd`, `port/run.sh`, `port/run.cmd`, `port/bindings.txt`, `port/tools/env.sh` | `setup.md` | Build/run commands, per-platform toolchain, input bindings and variables |
| `port/tools/ci/**`, `port/.gitlab-ci.yml` | `setup.md`, `integrations.md`, `decisions.md` | CI build (desktop Linux x86_64 only) and its artifacts |
| `port/portmaster/**` | `units/rgds-launcher.md`, `overview.md`, `integrations.md` | Launchers, 30 fps profile, driver switch, packaging and PortMaster metadata |
| `port/patches/**` | `decisions.md`, `units/_map.md` | Patch series, frozen patch, decompilation pins and the "a patch never changes the game" rule |
| `port/host/**`, `port/host/xd/**` | `units/_map.md`, `units/build-and-link.md`, `units/online-battles.md` | Host/SDK/pads/audio; boot, `sdk.c`, `crash.c`; online battles; shader warm-up key lists |
| `port/port_src/**`, `port/port_include/**` | `units/_map.md`, `units/build-and-link.md` | Port-owned code (allocator, shims, effects) and compatibility headers |
| `port/ext/sms_gx/**` | `units/rgds-launcher.md`, `integrations.md` | Vulkan renderer, DRM/KMS swapchain and clip-distance fallback |
| `port/ext/mgba/**`, `port/ext/gba_link/**` | `units/_map.md`, `overview.md` | GBA core and wrapper used by `port/host/gba.c` |
| `port/ext/**` (rest) | `units/_map.md`, `integrations.md` | Third parties and licences (THP, Dolphin SDK, stb, dr_libs, inter, adrenotools, glslang/Vulkan) |
| `port/tools/**` | `setup.md`, `units/_map.md`, `units/build-and-link.md` | Linking (`link.py`/`link_macos.py`), regression, oracle, online relay, data generators, shader-key records, Android/iOS tooling |
| `port/.gitignore`, `.gitignore`, `port/.gitattributes` | `setup.md`, `decisions.md`, `unknowns.md` | What is not versioned (ISOs, `port/build/`, `manifest.json`, `__pycache__/`) |
| `ROM/**`, `port/build/**` | not covered | Player ISOs and build artifacts: local, ignored by Git and outside the pack content |

This table is orientation over globs and directories, not a file-by-file audit. For a specific
path, read the listed document or the cited file.
