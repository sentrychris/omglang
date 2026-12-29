#!/bin/bash
# scripts/install.sh and scripts/install.ps1, which people use to get omg: with
# releases made here of the omg at hand, in a home of their own. The PATH of the
# person who runs this is left alone; only on GitHub's Windows the installer may
# change it, and take that back.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain
cd "$REPO_ROOT"

IN_W="$TMPDIR_TEST/install"
mkdir -p "$IN_W"
IN_KIND=$(omg_default_target)
if [ "$IN_KIND" = c ]; then
    echo "  (installing skipped: this omg is no part of a release)"
    return 0 2>/dev/null || exit 0
fi
IN_SAYS=$("$OMG_NATIVE" --version | tr -d '\r')
IN_EXE="${OMG_WINDOWS:+.exe}"

in_sum() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -c 1-64; }

# in_release VERSION: a release that has only what is needed here. omg says its own version all the same.
in_release() {
    local name="omg-$1-$IN_KIND" out="$IN_W/release-$1" file
    mkdir -p "$out" "$IN_W/$name/bin"
    cp -R "${OMG_NATIVE%/*}/std" "${OMG_NATIVE%/*}/x64" "${OMG_NATIVE%/*}/omg_rt.js" "$IN_W/$name/bin/"
    cp "$OMG_NATIVE" "$IN_W/$name/bin/omg$IN_EXE"
    # The first of the two has another program beside it, which is gone in the second.
    if [ "$1" = 9.1.0 ]; then
        printf '#!/bin/sh\necho beside\n' > "$IN_W/$name/bin/omg-beside"
        chmod +x "$IN_W/$name/bin/omg-beside"
    fi
    mkdir "$IN_W/$name/examples"
    cp examples/hello_world.omg "$IN_W/$name/examples/"
    cp LICENSE "$IN_W/$name/"
    if [ -n "$OMG_WINDOWS" ]; then
        file="$name.zip"
        (cd "$IN_W" && powershell.exe -NoProfile -Command "Compress-Archive -Path '$name' -DestinationPath 'release-$1/$file'") >/dev/null
    else
        file="$name.tar.gz"
        tar -C "$IN_W" -czf "$out/$file" "$name"
    fi
    rm -r "${IN_W:?}/$name"
    printf '%s  %s\n%s  %s\n' "$(in_sum "$out/$file")" "$file" "$(in_sum LICENSE)" "omg-os-$1.zip" > "$out/SHA256SUMS"
}

