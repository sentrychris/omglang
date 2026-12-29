#!/bin/bash
# scripts/install.sh and install.ps1, which people run with one line to get OMG: with a
# release made of what is in bin/, on a web server of this computer. The files of a real
# release are tried by scripts/check-release.sh.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

section "Getting OMG (scripts/install.sh, install.ps1)"

GET_W="$TMPDIR_TEST/get omg"
mkdir -p "$GET_W/site/latest/download" "$GET_W/home"
case "$(uname -sm)" in
    "Linux x86_64") GET_KIND=linux-x64 ;;
    "Linux aarch64") GET_KIND=linux-arm64 ;;
    "Darwin arm64") GET_KIND=macos-arm64 ;;
    MINGW*|MSYS*) GET_KIND=windows-x64 ;;
    *) GET_KIND= ;;
esac
if command -v sha256sum >/dev/null 2>&1; then GET_SHA="sha256sum"; else GET_SHA="shasum -a 256"; fi

# get_release VERSION: as scripts/release.sh packs it, with a file that says which it is.
get_release() {
    local name="omg-$1-$GET_KIND" at="$GET_W/site/latest/download"
    rm -rf "$GET_W/make" "$at"
    mkdir -p "$GET_W/make/$name/bin" "$at"
    cp -R "$REPO_ROOT/bin/std" "$REPO_ROOT/bin/x64" "$GET_W/make/$name/bin/"
    cp "$OMG_NATIVE" "$GET_W/make/$name/bin/"
    echo "$1" > "$GET_W/make/$name/which"
    if [ "$GET_KIND" = windows-x64 ]; then
        (cd "$GET_W/make" && "$SYSTEMROOT/System32/tar.exe" -a -cf "$name.zip" "$name") && mv "$GET_W/make/$name.zip" "$at/"
    else
        tar -C "$GET_W/make" -czf "$at/$name.tar.gz" "$name"
    fi
    # Others that are in a release, before and behind it.
    (cd "$at" && echo x > omg-1.0.0-c.tar.gz && echo x > "omg-os-$1.zip" && $GET_SHA -- * > SHA256SUMS)
}

# get_omg [NAME=VALUE...]: the script, by a person whose home is "$GET_W/home".
if [ "$GET_KIND" = windows-x64 ]; then
    GET_DIR="$GET_W/home/omg"
    GET_OMG="$GET_DIR/bin/omg.exe"
    get_omg() {
        env LOCALAPPDATA="$(cygpath -w "$GET_W/home")" OMG_RELEASES="$GET_URL" OMG_KEEP_PATH=1 "$@" \
            powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass \
            -Command "Get-Content -Raw '$(cygpath -w "$REPO_ROOT/scripts/install.ps1")' | iex" 2>&1 | tr -d '\r'
    }
else
    GET_DIR="$GET_W/home/.omg"
    GET_OMG="$GET_W/home/.local/bin/omg"
    get_omg() { env HOME="$GET_W/home" OMG_RELEASES="$GET_URL" "$@" sh < "$REPO_ROOT/scripts/install.sh" 2>&1; }
fi

if [ -z "$GET_KIND" ]; then
    echo "  (there is no finished omg for this system)"
elif ! command -v curl >/dev/null 2>&1; then
    echo "  (not tried: there is no curl here)"
else
    get_release 1.0.0
    # A port that is free: the server says which one it has.
    cat > "$GET_W/serve.omg" <<OMG
