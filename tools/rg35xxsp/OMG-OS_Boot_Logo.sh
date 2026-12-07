#!/bin/bash
# OMG-OS Boot Logo Installer / Restorer for Anbernic RG35XXSP
# Installed at: /mnt/mmc/Roms/APPS/OMG-OS_Boot_Logo.sh
#
# Safe, reversible one-tap toggle for the RG35XXSP hardware boot splash.
# Always preserves original factory art in *.stock_bak before modifying anything.
#
# Usage:
#   OMG-OS_Boot_Logo.sh              # Toggle install/restore (shows 3s status screen)
#   OMG-OS_Boot_Logo.sh --install    # Install OMG-OS boot logo (non-interactive)
#   OMG-OS_Boot_Logo.sh --restore    # Restore stock boot logo (non-interactive)
#   OMG-OS_Boot_Logo.sh --status     # Print "installed" or "stock"

# Isolate from any libSDL2 LD_PRELOAD inherited from OMG-OS.sh
unset LD_PRELOAD

SHDIR="$(cd "$(dirname "$0")" && pwd)"
APPDIR="$SHDIR/omgos"
MARKER="$APPDIR/.bootlogo_installed"
BACKUP_DIR="$APPDIR/backups"

# Load Stock OS helper variables (e.g. $rotate_28) if available
if [ -f /mnt/mod/ctrl/configs/functions ]; then
    . /mnt/mod/ctrl/configs/functions >/dev/null 2>&1 || true
fi

SRC_BMP="$APPDIR/assets/bootlogo.bmp"
if [ ! -f "$SRC_BMP" ] && [ -f "$APPDIR/bootlogo.bmp" ]; then
    SRC_BMP="$APPDIR/bootlogo.bmp"
fi

SRC_PNG="$APPDIR/assets/bootlogo.png"
if [ ! -f "$SRC_PNG" ] && [ -f "$APPDIR/bootlogo.png" ]; then
    SRC_PNG="$APPDIR/bootlogo.png"
fi

ACTION="toggle"
INTERACTIVE=1
for arg in "$@"; do
    case "$arg" in
        --install)
            ACTION="install"
            INTERACTIVE=0
            ;;
        --restore)
            ACTION="restore"
            INTERACTIVE=0
            ;;
        --status)
            ACTION="status"
            INTERACTIVE=0
            ;;
        --quiet)
            INTERACTIVE=0
            ;;
    esac
done

if [ "$ACTION" = "status" ]; then
    if [ -f "$MARKER" ]; then
        echo "installed"
    else
        echo "stock"
    fi
    exit 0
fi

BOOT_DIR=""
MOUNTED_TMP=0
REMOUNTED_RO=0
TMP_MNT="/tmp/omgos_boot"

unmount_boot() {
    if [ -n "$BOOT_DIR" ]; then
        rm -f "${BOOT_DIR}/bootlogo.bmp.tmp" "${BOOT_DIR}/bootlogo.bmp.stock_bak.tmp" 2>/dev/null || true
    fi
    sync 2>/dev/null || true
    if [ "$REMOUNTED_RO" -eq 1 ] && [ -n "$BOOT_DIR" ]; then
        mount -o remount,ro "$BOOT_DIR" 2>/dev/null || true
        REMOUNTED_RO=0
    fi
    if [ "$MOUNTED_TMP" -eq 1 ]; then
        umount "$TMP_MNT" 2>/dev/null || { sleep 1; umount "$TMP_MNT" 2>/dev/null || true; }
        rmdir "$TMP_MNT" 2>/dev/null || true
        MOUNTED_TMP=0
    fi
    BOOT_DIR=""
}

cleanup() {
    unmount_boot
}
trap cleanup EXIT INT TERM

