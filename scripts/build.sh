#!/bin/bash
# Build the OMG native toolchain into bin/. The toolchain is one
# program, `omg`, plus the runtime files it adds to what it generates:
# x64/*.omg for machine code, omg_rt.h and raw_rt.h for C, omg_rt.js for
# JavaScript.
#
# On Linux and Windows (x86-64) nothing but OMG takes part: `omg`
# writes executables itself, its own included.
#
#     omg --build src/omg.omg bin/omg
#
# Two binaries are checked into bin/: `omg` (Linux x86-64) and
# `omg.exe` (Windows x86-64). On Linux x86-64 this script rebuilds
# both, since `omg` can write a Windows executable from anywhere. On
# Windows (run this from Git Bash, or use scripts/build.ps1 from
# PowerShell) it rebuilds omg.exe.
#
# On Linux on 64-bit ARM and on macOS the same happens, for a bin/omg that
# is not checked in: any other omg writes the first one, or it comes from a
# release.
#
#     omg --build src/omg.omg omg-arm64 --target linux-arm64
#     omg --build src/omg.omg omg-mac --target macos-arm64
#     omg --build src/omg.omg omg-mac --target macos-x64      # Intel's processors
#
# Windows on ARM runs the omg.exe for x86-64 that is checked in, and this
# replaces it with one for ARM.
#
# On every other system the build goes through C and needs a C compiler
# installed as `cc`:
#
#     omg --emit-c src/omg.omg omg.c     # OMG -> C
#     cc -O3 omg.c -o bin/omg -lm        # C -> executable
#
# `scripts/build.sh --target c` takes that route on the others too. A
# binary built through C, or for ARM or macOS, is for this machine; don't
# commit it back.
#
# The only question is which `omg` does the building:
#   1. Self-rebuild: bin/omg already runs here, so it builds its own
#      source.
#   2. Bootstrap: there is no usable bin/omg, and someone has built
#      the frozen Rust runtime (see rust/README.md), so
#      rust/target/release/omg runs omg.omg from source. This is the
#      route from source alone, and nothing in daily use takes it.
#
# src/omg.omg imports the compiler, the VM and the back ends
# (compiler.omg, vm.omg, native-x64.omg, native-c.omg, raw-c.omg,
# native-js.omg, plus the shared bytecode.omg and backend.omg), so that one file is
# the whole toolchain.
set -e

cd "$(dirname "$0")/.."

SRC_DIR=src
BIN_DIR=bin
mkdir -p "$BIN_DIR"

# Which system is this? Git Bash and MSYS2 mean "build a Windows
# program": the file is omg.exe.
case "$(uname -s)" in
    MINGW*|MSYS*) WINDOWS=1 ;;
    *) WINDOWS= ;;
esac

# What to build for. There is machine code for Linux, Windows and macOS;
# everything else goes through C.
TARGET=c
case "$(uname -sm)" in
    "Linux x86_64") TARGET=linux-x64 ;;
    "Linux aarch64") TARGET=linux-arm64 ;;
    "Darwin arm64") TARGET=macos-arm64 ;;
    "Darwin x86_64") TARGET=macos-x64 ;;
    MINGW*|MSYS*)
        # Git Bash is a program for x86-64, also on a computer with ARM.
        TARGET=windows-x64
        case "$PROCESSOR_IDENTIFIER" in ARM*) TARGET=windows-arm64 ;; esac
        ;;
esac
if [ "$1" = "--target" ]; then
    case "$2" in
        c) TARGET=c ;;
        "$TARGET") ;;
        *) echo "scripts/build.sh: can build for $TARGET or c here, not '$2'"; exit 1 ;;
    esac
elif [ -n "$1" ]; then
    echo "usage: scripts/build.sh [--target c]"
    exit 1
fi

if [ -n "$WINDOWS" ]; then
    EXE=.exe
    CC_CANDIDATES="gcc clang cc"
    LINK_FLAGS="-static -lm -lws2_32"
