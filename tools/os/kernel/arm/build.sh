#!/bin/bash
# build.sh OUT [c]    the kernel for 64-bit ARM: OUT/Image, and OUT/kernel.elf
#
# Needs clang, ld.lld and llvm-objcopy (or CC, LD, OBJCOPY). With `c` it stops at
# OUT/kernel.c, which needs nothing.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../../.." && pwd)
omg=${OMG:-$root/bin/omg}
out=$1
mkdir -p "$out"
parts=$(sed -n 's/^alloc DEFAULT_KERNEL_PARTS := \[\(.*\)\]$/\1/p' "$root/tools/os/build_os.omg" | tr -d '",')
shared=() own=()
for p in $parts; do shared+=("$root/tools/os/kernel/$p.omg"); done
for p in layout cpu cores vmm board h700 last heat lcd codec pad sdmmc calls signals debug copy usb usbport disk main; do own+=("$here/$p.omg"); done
if [ ! -x "$out/join" ] || [ "$here/join.omg" -nt "$out/join" ] || [ "$root/src/backends/raw-c.omg" -nt "$out/join" ]; then
    "$omg" --build "$here/join.omg" "$out/join"
fi
"$out/join" "$out/kernel.c" "$here/replaced.txt" "${shared[@]}" -- "${own[@]}"
[ "${2:-}" != c ] || exit 0
flags=(--target=aarch64-linux-gnu -mcpu=cortex-a53 -mgeneral-regs-only -mno-outline-atomics ${OPT:--O2} -g1
    -ffreestanding -fno-builtin -fno-strict-aliasing -fno-stack-protector -fno-pic -fno-omit-frame-pointer
    -fno-asynchronous-unwind-tables -mfix-cortex-a53-835769 -w -DRAW_ORDERED -I"$root/src/runtime")
"${CC:-clang}" "${flags[@]}" -c -o "$out/kernel.o" "$out/kernel.c"
"${CC:-clang}" --target=aarch64-linux-gnu -c -o "$out/start.o" "$here/start.S"
# Cortex-A53 up to r0p4, which this one is, needs two repairs from the tools.
"${LD:-ld.lld}" --fix-cortex-a53-843419 -T "$here/kernel.ld" -o "$out/kernel.elf" "$out/start.o" "$out/kernel.o"
"${OBJCOPY:-llvm-objcopy}" -O binary "$out/kernel.elf" "$out/Image"
ls -l "$out/Image" | awk '{ print "build: " $NF ", " $5 " bytes" }'