in_unix() {
    # A folder with a space in its name, as some people have.
    local home="$IN_W/a home" sh=$1 out old
    rm -rf "$home"
    mkdir -p "$home"
    printf 'alias a=b' > "$home/.bashrc"
    cp "$home/.bashrc" "$home/.bash_profile"
    in_run() { env -i HOME="$home" SHELL=/bin/bash PATH=/usr/bin:/bin "$sh" scripts/install.sh "$@" 2>&1; }
    # A new terminal, as the login shell of the person opens it.
    in_new_shell() { env -i HOME="$home" PATH=/usr/bin:/bin bash -c 'for f in .bashrc .bash_profile; do . "$HOME/$f"; done; '"$1" 2>&1; }

    out=$(in_run --from "$IN_W/release-9.1.0")
    assert_contains "$sh: a first installation" "Installed: $IN_SAYS" "$out"
    assert_eq "$sh: a new shell finds omg, which finds its files" "Hello, World!" \
        "$(in_new_shell 'omg "$HOME/.omg/omg-9.1.0-'"$IN_KIND"'/examples/hello_world.omg"')"
    assert_eq "$sh: and builds a program" "Hello, World!" \
        "$(in_new_shell 'cd "$HOME" && omg --build .omg/*/examples/hello_world.omg hello >/dev/null && ./hello && rm hello')"

    assert_eq "$sh: what comes with omg can be started too" "beside" "$(in_new_shell omg-beside)"

    out=$(in_run --from "$IN_W/release-9.2.0")
    assert_eq "$sh: which goes when a version has it no more" "omg" "$(ls "$home/.local/bin")"
    assert_eq "$sh: a newer version takes its place" "omg-9.2.0-$IN_KIND" "$(cd "$home/.omg" && ls -d omg-*)"
    assert_eq "$sh: the line for the PATH is there once" "1" "$(cat "$home/.bashrc" "$home/.bash_profile" | grep -c "installer of omg")"
    in_run --from "$IN_W/release-9.2.0" >/dev/null
    assert_eq "$sh: the same once more" "$IN_SAYS" "$(in_new_shell 'omg --version')"

    old=$(readlink "$home/.local/bin/omg")
    out=$(in_run --from "$IN_W/damaged")
    assert_contains "$sh: a damaged archive is refused" "is not what SHA256SUMS says. Nothing was installed." "$out"
    out=$(in_run --from "$IN_W/release-9.1.0" --version 9.3.0)
    assert_contains "$sh: so is another version than was asked for" "holds omg-9.1.0-$IN_KIND, not 9.3.0" "$out"
    out=$(in_run --from "$IN_W/nothing here")
    assert_contains "$sh: and a place with nothing" "cannot get" "$out"
    assert_eq "$sh: what was there still works" "$old $IN_SAYS" "$(readlink "$home/.local/bin/omg") $(in_new_shell 'omg --version')"
    assert_eq "$sh: and nothing is left over" "installed-by-script
omg-9.2.0-$IN_KIND" "$(ls "$home/.omg")"

    out=$(in_run --uninstall)
    assert_contains "$sh: it takes all away" "omg is gone." "$out"
    assert_eq "$sh: but nothing else" "alias a=b alias a=b ./.bash_profile ./.bashrc" \
        "$(cat "$home/.bashrc") $(cat "$home/.bash_profile") $(cd "$home" && find . -type f -o -type l | sort | tr '\n' ' ' | sed 's/ $//')"
    assert_contains "$sh: a second time there is nothing" "there is nothing in" "$(in_run --uninstall)"

    # As from the web: through a pipe, whole and broken off.
    env -i HOME="$home" SHELL=/bin/zsh PATH=/usr/bin:/bin "$sh" -s -- --from "$IN_W/release-9.1.0" --no-path < scripts/install.sh >/dev/null 2>&1
    assert_eq "$sh: through a pipe, with the PATH left alone" "$IN_SAYS none" \
        "$("$home/.local/bin/omg" --version) $([ -e "$home/.zshrc" ] && echo one || echo none)"
    head -c 6000 scripts/install.sh | env -i HOME="$home" PATH=/usr/bin:/bin "$sh" -s -- --from "$IN_W/release-9.2.0" >/dev/null 2>&1
    assert_eq "$sh: half a download does nothing" "omg-9.1.0-$IN_KIND" "$(cd "$home/.omg" && ls -d omg-*)"
    rm "$home/.local/bin/omg"
    echo mine > "$home/.local/bin/omg"
    out=$(in_run --from "$IN_W/release-9.2.0")
    assert_eq "$sh: a file of somebody else's stays" "mine omg-9.1.0-$IN_KIND" "$(cat "$home/.local/bin/omg") $(cd "$home/.omg" && ls -d omg-*)"
}

