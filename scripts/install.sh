#!/bin/sh
# Install omg for the user who runs this, on Linux and macOS:
#
#   curl -fsSL https://raw.githubusercontent.com/sentrychris/omglang/main/scripts/install.sh | sh
#
# It takes the archive for this computer from the newest release, compares it
# with the checksum in SHA256SUMS, unpacks it below ~/.omg and puts a link to
# `omg` into ~/.local/bin. If that folder is not on the PATH, one line is added
# to the file that the login shell reads. Nothing else is touched, and nothing
# needs an administrator. Run it again for a newer version.
#
# Options, behind `sh -s --` when it comes through a pipe:
#   --version X.Y.Z   this version and not the newest
#   --from PLACE      a folder, or an address, that holds the files of a release
#   --no-path         do not write to the file of the shell
#   --uninstall       take away what this script has put there
#
# OMG_HOME is where it goes in place of ~/.omg, OMG_BIN where the link goes in
# place of ~/.local/bin.
#
# Windows has install.ps1.
set -eu

WEB=https://github.com/sentrychris/omglang/releases

say() { printf '%s\n' "$*"; }
fail() { printf 'install.sh: %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

# A folder with all of its path, because links lead there.
whole() {
    case "$1" in
        /*) printf '%s\n' "${1%/}" ;;
        *) printf '%s\n' "$PWD/${1%/}" ;;
    esac
}

# fetch FROM NAME TO: one file of a release, from a folder or an address.
fetch() {
    case "$1" in
        http://*|https://*)
            if have curl; then
                curl -fsSL --retry 3 -o "$3" "$1/$2"
            elif have wget; then
                wget -q -O "$3" "$1/$2"
            else
                fail "this needs curl or wget"
            fi ;;
        *) cp "$1/$2" "$3" ;;
    esac || fail "cannot get $1/$2"
}

checksum() {
    if have sha256sum; then sha256sum "$1"
    elif have shasum; then shasum -a 256 "$1"
    elif have openssl; then openssl dgst -sha256 -r "$1"
    else fail "this needs sha256sum, shasum or openssl, to compare what was downloaded"
    fi | cut -d ' ' -f 1
}

# What this computer is called in the names of the archives.
system() {
    case "$(uname -s)" in
        Linux)
            case "$(uname -m)" in
                x86_64|amd64) echo linux-x64 ;;
                aarch64|arm64) echo linux-arm64 ;;
                *) echo c ;;
            esac ;;
        Darwin)
            # A shell that was made for Intel says x86_64 on Apple's processors.
            if [ "$(uname -m)" = arm64 ] || [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ]; then
                echo macos-arm64
            else
                echo macos-x64
            fi ;;
        MINGW*|MSYS*|CYGWIN*) fail "on Windows it is install.ps1, in PowerShell: irm https://raw.githubusercontent.com/sentrychris/omglang/main/scripts/install.ps1 | iex" ;;
        *) echo c ;;
    esac
}

# archive KIND SUMS: the name of the archive for that system in SHA256SUMS.
archive() {
    sed -n "s/^[0-9a-f]\{64\} [ *]\(omg-[0-9][^/]*-$1\.tar\.gz\)\$/\1/p" "$2"
}

# The file that the login shell reads each time it starts, all that can be it, and the line for it.
shell_file() {
    case "${SHELL:-}" in
        */zsh) echo "${ZDOTDIR:-$HOME}/.zshrc" ;;
        */bash)
            [ "$(uname -s)" = Darwin ] || { echo "$HOME/.bashrc"; return; }
            # bash reads the first of these that is there, and no other.
            for name in .bash_profile .bash_login .profile; do
                [ ! -f "$HOME/$name" ] || { echo "$HOME/$name"; return; }
            done
            echo "$HOME/.bash_profile" ;;
        */fish) echo "${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/omg.fish" ;;
        *) echo "$HOME/.profile" ;;
    esac
}

MARK="# added by the installer of omg"

all_shell_files() {
    printf '%s\n' "${ZDOTDIR:-$HOME}/.zshrc" "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.bash_login" "$HOME/.profile" \
        "${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/omg.fish"
}

