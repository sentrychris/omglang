#!/usr/bin/env bash
# build.sh: makes the card for the RG35XXSP, from the sources up.
#
#   tools/rg35xxsp/card/build.sh DIR            everything, into DIR (about 15 minutes, 5 GB)
#   tools/rg35xxsp/card/build.sh DIR program    only what is written in OMG, and the image again
#
# DIR/omg-os-rg35xxsp.zip is the image for any card from 8 GB on. The programs that
# write such images take it as it is.
# DIR/update.zip is for a card that was written before: files to copy onto it.
#
# Debian and Ubuntu: gcc-aarch64-linux-gnu clang lld llvm make bison flex bc swig
# python3-dev python3-setuptools libssl-dev libgnutls28-dev mtools zip patch
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../../.." && pwd)
[ $# -ge 1 ] || { sed -n '2,11p' "$0"; exit 2; }
mkdir -p "$1"
dir=$(cd "$1" && pwd)
what=${2:-all}
omg=${OMG:-$root/bin/omg}
cross=aarch64-linux-gnu-
jobs=$(nproc)
export MTOOLS_SKIP_CHECK=1

rocknix=39580f60ab8815971d4cdc4d7b3c742fa5ab6cf7

fetch() {   # file address sha256
    local f=$dir/$1
    [ -f "$f" ] || { curl -fSL --retry 3 -o "$f.part" "$2"; mv "$f.part" "$f"; }
    echo "$3  $f" | sha256sum -c --quiet
}

fresh() {   # directory archive: unpacked anew
    rm -rf "${dir:?}/$1"
    tar xf "$dir/$2" -C "$dir"
}

apply() {   # directory patches...
    local d=$dir/$1 p; shift
    for p; do patch -s -N -p1 -d "$d" < "$p"; done
}

sources() {
    fetch linux.tar.xz https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.5.tar.xz \
        8f293f83d54f0b7b9be56863ebc5e4ea79d73e530b4ae55c572be97ef39f0990
    fetch u-boot.tgz https://github.com/u-boot/u-boot/archive/refs/tags/v2026.01.tar.gz \
        03bb43c58d2343ee48dd191e0f181f0108425b179d84519add3a977071c3f654
    fetch firmware.tgz https://github.com/ARM-software/arm-trusted-firmware/archive/refs/tags/v2.12.0.tar.gz \
        30abf4da07418ad0f840369c3e64dc6a0bc6a936d53a213ce10783f3d1a3430f
    if [ ! -d "$dir/h700" ]; then
        rm -rf "$dir/h700.part"; mkdir "$dir/h700.part"
        curl -fSL --retry 3 "https://codeload.github.com/ROCKNIX/distribution/tar.gz/$rocknix" |
            tar xz -C "$dir/h700.part" --strip-components=3 --wildcards '*/projects/ROCKNIX/devices/H700/*' \
                '*/projects/ROCKNIX/packages/linux-firmware/kernel-firmware/extra-firmware/panels/*'
        mv "$dir/h700.part" "$dir/h700"
    fi
    local sum
    sum=$(cd "$dir/h700" && LC_ALL=C cat devices/H700/patches/linux/*.patch devices/H700/packages/u-boot-DDR4/patches/*.patch \
        packages/linux-firmware/kernel-firmware/extra-firmware/panels/anbernic,rg35xx-{plus,sp-v2}-panel.panel | sha256sum)
    [ "${sum%% *}" = da1163222e3256a98ea1e01818235e451b5e82c569305aa3a55d4418f0d1845f ] || { echo "build.sh: what comes from ROCKNIX is not what was tried" >&2; exit 1; }
}

firmware() {
    fresh arm-trusted-firmware-2.12.0 firmware.tgz
    make -s -C "$dir/arm-trusted-firmware-2.12.0" -j"$jobs" CROSS_COMPILE=$cross PLAT=sun50i_h616 DEBUG=0 bl31
}

boot() {
    fresh u-boot-2026.01 u-boot.tgz
    apply u-boot-2026.01 "$dir"/h700/devices/H700/packages/u-boot-DDR4/patches/*.patch "$here/u-boot-both-memories.patch"
    cp "$here/u-boot-2026.01.defconfig" "$dir/u-boot-2026.01/configs/omg_rg35xxsp_defconfig"
    make -s -C "$dir/u-boot-2026.01" CROSS_COMPILE=$cross omg_rg35xxsp_defconfig
    make -s -C "$dir/u-boot-2026.01" -j"$jobs" CROSS_COMPILE=$cross SCP=/dev/null \
        BL31="$dir/arm-trusted-firmware-2.12.0/build/sun50i_h616/release/bl31.bin"
}

kernel() {
    local k=$dir/linux-7.3.5
    fresh linux-7.3.5 linux.tar.xz
    apply linux-7.3.5 "$dir"/h700/devices/H700/patches/linux/*.patch "$here/linux-sun6i-dma-race.patch"
    cp "$dir"/h700/devices/H700/linux/dts/allwinner/* "$here"/omg-rg35xxsp-{a,b}.dts "$k/arch/arm64/boot/dts/allwinner/"
    # What starts the two kinds of screens is a part of the kernel.
    mkdir -p "$k/fw"
    cp -r "$dir/h700/packages/linux-firmware/kernel-firmware/extra-firmware/panels" "$k/fw/"
    echo 'dtb-$(CONFIG_ARCH_SUNXI) += omg-rg35xxsp-a.dtb omg-rg35xxsp-b.dtb' >> "$k/arch/arm64/boot/dts/allwinner/Makefile"
    cp "$here/linux-7.3.5.defconfig" "$k/arch/arm64/configs/omg_rg35xxsp_defconfig"
    make -s -C "$k" ARCH=arm64 CROSS_COMPILE=$cross omg_rg35xxsp_defconfig
    make -s -C "$k" -j"$jobs" ARCH=arm64 CROSS_COMPILE=$cross Image allwinner/omg-rg35xxsp-a.dtb allwinner/omg-rg35xxsp-b.dtb
}

# clang and not gcc: it makes jump tables of the emulators' long chains of `if`.
# The linker leads the calls for files through omg_bare_first.h, which measures them
# and sees to it that a save is on the card before it takes the old one's place.
arm=(clang --target=aarch64-linux-gnu -O3 -w -mcpu=cortex-a53 -mfix-cortex-a53-835769 -fomit-frame-pointer -static
    -DOMG_SDL2_HAL='"omg_bare_hal.h"' -I"$here/.." -Wl,--fix-cortex-a53-843419)
for f in fopen fclose fflush fread fwrite fsync openat renameat fstatat unlinkat; do arm+=("-Wl,--wrap=$f"); done
libs=(-lm -lpthread -lutil)

program() {
    # The compiler that makes the C may be another one than what the rest is built with.
    "${OMG_EMIT:-$omg}" --emit-c "$here/../omgos_sp.omg" "$dir/omgos.c"
    "${arm[@]}" -o "$dir/omgos" "$dir/omgos.c" "${libs[@]}"
    "$omg" "$here/card.omg" system "$dir/omgos" "$dir/system"
    gzip -9nf "$dir/system"
}

# OMG OS's own kernel, and its files: the same program and what starts the screens.
own() {
    local panels=$dir/h700/packages/linux-firmware/kernel-firmware/extra-firmware/panels
    "${arm[@]}" -s -DOMG_BARE_OS -o "$dir/omgos-own" "$dir/omgos.c" "${libs[@]}"
    OMG=$omg "$root/tools/os/kernel/arm/build.sh" "$dir/own"
    : > "$dir/empty"
    "$omg" "$root/tools/os/kernel/arm/root.omg" "$dir/own/system" 8 bin/init="$dir/omgos-own" tmp/.keep="$dir/empty" \
        usr/share/omg/screen-a="$panels/anbernic,rg35xx-plus-panel.panel" \
        usr/share/omg/screen-b="$panels/anbernic,rg35xx-sp-v2-panel.panel"
}

image() {
    local img=$dir/whole-card.img dt=$dir/linux-7.3.5/arch/arm64/boot/dts/allwinner
    local d="$img@@16M" files="$here/files"
    OMG="$omg" "$here/empty.sh" "$img"
    dd if="$dir/u-boot-2026.01/u-boot-sunxi-with-spl.bin" of="$img" bs=1024 seek=8 conv=notrunc status=none
    "$dir/u-boot-2026.01/tools/mkimage" -A arm64 -T script -C none -d "$here/start.cmd" "$dir/start.scr" > /dev/null
    mmd -i "$d" ::omgos ::omgos/own ::omgos/logs ::Roms ::Roms/GB ::Roms/GBC ::Roms/GBA ::save ::bios
    echo 'This file tells OMG OS that this is its card.' > "$dir/card.txt"
    mcopy -i "$d" "$dir/card.txt" "$dir/start.scr" "$files/choose.txt" ::omgos/
    mcopy -i "$d" "$dir/own/Image" ::omgos/own/kernel
    mcopy -i "$d" "$dir/own/system" ::omgos/own/system
    mcopy -i "$d" "$dir/linux-7.3.5/arch/arm64/boot/Image" ::omgos/kernel
    mcopy -i "$d" "$dt/omg-rg35xxsp-a.dtb" ::omgos/screen-a.dtb
    mcopy -i "$d" "$dt/omg-rg35xxsp-b.dtb" ::omgos/screen-b.dtb
    mcopy -i "$d" "$dir/system.gz" ::omgos/system
    mcopy -i "$d" "$files/licenses.txt" ::omgos/
    mcopy -i "$d" "$files/READ ME.txt" ::

    # Only the beginning of the partition holds something.
    local most=$((256 * 1048576)) out="$dir/omg-os-rg35xxsp.img"
    if ! cmp -s -i $most -n $(($(stat -c %s "$img") - most)) "$img" /dev/zero; then
        echo "build.sh: $img holds something beyond its first 256 MiB" >&2
        exit 1
    fi
    head -c $most "$img" > "$dir/head.img"
    head -c "$(($("$omg" "$here/card.omg" end "$dir/head.img") * 1048576))" "$dir/head.img" > "$out"
    rm -f "$dir/head.img" "${out%.img}.zip"
    (cd "$dir" && zip -9q "${out%.img}.zip" "${out##*/}")
    echo "$out: $(($(stat -c %s "$out") / 1048576)) MiB, sha256 $(sha256sum < "$out" | cut -d' ' -f1)"
    echo "${out%.img}.zip"
    rm -rf "$dir/update" "$dir/update.zip"
    mkdir -p "$dir/update/omgos/own"
    cp "$dir/start.scr" "$files/choose.txt" "$dir/update/omgos/"
    cp "$dir/system.gz" "$dir/update/omgos/system"
    cp "$dt/omg-rg35xxsp-a.dtb" "$dir/update/omgos/screen-a.dtb"
    cp "$dt/omg-rg35xxsp-b.dtb" "$dir/update/omgos/screen-b.dtb"
    cp "$dir/own/Image" "$dir/update/omgos/own/kernel"
    cp "$dir/own/system" "$dir/update/omgos/own/system"
    cp "$files/READ ME.txt" "$dir/update/"
    (cd "$dir/update" && zip -9qr ../update.zip .)
    echo "$dir/update.zip"
}

case $what in
    all) sources; firmware; boot; kernel; program; own; image ;;
    program) program; own; image ;;
    image) image ;;
    *) echo "build.sh: not known: $what" >&2; exit 2 ;;
esac
