#!/usr/bin/env bash
# Build PortMaster-format zips from port/portmaster plus compiled port binaries.
# Usage:
#   build_zip.sh                         # build both colosseum.zip and xd.zip
#   build_zip.sh all
#   build_zip.sh colosseum [binary] [output.zip]
#   build_zip.sh xd [binary] [output.zip]
#   build_zip.sh [binary] [output.zip]   # legacy form: Colosseum package
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
PORT="$(cd "$HERE/.." && pwd)"

build_one() {
    local game="$1" bin="$2" out="$3"
    local dir script binname
    if [ "$game" = "xd" ]; then
        dir="xd"; script="XD.sh"; binname="xd.aarch64"
    elif [ "$game" = "colosseum" ]; then
        dir="colosseum"; script="Colosseum.sh"; binname="colosseum.aarch64"
    else
        echo "build_zip: unknown game '$game' (expected colosseum or xd)" >&2
        return 1
    fi
    [ -f "$bin" ] || { echo "build_zip: missing binary $bin" >&2; return 1; }
    local stage
    stage="$(mktemp -d)"
    mkdir -p "$stage/$dir/gamedata" "$stage/$dir/licenses"
    cp "$HERE/$script" "$stage/$script"
    cp -R "$HERE/$dir/." "$stage/$dir/"
    cp "$bin" "$stage/$dir/$binname"
    find "$stage" -type d -exec chmod 755 {} +
    find "$stage" -type f -exec chmod 644 {} +
    chmod 755 "$stage/$script" "$stage/$dir/$binname"
    if find "$stage" -type l | grep -q .; then
        echo "build_zip: symlinks are not allowed in the package" >&2
        rm -rf "$stage"
        return 1
    fi
    python3 - "$stage" "$out" <<'PY'
import os, sys, zipfile
stage, out = sys.argv[1], sys.argv[2]
if os.path.exists(out):
    os.remove(out)
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for root, dirs, files in os.walk(stage):
        dirs.sort()
        files.sort()
        rel_root = os.path.relpath(root, stage)
        if rel_root != ".":
            zi = zipfile.ZipInfo(rel_root.replace(os.sep, "/") + "/")
            zi.external_attr = (0o40755 << 16)
            z.writestr(zi, b"")
        for name in files:
            path = os.path.join(root, name)
            rel = os.path.relpath(path, stage).replace(os.sep, "/")
            zi = zipfile.ZipInfo(rel)
            zi.compress_type = zipfile.ZIP_DEFLATED
            st = os.stat(path)
            zi.external_attr = (st.st_mode & 0xFFFF) << 16
            zi.date_time = (2026, 1, 1, 0, 0, 0)
            with open(path, "rb") as f:
                z.writestr(zi, f.read())
print("build_zip: wrote", out, "(%d bytes)" % os.path.getsize(out))
PY
    rm -rf "$stage"
}

MODE="${1:-all}"
case "$MODE" in
    all)
        build_one colosseum "$PORT/build/colosseum" "$PORT/build/colosseum.zip"
        build_one xd "$PORT/build/xd" "$PORT/build/xd.zip"
        ;;
    colosseum)
        build_one colosseum "${2:-$PORT/build/colosseum}" "${3:-$PORT/build/colosseum.zip}"
        ;;
    xd)
        build_one xd "${2:-$PORT/build/xd}" "${3:-$PORT/build/xd.zip}"
        ;;
    *)
        build_one colosseum "${1:-$PORT/build/colosseum}" "${2:-$PORT/build/colosseum.zip}"
        ;;
esac
