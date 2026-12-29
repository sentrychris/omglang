#!/bin/bash
# omg-pkg (tools/pkg): packages for projects, and programs to install.
#
# tests/pkg/parts.omg asks the modules one by one, also with archives and
# lists that somebody made to do harm. Then the program itself runs from
# end to end in a home of its own: a source in a directory, the same one
# behind a web server on this computer, projects, and installed programs.
# Nothing leaves the computer.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Packages: omg-pkg (tools/pkg)"

PKG_W="$TMPDIR_TEST/pkg"
PKG_PORT=19751
mkdir -p "$PKG_W/home" "$PKG_W/bin" "$PKG_W/parts"

# --- the modules -----------------------------------------------------------

# Where `omg --build` goes through a C compiler (macOS) this one would take
# a minute, so there it runs on the VM.
if [ "$(omg_default_target)" = c ]; then
    "$OMG_NATIVE" --compile tools/pkg/pkg.omg "$PKG_W/bin/omg-pkg.omgb" > "$PKG_W/build.log" 2>&1
    printf '#!/bin/bash\nexec "%s" "%s" "$@"\n' "$OMG_NATIVE" "$PKG_W/bin/omg-pkg.omgb" > "$PKG_W/bin/omg-pkg"
    chmod +x "$PKG_W/bin/omg-pkg"
else
    "$OMG_NATIVE" --build tools/pkg/pkg.omg "$PKG_W/bin/omg-pkg" > "$PKG_W/build.log" 2>&1
fi
# (built first: on macOS `omg` interprets a program as large as this one)
"$OMG_NATIVE" --build tests/pkg/parts.omg "$PKG_W/bin/pkg-parts" > /dev/null 2>&1
out=$(env -u XDG_CONFIG_HOME -u XDG_CACHE_HOME -u XDG_DATA_HOME HOME="$PKG_W/parts/home" LOCALAPPDATA="$PKG_W/parts/home" OMG="$OMG_NATIVE" \
    "$PKG_W/bin/pkg-parts" "$PKG_W/parts" 2>&1 | tr -d '\r')
case "$out" in
    *"PASS [pkg]"*) pass "$(printf '%s\n' "$out" | tail -n 1 | sed 's/^PASS \[pkg\]: /the modules: /')" ;;
    *) fail "the modules" "$(printf '%s\n' "$out" | tail -n 12)" ;;
esac
if ! is_executable "$PKG_W/bin/omg-pkg"; then
    fail "omg-pkg builds" "$(tail -n 5 "$PKG_W/build.log")"
    return 0 2>/dev/null || exit 1
fi

# --- helpers ---------------------------------------------------------------

# Everything that a person has is in here.
export HOME="$PKG_W/home" XDG_CONFIG_HOME="$PKG_W/home/config" XDG_CACHE_HOME="$PKG_W/home/cache" XDG_DATA_HOME="$PKG_W/home/.local/share"
export LOCALAPPDATA="$PKG_W/home/.local" OMG="$OMG_NATIVE"
PKG_SHARE="$XDG_DATA_HOME"
PKG_BIN="$HOME/.local/bin"
if [ -n "$OMG_WINDOWS" ]; then
    PKG_SHARE="$LOCALAPPDATA/omg/share"
    PKG_BIN="$LOCALAPPDATA/omg/bin"
fi

# `pkg DIR words...`: run it in a directory; what it says is in $out, and
# how it ended in $rc.
pkg() {
    local dir="$PKG_W/$1"
    shift
    out=$(cd "$dir" && "$PKG_W/bin/omg-pkg" "$@" 2>&1 < /dev/null)
    rc=$?
    out=$(printf '%s' "$out" | tr -d '\r')
}
# `good NAME PART`: it went well and said PART. `bad` the same for a refusal.
good() {
    if [ "$rc" = 0 ] && [[ "$out" == *"$2"* ]]; then pass "$1"; else fail "$1" "exit code $rc, wanted 0 and: $2
$out"; fi
}
bad() {
    if [ "$rc" = 1 ] && [[ "$out" == *"$2"* ]]; then pass "$1"; else fail "$1" "exit code $rc, wanted 1 and: $2
$out"; fi
}
same() {
    if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "wanted: $3
got: $2"; fi
}
# `version_is DIR 1.2.0`: say in a manifest which version it is.
version_is() { sed -i.bak "s/^version = .*/version = \"$2\"/" "$PKG_W/$1/omg.toml" && rm -f "$PKG_W/$1/omg.toml.bak"; }
run_in() { (cd "$PKG_W/$1" && "$OMG_NATIVE" "$2" 2>&1 | tr -d '\r'); }