find_boot_dir() {
    # 1. Reuse existing mountpoint if /dev/mmcblk0p2 is already mounted
    if [ -r /proc/mounts ]; then
        local mnt_line mnt_path mnt_opts
        mnt_line="$(awk '$1 == "/dev/mmcblk0p2" { print $2 "\t" $4; exit }' /proc/mounts 2>/dev/null)"
        if [ -n "$mnt_line" ]; then
            mnt_path="${mnt_line%%$'\t'*}"
            mnt_opts="${mnt_line#*$'\t'}"
            mnt_path="${mnt_path//\\040/ }"
            if [ -d "$mnt_path" ]; then
                BOOT_DIR="$mnt_path"
                if [[ "$mnt_opts" =~ (^|,)ro(,|$) ]] || [ ! -w "$BOOT_DIR" ]; then
                    if ! mount -o remount,rw "$BOOT_DIR" 2>/dev/null; then
                        BOOT_DIR=""
                        return 1
                    fi
                    REMOUNTED_RO=1
                fi
                return 0
            fi
        fi
    fi

    # 2. Check standard boot directories if they already host bootlogo.bmp
    local cand
    for cand in /mnt/boot /boot; do
        if [ -f "${cand}/bootlogo.bmp" ] || [ -f "${cand}/bootlogo.bmp.stock_bak" ]; then
            BOOT_DIR="$cand"
            if [ ! -w "$BOOT_DIR" ]; then
                if ! mount -o remount,rw "$BOOT_DIR" 2>/dev/null; then
                    BOOT_DIR=""
                    return 1
                fi
                REMOUNTED_RO=1
            fi
            return 0
        fi
    done

    # 3. Temporarily mount /dev/mmcblk0p2 at $TMP_MNT
    if [ -b "/dev/mmcblk0p2" ]; then
        mkdir -p "$TMP_MNT" || return 1
        if mount /dev/mmcblk0p2 "$TMP_MNT" 2>/dev/null; then
            MOUNTED_TMP=1
            if [ -f "$TMP_MNT/bootlogo.bmp" ] || [ -f "$TMP_MNT/bootlogo.bmp.stock_bak" ] || \
               [ -f "$TMP_MNT/uImage" ] || [ -f "$TMP_MNT/sunxi.dtb" ] || [ -f "$TMP_MNT/boot.scr" ]; then
                BOOT_DIR="$TMP_MNT"
                return 0
            fi
            unmount_boot
        else
            rmdir "$TMP_MNT" 2>/dev/null || true
        fi
    fi

    return 1
}

validate_bmp() {
    local f="$1"
    [ -f "$f" ] || return 1
    local sz
    sz="$(wc -c < "$f" 2>/dev/null || echo 0)"
    [ "$sz" -gt 100 ] || return 1
    local magic
    magic="$(dd if="$f" bs=1 count=2 2>/dev/null)"
    [ "$magic" = "BM" ] || return 1
    return 0
}

# Atomic VFAT-safe copy helpers (never use cp -p on FAT partitions)
copy_bmp_atomic() {
    local src="$1"
    local dst="$2"
    local tmp="${dst}.tmp"
    rm -f "$tmp" 2>/dev/null || true
    cp "$src" "$tmp" || { rm -f "$tmp" 2>/dev/null || true; return 1; }
    if ! validate_bmp "$tmp"; then
        rm -f "$tmp" 2>/dev/null || true
        return 1
    fi
    mv -f "$tmp" "$dst" || { rm -f "$tmp" 2>/dev/null || true; return 1; }
    return 0
}

copy_file_atomic() {
    local src="$1"
    local dst="$2"
    local tmp="${dst}.tmp"
    rm -f "$tmp" 2>/dev/null || true
    cp "$src" "$tmp" || { rm -f "$tmp" 2>/dev/null || true; return 1; }
    if [ ! -s "$tmp" ]; then
        rm -f "$tmp" 2>/dev/null || true
        return 1
    fi
    mv -f "$tmp" "$dst" || { rm -f "$tmp" 2>/dev/null || true; return 1; }
    return 0
}

show_status_screen() {
    local msg="$1"
    local img="$2"
    echo "$msg"
    if [ "$INTERACTIVE" -eq 1 ] && [ -x /usr/bin/mpv ] && [ -n "$img" ] && [ -f "$img" ]; then
        pkill -x mpv 2>/dev/null || true
        mpv ${rotate_28:-} --really-quiet --fs --image-display-duration=3 \
            --osd-level=3 --osd-duration=3000 --osd-font-size=32 \
            --osd-msg1="$msg" "$img" 2>/dev/null || \
        mpv ${rotate_28:-} --really-quiet --fs --image-display-duration=3 "$img" 2>/dev/null || true
    fi
}

