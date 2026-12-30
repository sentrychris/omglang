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
    # A file that no version had before.
    if [ "$1" = 9.3.0 ]; then echo new > "$IN_W/$name/NEWS.md"; fi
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
    rm "$home/.local/bin/omg"
    ln -s "../../dev/omg" "$home/.local/bin/omg"
    out=$(in_run --from "$IN_W/release-9.2.0")
    assert_contains "$sh: a link of somebody else's, too" "is there and is not from here" "$out"
    in_run --uninstall >/dev/null
    assert_eq "$sh: also when omg goes" "../../dev/omg" "$(readlink "$home/.local/bin/omg")"
    rm "$home/.local/bin/omg"

    # A folder of the person, with names that begin as ours.
    mkdir -p "$home/src/omg-notes"
    echo mine > "$home/src/omg-notes/a.omg"
    in_there() { env -i HOME="$home" SHELL=/bin/bash PATH=/usr/bin:/bin OMG_HOME="$home/src" "$sh" scripts/install.sh "$@" 2>&1; }
    assert_contains "$sh: a folder that holds other files is refused" "holds files that this script has not put there" "$(in_there --from "$IN_W/release-9.1.0")"
    mv "$home/src/omg-notes" "$home/omg-notes"
    in_there --from "$IN_W/release-9.1.0" >/dev/null
    mv "$home/omg-notes" "$home/src/omg-notes"
    in_there --from "$IN_W/release-9.2.0" >/dev/null
    assert_eq "$sh: what is put beside omg later stays" "omg-9.2.0-$IN_KIND omg-notes" "$(cd "$home/src" && ls -d omg-* | tr '\n' ' ' | sed 's/ $//')"
    in_there --uninstall >/dev/null
    assert_eq "$sh: also when omg goes from there" "omg-notes" "$(ls "$home/src")"

    # Lines with letters from before UTF-8, and another shell than when it was installed.
    printf 'export ONE=1\nexport NAME="Ren\351"\nexport TWO=2\n' > "$home/.bashrc"
    cp "$home/.bashrc" "$home/.bash_profile"
    cp "$home/.bashrc" "$home/before"
    in_run --from "$IN_W/release-9.1.0" >/dev/null
    env -i HOME="$home" SHELL=/bin/zsh LC_ALL=C.UTF-8 PATH=/usr/bin:/bin "$sh" scripts/install.sh --uninstall >/dev/null 2>&1
    assert_eq "$sh: the files of the shell are the same afterwards" "same same" \
        "$(cmp -s "$home/before" "$home/.bashrc" && echo same) $(cmp -s "$home/before" "$home/.bash_profile" && echo same)"

    # fish: what it finds without us, with us and after us. It keeps things in files of its own.
    if [ -x /usr/bin/fish ]; then
        in_fish() { env -i HOME="$home" SHELL=/usr/bin/fish PATH=/usr/bin:/bin "$@" 2>&1; }
        in_fish fish -c 'echo $PATH' > "$home/before"
        in_fish "$sh" scripts/install.sh --from "$IN_W/release-9.1.0" >/dev/null
        assert_eq "$sh: fish finds omg" "$IN_SAYS once" \
            "$(in_fish fish -c 'omg --version; count (string match -- "$HOME/.local/bin" $PATH)' | tr '\n' ' ' | sed 's/ 1 $/ once/')"
        in_fish "$sh" scripts/install.sh --uninstall >/dev/null
        assert_eq "$sh: and is afterwards as it was" "$(cat "$home/before")" "$(in_fish fish -c 'echo $PATH')"
    else
        echo "  (fish skipped: not installed)"
    fi

    # The same version again, when the new one cannot take the place of the one that is there:
    # a "mv" that fails the second time.
    in_run --from "$IN_W/release-9.1.0" >/dev/null
    mkdir -p "$IN_W/second"
    printf '#!/bin/sh\ncase "$1" in */new.*/omg-*) exit 1 ;; esac\nexec /bin/mv "$@"\n' > "$IN_W/second/mv"
    chmod +x "$IN_W/second/mv"
    out=$(env -i HOME="$home" SHELL=/bin/bash PATH="$IN_W/second:/usr/bin:/bin" "$sh" scripts/install.sh --from "$IN_W/release-9.1.0" 2>&1; echo "$?")
    assert_eq "$sh: what cannot take its place leaves the old one there" "1 $IN_SAYS installed-by-script omg-9.1.0-$IN_KIND" \
        "$(echo "$out" | tail -n 1) $(in_new_shell 'omg --version') $(ls "$home/.omg" | tr '\n' ' ' | sed 's/ $//')"
    in_run --uninstall >/dev/null

    # On a Mac bash reads only one of its files. It is said to be one here, and `uname` is all it asks.
    mkdir -p "$IN_W/mac"
    printf '#!/bin/sh\n[ "$*" = -m ] && echo %s || echo Darwin\n' "$(uname -m)" > "$IN_W/mac/uname"
    chmod +x "$IN_W/mac/uname"
    rm "$home/.bash_profile"
    echo 'export FROM_PROFILE=yes' > "$home/.profile"
    in_mac() { env -i HOME="$home" SHELL=/bin/bash PATH="$IN_W/mac:/usr/bin:/bin" "$sh" -c '. "$1"' sh "$IN_W/shell_file.sh"; }
    sed -n '/^shell_file()/,/^}/p' scripts/install.sh > "$IN_W/shell_file.sh"
    echo shell_file >> "$IN_W/shell_file.sh"
    assert_eq "$sh: on a Mac the file that bash reads already" "$home/.profile" "$(in_mac)"
    rm "$home/.profile"
    assert_eq "$sh: or a new one" "$home/.bash_profile" "$(in_mac)"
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
    # A terminal that stands in a folder holds it, and a file that the person has put there
    # is in the way of one that is new. Both times all is as it was.
    in_there() { LC_ALL=C ls "$to" | tr '\n' ' ' | sed 's/ $//'; "$to/bin/omg.exe" "$to/examples/hello_world.omg" | tr -d '\r'; }
    (cd "$to/examples" && exec "$to/bin/omg.exe" -e 'sleep_ms(600000)') &
    busy=$!
    sleep 1
    out=$(in_run -From "$IN_W/release-9.2.0" -NoPath)
    assert_contains "$shell: an update is refused while something holds a folder" "is in use. Close it" "$out"
    assert_eq "$shell: the version before is still there" "LICENSE bin examples installed-by-script
