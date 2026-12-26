#!/bin/bash
# QEMU on a slow computer: it runs RUN ms and stands still for STILL ms, again and again.
qemu=qemu-system-x86_64
case " $* " in *" -trace help "*) exec "$qemu" "$@" ;; esac
(
    exec > /dev/null 2>&1
    while kill -0 $$; do
        sleep "0.0${RUN:-10}"; kill -STOP $$; sleep "0.0${STILL:-30}"; kill -CONT $$
    done
) &
exec "$qemu" "$@"
