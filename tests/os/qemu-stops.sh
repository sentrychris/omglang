#!/bin/bash
# QEMU for tests/os-boot.sh and tests/os-net.sh whose machines stand still for a
# moment again and again, as they do on a computer with too much to do:
#
#   QEMU=tests/os/qemu-stops.sh tests/run.sh os-boot os-net
#
# The runners of CI do that now and then, for up to half a second or so, and a check
# that only passes on a computer with nothing else to do fails there once in a while.
# With this it fails much sooner. OMG_OS_STOPS is the longest stop, in milliseconds
# (700); one in ten is that long, and most are much shorter.

qemu=qemu-system-x86_64
case " $* " in
    *" -trace help "*) exec "$qemu" "$@" ;;
esac

most="${OMG_OS_STOPS:-700}"
(
    exec > /dev/null 2>&1
    while kill -0 $$; do
        printf -v run '0.%03d' $((RANDOM % 240 + 10))
        sleep "$run"
        still=$((most / 40))
        case $((RANDOM % 10)) in
            0) still=$most ;;
            1 | 2) still=$((most / 7)) ;;
            3 | 4 | 5) still=$((most / 14)) ;;
        esac
        printf -v still '%d.%03d' $((still / 1000)) $((still % 1000))
        kill -STOP $$
        sleep "$still"
        kill -CONT $$
    done
) &
exec "$qemu" "$@"