Hello, World!" "$(in_there)"
    out=$(in_run -Uninstall)
    assert_contains "$shell: nor does it go then" "is in use. Close it" "$out"
    assert_contains "$shell: and works on" "Hello, World!" "$(in_there)"
    stop_program "$busy" 2>/dev/null || kill "$busy" 2>/dev/null
    wait "$busy" 2>/dev/null
    echo mine > "$to/NEWS.md"
    out=$(in_run -From "$IN_W/release-9.3.0" -NoPath)
    assert_contains "$shell: an update is refused when a file is in its way" "The new version cannot take its place" "$out"
    assert_eq "$shell: that file and the version before are still there" "LICENSE NEWS.md bin examples installed-by-script
Hello, World! mine" "$(in_there) $(cat "$to/NEWS.md")"
    rm "$to/NEWS.md"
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
    in_release 9.3.0
    for in_shell in powershell.exe pwsh.exe; do
        if command -v "$in_shell" >/dev/null 2>&1; then in_windows "${in_shell%.exe}"; else echo "  ($in_shell skipped: not installed)"; fi
    done
else
    for in_shell in sh dash bash; do
        if command -v "$in_shell" >/dev/null 2>&1; then in_unix "$in_shell"; else echo "  ($in_shell skipped: not installed)"; fi
    done
fi

section "Packages (scripts/packages.sh)"

# A version that comes before another one, with archives for both processors:
# in both is the omg at hand, whose bytes nobody looks at here.
in_dist="$IN_W/dist"
in_version=9.4.0-beta.1
mkdir -p "$in_dist"
for in_chip in x64 arm64; do
    in_name="omg-$in_version-linux-$in_chip"
    mkdir -p "$IN_W/$in_name/bin"
    cp -R "${OMG_NATIVE%/*}/std" "${OMG_NATIVE%/*}/x64" "$IN_W/$in_name/bin/"
    cp "$OMG_NATIVE" "$IN_W/$in_name/bin/omg"
    for in_beside in omg-debug omg-lsp omg-pkg $([ "$in_chip" = arm64 ] || echo omg-trace); do
        printf '#!/bin/sh\necho %s\n' "$in_beside" > "$IN_W/$in_name/bin/$in_beside"
        chmod +x "$IN_W/$in_name/bin/$in_beside"
    done
    cp -R examples LICENSE CHANGELOG.md "$IN_W/$in_name/"
    [ -n "$OMG_WINDOWS" ] || tar -C "$IN_W" -czf "$in_dist/$in_name.tar.gz" "$in_name"
    rm -r "${IN_W:?}/$in_name"
done
in_n=1
for in_name in linux-x64.tar.gz linux-arm64.tar.gz macos-arm64.tar.gz macos-x64.tar.gz windows-x64.zip windows-arm64.zip c.tar.gz; do
    printf '%064d  omg-%s-%s\n' "$in_n" "$in_version" "$in_name"
    in_n=$((in_n + 1))
done > "$in_dist/SHA256SUMS"