path_line() {
    case "$1" in
        # Not fish_add_path: that keeps the folder in a variable of its own for good.
        *.fish) printf 'contains "%s" $PATH; or set -gx PATH "%s" $PATH %s\n' "$BIN" "$BIN" "$MARK" ;;
        *) printf 'export PATH="%s:$PATH" %s\n' "$BIN" "$MARK" ;;
    esac
}

# A word as the shell wants it, in quotes where it has to be.
word() {
    case "$1" in
        *[!A-Za-z0-9_./~+-]*) printf '"%s"\n' "$1" ;;
        *) printf '%s\n' "$1" ;;
    esac
}

# Take the links away that lead to what this script has put somewhere.
unlink_all() {
    for link in "$BIN/omg" "$BIN"/omg-*; do
        [ -L "$link" ] || continue
        case "$(readlink "$link")" in "$ROOT"/*) rm "$link" ;; esac
    done
}

# At the end, however it comes: the same version as before is back if the new one is not there.
clean() {
    if [ -d "$work/before" ] && [ ! -e "$ROOT/$folder" ]; then mv "$work/before" "$ROOT/$folder"; fi
    rm -rf "$work"
}

uninstall() {
    [ -e "$ROOT/installed-by-script" ] || fail "there is nothing in $ROOT that this script has put there"
    unlink_all
    for old in "$ROOT"/omg-[0-9]*; do
        [ ! -d "$old" ] || rm -r "$old"
    done
    rm "$ROOT/installed-by-script"
    rmdir "$ROOT" 2>/dev/null || say "Left $ROOT, which holds other files."
    # Whoever installed it may have had another shell then.
    all_shell_files | while IFS= read -r file; do
        if [ -f "$file" ] && LC_ALL=C grep -qF "$MARK" "$file"; then
            # Written into the file and not put in its place: it may be a link. Bytes and no
            # letters, because a file can have some that are no UTF-8.
            rest=$(LC_ALL=C sed "/$MARK\$/d" "$file")
            if [ -n "$rest" ]; then printf '%s\n' "$rest" > "$file"; else rm "$file"; fi
            say "Took the line for the PATH out of $file."
        fi
    done
    say "omg is gone."
}

main() {
    ROOT=$(whole "${OMG_HOME:-$HOME/.omg}")
    BIN=$(whole "${OMG_BIN:-$HOME/.local/bin}")
    version='' from='' path=1 remove=''
    while [ $# -gt 0 ]; do
        case "$1" in
            --version) [ $# -gt 1 ] || fail "--version wants a number"; version=${2#v}; shift ;;
            --from) [ $# -gt 1 ] || fail "--from wants a folder or an address"; from=${2%/}; shift ;;
            --no-path) path='' ;;
            --uninstall) remove=1 ;;
            *) fail "unknown option $1 (--version X.Y.Z, --from PLACE, --no-path, --uninstall)" ;;
        esac
        shift
    done
    case "$ROOT$BIN" in *[\"\$\`\\]*) fail "the folders cannot have a quote, \$, \` or \\ in their names" ;; esac
    if [ -n "$remove" ]; then uninstall; return; fi

    if [ -z "$from" ]; then
        if [ -n "$version" ]; then from="$WEB/download/v$version"; else from="$WEB/latest/download"; fi
    fi
    kind=$(system)
    have tar || fail "this needs tar"

    if [ -d "$ROOT" ] && [ ! -e "$ROOT/installed-by-script" ] && [ -n "$(ls -A "$ROOT")" ]; then
        fail "$ROOT is there and holds files that this script has not put there. Say OMG_HOME=another folder"
    fi
    mkdir -p "$ROOT" "$BIN"
    [ -e "$ROOT/installed-by-script" ] || : > "$ROOT/installed-by-script"
    work=$(mktemp -d "$ROOT/new.XXXXXX")
    trap clean EXIT
    trap 'exit 1' HUP INT TERM

    # SHA256SUMS names the files, and with them the version.
    fetch "$from" SHA256SUMS "$work/SHA256SUMS"
    name=$(archive "$kind" "$work/SHA256SUMS")
    if [ -z "$name" ] && [ "$kind" = macos-x64 ]; then
        # Until 0.3.0 there was none for Macs with Intel processors.
        kind=c
        name=$(archive c "$work/SHA256SUMS")
    fi
    case "$name" in
        "") fail "that release has nothing for this system ($kind)" ;;
        *"
"*) fail "that release has more than one archive for this system" ;;
    esac
    [ "$kind" != c ] || have cc || fail "there is no ready omg for $(uname -sm). With a C compiler (cc) this script makes one"
    folder=${name%.tar.gz}
    [ -z "$version" ] || [ "$folder" = "omg-$version-$kind" ] || fail "$from holds $folder, not $version"
    say "Getting $name"
    fetch "$from" "$name" "$work/$name"
    wanted=$(sed -n "s/^\([0-9a-f]\{64\}\) [ *]$name\$/\1/p" "$work/SHA256SUMS")
    got=$(checksum "$work/$name")
    [ "$wanted" = "$got" ] || fail "$name is not what SHA256SUMS says. Nothing was installed.
  wanted $wanted
  got    $got"
    tar -xzf "$work/$name" -C "$work" || fail "$name cannot be unpacked"
    if [ "$kind" = c ]; then
        say "Compiling omg.c, which takes a few minutes"
        libs=''
        [ "$(uname -s)" != Linux ] || libs=-ldl
        # shellcheck disable=SC2086
        cc -O3 -w "$work/$folder/omg.c" -o "$work/$folder/bin/omg" -lm $libs || fail "omg.c does not compile here"
    fi
    says=$("$work/$folder/bin/omg" --version 2>&1) || fail "the omg of $name does not run here: $says"

    # omg, and what else is in there to be started.
    for tool in "$work/$folder/bin/omg" "$work/$folder"/bin/omg-*; do
        name=${tool##*/}
        [ -x "$tool" ] || continue
        if [ -L "$BIN/$name" ]; then
            case "$(readlink "$BIN/$name")" in "$ROOT"/*) continue ;; esac
        elif [ ! -e "$BIN/$name" ]; then continue; fi
        fail "$BIN/$name is there and is not from here. Take it away, or say OMG_BIN=another folder"
    done

    # The new version stands beside the old one until the link has moved.
    if [ -d "$ROOT/$folder" ]; then
        mv "$ROOT/$folder" "$work/before"
    fi
    mv "$work/$folder" "$ROOT/$folder"
    for tool in "$ROOT/$folder/bin/omg" "$ROOT/$folder"/bin/omg-*; do
        [ -x "$tool" ] || continue
        ln -s "$tool" "$work/link"
        mv -f "$work/link" "$BIN/${tool##*/}"
    done
    for old in "$ROOT"/omg-[0-9]*; do
        [ "$old" = "$ROOT/$folder" ] || [ ! -d "$old" ] || rm -r "$old"
    done
    # One that this version does not have any more.
    for link in "$BIN"/omg-*; do
        if [ -L "$link" ] && [ ! -e "$link" ]; then
            case "$(readlink "$link")" in "$ROOT"/*) rm "$link" ;; esac
        fi
    done

    say "Installed: $says"
    say "  $BIN/omg, a link to $ROOT/$folder/bin/omg"
    case ":$PATH:" in
        *":$BIN:"*) start=omg ;;
        *)
            start=$(word "$BIN/omg")
            file=$(shell_file)
            if [ -z "$path" ]; then
                say "$BIN is not on your PATH."
            elif [ -f "$file" ] && LC_ALL=C grep -qF "$MARK" "$file"; then
                say "Open a new terminal to have omg on the PATH."
            else
                mkdir -p "$(dirname "$file")"
                # Behind a last line that has no end.
                if [ -s "$file" ] && [ -n "$(tail -c 1 "$file")" ]; then echo >> "$file"; fi
                path_line "$file" >> "$file"
                say "Added $BIN to the PATH in $file. Open a new terminal to have it."
            fi ;;
    esac
    say "Try it:"
    say "  $start -e 'emit \"hello, world\"'"
    say "  $start $(word "$ROOT/$folder/examples/hello_world.omg")"
}

# Last, so that half a download does nothing.
main "$@"
