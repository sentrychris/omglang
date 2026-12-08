#!/bin/bash
# OMG-OS Launcher for Anbernic RG35XXSP (Allwinner H700 ARM64 Stock / Mod Stock OS)
# Installed at: /mnt/mmc/Roms/APPS/OMG-OS.sh

export HOME="${HOME:-/root}"

SHDIR="$(cd "$(dirname "$0")" && pwd)"
APPDIR="$SHDIR/omgos"

if [ ! -d "$APPDIR" ]; then
    echo "OMG-OS error: directory not found: $APPDIR" >&2
    exit 1
fi

cd "$APPDIR" || exit 1

if [ ! -f "$APPDIR/omgos-arm64" ]; then
    echo "OMG-OS error: binary not found: $APPDIR/omgos-arm64" >&2
    exit 1
fi

chmod +x "$APPDIR/omgos-arm64" 2>/dev/null || true

# Boost Allwinner H700 CPU cores to performance governor (full 1.5 GHz)
# and restore the original governor cleanly on exit.
ORIG_CPU_GOV=""
if [ -r /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor ]; then
    ORIG_CPU_GOV="$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || true)"
fi

restore_cpu() {
    if [ -n "$ORIG_CPU_GOV" ]; then
        local gov
        for gov in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
            if [ -w "$gov" ]; then
                echo "$ORIG_CPU_GOV" > "$gov" 2>/dev/null || true
            fi
        done
        ORIG_CPU_GOV=""
    fi
}
trap restore_cpu EXIT INT TERM

for gov in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
    if [ -w "$gov" ]; then
        echo performance > "$gov" 2>/dev/null || true
    fi
done

# Default VSync off so Mali-G31 SDL_RenderPresent never halves 59.73 Hz frames to 30 FPS
export OMG_VSYNC="${OMG_VSYNC:-0}"

# RG35XXSP H700 ANBERNIC-keys SDL2 mapping (Stock OS Xbox-convention string)
export SDL_GAMECONTROLLERCONFIG="19000000010000000100000000010000,ANBERNIC-keys,a:b0,b:b1,x:b3,y:b2,back:b8,guide:b6,start:b7,leftshoulder:b4,rightshoulder:b5,dpup:h0.1,dpleft:h0.8,dpdown:h0.4,dpright:h0.2,leftx:a0,lefty:a1,lefttrigger:b9,righttrigger:b10,platform:Linux,"
export LD_LIBRARY_PATH="/lib:/lib/aarch64-linux-gnu:/usr/lib:/usr/lib/aarch64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

# Detect internal 640x480 IPS vs HDMI output (matching RG35XXSP Stock OS wiliwili.sh)
DISPLAY_ID=""
if [ -r /sys/class/power_supply/axp2202-battery/display_id ]; then
    DISPLAY_ID="$(cat /sys/class/power_supply/axp2202-battery/display_id 2>/dev/null)"
fi

SDL_PRELOAD=""
if [ "$DISPLAY_ID" = "1" ]; then
    export AUDIODEV="hw:2,0"
    if [ -f "/usr/lib/aarch64-linux-gnu/libSDL2-2.0.so.0.2800.5" ]; then
        SDL_PRELOAD="/usr/lib/aarch64-linux-gnu/libSDL2-2.0.so.0.2800.5"
    fi
else
    if [ -f "/roms/lib64/libSDL2-2.0.so.0.2800.6" ]; then
        SDL_PRELOAD="/roms/lib64/libSDL2-2.0.so.0.2800.6"
    elif [ -f "/usr/lib/aarch64-linux-gnu/libSDL2-2.0.so.0.2800.5" ]; then
        SDL_PRELOAD="/usr/lib/aarch64-linux-gnu/libSDL2-2.0.so.0.2800.5"
    fi
fi

if [ -n "$SDL_PRELOAD" ]; then
    if [ -n "${LD_PRELOAD:-}" ]; then
        export LD_PRELOAD="${SDL_PRELOAD}:${LD_PRELOAD}"
    else
        export LD_PRELOAD="${SDL_PRELOAD}"
    fi
fi

./omgos-arm64 "$@" > "$APPDIR/omgos.log" 2>&1
RC=$?

unset LD_PRELOAD
unset LD_LIBRARY_PATH
sync

exit "$RC"