bash scripts/packages.sh lists "$in_dist" >/dev/null
in_lists="$in_dist/publish"
# Each address stands before the checksum of what it names.
in_pairs() { tr -d "'()\",\r" < "$1" | tr 'A-F' 'a-f' | grep -Eo 'omg-9[^ ]*-(linux|macos|windows)-[a-z0-9]*\.(tar\.gz|zip)|\b[0-9]{64}\b' | sed 's/^0*//; s/^omg-9.4.0-beta.1-//' | tr '\n' ' ' | sed 's/ $//'; }
assert_eq "winget: address and checksum" "windows-x64.zip 5 windows-arm64.zip 6" "$(in_pairs "$in_lists/winget/OMGLang.OMG.installer.yaml")"
assert_eq "Scoop: the same" "windows-x64.zip 5 windows-arm64.zip 6" "$(sed '/autoupdate/,$d' "$in_lists/omglang.json" > "$IN_W/scoop"; in_pairs "$IN_W/scoop")"
assert_eq "Homebrew: each system has its own" "macos-arm64.tar.gz 3 macos-x64.tar.gz 4 linux-arm64.tar.gz 2 linux-x64.tar.gz 1" "$(in_pairs "$in_lists/omglang.rb")"
assert_eq "Arch Linux: too" "linux-x64.tar.gz linux-arm64.tar.gz 1 2" "$(in_pairs "$in_lists/aur/PKGBUILD")"
assert_eq "Arch Linux: and its .SRCINFO" "linux-x64.tar.gz 1 linux-arm64.tar.gz 2" "$(in_pairs "$in_lists/aur/.SRCINFO")"
cat > "$IN_W/version.omg" <<'EOF_OMG'
;;;omg
import "std/json" as json
alloc h := file_open(args[1], "r")
emit json.parse(file_read(h))["version"]
file_close(h)
EOF_OMG
assert_eq "the file for Scoop is JSON" "$in_version" "$(cd "$in_lists" && "$OMG_NATIVE" "$IN_W/version.omg" omglang.json 2>&1 | tr -d '\r')"
# As makepkg does it: the archive lies beside the folder that was in it.
in_out=$(
    mkdir -p "$IN_W/arch/omg-$in_version-linux-x64/bin/std" "$IN_W/arch/omg-$in_version-linux-x64/examples"
    cd "$IN_W/arch" && touch "omg-$in_version-linux-x64.tar.gz" && cd "omg-$in_version-linux-x64" &&
        echo 'echo started' > bin/omg && chmod +x bin/omg && touch LICENSE CHANGELOG.md && cd .. &&
        pkgdir="$IN_W/arch/made" && source "$in_lists/aur/PKGBUILD" && package && "$IN_W/arch/made/usr/bin/omg"
)
assert_eq "Arch Linux: the package has a command that starts" "started" "$in_out"
if command -v ruby >/dev/null 2>&1; then
    assert_contains "the formula is Ruby" "Syntax OK" "$(ruby -c "$in_lists/omglang.rb" 2>&1)"
fi
sed -i.bak '/macos-x64/d' "$in_dist/SHA256SUMS"
assert_contains "a release without one of them is refused" "SHA256SUMS has nothing for macos-x64.tar.gz" "$(bash scripts/packages.sh lists "$in_dist" 2>&1)"

if [ "$IN_KIND" = linux-x64 ] && command -v dpkg-deb >/dev/null 2>&1 && command -v rpmbuild >/dev/null 2>&1; then
    in_out=$(bash scripts/packages.sh linux "$in_dist" 2>&1)
    assert_contains "packages for Linux" "omglang_${in_version}_amd64.deb, omglang-$in_version.x86_64.rpm" "$in_out"
    dpkg-deb -x "$in_dist/omglang_${in_version}_amd64.deb" "$IN_W/debian"
    assert_eq ".deb: omg finds its files through its link" "Hello, World!" \
        "$("$IN_W/debian/usr/bin/omg" "$IN_W/debian/usr/share/doc/omglang/examples/hello_world.omg" 2>&1)"
    assert_eq ".deb: and what belongs to it, the debugger's helper beside it" "omg omg-debug omg-lsp omg-pkg omg-trace" \
        "$(LC_ALL=C ls "$IN_W/debian/usr/bin" | tr '\n' ' ')$("$IN_W/debian/usr/lib/omglang/omg-trace")"
    assert_eq ".deb: it comes before the version itself" "amd64 yes" \
        "$(dpkg-deb -f "$in_dist/omglang_${in_version}_amd64.deb" Architecture) $(dpkg --compare-versions "$(dpkg-deb -f "$in_dist/omglang_${in_version}_amd64.deb" Version)" lt 9.4.0 && echo yes)"
    assert_eq ".deb: nobody may write to it but root" "" "$(dpkg-deb -c "$in_dist/omglang_${in_version}_arm64.deb" | grep -Ev '^(drwxr-xr-x|-rw-r--r--|-rwxr-xr-x|lrwxrwxrwx) root/root')"
    assert_eq ".rpm: the same files" "$(cd "$IN_W/debian" && find usr -type f -o -type l | LC_ALL=C sort)" \
        "$(rpm -qpl "$in_dist/omglang-$in_version.x86_64.rpm" | sed 's|^/||' | while read -r in_file; do [ -d "$IN_W/debian/$in_file" ] || echo "$in_file"; done | LC_ALL=C sort)"
    assert_eq ".rpm: for the other processor, and it needs nothing" "aarch64 9.4.0~beta.1 " \
        "$(rpm -qp --qf '%{ARCH} %{VERSION} ' "$in_dist/omglang-$in_version.aarch64.rpm")$(rpm -qpR "$in_dist/omglang-$in_version.aarch64.rpm" | grep -v '^rpmlib')"
else
    echo "  (packages for Linux skipped: made on Linux x86-64 with dpkg-deb and rpmbuild)"
fi