else
    EXE=
    CC_CANDIDATES="cc"
    LINK_FLAGS="-lm -ldl"
    # The same stack as `omg --build` asks for there.
    if [ "$(uname -s)" = Darwin ]; then
        LINK_FLAGS="$LINK_FLAGS -Wl,-stack_size,0x4000000"
    fi
fi
OMG_BIN="$BIN_DIR/omg$EXE"
RUST_OMG="rust/target/release/omg$EXE"

# A binary checked into bin/ for another system (the Linux one on
# macOS, say) exists and is executable but can't actually run, so "is
# the file there" isn't enough — ask it for its version and see
# whether the system will have it.
runs_here() {
    [ -x "$1" ] && "$1" --version >/dev/null 2>&1
}

CC=
if [ "$TARGET" = c ]; then
    for c in $CC_CANDIDATES; do
        if command -v "$c" >/dev/null 2>&1; then
            CC=$c
            break
        fi
    done
    if [ -z "$CC" ]; then
        echo "No C compiler found (looked for: $CC_CANDIDATES)."
        echo "  Linux:   install gcc or clang (e.g. apt install build-essential)"
        echo "  macOS:   xcode-select --install"
        echo "  Windows: install GCC or Clang from MinGW-w64 and put its bin"
        echo "           folder on PATH (for example: winget install"
        echo "           BrechtSanders.WinLibs.POSIX.UCRT, or MSYS2's"
        echo "           mingw-w64-ucrt-x86_64-gcc)."
        exit 1
    fi
fi

# A bin/omg from before the step it is needed for existed can run here
# and still be unable to build the toolchain, so ask it.
can_do() {
    runs_here "$1" && "$1" --help 2>/dev/null | grep -q -- "$2"
}
if [ "$TARGET" = c ]; then
    NEEDS=--emit-c
else
    NEEDS=$TARGET
fi

if can_do "$OMG_BIN" "$NEEDS"; then
    echo "[1/3] Self-rebuild: $OMG_BIN builds its own source"
    OMG=("$OMG_BIN")
elif [ -x "$RUST_OMG" ]; then
    echo "[1/3] Bootstrapping from the Rust runtime"
    echo "      (no $OMG_BIN that can do it on this host: $(uname -sm))"
    # The Rust runtime runs the driver from source. `--rust` picks its
    # Rust frontend to load omg.omg, which takes milliseconds; the
    # compile of the toolchain itself is still done by compiler.omg.
    OMG=("$RUST_OMG" --rust "$SRC_DIR/omg.omg")
