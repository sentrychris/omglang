#!/bin/bash
# Try the files that scripts/release.sh made, the way someone who
# downloaded them would: check the checksums, unpack the archive for this
# system in a folder of its own, and run and build programs with nothing
# but what was in it.
#
# Usage: scripts/check-release.sh [--c]
#   --c   try the C archive, also where there is one for this system
#
# Works on Linux, on macOS and in Git Bash on Windows, and does not use
# the repository around it. Systems without an archive of their own get
# the C one, and need a C compiler. The OS image is booted where there is
# a qemu-system-x86_64; OMG_OS_REQUIRE_QEMU=1 makes it an error if there
# is none.
set -u

DIST=$(cd "$(dirname "$0")/../dist" && pwd) || exit 1
FAILED=0
ok() { echo "  ok    $1"; }
bad() { echo "  FAIL  $1"; [ -z "${2:-}" ] || printf '%s\n' "$2" | sed 's/^/        /'; FAILED=1; }
# same NAME WANTED GOT
same() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "wanted: $2
got:    $3"; fi; }

# Unpack a zip file here. Git Bash has no unzip, but Windows has a tar
# that reads zip files. Its own tar, which comes first in PATH, does not.
WINDOWS_TAR="${SYSTEMROOT:-}/System32/tar.exe"
unpack_zip() {
    if command -v unzip >/dev/null 2>&1; then
        unzip -q "$1"
    elif [ -x "$WINDOWS_TAR" ]; then
        "$WINDOWS_TAR" -xf "$(cygpath -w "$1")"
    else
        echo "there is neither unzip nor the tar of Windows here"
        return 1
    fi
}

if command -v sha256sum >/dev/null 2>&1; then SHA="sha256sum"; else SHA="shasum -a 256"; fi

# With a space in it: people do unpack things into such folders.
WORK="$(mktemp -d)/omg release"
mkdir -p "$WORK"
trap 'rm -rf "$(dirname "$WORK")"' EXIT

echo "== Checksums"
if out=$(cd "$DIST" && $SHA -c SHA256SUMS 2>&1); then
    ok "$(printf '%s\n' "$out" | wc -l | tr -d ' ') files are what SHA256SUMS says"
else
    bad "SHA256SUMS" "$out"
