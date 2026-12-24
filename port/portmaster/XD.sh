#!/bin/bash
# PORTMASTER: xd.zip, XD.sh
# Pokémon XD: Gale of Darkness (USA, GXXE01) - native aarch64 port for BananaOS (Anbernic RG DS)
# Runs the OrreDROID/PC port on the device's EasyPSP Mali Vulkan runtime with a DRM/KMS
# scanout swapchain, audio through ALSA, and 30 fps / 1x / 4:3 profile.
SELF="$(cd "$(dirname "$0")" && pwd)"
export HOME="${HOME:-/data/home}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run}"
export XDG_CACHE_HOME="${XD_CACHE_HOME:-$HOME/.cache/xd-port}"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" 2>/dev/null || true

GAMEDIR="${XD_GAMEDIR:-$SELF/xd}"
LOG="${XD_LOG:-$HOME/xd-run.log}"
exec > "$LOG" 2>&1
echo "XD: start $(date) HOME=$HOME GAMEDIR=$GAMEDIR"

# --- PortMaster helpers (controls, controller DB, pm_finish) -----------------
controlfolder=""
if [ -d "/opt/system/Tools/PortMaster/" ]; then
    controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
    controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
    controlfolder="$XDG_DATA_HOME/PortMaster"
elif [ -d "$SELF/PortMaster" ]; then
    controlfolder="$SELF/PortMaster"
elif [ -d "/data/roms/ports/PortMaster/" ]; then
    controlfolder="/data/roms/ports/PortMaster"
elif [ -d "/roms/ports/PortMaster/" ]; then
    controlfolder="/roms/ports/PortMaster"
fi

