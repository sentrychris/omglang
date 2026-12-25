#!/usr/bin/env bash
set -euo pipefail

IMG="${1:-omgos.img}"
if [[ ! -f "$IMG" ]]; then
    echo "Disk image not found: $IMG" >&2
    echo "Build it first with: bin/omg tools/os/build_os.omg" >&2
    exit 1
fi

shift || true
exec qemu-system-x86_64 \
    -m 128M \
    -drive "format=raw,file=$IMG" \
    -serial stdio \
    -vga std \
    -device intel-hda -device hda-output \
    "$@"