in_windows() {
    local shell=$1 to="$IN_W/a folder ($1)" out
    in_run() {
        "$shell" -NoProfile -ExecutionPolicy Bypass -File scripts/install.ps1 -To "$to" "$@" 2>&1 | tr -d '\r'
    }
    local path=(-NoPath)
    [ "${GITHUB_ACTIONS:-}" != true ] || path=()
    in_user_path() { "$shell" -NoProfile -Command '[string][Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("Environment").GetValue("Path", "", "DoNotExpandEnvironmentNames")' | tr -d '\r'; }
    local before
    before=$(in_user_path)

    out=$(in_run -From "$IN_W/release-9.1.0" ${path[@]+"${path[@]}"})
    assert_contains "$shell: a first installation" "Installed: $IN_SAYS" "$out"
    assert_eq "$shell: it finds its files" "Hello, World!" "$("$to/bin/omg.exe" "$to/examples/hello_world.omg" | tr -d '\r')"
    out=$(in_run -From "$IN_W/release-9.2.0" ${path[@]+"${path[@]}"})
    assert_contains "$shell: a newer version takes its place" "Getting omg-9.2.0-$IN_KIND.zip" "$out"
    assert_eq "$shell: and nothing is left over" "LICENSE bin examples installed-by-script" "$(LC_ALL=C ls "$to" | tr '\n' ' ' | sed 's/ $//')"
    if [ ${#path[@]} = 0 ]; then
        assert_eq "$shell: the PATH of the user has it once" "1" "$(in_user_path | tr ';' '\n' | grep -c "a folder ($shell).bin")"
    fi
    out=$(in_run -From "$IN_W/damaged" -NoPath)
    assert_contains "$shell: a damaged archive is refused" "is not what SHA256SUMS says" "$out"
    # While it runs its file cannot be deleted, but another can take its place.
    "$to/bin/omg.exe" -e 'sleep_ms(600000)' &
    local busy=$!
    sleep 1
    out=$(in_run -From "$IN_W/release-9.1.0" -NoPath)
    assert_contains "$shell: while omg runs a version can take its place" "Installed: $IN_SAYS" "$out"
    assert_eq "$shell: and the one that runs goes on" "yes" "$(kill -0 "$busy" 2>/dev/null && echo yes)"
    stop_program "$busy" 2>/dev/null || kill "$busy" 2>/dev/null
    wait "$busy" 2>/dev/null
    assert_eq "$shell: the new one works" "Hello, World!" "$("$to/bin/omg.exe" "$to/examples/hello_world.omg" | tr -d '\r')"
    out=$(in_run -Uninstall)
    assert_contains "$shell: it takes all away" "omg is gone." "$out"
    assert_eq "$shell: the folder too, and the PATH is as it was" "gone $before" "$([ -e "$to" ] && ls "$to" || echo gone) $(in_user_path)"
    mkdir -p "$to"
    echo mine > "$to/file"
    out=$(in_run -From "$IN_W/release-9.1.0" -NoPath)
    assert_contains "$shell: a folder of somebody else's stays" "is there and holds files that" "$out"
    # As from the web: `irm ... | iex` has no options, so by its text.
    rm -r "$to"
    out=$("$shell" -NoProfile -ExecutionPolicy Bypass -Command "& ([scriptblock]::Create((Get-Content -Raw scripts/install.ps1))) -From '$IN_W/release-9.1.0' -To '$to' -NoPath; 'and goes on'" 2>&1 | tr -d '\r')
    assert_contains "$shell: as a text that was downloaded" "and goes on" "$out"
    assert_eq "$shell: which has installed it" "$IN_SAYS" "$("$to/bin/omg.exe" --version | tr -d '\r')"
    rm -rf "$to"
}

section "Installing omg (scripts/install.sh, scripts/install.ps1)"

for in_version in 9.1.0 9.2.0; do in_release "$in_version"; done
cp -R "$IN_W/release-9.1.0" "$IN_W/damaged"
for in_file in "$IN_W/damaged"/omg-*; do echo x >> "$in_file"; done

if [ -n "$OMG_WINDOWS" ]; then
    for in_shell in powershell.exe pwsh.exe; do
        if command -v "$in_shell" >/dev/null 2>&1; then in_windows "${in_shell%.exe}"; else echo "  ($in_shell skipped: not installed)"; fi
    done
else
    for in_shell in sh dash bash; do
        if command -v "$in_shell" >/dev/null 2>&1; then in_unix "$in_shell"; else echo "  ($in_shell skipped: not installed)"; fi
    done
fi
