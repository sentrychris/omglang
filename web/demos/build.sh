#!/bin/bash
# Build the programs that run in the pages of the OMG site as WebAssembly.
#
#     web/demos/build.sh OUT-DIR [doom] [gb] [transformer]
#
# `omg --emit-c` writes each program as C and Emscripten makes WebAssembly of
# it. OUT-DIR gets NAME.js and NAME.wasm.gz, which belong into the site's
# assets/apps/. EMSDK is the folder of Emscripten's own installer; 7.0.5 is
# the version that was used, and Ubuntu's 3.1.6 is too old.
#
# After a new build, change BUILD in the site's assets/omg-app-worker.js.
# Without that a browser puts old and new files together.
set -e
cd "$(dirname "$0")/../.."
root=$PWD
out=${1:?the folder for the results}
shift
[ $# -gt 0 ] || set -- doom gb transformer
emcc=${EMCC:-${EMSDK:?the folder of Emscripten}/upstream/emscripten/emcc}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$out"

# build NAME PROGRAM [flags for the linker]
build() {
    local name=$1 program=$2
    shift 2
    echo "Building $name from $program ..."
    bin/omg --emit-c "$program" "$work/$name.c"
    # The paths of this computer have no place in a public file.
    sed -i "s|$root/||g" "$work/$name.c"
    "$emcc" -O2 -w -c -sSUPPORT_LONGJMP=wasm -Iweb/demos -include web/demos/omg_web_shim.h \
        -DOMG_SDL2_HAL='"omg_web_hal.h"' "$work/$name.c" -o "$work/$name.o"
    "$emcc" -O2 "$work/$name.o" -o "$work/$name.js" "$@" \
        -sSUPPORT_LONGJMP=wasm -sALLOW_MEMORY_GROWTH=1 -sINITIAL_MEMORY=67108864 \
        -sSTACK_SIZE=16777216 -sENVIRONMENT=worker,node -sMODULARIZE=1 \
        -sEXPORT_NAME=OmgApp -sEXIT_RUNTIME=1 -sFORCE_FILESYSTEM=1 \
        -sEXPORTED_RUNTIME_METHODS=FS \
        -sINCOMING_MODULE_JS_API=wasmBinary,arguments,thisProgram,print,printErr,onExit,preRun
    cp "$work/$name.js" "$out/"
    gzip -9nc "$work/$name.wasm" > "$out/$name.wasm.gz"
}

# A program that sleeps or waits for keys has to hand the thread back to the
# browser meanwhile, which Asyncify does. It costs speed, so the one that only
# computes goes without.
waits=(-sASYNCIFY -sASYNCIFY_STACK_SIZE=65536)
for name in "$@"; do
    case $name in
        doom) build doom tools/doom/omgdoom.omg "${waits[@]}" ;;
        gb)   build gb tools/gb/omggb.omg "${waits[@]}" ;;
        # Not gpt: ad blockers stop every gpt.js, as Google's advertisements have one.
        transformer) build transformer web/demos/gpt.omg ;;
        *)    echo "No program $name: doom, gb or transformer"; exit 2 ;;
    esac
done
ls -l "$out"
