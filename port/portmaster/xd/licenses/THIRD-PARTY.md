# Third-party components

The package itself contains only the port launcher, metadata, screenshot and the compiled
port binary. The source tree under `port/` includes these components under their own licences:

- **OrreDROID / Orre Launcher port** — MIT License (see `LICENSE` in this folder).
- **mGBA** (`port/ext/mgba`, linked into the GBA core) — MPL 2.0 (see `ext/mgba/LICENSE`).
- **Inter font** (`port/ext/inter`) — SIL Open Font License 1.1 (see `ext/inter/LICENSE.txt`).
- **dolphin_sdk headers** (`port/ext/dolphin_sdk`) — CC0 1.0.
- **port_headers** (`port/ext/port_headers`) — MIT.
- **stb / THP decoders / glslang / Vulkan headers** — their respective permissive licences
  as recorded in their source folders.
- **SDL2** (`libSDL2-2.0.so.0`) and **EasyPSP Mali Vulkan runtime** are system/device
  components supplied by BananaOS; they are not redistributed in this package.

Pokémon XD: Gale of Darkness, its data and any extracted assets are not included. You must
supply your own legally owned ISO image. Pokémon XD: Gale of Darkness is © Nintendo /
Creatures / GAME FREAK. Not affiliated with or endorsed by them.