else
    echo "There is no $OMG_BIN that runs on this host ($(uname -sm))."
    echo "On Linux on ARM and on macOS take one from a release, or let another"
    echo "computer write it; on other systems make it from generated C:"
    echo "docs/01-quickstart.md, \"Linux on ARM\", \"macOS\" and \"Other systems\"."
    echo "(Or build the frozen Rust runtime: rust/README.md.)"
    exit 1
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# The driver reads the runtime files from the directory it lives in and
# builds them into what it generates. Those for C and JavaScript are
# copied now, so that the C route below has the new ones. Those for
# machine code wait until the build is through: until then the driver at hand
# goes with the ones beside it, because the new ones may need a back end
# that it does not have yet. (When bootstrapping, the driver runs from
# src/ and reads the originals there.)
echo "[2/3] Installing runtime files"
cp "$SRC_DIR/runtime/omg_rt.h"  "$BIN_DIR/omg_rt.h"
cp "$SRC_DIR/runtime/raw_rt.h"  "$BIN_DIR/raw_rt.h"
cp "$SRC_DIR/runtime/omg_rt.js" "$BIN_DIR/omg_rt.js"
if [ -d "std" ]; then
    rm -rf "$BIN_DIR/std"
    mkdir -p "$BIN_DIR/std"
    cp std/*.omg "$BIN_DIR/std/"
    # Its toolkit is in tools/, which is found from std/ and not from bin/std/.
    # (`omg` looks in both; in a release bin/tools/ is there: scripts/release.sh.)
    rm "$BIN_DIR/std/ui.omg"
fi

if [ "$TARGET" = c ]; then
    echo "[3/3] Building omg$EXE with $CC"
    "${OMG[@]}" --emit-c "$SRC_DIR/omg.omg" "$WORK/omg.c"
    # -O3 unlocks aggressive inlining of the OMG runtime helpers (omg_eq,
    # omg_index, omg_dict_find, etc.) which compound in the VM's dispatch
    # chain. The generated file is a single translation unit with omg_rt.h
    # pasted in, so -flto would add build time and nothing else.
    # Build to a temp name and move into place: when self-rebuilding, the
    # target is the very program that just ran, and some systems refuse to
    # overwrite a busy executable.
    # shellcheck disable=SC2086
    "$CC" -O3 -w "$WORK/omg.c" -o "$WORK/omg-new$EXE" $LINK_FLAGS
    mv -f "$WORK/omg-new$EXE" "$OMG_BIN"
else
    echo "[3/3] Building omg$EXE"
    # Twice. The first pass is the new source built by whatever `omg`
    # was at hand, on the runtime it came with; the second is the new
    # source and the new runtime, built by itself, which is what gets
    # installed. A third pass would write the same bytes: tests/parity.sh
    # checks exactly that.
    mkdir -p "$WORK/stage1/x64"
    cp "$SRC_DIR"/runtime/x64/*.omg "$WORK/stage1/x64/"
    "${OMG[@]}" --build "$SRC_DIR/omg.omg" "$WORK/stage1/omg$EXE" --target "$TARGET" >/dev/null
    # Build to a temp name and move into place: the target may be the
    # very program that started this, and some systems refuse to
    # overwrite a busy executable.
    "$WORK/stage1/omg$EXE" --build "$SRC_DIR/omg.omg" "$WORK/omg-new$EXE" --target "$TARGET" >/dev/null
    if [ "$TARGET" = linux-x64 ]; then
        # The checked-in omg.exe: the same source, built for Windows.
        echo "      and omg.exe"
        "$WORK/stage1/omg" --build "$SRC_DIR/omg.omg" "$WORK/omg-new.exe" --target windows-x64 >/dev/null
        mv -f "$WORK/omg-new.exe" "$BIN_DIR/omg.exe"
        scripts/sources-hash.sh > "$BIN_DIR/SOURCES-windows.sha256"
    fi
    mv -f "$WORK/omg-new$EXE" "$OMG_BIN"
fi
rm -rf "$BIN_DIR/x64"
mkdir -p "$BIN_DIR/x64"
cp "$SRC_DIR"/runtime/x64/*.omg "$BIN_DIR/x64/"

# Earlier versions of the toolchain were four binaries. `omg` does all
# of it now; clear out leftovers from an older build.
rm -f "$BIN_DIR/omgc" "$BIN_DIR/omgcc" "$BIN_DIR/omgjs"

# Record which sources each binary was built from, so that
# check-bin.sh (and CI) can tell when a checked-in binary has fallen
# behind src/. One stamp per binary: SOURCES.sha256 for
# `omg`, SOURCES-windows.sha256 for `omg.exe`.
if [ -n "$WINDOWS" ]; then
    scripts/sources-hash.sh > "$BIN_DIR/SOURCES-windows.sha256"
else
    scripts/sources-hash.sh > "$BIN_DIR/SOURCES.sha256"
fi

echo
echo "Native toolchain in $BIN_DIR:"
ls -la "$BIN_DIR/"
echo
if [ -n "$WINDOWS" ]; then
    echo "Run a program with:    bin\\omg.exe foo.omg"
    echo "Build an executable:   bin\\omg.exe --build foo.omg"
else
    echo "Run a program with:    $BIN_DIR/omg foo.omg"
    echo "Build an executable:   $BIN_DIR/omg --build foo.omg"
fi
