#!/bin/bash
# Install the packages of a release in dist/ with the package managers of this
# system, use omg, and take it away again: apt, dnf and makepkg (in containers),
# brew, winget, Scoop, and the installers that need only one line.
#
# This changes the system it runs on, and gets some of those programs from the
# web. It is for the machines of .github/workflows/release.yml, and asks for
# --yes anywhere else.
#
# Usage: scripts/check-packages.sh [--yes]
set -u

if [ "${GITHUB_ACTIONS:-}" != true ] && [ "${1:-}" != --yes ]; then
    echo "scripts/check-packages.sh installs things on this computer. If that is wanted, say --yes." >&2
    exit 1
fi
cd "$(dirname "$0")/.." || exit 1
DIST=$PWD/dist
FAILED=0
ok() { echo "  ok    $1"; }
bad() { echo "  FAIL  $1"; [ -z "${2:-}" ] || printf '%s\n' "$2" | tail -n 40 | sed 's/^/        /'; FAILED=1; }
# try NAME COMMAND...
try() {
    local name=$1 out
    shift
    if out=$("$@" 2>&1); then ok "$name"; else bad "$name" "$out"; return 1; fi
}

VERSION=$(sed -n 's/^.*[ *]omg-\(.*\)-linux-x64\.tar\.gz$/\1/p' "$DIST/SHA256SUMS")
SAYS="omg-native-build: v$VERSION"
WORK=$(mktemp -d)
PORT=8123
AT=http://127.0.0.1:$PORT

# The files are not at GitHub yet, so these lists name a server of this computer.
mkdir "$WORK/files"
cp "$DIST"/omg-"$VERSION"-* "$DIST"/omglang* "$DIST/SHA256SUMS" scripts/install.sh scripts/install.ps1 "$WORK/files/"
python=python3
command -v python3 >/dev/null 2>&1 || python=python
(cd "$WORK/files" && exec "$python" -m http.server "$PORT" --bind 127.0.0.1) >"$WORK/server.log" 2>&1 &
SERVER=$!
# On Windows the server may hold its folder a little longer than it lives.
trap 'kill "$SERVER" 2>/dev/null; wait "$SERVER" 2>/dev/null; rm -rf "$WORK" 2>/dev/null || true' EXIT
for _ in 1 2 3 4 5 6 7 8 9 10; do curl -fsS "$AT/SHA256SUMS" >/dev/null 2>&1 && break; sleep 1; done
try "the lists for the package managers" scripts/packages.sh lists "$WORK/files" --at "$AT"
LISTS=$WORK/files/publish

cat > "$WORK/hello.omg" <<'OMG'
;;;omg
import "std/str" as str
emit str.to_upper("hello")
OMG