;;;omg
import "$REPO_ROOT/tools/lib/http.omg" as http
alloc s := tcp_listen("127.0.0.1", 0)
alloc local := tcp_local(s)
alloc port := int(local[str_find(local, ":") + 1:])
tcp_close(s)
alloc h := file_open(args[2] + ".new", "w")
file_write(h, "" + port)
file_close(h)
file_rename(args[2] + ".new", args[2])
alloc app := http.server({port: port, log: false})
app.files("/", args[1], {})
app.listen()
OMG
    "$OMG_NATIVE" "$GET_W/serve.omg" "$GET_W/site" "$GET_W/port" > "$GET_W/serve.log" 2>&1 &
    GET_SERVER=$!
    for _ in $(seq 100); do [ -f "$GET_W/port" ] && break; sleep 0.1; done
    GET_URL="http://127.0.0.1:$(cat "$GET_W/port" 2>/dev/null)"
    for _ in $(seq 50); do curl -s -o /dev/null "$GET_URL/latest/download/SHA256SUMS" && break; sleep 0.1; done

    out=$(get_omg)
    assert_eq "the first time: the newest version" "1.0.0" "$(cat "$GET_DIR/which" 2>&1)"
    assert_eq "it says which" "OMG 1.0.0 for $GET_KIND" "$(printf '%s\n' "$out" | head -n 1)"
    printf 'import "std/str" as str\nemit str.upper("hello")\n' > "$GET_W/hello.omg"
    assert_eq "omg runs from there, and finds its library" "HELLO" "$("$GET_OMG" "$GET_W/hello.omg" 2>&1 | tr -d '\r')"

    get_release 1.10.0
    echo mine > "$GET_DIR/bin/old-file"
    get_omg > "$GET_W/log"
    assert_eq "again: the next version" "1.10.0" "$(cat "$GET_DIR/which" 2>&1)"
    assert_eq "nothing of the old one is left" "bin which" "$(ls "$GET_DIR" | xargs)$([ -e "$GET_DIR/bin/old-file" ] && echo " and old-file")"
    assert_eq "omg still runs" "HELLO" "$("$GET_OMG" "$GET_W/hello.omg" 2>&1 | tr -d '\r')"

    get_release 2.0.0
    for f in "$GET_W/site/latest/download/omg-2.0.0-$GET_KIND".*; do echo damaged >> "$f"; done
    out=$(get_omg)
    assert_contains "a damaged file is not installed" "is not what the release says it is" "$out"
    assert_eq "and what was there stays" "1.10.0" "$(cat "$GET_DIR/which" 2>&1)"

    mkdir -p "$GET_W/photos" && echo picture > "$GET_W/photos/cat"
    get_release 2.0.0
    where="$GET_W/photos"
    [ -z "$OMG_WINDOWS" ] || where=$(cygpath -w "$where")
    out=$(get_omg OMG_DIR="$where")
    assert_contains "a folder with something else in it is not touched" "is there and is no OMG" "$out"
    assert_eq "its files are still there" "picture" "$(cat "$GET_W/photos/cat" 2>&1)"
    out=$(get_omg OMG_VERSION=3.0.0)
    assert_eq "a version that does not exist changes nothing" "1.10.0" "$(cat "$GET_DIR/which" 2>&1)"

    if [ "$GET_KIND" != windows-x64 ]; then
        # Half of the script, as when the line breaks down in the middle of it.
        size=$(wc -c < "$REPO_ROOT/scripts/install.sh")
        for part in 3 5 9; do
            head -c $((size * part / 10)) "$REPO_ROOT/scripts/install.sh" |
                env HOME="$GET_W/home" OMG_RELEASES="$GET_URL" sh > /dev/null 2>&1
        done
        assert_eq "a part of the script does nothing" "1.10.0" "$(cat "$GET_DIR/which" 2>&1)"
        rm "$GET_W/home/.local/bin/omg" && echo mine > "$GET_W/home/.local/bin/omg"
        out=$(get_omg)
        assert_contains "a program of the same name stays, and is told" "was left as it is" "$out"
        assert_eq "it is as it was" "mine" "$(cat "$GET_W/home/.local/bin/omg")"
        assert_contains "it says how to find omg in every folder" 'export PATH="$HOME/.local/bin:$PATH"' "$out"
    fi
    # On Windows a program that was told to end can be waited for without end.
    if type stop_program >/dev/null 2>&1; then stop_program "$GET_SERVER"; else kill "$GET_SERVER" 2>/dev/null; wait "$GET_SERVER" 2>/dev/null; fi
fi