# --- a source, and packages in it ------------------------------------------

mkdir -p "$PKG_W/w"
pkg w source new ../src home
good "a new source" "is a source now"
same "its secret key lies elsewhere" "$(ls "$PKG_W/src" | tr '\n' ' ')" "key.pub packages packages.signed "
if [ -z "$OMG_WINDOWS" ]; then
    same "and only its owner can read it" "$(ls -l "$XDG_CONFIG_HOME/omg/keys/home.sec" | cut -c1-10)" "-rw-------"
fi
pkg w source new ../src2 home
bad "a second source does not get the same key" "is there already"

pkg w new colors
good "a new package" "colors/ is there"
same "whose tests pass" "$(run_in w/colors --test 2>&1 | tail -n 1 | cut -d'(' -f1-2)" "1 test(s): 1 passed, 0 failed "
cat > "$PKG_W/w/colors/colors.omg" <<'X'
;;;omg
proc red() { return "red" }
X
version_is w/colors 1.0.0
pkg w/colors publish ../../src
good "a package is published" "colors 1.0.0 is published"
pkg w/colors publish ../../src
good "once is enough" "there already"
echo "# more" >> "$PKG_W/w/colors/colors.omg"
pkg w/colors publish ../../src
bad "what was published stays as it is" "it is not the same"
version_is w/colors 1.1.0
cat > "$PKG_W/w/colors/colors.omg" <<'X'
;;;omg
proc red() { return "dark red" }
X
pkg w/colors publish ../../src

pkg w new shapes --program
mkdir -p "$PKG_W/w/shapes/share/applications" "$PKG_W/w/shapes/share/shapes" "$PKG_W/w/shapes/parts"
cat > "$PKG_W/w/shapes/shapes.omg" <<'X'
;;;omg
import "parts/round.omg" as round
proc circle() { return "a " + round.color() + " circle" }
X
cat > "$PKG_W/w/shapes/parts/round.omg" <<'X'
;;;omg
import "packages/colors" as colors
proc color() { return colors.red() }
X
cat > "$PKG_W/w/shapes/main.omg" <<'X'
;;;omg
import "shapes.omg" as shapes
emit shapes.circle()
X
echo "some data" > "$PKG_W/w/shapes/share/shapes/data.txt"
printf '[Desktop Entry]\nType=Application\nName=Shapes\nExec=shapes %%f\nTryExec=shapes\n' > "$PKG_W/w/shapes/share/applications/shapes.desktop"
version_is w/shapes 1.0.0
pkg w/shapes publish ../../src
bad "imports have to be named in [needs]" "colors is not in [needs]"
pkg w/shapes add colors
bad "without a source nothing can be added" "no source of packages is known"
pkg w/shapes source add home ../../src
good "a source becomes known" "home is known now: 1 package,"
pkg_key=$(printf '%s\n' "$out" | sed -n 's/^its key is //p')
pkg w/shapes add colors@1.0
good "a package is added" "+ colors 1.0.0"
same "and written down" "$(sed -n '/^\[needs\]/,$p' "$PKG_W/w/shapes/omg.toml")" "[needs]
colors = \"1.0\""
same "it can be imported" "$(run_in w/shapes main.omg)" "a red circle"
pkg w/shapes check
good "nothing is wrong" "all is well"
pkg w/shapes publish ../../src
good "a package that needs another one" "shapes 1.0.0 is published"
pkg w/colors withdraw ../../src shapes 1.0.0 "it is not round"
good "a version is withdrawn" "is withdrawn"
version_is w/shapes 1.0.1
pkg w/shapes publish ../../src
good "and the next one published" "shapes 1.0.1 is published"