if [ -n "$controlfolder" ] && [ -f "$controlfolder/control.txt" ]; then
    source "$controlfolder/control.txt"
    if [ -z "${CFW_NAME:-}" ] && [ -f /etc/os-release ]; then
        CFW_NAME="$(. /etc/os-release 2>/dev/null; printf '%s' "${NAME:-}")"
    fi
    [ -n "${CFW_NAME:-}" ] && [ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
    if declare -f get_controls >/dev/null 2>&1; then
        get_controls
        [ -n "${sdl_controllerconfig:-}" ] && export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
        if [ -n "${SDL_GAMECONTROLLERCONFIG_FILE:-}" ] && [ -f "$SDL_GAMECONTROLLERCONFIG_FILE" ]; then
            export COLO_CONTROLLER_DB="$SDL_GAMECONTROLLERCONFIG_FILE"
        elif [ -f "$controlfolder/gamecontrollerdb.txt" ]; then
            export COLO_CONTROLLER_DB="$controlfolder/gamecontrollerdb.txt"
        fi
    fi
fi
# The port reads the pad natively through SDL_GameController, so gptokeyb is not started.
[ -n "${controlfolder:-}" ] && declare -f pm_platform_helper >/dev/null 2>&1 && pm_platform_helper "$GAMEDIR/xd.aarch64"

# --- paths and data ----------------------------------------------------------
ISO="$GAMEDIR/gamedata/GXXE01.iso"
BIN="$GAMEDIR/xd.aarch64"
[ -x "$BIN" ] || { echo "XD: missing binary $BIN"; exit 1; }
if [ ! -f "$ISO" ]; then
    for f in "$GAMEDIR"/gamedata/*.iso "$GAMEDIR"/gamedata/*.gcm; do
        [ -f "$f" ] || continue
        id="$(head -c 6 "$f" 2>/dev/null)"
        case "$id" in
            GC6P01|GXXP01)
                echo "XD: unsupported European/PAL disc image: $f (ID $id)"
                echo "XD: this build requires the USA GXXE01 ISO at $GAMEDIR/gamedata/GXXE01.iso"
                exit 1
                ;;
            GXXE01) ;;
            *)
                echo "XD: unsupported disc image: $f (ID ${id:-unknown})"
                echo "XD: this build requires the USA GXXE01 ISO at $GAMEDIR/gamedata/GXXE01.iso"
                exit 1
                ;;
        esac
    done
    echo "XD: missing ISO $ISO"; echo "XD: copy your own GXXE01 ISO to $GAMEDIR/gamedata/GXXE01.iso"; exit 1
fi

# --- optional Game Boy Advance on controller socket 2 -------------------------
GBA_DIR="$GAMEDIR/gamedata/gba"
GBA_SAV="$GBA_DIR/gba2.sav"
GBA_ROM="$GBA_DIR/gba2.gba"
GBA_BIOS="$GBA_DIR/gba_bios.bin"
if [ -z "${COLO_GBA2:-}" ] && [ -z "${COLO_GBA2_SAVE:-}" ]; then
    if [ -f "$GBA_ROM" ]; then
        export COLO_GBA2="$GBA_ROM"
        export COLO_GBA2_SAVE="$GBA_SAV"
        if [ -z "${COLO_GBA_BIOS:-}" ] && [ -f "$GBA_BIOS" ]; then
            export COLO_GBA_BIOS="$GBA_BIOS"
        fi
        echo "XD: GBA socket 2: mGBA ROM $GBA_ROM, save $GBA_SAV, BIOS ${COLO_GBA_BIOS:-builtin}"
    elif [ -f "$GBA_SAV" ]; then
        export COLO_GBA2_SAVE="$GBA_SAV"
        echo "XD: GBA socket 2: virtual save-only $GBA_SAV (no BIOS)"
    else
        echo "XD: GBA link disabled (no gamedata/gba files)"
    fi
else
    echo "XD: GBA socket 2: explicit COLO_GBA2/SAVE override (auto-detect skipped)"
fi

# --- EasyPSP Mali Vulkan driver (panfrost -> mali_kbase, restored on exit) ---
EB_ROOT=/data/banana/easypsp
EB_VER="$(cat "$EB_ROOT/current" 2>/dev/null || true)"
EB_DIR="$EB_ROOT/runtime/$EB_VER"
EB_LIB="$EB_DIR/lib"
EB_KO="$EB_DIR/mali_kbase.ko"
GPU_DEV=/sys/class/devfreq/fde60000.gpu
ORIG_GOV="$(cat "$GPU_DEV/governor" 2>/dev/null || echo powersave)"
ORIG_GPU_MAX="$(cat "$GPU_DEV/max_freq" 2>/dev/null || true)"
CPU_DEV=/sys/devices/system/cpu/cpufreq/policy0
ORIG_CPU_GOV="$(cat "$CPU_DEV/scaling_governor" 2>/dev/null || true)"
MALI_ACTIVE=0

restore_gpu() {
    if [ "${MALI_ACTIVE:-0}" = 1 ]; then
        echo "XD: restoring panfrost"
        echo "$ORIG_GOV" > "$GPU_DEV/governor" 2>/dev/null || true
        [ -n "$ORIG_GPU_MAX" ] && echo "$ORIG_GPU_MAX" > "$GPU_DEV/max_freq" 2>/dev/null || true
        [ -n "$ORIG_CPU_GOV" ] && echo "$ORIG_CPU_GOV" > "$CPU_DEV/scaling_governor" 2>/dev/null || true
        rmmod mali_kbase 2>/dev/null || true
        i=0
        while [ -e /sys/module/mali_kbase ] && [ "$i" -lt 20 ]; do sleep 0.2; i=$((i + 1)); done
        modprobe panfrost 2>/dev/null || true
        MALI_ACTIVE=0
    fi
}
trap restore_gpu EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

if [ "${COLO_MALI:-1}" = "1" ]; then
    if [ ! -f "$EB_KO" ] || [ ! -d "$EB_LIB" ] || [ ! -f "$EB_LIB/mali.json" ]; then
        echo "XD: missing EasyPSP Mali runtime at $EB_DIR (required on BananaOS for Vulkan output)"
        exit 1
    fi
    echo "XD: switching panfrost -> EasyPSP mali_kbase ($EB_VER)"
    rmmod panfrost 2>&1 || true
    if [ -e /sys/module/panfrost ]; then
        echo "XD: WARN could not unload panfrost; continuing with Mesa"
    elif [ -e /sys/module/mali_kbase ]; then
        MALI_ACTIVE=1
    elif insmod "$EB_KO" 2>&1; then
        MALI_ACTIVE=1
    else
        echo "XD: WARN insmod mali_kbase failed; falling back to panfrost"
        modprobe panfrost 2>/dev/null || true
    fi
    if [ "$MALI_ACTIVE" = 1 ]; then
        export LD_LIBRARY_PATH="$EB_LIB${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        export VK_ICD_FILENAMES="$EB_LIB/mali.json"
        export VK_DRIVER_FILES="$EB_LIB/mali.json"
        echo performance > "$GPU_DEV/governor" 2>/dev/null || true
        echo "${COLO_GPU_MAX:-800000000}" > "$GPU_DEV/max_freq" 2>/dev/null || true
        echo coarse_demand > /sys/devices/platform/fde60000.gpu/power_policy 2>/dev/null || true
        [ -n "$ORIG_CPU_GOV" ] && echo performance > "$CPU_DEV/scaling_governor" 2>/dev/null || true
    fi
fi

# --- runtime profile (RG DS: 30 fps, 1x internal, 4:3, no HD/FXAA/AA/aniso) --
export HOME XDG_DATA_HOME XDG_CONFIG_HOME XDG_RUNTIME_DIR XDG_CACHE_HOME
export SDL_KMSDRM_FIRST="${BANANA_TOP:-DSI-2}" TERM=linux
export SDL_VIDEODRIVER=offscreen SDL_VIDEO_DRIVER=offscreen
export SMS_GX_BACKEND=vulkan SMS_VK_DRM=1
export COLO_FPS=30
export SMS_GX_SCALE=1 COLO_WIDESCREEN=4:3
export COLO_HD_MODELS=0 COLO_HD_TEXT=0 SMS_ANISO=0 SMS_TEXTURE_PACK_MB=0
export COLO_FPS_LOG=1
export COLO_DISC="$ISO"

cd "$GAMEDIR" || exit 1
echo "XD: exec $BIN $ISO"
"$BIN" "$ISO"
rc=$?
echo "XD: exit rc=$rc at $(date)"
[ -n "${controlfolder:-}" ] && declare -f pm_finish >/dev/null 2>&1 && pm_finish
exit "$rc"
