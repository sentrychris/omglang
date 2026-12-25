#!/bin/bash
# What a mouse and a keyboard send, in the format of Linux: records of 24
# bytes, 16 of them for the time, which nobody here looks at.
#
#   source evdev.sh; evdev 1 30 1 > /dev/input/event0       the key A goes down

evdev() {
    local kind=$1 code=$2 value=$(($3 & 0xFFFFFFFF)) out="" b
    for b in $((kind & 255)) $((kind >> 8)) $((code & 255)) $((code >> 8)) \
        $((value & 255)) $((value >> 8 & 255)) $((value >> 16 & 255)) $((value >> 24 & 255)); do
        out="$out\\x$(printf %02x "$b")"
    done
    printf '\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0'"$out"
}