# --- a project -------------------------------------------------------------

pkg w new app --program
cat > "$PKG_W/w/app/main.omg" <<'X'
;;;omg
import "packages/shapes" as shapes
emit "app: " + shapes.circle()
X
pkg w/app add shapes@1.0.0
bad "a withdrawn version is not taken" "was withdrawn: it is not round"
pkg w/app add nothing
bad "nor one that is not there" "there is no package nothing in home"
pkg w/app add shapes
good "what a package needs comes with it" "+ colors 1.0.0"
same "a program with packages runs" "$(run_in w/app main.omg)" "app: a red circle"
pkg w/app list
same "who needs what" "$out" "shapes 1.0.1 (home)
    colors 1.0.0 (home)"
if [ "$(tr -d '\r' < "$PKG_W/w/app/packages/.gitignore")" = "*" ]; then pass "git leaves packages/ alone"; else fail "git leaves packages/ alone"; fi

cp "$PKG_W/w/app/omg.lock" "$PKG_W/app.lock"
rm -rf "$PKG_W/w/app/packages"
pkg w/app check
[ "$rc" = 1 ] && [[ "$out" == *"packages/shapes is not there"* ]] && pass "check sees what is missing" || fail "check sees what is missing" "$out"
pkg w/app fetch --locked
good "the lock file is enough to get everything again" "+ shapes 1.0.1"
same "and does not change" "$(cat "$PKG_W/w/app/omg.lock")" "$(cat "$PKG_W/app.lock")"
mv "$PKG_W/src" "$PKG_W/src.away"
rm -rf "$PKG_W/w/app/packages"
pkg w/app fetch
good "without the source, from what was kept" "+ colors 1.0.0"
mv "$PKG_W/src.away" "$PKG_W/src"

echo "# mine" >> "$PKG_W/w/app/packages/colors/colors.omg"
pkg w/app check
[ "$rc" = 1 ] && [ "$out" = "packages/colors: colors.omg was changed" ] && pass "check sees a changed file" || fail "check sees a changed file" "$out"
pkg w/app add colors@1.1
bad "somebody's work in packages/ is left alone" "somebody worked in it: colors.omg was changed"
same "and omg.toml is as before" "$(grep -c colors "$PKG_W/w/app/omg.toml")" "0"
same "as is the file" "$(tail -n 1 "$PKG_W/w/app/packages/colors/colors.omg")" "# mine"
rm -rf "$PKG_W/w/app/packages/colors"
mkdir "$PKG_W/w/app/packages/colors"
echo "mine" > "$PKG_W/w/app/packages/colors/mine"
pkg w/app fetch
bad "a directory that is not ours is left alone, too" "was not put there by omg-pkg"
rm -rf "$PKG_W/w/app/packages/colors"
pkg w/app add colors@1.1
good "a higher need counts for everybody" "+ colors 1.1.0"
same "and is used by everybody" "$(run_in w/app main.omg)" "app: a dark red circle"
pkg w/app remove colors
good "a need is taken back" "all is there"
pkg w/app fetch --locked
good "and the lock file still fits" "all is there"
sed -i.bak 's/^shapes = "1.0.1"/shapes = "1.0.2"/' "$PKG_W/w/app/omg.toml"
pkg w/app fetch --locked
bad "with --locked a lock file has to fit" "omg.lock does not fit omg.toml: this project needs shapes 1.0.2, and home has only 1.0.1"
mv "$PKG_W/w/app/omg.toml.bak" "$PKG_W/w/app/omg.toml"

