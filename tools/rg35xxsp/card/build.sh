#!/usr/bin/env bash
# build.sh: makes the first card for the RG35XXSP, from the sources up.
#
#   tools/rg35xxsp/card/build.sh DIR            everything, into DIR (about 15 minutes, 5 GB)
#   tools/rg35xxsp/card/build.sh DIR program    only what is written in OMG, and the image again
#
# DIR/first-card.zip is for Windows: the image, and the script that writes it.
# CARD_BYTES says how large the card is; the one that this was made for is 64 GB.
#
# Debian and Ubuntu: gcc-aarch64-linux-gnu clang make bison flex bc swig
# python3-dev python3-setuptools libssl-dev libgnutls28-dev mtools zip patch
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../../.." && pwd)
[ $# -ge 1 ] || { sed -n '2,11p' "$0"; exit 2; }
mkdir -p "$1"
dir=$(cd "$1" && pwd)
what=${2:-all}
omg=${OMG:-$root/bin/omg}
bytes=${CARD_BYTES:-62534975488}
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
# This Cortex-A53 needs two repairs from the tools: 835769 and 843419.
arm=(clang --target=aarch64-linux-gnu -O3 -w -mcpu=cortex-a53 -mfix-cortex-a53-835769 -fomit-frame-pointer -static
    -DOMG_SDL2_HAL='"omg_bare_hal.h"' -I"$here/.." -Wl,--fix-cortex-a53-843419)
for f in fopen fclose fflush fread fwrite fsync openat renameat fstatat unlinkat; do arm+=("-Wl,--wrap=$f"); done
libs=(-lm -lpthread -lutil)

program() {
    "$omg" --emit-c "$here/../omgos_sp.omg" "$dir/omgos.c"
    "${arm[@]}" -o "$dir/omgos" "$dir/omgos.c" "${libs[@]}"
    "$omg" "$here/card.omg" system "$dir/omgos" "$dir/system"
    gzip -9nf "$dir/system"
}

image() {
    local img=$dir/whole-card.img start=32768 dt=$dir/linux-7.3.5/arch/arm64/boot/dts/allwinner
    local d="$img@@16M" files="$here/files"
    rm -f "$img"
    "$omg" "$here/card.omg" table "$img" $start $((bytes / 512 - start))
    truncate -s "$bytes" "$img"
    dd if="$dir/u-boot-2026.01/u-boot-sunxi-with-spl.bin" of="$img" bs=1024 seek=8 conv=notrunc status=none
    "$dir/u-boot-2026.01/tools/mkimage" -A arm64 -T script -C none -d "$here/start.cmd" "$dir/start.scr" > /dev/null
    mformat -i "$d" -F -H $start -c "${CLUSTER:-64}" -v OMGOS ::
    mmd -i "$d" ::omgos ::omgos/logs ::Roms ::Roms/GB ::Roms/GBC ::Roms/GBA ::save ::bios
    echo 'This file tells OMG OS that this is its card.' > "$dir/card.txt"
    mcopy -i "$d" "$dir/card.txt" "$dir/start.scr" ::omgos/
    mcopy -i "$d" "$dir/linux-7.3.5/arch/arm64/boot/Image" ::omgos/kernel
    mcopy -i "$d" "$dt/omg-rg35xxsp-a.dtb" ::omgos/screen-a.dtb
    mcopy -i "$d" "$dt/omg-rg35xxsp-b.dtb" ::omgos/screen-b.dtb
    mcopy -i "$d" "$dir/system.gz" ::omgos/system
    mcopy -i "$d" "$files/licenses.txt" ::omgos/
    mcopy -i "$d" "$files/READ ME.txt" ::

    # Only the beginning of the card holds something.
    local out="$dir/OMG OS card" sum
    if ! cmp -s -i 134217728 -n $((bytes - 134217728)) "$img" /dev/zero; then
        echo "build.sh: $img holds something beyond its first 128 MiB" >&2
        exit 1
    fi
    rm -rf "$out"; mkdir "$out"
    head -c 134217728 "$img" > "$dir/head.img"
    head -c "$(($("$omg" "$here/card.omg" end "$dir/head.img") * 1048576))" "$dir/head.img" > "$out/card.img"
    rm "$dir/head.img"
    sum=$(sha256sum "$out/card.img")
    sed -e "s/^\\\$wantHash = '.*'/\$wantHash = '${sum%% *}'/" -e "s/^\\(\\\$wantSize = \\[int64\\]\\).*/\\1$bytes/" \
        -e 's/\r*$/\r/' "$here/windows/write-card.ps1" > "$out/write-card.ps1"
    sed 's/\r*$/\r/' "$here/windows/Write card.cmd" > "$out/Write card.cmd"
    rm -f "$dir/first-card.zip"
    (cd "$dir" && zip -9qr first-card.zip "OMG OS card")
    echo "card.img: $(($(stat -c %s "$out/card.img") / 1048576)) MiB, sha256 ${sum%% *}"
    echo "$dir/first-card.zip"
}

case $what in
    all) sources; firmware; boot; kernel; program; image ;;
    program) program; image ;;
    *) echo "build.sh: not known: $what" >&2; exit 2 ;;
esac