fi
for f in "$DIST"/*; do
    name=$(basename "$f")
    case "$name" in SHA256SUMS|notes.md|publish) continue ;; esac
    grep -q "[ *]$name\$" "$DIST/SHA256SUMS" || bad "$name is not in SHA256SUMS"
done

cd "$WORK" || exit 1
KIND=c
EXE=
case "$(uname -sm)" in
    "Linux x86_64") KIND=linux-x64 ;;
    "Linux aarch64") KIND=linux-arm64 ;;
    "Darwin arm64") KIND=macos-arm64 ;;
    "Darwin x86_64") KIND=macos-x64 ;;
    MINGW*|MSYS*)
        KIND=windows-x64 EXE=.exe
        case "${PROCESSOR_IDENTIFIER:-}" in ARM*) KIND=windows-arm64 ;; esac
        ;;
esac
[ "${1:-}" != --c ] || KIND=c
case "$KIND" in
    windows-*) unpack_zip "$DIST"/omg-*-"$KIND".zip ;;
    *) tar -xzf "$DIST"/omg-*-"$KIND".tar.gz ;;
esac || { echo "  FAIL  the archive for this system cannot be unpacked"; exit 1; }
FOLDER=$(ls)
VERSION=${FOLDER#omg-}
VERSION=${VERSION%-"$KIND"}
echo "== $FOLDER"
cd "$FOLDER" || exit 1

if [ "$KIND" = c ]; then
    LIBS=
    [ "$(uname -s)" != Linux ] || LIBS=-ldl
    # shellcheck disable=SC2086
    if out=$(cc -O3 -w omg.c -o bin/omg -lm $LIBS 2>&1); then ok "omg.c compiles"; else bad "omg.c compiles" "$out"; fi
    # Without -O1, which takes minutes: this looks whether it works, not how fast.
    # shellcheck disable=SC2086
    if out=$(cc -O0 -w omg-debug.c -o bin/omg-debug -lm $LIBS 2>&1); then ok "omg-debug.c compiles"; else bad "omg-debug.c compiles" "$out"; fi
    # There is one that omg runs, and this one, which takes its place.
    case "$(bin/omg-pkg --help 2>&1)" in *"packages for projects"*) ok "omg-pkg runs as it is" ;; *) bad "omg-pkg runs as it is" "$(bin/omg-pkg --help 2>&1)" ;; esac
    # shellcheck disable=SC2086
    if out=$(cc -O0 -w omg-pkg.c -o bin/omg-pkg -lm $LIBS 2>&1); then ok "omg-pkg.c compiles"; else bad "omg-pkg.c compiles" "$out"; fi
fi
PATH="$PWD/bin:$PATH"
same "omg --version" "omg $VERSION" "$(omg --version 2>&1 | tr -d '\r')"

cat > hello.omg <<'OMG'
;;;omg
import "std/str" as str
proc greet(name) {
    return f"Hello, {str.to_upper(name)}! {2.0 ** 0.5}"
}
for name in args[1:] {
    emit greet(name)
}
OMG
WANTED="Hello, ADA! 1.4142135623730951"
same "a program with an import runs" "$WANTED" "$(omg hello.omg Ada 2>&1 | tr -d '\r')"
omg --build hello.omg hello$EXE >build.log 2>&1 || bad "omg --build" "$(cat build.log)"
mkdir elsewhere && mv hello$EXE elsewhere/
same "built, it runs on its own" "$WANTED" "$(elsewhere/hello$EXE Ada 2>&1 | tr -d '\r')"
if command -v node >/dev/null 2>&1; then
    omg --emit-js hello.omg hello.js >js.log 2>&1 || bad "omg --emit-js" "$(cat js.log)"
    same "as JavaScript" "$WANTED" "$(node hello.js Ada 2>&1 | tr -d '\r')"
fi
if [ "$KIND" != c ]; then
    if omg --build hello.omg other --target windows-x64 >other.log 2>&1 &&
        omg --build hello.omg other-win-arm --target windows-arm64 >>other.log 2>&1 &&
        omg --build hello.omg other-arm --target linux-arm64 >>other.log 2>&1 &&
        omg --build hello.omg other-mac --target macos-arm64 >>other.log 2>&1 &&
        omg --build hello.omg other-mac-x64 --target macos-x64 >>other.log 2>&1 &&
        omg --build hello.omg other-linux --target linux-x64 >>other.log 2>&1; then
        ok "it builds for Windows, Linux and macOS"
    else
        bad "it builds for Windows, Linux and macOS" "$(cat other.log)"
    fi
fi
# A window that is drawn once, for which no screen is needed.
cat > window.omg <<'OMG'
;;;omg
import "std/ui" as ui
alloc win := ui.Window("Release")
win.show(ui.set(ui.Column([ui.Label("It works"), ui.Button("Good")]), {pad: 16}))
win.tick()
ui.save_picture(win, "window.png")
emit f"{win.w > 100} {win.h > 40} {file_exists("window.png")}"
OMG
same "a program with a window, and the fonts for it" "true true true" "$(OMG_SCALE=1 omg window.omg 2>&1 | tr -d '\r')"
# A package from a folder, which needs nothing from outside.
export XDG_CONFIG_HOME="$WORK/config" XDG_CACHE_HOME="$WORK/cache" APPDATA="$WORK/config" LOCALAPPDATA="$WORK/cache"
if out=$(omg-pkg new greeter 2>&1 && omg-pkg new --program party 2>&1 && cd party && omg-pkg add --path ../greeter 2>&1); then
    printf ';;;omg\nimport "packages/greeter" as greeter\nemit greeter.hello("Ada")\n' > party/main.omg
    same "omg-pkg makes packages, and uses them" "Hello, Ada" "$(cd party && omg main.omg 2>&1 | tr -d '\r')"
else
    bad "omg-pkg makes packages, and uses them" "$out"
fi
# The language server answers an editor, and knows the standard library beside it.
cat > ask.omg <<'OMG'
;;;omg
import "std/json" as json
import "std/process" as process
proc message(m: Dict): String {
    alloc text := json.stringify({jsonrpc: "2.0", **m})
    return f"Content-Length: {length(to_bytes(text))}\r\n\r\n{text}"
}
alloc doc := {uri: "file:///nowhere/a.omg", languageId: "omg", version: 1, text: ";;;omg\nimport \"std/list\" as list\nemit list.reverse([1, 2])\n"}
alloc said := process.run(args[1:], {timeout_ms: 60000, input: message({id: 1, method: "initialize", params: {rootUri: none, capabilities: {}}}) +
    message({method: "initialized", params: {}}) + message({method: "textDocument/didOpen", params: {textDocument: doc}}) +
    message({id: 2, method: "textDocument/hover", params: {textDocument: doc, position: {line: 2, character: 12}}}) +
    message({id: 3, method: "shutdown"}) + message({method: "exit"})})
emit f"{said.code} {str_find(said.stdout, "proc reverse(") > 0}"
OMG
same "omg-lsp tells an editor what a name is" "0 true" "$(omg ask.omg omg-lsp 2>&1 | tr -d '\r')"
printf ';;;omg\nproc twice(amount) {\n    return amount * 2\n}\nemit twice(21)\n' > steps.omg
steps() { # steps WHAT [OPTION]
    local out
    out=$(omg-debug ${2:-} --go -b twice -c amount -c go steps.omg 2>&1 </dev/null)
    case "$out" in
        *"does not let this user"*) echo "  (omg-debug: no program may hold another one here)" ;;
        *21*42*) ok "omg-debug stops in a proc and shows a variable$1" ;;
        *) bad "omg-debug stops in a proc and shows a variable$1" "$out" ;;
    esac
}
steps ""
[ "$KIND" != linux-x64 ] || steps ", in the interpreter" --vm
if omg examples/hello_world.omg >example.log 2>&1; then ok "examples/hello_world.omg runs"; else bad "examples/hello_world.omg runs" "$(cat example.log)"; fi

# The rest is the same on every system, so it is enough where the tools
# for it are.
cd "$WORK" || exit 1
if ls "$DIST"/omg-language-support-*.vsix >/dev/null 2>&1; then
    echo "== VS Code extension"
    file=$(ls "$DIST"/omg-language-support-*.vsix)
    wanted=$(basename "$file" .vsix)
    wanted=${wanted#omg-language-support-}
    mkdir extension-files
    out=$(cd extension-files && unpack_zip "$file" 2>&1) || bad "it can be unpacked" "$out"
    got=$(sed -n 's/^  "version": "\(.*\)",.*$/\1/p' \
        extension-files/extension/package.json)
    same "its version is the one in its name" "$wanted" "$got"
fi

# boots NAME MEMORY LINE WHAT: the image in this archive starts, passes its
# self-test, and says LINE.
boots() {
    local out image machine
    out=$(unpack_zip "$DIST/$1.zip" 2>&1) || bad "it can be unpacked" "$out"
    image="$WORK/$1/omgos.vhd"
    same "the image has a boot sector" "55aa" "$(od -An -tx1 -j510 -N2 "$image" | tr -d ' \n')"
    if ! command -v "$qemu" >/dev/null 2>&1; then
        if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
            bad "it boots" "there is no $qemu here"
        else
            echo "  (not booted: no $qemu here)"
        fi
        return
    fi
    : > boot.log
    "$qemu" -m "$2" -display none -vga std -drive "format=raw,file=$image" -serial file:boot.log -monitor none &
    machine=$!
    for _ in $(seq 1 "${OMG_OS_BOOT_TIMEOUT:-60}"); do
        grep -q '^\[SELFTEST\] RESULT FAIL' boot.log && break
        grep -q "$3" boot.log && break
        kill -0 "$machine" 2>/dev/null || break
        sleep 1
    done
    kill "$machine" 2>/dev/null
    wait "$machine" 2>/dev/null
    if grep -q '^\[SELFTEST\] RESULT PASS' boot.log && grep -q "$3" boot.log; then
        ok "$4"
    else
        bad "$4" "$(tail -n 15 boot.log)"
    fi
}

qemu="${QEMU:-qemu-system-x86_64}"
if ls "$DIST"/omg-os-kernel-*.zip >/dev/null 2>&1; then
    version=$(ls "$DIST"/omg-os-kernel-*.zip)
    version=${version##*/omg-os-kernel-}
    version=${version%.zip}

    echo "== OMG OS"
    boots "omg-os-$version" 512M '^init: desktop: up after' "it boots, its self-test passes, and the desktop comes up"

    same "the licences that have to go with it are there" "AV1-PATENTS.txt ibt-LICENSE.txt iwlwifi-LICENSE.txt mt7601u-LICENSE.txt" "$(ls "$WORK/omg-os-$version/licenses" 2>&1 | xargs)"

    echo "== The kernel of OMG OS"
    boots "omg-os-kernel-$version" 128M '^\[SELFTEST\] RESULT PASS' "it boots, and its self-test passes"
else
    echo "== OMG OS: not in this release (release.sh --no-os)"
fi

echo
if [ "$FAILED" = 0 ]; then
    echo "The release works on $(uname -sm)."
else
    echo "The release does not work on $(uname -sm)."
fi
exit "$FAILED"