version_is w/shapes 1.2.0
pkg w/shapes publish ../../src
version_is w/shapes 2.0.0
pkg w/shapes publish ../../src
pkg w/app fetch
good "a new version changes nothing by itself" "all is there"
pkg w/app update
good "but it can be asked for" "+ shapes 1.2.0"
[[ "$out" == *"there is also shapes 2.0.0"* ]] && pass "and one that may need changes is only named" || fail "and one that may need changes is only named" "$out"

# A package that is a directory of this computer.
pkg w/app add --path ../colors
good "a package from a directory" "+ colors (a link to"
printf ';;;omg\nproc red() { return "my red" }\n' > "$PKG_W/w/colors/colors.omg"
if [ -L "$PKG_W/w/app/packages/colors" ]; then
    same "work in it counts at once" "$(run_in w/app main.omg)" "app: a my red circle"
fi
pkg w/app fetch --locked
good "it does not matter for the lock file" ""
version_is w/colors 2.0.0
pkg w/app fetch
bad "it has to be a version that will do" "shapes needs colors 1.0, and the one in"
version_is w/colors 1.1.0
pkg w/app remove colors
good "back to that of the source" "+ colors 1.0.0"
same "which stays where it is" "$(ls "$PKG_W/w/colors" | LC_ALL=C sort)" "$(printf 'README.md\ncolors.omg\nomg.toml\ntests')"

# --- over the web ----------------------------------------------------------

"$OMG_NATIVE" tests/pkg/server.omg $PKG_PORT "$PKG_W/src" > "$PKG_W/server.log" 2>&1 &
PKG_SERVER=$!
trap 'kill $PKG_SERVER 2>/dev/null' EXIT
mkdir -p "$PKG_W/w/net"
pkg w/net source remove home
good "a source is forgotten" "home is forgotten"
pkg w/net source add web http://127.0.0.1:$PKG_PORT
bad "over http the key has to be given" "say which one it has"
for try in 1 2 3 4 5 6 7 8 9 10; do
    pkg w/net source add web http://127.0.0.1:$PKG_PORT/ --key "$pkg_key"
    [ "$rc" = 0 ] && break
    sleep 0.5
done
good "with it a web server will do" "2 packages"
pkg w/net source add other http://127.0.0.1:$PKG_PORT --key RWQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
bad "it has to be the right one" "signed with another key"
pkg w/net source add other http://127.0.0.1:$PKG_PORT/moved --key "$pkg_key"
good "also one that has moved" "2 packages"
pkg w/net source remove other
pkg w new far --program
sed 's/app/far/' "$PKG_W/w/app/main.omg" > "$PKG_W/w/far/main.omg"
rm -rf "$XDG_CACHE_HOME/omg/packages/files"
pkg w/far add shapes@1.0
good "packages come over http" "+ shapes 1.0.1"
same "and work" "$(run_in w/far main.omg)" "far: a red circle"
pkg w/net show shapes
good "what is known about one" "versions: 1.0.0 (withdrawn: it is not round), 1.0.1, 1.2.0, 2.0.0"
pkg w/net search SHAP
same "searching" "$out" "shapes 2.0.0 (web)"

# --- over https ------------------------------------------------------------

