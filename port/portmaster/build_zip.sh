#!/usr/bin/env bash
# Build a PortMaster-format colosseum.zip from port/portmaster plus the compiled port binary.
# Usage: port/portmaster/build_zip.sh [path/to/colosseum.aarch64] [output.zip]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
PORT="$(cd "$HERE/.." && pwd)"
BIN="${1:-$PORT/build/colosseum}"
OUT="${2:-$PORT/build/colosseum.zip}"
[ -f "$BIN" ] || { echo "build_zip: missing binary $BIN" >&2; exit 1; }
[ -x "$BIN" ] || [ -x "$BIN" ] || true

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE/colosseum/gamedata" "$STAGE/colosseum/licenses"
cp "$HERE/Colosseum.sh" "$STAGE/Colosseum.sh"
cp -R "$HERE/colosseum/." "$STAGE/colosseum/"
cp "$BIN" "$STAGE/colosseum/colosseum.aarch64"
find "$STAGE" -type d -exec chmod 755 {} +
find "$STAGE" -type f -exec chmod 644 {} +
chmod 755 "$STAGE/Colosseum.sh" "$STAGE/colosseum/colosseum.aarch64"
if find "$STAGE" -type l | grep -q .; then
    echo "build_zip: symlinks are not allowed in the package" >&2
    exit 1
fi

python3 - "$STAGE" "$OUT" <<'PY'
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