do_install() {
    if ! validate_bmp "$SRC_BMP"; then
        echo "OMG-OS Boot Logo error: missing or invalid BMP at $SRC_BMP" >&2
        exit 1
    fi

    if ! find_boot_dir; then
        echo "OMG-OS Boot Logo error: could not locate RG35XXSP boot partition" >&2
        exit 1
    fi

    mkdir -p "$BACKUP_DIR" 2>/dev/null || true

    # Preserve and verify original factory bootlogo.bmp before replacing it
    if [ -f "${BOOT_DIR}/bootlogo.bmp" ]; then
        if ! validate_bmp "${BOOT_DIR}/bootlogo.bmp.stock_bak"; then
            copy_bmp_atomic "${BOOT_DIR}/bootlogo.bmp" "${BOOT_DIR}/bootlogo.bmp.stock_bak" || {
                echo "OMG-OS Boot Logo error: failed to back up ${BOOT_DIR}/bootlogo.bmp" >&2
                exit 1
            }
        fi
        if ! validate_bmp "${BOOT_DIR}/bootlogo.bmp.stock_bak"; then
            echo "OMG-OS Boot Logo error: backup verification failed for ${BOOT_DIR}/bootlogo.bmp.stock_bak" >&2
            exit 1
        fi
    fi
    if validate_bmp "${BOOT_DIR}/bootlogo.bmp.stock_bak" && ! validate_bmp "${BACKUP_DIR}/bootlogo.bmp.stock_bak"; then
        copy_bmp_atomic "${BOOT_DIR}/bootlogo.bmp.stock_bak" "${BACKUP_DIR}/bootlogo.bmp.stock_bak" 2>/dev/null || true
    fi

    # Atomically stage, validate, and install OMG-OS primary hardware bootlogo.bmp
    copy_bmp_atomic "$SRC_BMP" "${BOOT_DIR}/bootlogo.bmp" || {
        echo "OMG-OS Boot Logo error: failed to write ${BOOT_DIR}/bootlogo.bmp" >&2
        exit 1
    }

    # Install secondary Stock OS splash only after verifying stock backup exists
    if [ -d "/mnt/vendor/res1/boot" ] && [ -s "$SRC_PNG" ]; then
        local had_vendor_logo=0
        if [ -f "/mnt/vendor/res1/boot/logo.png" ]; then
            had_vendor_logo=1
            if [ ! -s "/mnt/vendor/res1/boot/logo.png.stock_bak" ]; then
                copy_file_atomic "/mnt/vendor/res1/boot/logo.png" "/mnt/vendor/res1/boot/logo.png.stock_bak" 2>/dev/null || true
            fi
            if [ -s "/mnt/vendor/res1/boot/logo.png.stock_bak" ] && [ ! -s "${BACKUP_DIR}/logo.png.stock_bak" ]; then
                copy_file_atomic "/mnt/vendor/res1/boot/logo.png.stock_bak" "${BACKUP_DIR}/logo.png.stock_bak" 2>/dev/null || true
            elif [ ! -s "${BACKUP_DIR}/logo.png.stock_bak" ]; then
                copy_file_atomic "/mnt/vendor/res1/boot/logo.png" "${BACKUP_DIR}/logo.png.stock_bak" 2>/dev/null || true
            fi
        fi
        if [ "$had_vendor_logo" -eq 0 ] || [ -s "/mnt/vendor/res1/boot/logo.png.stock_bak" ] || [ -s "${BACKUP_DIR}/logo.png.stock_bak" ]; then
            copy_file_atomic "$SRC_PNG" "/mnt/vendor/res1/boot/logo.png" 2>/dev/null || true
        fi
    fi

    # Keep a copy in /mnt/mmc/anbernic/bootlogo/omg-os.bmp
    if [ -d "/mnt/mmc" ]; then
        mkdir -p "/mnt/mmc/anbernic/bootlogo" 2>/dev/null || true
        copy_bmp_atomic "$SRC_BMP" "/mnt/mmc/anbernic/bootlogo/omg-os.bmp" 2>/dev/null || true
    elif [ -d "$SHDIR/../../anbernic" ]; then
        mkdir -p "$SHDIR/../../anbernic/bootlogo" 2>/dev/null || true
        copy_bmp_atomic "$SRC_BMP" "$SHDIR/../../anbernic/bootlogo/omg-os.bmp" 2>/dev/null || true
    fi

    touch "$MARKER" 2>/dev/null || true

    # Flush and cleanly unmount/remount-ro boot partition BEFORE displaying 3s splash
    unmount_boot

    local img="$SRC_PNG"
    if [ -f "$APPDIR/assets/bootlogo_installed.png" ]; then
        img="$APPDIR/assets/bootlogo_installed.png"
    elif [ ! -f "$img" ]; then
        img="$SRC_BMP"
    fi
    show_status_screen "OMG-OS Boot Logo Installed!" "$img"
}