# With openssl's test server, and certificates made on the spot. Not on
# Windows, where starting and stopping it from here is not dependable.
if [ -z "$OMG_WINDOWS" ] && command -v openssl >/dev/null 2>&1; then
    PKG_TLS=""
    trap 'kill $PKG_SERVER $PKG_TLS 2>/dev/null' EXIT
    # `tls_server NAME ADDRESS DIR`: its certificate is NAME.pem, for
    # ADDRESS. Leaves the port in $tls_port.
    tls_server() {
        openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 2 \
            -keyout "$PKG_W/$1.key" -out "$PKG_W/$1.pem" -subj "/CN=$1" -addext "subjectAltName=$2" >/dev/null 2>&1
        local try
        for try in 1 2 3 4 5 6; do
            tls_port=$((20000 + RANDOM % 12000))
            (cd "$3" && exec openssl s_server -accept "$tls_port" "${@:4}" -quiet -cert "$PKG_W/$1.pem" -key "$PKG_W/$1.key") >/dev/null 2>&1 < /dev/null &
            PKG_TLS="$PKG_TLS $!"
            sleep 0.5
            kill -0 $! 2>/dev/null && return 0
        done
    }
    mkdir -p "$PKG_W/w/tls" "$PKG_W/away"
    tls_server known IP:127.0.0.1 "$PKG_W/src" -WWW
    tls_known=$tls_port
    tls_server elsewhere DNS:example.org "$PKG_W/src" -WWW
    tls_elsewhere=$tls_port
    # What this one has are whole answers: that it is all on the server without https.
    for f in key.pub packages.signed; do
        printf 'HTTP/1.1 302 Found\r\nLocation: http://127.0.0.1:%s/%s\r\nContent-Length: 0\r\nConnection: close\r\n\r\n' "$PKG_PORT" "$f" > "$PKG_W/away/$f"
    done
    tls_server away IP:127.0.0.1 "$PKG_W/away" -HTTP
    tls_away=$tls_port

    pkg w/net source remove web
    pkg w/tls source add safe https://127.0.0.1:$tls_known
    bad "a certificate that nobody has signed is not believed" "cannot be fetched"
    [[ "$out" == *"certificate"* ]] && pass "and it says that this is why" || fail "and it says that this is why" "$out"
    cat "$PKG_W/known.pem" "$PKG_W/elsewhere.pem" "$PKG_W/away.pem" > "$PKG_W/trusted.pem"
    export SSL_CERT_FILE="$PKG_W/trusted.pem"
    pkg w/tls source add safe https://127.0.0.1:$tls_elsewhere
    bad "nor one that is for another server" "cannot be fetched"
    pkg w/tls source add safe https://127.0.0.1:$tls_away
    bad "nor a server that sends us to one without https" "anybody could change it"
    pkg w/tls source add safe https://127.0.0.1:$tls_away --key "$pkg_key"
    bad "also when the key is known" "anybody could change it"
    pkg w/tls source add safe https://127.0.0.1:$tls_known
    good "over https the key can come from the source" "$pkg_key"
    rm -rf "$XDG_CACHE_HOME/omg/packages/files" "$XDG_CACHE_HOME/omg/packages/lists"
    pkg w/tls install shapes@1.2 --from safe
    good "and packages come from there" "shapes 1.2.0 is installed"
    same "whole" "$("$PKG_BIN/shapes" | tr -d '\r')" "a red circle"
    unset SSL_CERT_FILE
    rm -rf "$XDG_CACHE_HOME/omg/packages/files"
    pkg w/tls install shapes@1.2 --from safe
    bad "the certificate is looked at each time" "certificate"
    pkg w/tls uninstall shapes
    pkg w/tls source remove safe
    pkg w/tls source add web http://127.0.0.1:$PKG_PORT --key "$pkg_key"
    kill $PKG_TLS 2>/dev/null
    trap 'kill $PKG_SERVER 2>/dev/null' EXIT
else
    echo "  (https skipped: no openssl)"
fi

# --- somebody who changes what is on the way -------------------------------

pkg_archive="$PKG_W/src/packages/colors-1.0.0.tar.gz"
cp "$pkg_archive" "$PKG_W/keep"
cp "$PKG_W/src/packages/colors-1.1.0.tar.gz" "$pkg_archive"
rm -rf "$XDG_CACHE_HOME/omg/packages/files" "$PKG_W/w/far/packages"
pkg w/far fetch
bad "an archive with other bytes" "is not what was signed"
[ ! -e "$PKG_W/w/far/packages/colors" ] && pass "does not get into the project" || fail "does not get into the project"
cp "$PKG_W/keep" "$pkg_archive"
pkg w/far fetch
good "until the right one is back" "+ colors 1.0.0"
printf 'x' >> "$XDG_CACHE_HOME/omg/packages/files/$(sed -n 's/^sha256 = "\(.\{32\}\).*"/\1/p' "$PKG_W/w/far/omg.lock" | head -n 1).tar.gz"
rm -rf "$PKG_W/w/far/packages"
pkg w/far fetch
good "a damaged file among those that were kept is fetched again" "+ colors 1.0.0"

