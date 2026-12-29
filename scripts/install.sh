#!/bin/sh
# Install OMG on Linux or macOS, or bring it up to date:
#
#   curl -fsSL https://raw.githubusercontent.com/sentrychris/omglang/main/scripts/install.sh | sh
#
# It takes the files of the newest release for this computer, compares them with the
# checksums of the release, and puts them into ~/.omg, with links to the programs in
# ~/.local/bin. Nothing else is changed, and it needs no rights but yours. To remove
# OMG again, delete ~/.omg and those links.
#
#   OMG_VERSION=0.4.0   that version and not the newest
#   OMG_DIR=DIR         a folder instead of ~/.omg
#   OMG_BIN=DIR         a folder for the links instead of ~/.local/bin
#   OMG_RELEASES=URL    where the releases are, instead of on GitHub
#
# On Windows: scripts/install.ps1.
set -eu

fail() { echo "install.sh: $1" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

# get URL FILE
get() {
    if have curl; then curl -fsSL --retry 3 -o "$2" "$1"; else wget -q -O "$2" "$1"; fi
}

checksum() {
    if have sha256sum; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d ' ' -f 1
}

# All of it is in here, so that a script that arrives only in part does nothing.
main() {
    releases="${OMG_RELEASES:-https://github.com/sentrychris/omglang/releases}"
    dir="${OMG_DIR:-$HOME/.omg}"
    links="${OMG_BIN:-$HOME/.local/bin}"

    case "$(uname -s) $(uname -m)" in
        "Linux x86_64") system=linux-x64 ;;
        "Linux aarch64") system=linux-arm64 ;;
        "Darwin arm64") system=macos-arm64 ;;
        "Darwin x86_64")
            # A shell that was made for Intel says so on Apple's processors as well.
            [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ] || system=
            system="${system-macos-arm64}" ;;
        *) system= ;;
    esac
    [ -n "$system" ] || fail "there is no finished omg for $(uname -s) on $(uname -m).
With a C compiler you can make one: https://github.com/sentrychris/omglang/blob/main/docs/01-quickstart.md#other-systems"
    have curl || have wget || fail "it needs curl or wget."
    have tar || fail "it needs tar."
    have sha256sum || have shasum || fail "it needs sha256sum or shasum, to check what it downloads."

    if [ -e "$dir" ] && [ ! -e "$dir/bin/omg" ]; then
        fail "$dir is there and is no OMG. Name another folder with OMG_DIR."
    fi

    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    trap 'exit 1' INT TERM

    if [ -n "${OMG_VERSION:-}" ]; then from="$releases/download/v${OMG_VERSION#v}"; else from="$releases/latest/download"; fi
    get "$from/SHA256SUMS" "$work/SHA256SUMS" || fail "cannot get $from/SHA256SUMS"
    line=$(grep -E "[ *]omg-[0-9][^ ]*-$system\.tar\.gz\$" "$work/SHA256SUMS" | grep -v ' omg-os' | head -n 1)
    [ -n "$line" ] || fail "this release has no files for $system."
    wanted=${line%% *}
    file=${line##*[ *]}
    name=${file%.tar.gz}
    version=${name#omg-}
    version=${version%-"$system"}

    echo "OMG $version for $system"
    get "$from/$file" "$work/$file" || fail "cannot get $from/$file"
    [ "$(checksum "$work/$file")" = "$wanted" ] || fail "$file is not what the release says it is. Nothing was installed."

    # It is unpacked beside the old one and takes its place when it runs.
    mkdir -p "$(dirname "$dir")"
    rm -rf "$dir.new"
    mkdir "$dir.new"
    tar -xzf "$work/$file" -C "$dir.new" --strip-components 1
    "$dir.new/bin/omg" --version >/dev/null 2>&1 || {
        rm -rf "$dir.new"
        fail "the omg of this release does not run here. Nothing was installed."
    }
    if [ -e "$dir" ]; then
        rm -rf "$dir.old"
        mv "$dir" "$dir.old"
    fi
    mv "$dir.new" "$dir"
    rm -rf "$dir.old"

    mkdir -p "$links"
    for program in omg omg-pkg omg-lsp; do
        [ -e "$dir/bin/$program" ] || continue
        if [ -e "$links/$program" ] && [ ! -L "$links/$program" ]; then
            echo "note: $links/$program is a program of its own and was left as it is."
        else
            ln -sf "$dir/bin/$program" "$links/$program"
        fi
    done

    echo "It is in $dir, and $links/omg starts it."
    case ":$PATH:" in
        *":$links:"*) ;;
        *)
            echo
            echo "So that you can type omg in every folder, put this line at the end of your"
            case "${SHELL:-}" in
                */zsh) echo "~/.zshrc, and type it once now:" ;;
                */bash) echo "~/.bashrc, and type it once now:" ;;
                *) echo "shell's settings, and type it once now:" ;;
            esac
            echo
            case "$links" in
                "$HOME"/*) echo "    export PATH=\"\$HOME/${links#"$HOME"/}:\$PATH\"" ;;
                *) echo "    export PATH=\"$links:\$PATH\"" ;;
            esac
            ;;
    esac
    echo
    echo "What now? https://github.com/sentrychris/omglang/blob/main/docs/guide/README.md"
}

main