do_restore() {
    if ! find_boot_dir; then
        echo "OMG-OS Boot Logo error: could not locate RG35XXSP boot partition" >&2
        exit 1
    fi

    local restored=0
    if validate_bmp "${BOOT_DIR}/bootlogo.bmp.stock_bak"; then
        copy_bmp_atomic "${BOOT_DIR}/bootlogo.bmp.stock_bak" "${BOOT_DIR}/bootlogo.bmp" || {
            echo "OMG-OS Boot Logo error: failed to restore ${BOOT_DIR}/bootlogo.bmp" >&2
            exit 1
        }
        restored=1
    elif validate_bmp "${BACKUP_DIR}/bootlogo.bmp.stock_bak"; then
        copy_bmp_atomic "${BACKUP_DIR}/bootlogo.bmp.stock_bak" "${BOOT_DIR}/bootlogo.bmp" || {
            echo "OMG-OS Boot Logo error: failed to restore backup bootlogo.bmp" >&2
            exit 1
        }
        restored=1
    fi

    if [ -d "/mnt/vendor/res1/boot" ]; then
        if [ -s "/mnt/vendor/res1/boot/logo.png.stock_bak" ]; then
            copy_file_atomic "/mnt/vendor/res1/boot/logo.png.stock_bak" "/mnt/vendor/res1/boot/logo.png" 2>/dev/null && restored=1
        elif [ -s "${BACKUP_DIR}/logo.png.stock_bak" ]; then
            copy_file_atomic "${BACKUP_DIR}/logo.png.stock_bak" "/mnt/vendor/res1/boot/logo.png" 2>/dev/null && restored=1
        fi
    fi

    if [ "$restored" -eq 0 ]; then
        echo "OMG-OS Boot Logo notice: no valid .stock_bak backup found to restore" >&2
        rm -f "$MARKER" 2>/dev/null || true
        unmount_boot
        exit 1
    fi

    rm -f "$MARKER" 2>/dev/null || true

    # Flush and cleanly unmount/remount-ro boot partition BEFORE displaying 3s splash
    unmount_boot

    local img=""
    if [ -f "$APPDIR/assets/bootlogo_restored.png" ]; then
        img="$APPDIR/assets/bootlogo_restored.png"
    elif [ -f "/mnt/vendor/res1/boot/logo.png" ]; then
        img="/mnt/vendor/res1/boot/logo.png"
    elif [ -f "${BACKUP_DIR}/bootlogo.bmp.stock_bak" ]; then
        img="${BACKUP_DIR}/bootlogo.bmp.stock_bak"
    elif [ -f "$SRC_PNG" ]; then
        img="$SRC_PNG"
    fi
    show_status_screen "Stock Boot Logo Restored!" "$img"
}

if [ "$ACTION" = "install" ]; then
    do_install
elif [ "$ACTION" = "restore" ]; then
    do_restore
else
    if [ -f "$MARKER" ]; then
        do_restore
    else
        do_install
    fi
fi

exit 0