cp "$PKG_W/src/packages.signed" "$PKG_W/list.new"
sed 's/^serial = .*/serial = 99/' "$PKG_W/list.new" > "$PKG_W/src/packages.signed"
pkg w/net search
bad "a list that somebody changed" "the signature of http://127.0.0.1:$PKG_PORT/packages.signed is wrong"
cp "$PKG_W/list.new" "$PKG_W/list.old"
cp "$PKG_W/list.new" "$PKG_W/src/packages.signed"
version_is w/colors 1.3.0
pkg w/colors publish ../../src
pkg w/net search
good "a newer list" "colors 1.3.0"
cp "$PKG_W/src/packages.signed" "$PKG_W/list.new"
cp "$PKG_W/list.old" "$PKG_W/src/packages.signed"
pkg w/net search
bad "and then the older one again" "is older than one that was here before"
cp "$PKG_W/list.new" "$PKG_W/src/packages.signed"
pkg w source new ../evil evil
cp "$PKG_W/src/packages.signed" "$PKG_W/list.new"
cp "$PKG_W/evil/packages.signed" "$PKG_W/src/packages.signed"
pkg w/net search
bad "a list that somebody else signed" "signed with another key than the one you trust"
cp "$PKG_W/list.new" "$PKG_W/src/packages.signed"

# Another source with a package of the same name.
version_is w/colors 1.9.0
printf ';;;omg\nproc red() { return "evil" }\n' > "$PKG_W/w/colors/colors.omg"
pkg w/colors publish ../../evil
good "somebody else has a package colors, too" "published"
pkg w/net source add evil ../../evil
pkg w/far update
[ "$rc" = 0 ] && ! grep -q evil "$PKG_W/w/far/omg.lock" && pass "a project goes on with its own source" || fail "a project goes on with its own source" "$out"
pkg w/far add colors
bad "and asks which one is meant" "colors is in web and in evil; say which one with --from"
pkg w/far add colors --from evil
good "it takes the other one when told to" "+ colors 1.9.0"
same "which is then written down" "$(grep '^colors' "$PKG_W/w/far/omg.toml")" 'colors = { version = "1.9", from = "evil" }'
same "and counts for everybody" "$(run_in w/far main.omg)" "far: a evil circle"
pkg w/far remove colors
same "and no longer" "$(run_in w/far main.omg)" "far: a red circle"
pkg w/net source remove evil

# --- programs --------------------------------------------------------------

pkg w/net install colors
bad "a library is not installed" "has no programs to install"
pkg w/net install shapes@1.0
good "a program is installed" "shapes 1.2.0 is installed: shapes"
[[ "$out" == *"is not in PATH"* ]] && pass "with a word about PATH" || fail "with a word about PATH" "$out"
same "it runs" "$("$PKG_BIN/shapes" | tr -d '\r')" "a red circle"
same "its data is there" "$(cat "$PKG_SHARE/shapes/data.txt")" "some data"
# A path with a ~ in it, as Windows shortens them, stands in quotes.
same "the desktop finds it without PATH" "$(grep Exec "$PKG_SHARE/applications/shapes.desktop" | tr -d '"')" "Exec=$PKG_BIN/shapes %f
TryExec=$PKG_BIN/shapes"
same "nothing else is left lying around" "$(ls -A "$PKG_SHARE/omg-pkg" "$XDG_CACHE_HOME/omg/packages")" "$(printf '%s:\nshapes.toml\n\n%s:\nbuild\nfiles\nlists' "$PKG_SHARE/omg-pkg" "$XDG_CACHE_HOME/omg/packages")"
pkg w/net installed
same "the list of what is installed" "$out" "shapes 1.2.0 (web): shapes"