# works OMG: this omg says its version, runs a program with an import, and
# builds it.
works() {
    local got
    got=$(cd "$WORK" && "$1" --version && "$1" hello.omg && "$1" --build hello.omg built >/dev/null && ./built)
    got=$(printf '%s' "$got" | tr -d '\r')
    rm -f "$WORK"/built*
    [ "$got" = "$SAYS
HELLO
HELLO" ] || { echo "it says: $got"; return 1; }
}

with_apt() {
    try "apt installs the .deb" sudo apt-get install -y "$DIST/omglang_${VERSION}_$(dpkg --print-architecture).deb" || return
    try "omg works" works /usr/bin/omg
    try "apt takes it away" sudo apt-get remove -y omglang
    if [ -e /usr/lib/omglang ]; then bad "nothing is left" "$(ls -R /usr/lib/omglang)"; else ok "nothing is left"; fi
}

# The same in a container, whose system is another.
IN_CONTAINER='cd /tmp && cp /work/hello.omg . && omg --version && omg hello.omg && omg --build hello.omg hello >/dev/null && ./hello'

with_dnf() {
    try "dnf installs the .rpm in Fedora, and omg works" \
        docker run --rm -v "$WORK:/work:ro" fedora:latest sh -c \
        "dnf install -y /work/files/omglang-$VERSION.$(uname -m).rpm && $IN_CONTAINER"' && dnf remove -y omglang && [ ! -e /usr/lib/omglang ]'
}

with_makepkg() {
    try "makepkg makes the package of Arch Linux, .SRCINFO fits, and omg works" \
        docker run --rm --network host -v "$WORK:/work:ro" archlinux:latest sh -c \
        'pacman -Sy --noconfirm --needed fakeroot debugedit binutils diffutils >/dev/null && useradd -m maker && cp -r /work/files/publish/aur /home/maker/aur &&
        chown -R maker /home/maker/aur && cd /home/maker/aur && su maker -c "makepkg --printsrcinfo > made && diff made .SRCINFO && makepkg" &&
        pacman -U --noconfirm omglang-bin-*.pkg.tar* && '"$IN_CONTAINER"
}

with_brew() {
    local brew=$1 tap
    export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ANALYTICS=1
    # A formula has to be in a tap.
    try "a tap" "$brew" tap-new --no-git omg/try || return
    tap=$("$brew" --repository omg/try)
    cp "$LISTS/omglang.rb" "$tap/Formula/"
    if try "brew installs the formula" "$brew" install omg/try/omglang; then
        try "omg works" works "$("$brew" --prefix)/bin/omg"
        try "brew's own test of it" "$brew" test omg/try/omglang
        try "brew takes it away" "$brew" uninstall omglang
    fi
    try "brew has nothing to say about its style" "$brew" style omg/try/omglang
    "$brew" untap omg/try >/dev/null 2>&1
}

with_winget() {
    local links
    try "winget finds no fault in the manifests" winget validate --manifest "$(cygpath -w "$LISTS/winget")" --disable-interactivity
    try "winget may install from files" winget settings --enable LocalManifestFiles || return
    try "winget installs it" winget install --manifest "$(cygpath -w "$LISTS/winget")" \
        --accept-package-agreements --accept-source-agreements --disable-interactivity || return
    # Through the PATH of a new program, as it stands in the registry.
    links=$(powershell.exe -NoProfile -Command '$env:Path = [Environment]::GetEnvironmentVariable("Path", "User") + ";" + [Environment]::GetEnvironmentVariable("Path", "Machine"); (Get-Command omg).Source' | tr -d '\r')
    echo "        $links"
    try "omg works" works "$(cygpath -u "$links")"
    try "winget takes it away" winget uninstall --manifest "$(cygpath -w "$LISTS/winget")" \
        --accept-source-agreements --disable-interactivity
}

with_scoop() {
    try "Scoop itself" powershell.exe -NoProfile -ExecutionPolicy Bypass -Command \
        "irm get.scoop.sh -OutFile '$(cygpath -w "$WORK")\\scoop.ps1'; & '$(cygpath -w "$WORK")\\scoop.ps1' -RunAsAdmin" || return
    local scoop=$HOME/scoop/shims/scoop
    try "Scoop installs it" "$scoop" install "$(cygpath -w "$LISTS/omglang.json")"
    try "omg works" works "$HOME/scoop/apps/omglang/current/bin/omg.exe"
    try "Scoop takes it away" "$scoop" uninstall omglang
}

with_installer() {
    if [ "${OS:-}" = Windows_NT ]; then
        try "install.ps1 from an address" powershell.exe -NoProfile -ExecutionPolicy Bypass -Command \
            "& ([scriptblock]::Create((irm $AT/install.ps1))) -From $AT -To '$(cygpath -w "$WORK")\\omg'; omg --version"
        try "omg works" works "$WORK/omg/bin/omg.exe"
        try "it goes away" powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/install.ps1 -To "$(cygpath -w "$WORK")\\omg" -Uninstall
    else
        try "install.sh from an address" env OMG_HOME="$WORK/omg" OMG_BIN="$WORK/omg-link" sh -c \
            "curl -fsSL $AT/install.sh | sh -s -- --from $AT --no-path"
        try "omg works" works "$WORK/omg-link/omg"
    fi
}

echo "== One line"
with_installer
# with PROGRAM NAME: try it if its program is here.
with() {
    echo "== $2"
    if command -v "$1" >/dev/null 2>&1; then "with_$2" "$(command -v "$1")"; else echo "  (skipped: there is no $1 here)"; fi
}
case "$(uname -s)" in
    Linux)
        with apt-get apt
        if docker info >/dev/null 2>&1; then
            with docker dnf
            # Its image is for x86-64 alone.
            [ "$(uname -m)" != x86_64 ] || with docker makepkg
        else
            echo "== dnf, makepkg"
            echo "  (skipped: no Docker runs here)"
        fi
        with /home/linuxbrew/.linuxbrew/bin/brew brew ;;
    Darwin) with brew brew ;;
    *)
        with winget winget
        with powershell.exe scoop ;;
esac

echo
if [ "$FAILED" = 0 ]; then echo "The packages work on $(uname -sm)."; else echo "Not all packages work on $(uname -sm)."; fi
exit "$FAILED"
