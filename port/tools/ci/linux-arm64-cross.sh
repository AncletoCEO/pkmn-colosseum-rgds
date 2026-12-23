#!/bin/sh
# Cross-build the Linux arm64 (aarch64) port from an x86_64 Linux host (spike build, tasks.md 1.1).
#
# This is the PR #681 Linux-arm64 path (befix.py --arm64 game image + ELF host around it) adapted
# to this checkout: the game code is compiled by zig 0.14.1's clang 19, the host by the
# aarch64-linux-gnu cross compiler. No game data is needed (tools/ci/linux-build.sh fetches the
# decomp at its pinned commit; tools/rels.py and the decomp manifest supply the REL layout).
#
# Needs: gcc-aarch64-linux-gnu (which brings binutils-aarch64-linux-gnu), cmake, ninja, git,
# python3 with venv, curl, dpkg-deb, apt-get, and arm64 as a foreign dpkg architecture
# (`dpkg --add-architecture arm64 && apt-get update` where it is not).
#   COLO_CI_DEPS=dir   dependencies (decomp, tools, arm64 SDL2/EGL dev root), default build/ci-deps
#   JOBS=n             parallel jobs
# Writes build/colosseum (an aarch64 ELF executable).
set -eu
P=$(cd "$(dirname "$0")/../.." && pwd)
DEPS=${COLO_CI_DEPS:-$P/build/ci-deps}
CROSS=$DEPS/cross-root
DECOMP=$DEPS/pkmn-colosseum
DECOMP_REPO=https://github.com/chasem-dev/pkmn-colosseum.git
DECOMP_REF=c2684d5dfc059603c7cb4c0063a9c383b5de8111

if ! dpkg --print-foreign-architectures | grep -qx arm64; then
    echo "linux-arm64-cross: enable the arm64 architecture first: dpkg --add-architecture arm64 && apt-get update" >&2
    exit 1
fi
for c in aarch64-linux-gnu-gcc aarch64-linux-gnu-g++ aarch64-linux-gnu-objcopy aarch64-linux-gnu-nm cmake git curl python3 dpkg-deb apt-get file; do
    command -v "$c" >/dev/null || { echo "linux-arm64-cross: missing $c" >&2; exit 1; }
done

mkdir -p "$DEPS"
# The decomp at its pinned commit, configure.py run for build.ninja (no game data needed).
if [ ! -d "$DECOMP/.git" ]; then
    git init -q "$DECOMP"
    git -C "$DECOMP" remote add origin "$DECOMP_REPO"
fi
if ! git -C "$DECOMP" rev-parse --verify --quiet "$DECOMP_REF^{commit}" >/dev/null 2>&1; then
    git -C "$DECOMP" fetch -q --depth 1 origin "$DECOMP_REF"
    git -C "$DECOMP" checkout -q --force FETCH_HEAD
fi
[ -f "$DECOMP/build.ninja" ] || (cd "$DECOMP" && python3 configure.py > /dev/null)

# zig 0.14.1's clang 19 (befix.py reads its IR) and ninja, in a venv, as tools/ci/linux-build.sh does.
if [ ! -x "$DEPS/venv/bin/python" ]; then python3 -m venv "$DEPS/venv"; fi
"$DEPS/venv/bin/python" -m pip install -q --disable-pip-version-check "ninja==1.13.2" "ziglang==0.14.1"
ZDIR=$("$DEPS/venv/bin/python" -c 'import os, ziglang; print(os.path.dirname(ziglang.__file__))')

# arm64 SDL2/EGL/GL/libdrm headers and libraries for the cross host compile.
if [ ! -f "$CROSS/usr/include/SDL2/SDL.h" ] || [ ! -f "$CROSS/usr/include/aarch64-linux-gnu/SDL2/_real_SDL_config.h" ] || \
   [ ! -f "$CROSS/usr/include/EGL/egl.h" ] || [ ! -f "$CROSS/usr/include/xf86drm.h" ] || \
   [ ! -x "$CROSS/usr/lib/aarch64-linux-gnu/libSDL2-2.0.so.0.3000.0" ] || \
   [ ! -e "$CROSS/usr/lib/aarch64-linux-gnu/libEGL.so.1" ] || [ ! -e "$CROSS/usr/lib/aarch64-linux-gnu/libdrm.so.2" ]; then
    mkdir -p "$DEPS/cross-debs"
    (cd "$DEPS/cross-debs" && apt-get download libsdl2-dev:arm64 libsdl2-2.0-0:arm64 libegl-dev:arm64 libegl1:arm64 libgl-dev:arm64 libglx-dev:arm64 libglvnd-dev:arm64 libdrm-dev:arm64 libdrm2:arm64)
    for d in "$DEPS/cross-debs"/*.deb; do dpkg-deb -x "$d" "$CROSS"; done
fi
EGL_LIB=$CROSS/usr/lib/aarch64-linux-gnu/libEGL.so
[ -e "$EGL_LIB" ] || EGL_LIB=$CROSS/usr/lib/aarch64-linux-gnu/libEGL.so.1

LLD=$(command -v ld.lld || true)
if [ -z "$LLD" ]; then
    printf '#!/bin/sh\nexec "%s/zig" ld.lld "$@"\n' "$ZDIR" > "$DEPS/ld.lld"
    chmod +x "$DEPS/ld.lld"
    LLD=$DEPS/ld.lld
fi

export PATH="$DEPS/venv/bin:$PATH"
export DECOMP COLO_PORT="$P"
export COLO_CLANG="\"$ZDIR/zig\" clang" COLO_CLANG_INC="$ZDIR/lib/include"
export COLO_ARCH=arm64
export COLO_OBJCOPY=aarch64-linux-gnu-objcopy COLO_NM=aarch64-linux-gnu-nm COLO_LLD="$LLD"
export COLO_SDL_INC="$CROSS/usr/include/SDL2"
export COLO_HOST_CFLAGS="-I$CROSS/usr/include -I$CROSS/usr/include/aarch64-linux-gnu"
export COLO_LD_FLAGS="-L$CROSS/usr/lib/aarch64-linux-gnu -Wl,--allow-shlib-undefined -Wl,-rpath-link,$CROSS/usr/lib/aarch64-linux-gnu"
export COLO_CMAKE_ARGS="-DCMAKE_TOOLCHAIN_FILE=$P/tools/ci/aarch64-linux-gnu.cmake -DSMS_SDL2_HEADERS=$CROSS/usr/include/SDL2 -DSMS_GX_EGL_INCLUDE=$CROSS/usr/include -DSMS_GX_EGL_LIB=$EGL_LIB -DSMS_GX_DRM_INCLUDE=$CROSS/usr/include -DSMS_GX_DRM_LIB=$CROSS/usr/lib/aarch64-linux-gnu/libdrm.so.2 -DCMAKE_C_FLAGS=-I$CROSS/usr/include/aarch64-linux-gnu -DCMAKE_CXX_FLAGS=-I$CROSS/usr/include/aarch64-linux-gnu"
export COLO_UNIT_CACHE="${COLO_UNIT_CACHE-$DEPS/unit-cache}"
mkdir -p "$COLO_UNIT_CACHE"
export JOBS="${JOBS:-$(nproc 2>/dev/null || echo 4)}"

"$P/build.sh"
file "$P/build/colosseum"