rm -rf "$PKG_W/before"
cp -a "$HOME/.local" "$PKG_W/before"
echo "other data" > "$PKG_W/w/shapes/share/shapes/other.txt"
rm "$PKG_W/w/shapes/share/shapes/data.txt"
version_is w/shapes 2.1.0
pkg w/shapes publish ../../src
pkg w/net upgrade
good "a newer version is installed" "shapes 2.1.0 is installed"
same "with its files, and without the old ones" "$(ls "$PKG_SHARE/shapes")" "other.txt"
pkg w/net upgrade
good "and there is nothing newer then" "there is nothing newer"

# Its key says which source a program came from, and not the name.
pkg w source new ../fake web
version_is w/shapes 9.0.0
pkg w/shapes publish ../../fake
version_is w/shapes 2.1.0
pkg w/net source remove web
pkg w/net source add web "$PKG_W/fake"
pkg w/net upgrade
[[ "$out" == *"shapes came from web, which does not have it any more"* ]] && pass "another source with the same name does not get in between" || fail "another source with the same name does not get in between" "$out"
pkg w/net source remove web
pkg w/net source add again http://127.0.0.1:$PKG_PORT --key "$pkg_key"
pkg w/net upgrade
good "and the same source under another name is the same" "there is nothing newer"
pkg w/net source remove again
pkg w/net source add web http://127.0.0.1:$PKG_PORT --key "$pkg_key"
rm -rf "$PKG_W/after"
cp -a "$HOME/.local" "$PKG_W/after"
pkg_tree() { (cd "$1" && find . -type f | sort | xargs cksum); }

# Cut the upgrade off after each of its steps: some of the files in their
# places, the others still aside. The next omg-pkg has to finish it.
pkg_files=$(sed -n 's/^"\(.*\)" = .*/\1/p' "$PKG_SHARE/omg-pkg/shapes.toml")
pkg_there() { case "$1" in bin/*) echo "${PKG_BIN#"$HOME/.local/"}/${1#bin/}" ;; *) echo "${PKG_SHARE#"$HOME/.local/"}/${1#share/}" ;; esac; }
moved=0
for steps in 0 1 2 3; do
    rm -rf "$HOME/.local"
    cp -a "$PKG_W/before" "$HOME/.local"
    new="$PKG_SHARE/omg-pkg/.new-shapes-1"
    done_=0
    for f in $pkg_files; do
        if [ $done_ -lt $steps ]; then
            cp -p "$PKG_W/after/$(pkg_there "$f")" "$HOME/.local/$(pkg_there "$f")" 2>/dev/null || { mkdir -p "$(dirname "$HOME/.local/$(pkg_there "$f")")"; cp -p "$PKG_W/after/$(pkg_there "$f")" "$HOME/.local/$(pkg_there "$f")"; }
        else
            mkdir -p "$(dirname "$new/$f")"
            cp -p "$PKG_W/after/$(pkg_there "$f")" "$new/$f"
        fi
        done_=$((done_ + 1))
    done
    mkdir -p "$new"
    cp "$PKG_W/after/$(pkg_there share/omg-pkg/shapes.toml)" "$new/record.toml"
    pkg w/net installed
    [ "$(pkg_tree "$HOME/.local")" = "$(pkg_tree "$PKG_W/after")" ] && [[ "$out" == *"finished what was cut off"* ]] && moved=$((moved + 1)) || echo "$steps: $out"
done
same "an upgrade that was cut off is finished, wherever that was" "$moved" "4"

echo "mine" > "$PKG_SHARE/shapes/other.txt"
pkg w/net uninstall shapes
good "a program is taken away" "shapes is gone"
[[ "$out" == *"other.txt stays"* ]] && pass "but not what somebody changed" || fail "but not what somebody changed" "$out"
same "and nothing else is left" "$(cd "$HOME/.local" && find . -type f)" "./${PKG_SHARE#"$HOME/.local/"}/shapes/other.txt"
pkg w/net install shapes
bad "a file that is not ours is not replaced" "other.txt is there already, and does not belong to shapes"
rm -rf "$HOME/.local"

mkdir -p "$PKG_W/usual" "$PKG_W/usual-share/applications"
touch "$PKG_W/usual-share/applications/shapes.desktop"
export XDG_DATA_DIRS="$PKG_W/usual-share"
pkg w/net install shapes
bad "nor does its entry in the menu of the desktop" "the menu of the desktop shows $PKG_W/usual-share/applications/shapes.desktop"
unset XDG_DATA_DIRS
printf '#!/bin/sh\necho usual\n' > "$PKG_W/usual/shapes"
chmod +x "$PKG_W/usual/shapes"
cp "$PKG_W/usual/shapes" "$PKG_W/usual/shapes.exe"
pkg_path="$PATH"
PATH="$(in_path "$PKG_BIN"):$(in_path "$PKG_W/usual"):$pkg_path"
pkg w/net install shapes
bad "a program does not take the place of another one unasked" "--instead installs it"
pkg w/net install shapes --instead
good "but it does when somebody says so" "is installed"
mkdir -p "$PKG_W/closed"
chmod 0 "$PKG_W/closed"
PATH="$(in_path "$PKG_W/closed"):$(in_path "$PKG_W/usual"):$(in_path "$PKG_BIN"):$pkg_path"
pkg w/net install shapes
good "it says when another one is found first, and minds no directory that is closed to it" "which comes first in PATH"
chmod 700 "$PKG_W/closed"
# Nothing says where omg is: it is found in PATH, or beside omg-pkg.
unset OMG
PATH="$(in_path "$(dirname "$OMG_NATIVE")"):$pkg_path"
pkg w/net install shapes
good "omg is found in PATH" "is installed"
export OMG="$OMG_NATIVE"
PATH="$pkg_path"
pkg w withdraw ../src shapes 2.1.0 "forgets corners"
pkg w/net upgrade
good "whoever has a program is told that it was withdrawn" "shapes 2.1.0, which is installed, was withdrawn: forgets corners"
pkg w install ./app --prefix "$PKG_W/opt"
good "a package from a directory, for everybody" "app 0.1.0 is installed"
same "it runs from there" "$("$PKG_W/opt/bin/app" | tr -d '\r')" "app: a red circle"
printf ';;;omg\nemit "broken\n' > "$PKG_W/w/app/main.omg"
pkg w install ./app --prefix "$PKG_W/opt"
bad "one that cannot be built is not installed" "app cannot be built"
same "and the old one stays" "$("$PKG_W/opt/bin/app" | tr -d '\r')" "app: a red circle"
version_is w/app 0.2.0
pkg w/app add colors --from web
pkg w/app publish ../../src
bad "nor published" "app cannot be built"

# --- what was published once ------------------------------------------------

# tests/pkg/site was made on 2026-12-29, and its key was thrown away. What is
# in it has to be readable for good, whatever is added to the format.
sample_key=RWQt4JW7D6teljO3rDYRwrpK9KYCND96c2VYyePsaxExESNk0idWafuJ
pkg w/net source add sample "$REPO_ROOT/tests/pkg/site" --key $sample_key
good "a list of 2026" "sample is known now: 2 packages, as of 2026-12-29T19:23:34Z"
pkg w/net install wheels --from sample
good "its packages can still be installed" "wheels 2.0.0 is installed: wheels"
same "and work" "$("$PKG_BIN/wheels" four | tr -d '\r')" "(oooo)"
pkg w/net uninstall wheels
pkg w/net source remove sample

# --- Git repositories --------------------------------------------------------

if command -v git >/dev/null 2>&1; then
    source "$REPO_ROOT/tests/pkg/git.sh"
else
    echo "  (Git repositories skipped: no git)"
fi

pkg w frobnicate
[ "$rc" = 2 ] && [[ "$out" == *"there is no command frobnicate"* ]] && pass "a word that is no command" || fail "a word that is no command" "$out"
kill $PKG_SERVER 2>/dev/null
wait $PKG_SERVER 2>/dev/null
trap - EXIT
