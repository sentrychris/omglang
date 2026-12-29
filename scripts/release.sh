#!/bin/bash
# Make the files of a release in dist/, from the last commit:
#
#   omg-VERSION-linux-x64.tar.gz      omg, omg-pkg, omg-lsp and omg-debug for Linux
#   omg-VERSION-linux-arm64.tar.gz    the same for Linux on 64-bit ARM
#   omg-VERSION-macos-arm64.tar.gz    the same for macOS on Apple's processors
#   omg-VERSION-macos-x64.tar.gz      the same for macOS on Intel's processors
#   omg-VERSION-windows-x64.zip       the same for Windows on x86-64
#   omg-VERSION-windows-arm64.zip     the same for Windows on 64-bit ARM
#   omg-VERSION-c.tar.gz              omg and omg-debug as one C file each,
#                                     for anything else with a compiler
#   omglang_VERSION_amd64.deb         the same as a package for Debian and Ubuntu,
#   omglang_VERSION_arm64.deb         and for Fedora and what is like them
#   omglang-VERSION.x86_64.rpm        (scripts/packages.sh)
#   omglang-VERSION.aarch64.rpm
#   omg-os-VERSION.zip                OMG OS with its desktop and programs
#   omg-os-kernel-VERSION.zip         the kernel and its console alone
#   omg-language-support-VERSION.vsix the VS Code extension, which has a
#                                     version of its own
#   SHA256SUMS                        checksums of all of these
#
# and what is no file of the release: dist/notes.md, the version's part of
# CHANGELOG.md, and dist/publish/, what winget, Homebrew, Scoop and Arch Linux
# want to know of it. Nothing is published, tagged or uploaded:
# .github/workflows/release.yml does that, for a tag, with what this script
# made. docs/agents/releasing.md has the steps of a release.
#
# Usage: scripts/release.sh [--draft] [--no-extension] [--no-os]
#   --draft         the notes may come from "Unreleased", for a try before
#                   the changelog has a heading for the version
#   --no-extension  leave the VS Code extension out (it is the only part
#                   that needs node, npm and the network)
#   --no-os         leave OMG OS out, which takes most of the time
#
# VERSION is the one in src/omg.omg, which `omg --version` prints. It
# runs on Linux x86-64, where omg can build for every system.
#
# Everything is built in one fixed folder from a clean export of the
# commit, because a built program holds the paths of its sources. So the
# same commit gives the same bytes on any machine, apart from the
# extension and the number that the file system of OMG OS takes by chance,
# and anyone can check a release by making it again.
set -eu
cd "$(dirname "$0")/.."

DRAFT=
EXTENSION=1
OS=1
for arg in "$@"; do
    case "$arg" in
        --draft) DRAFT=1 ;;
        --no-extension) EXTENSION= ;;
        --no-os) OS= ;;
        *) echo "usage: scripts/release.sh [--draft] [--no-extension] [--no-os]" >&2; exit 1 ;;
    esac
done

if [ "$(uname -sm)" != "Linux x86_64" ]; then
    echo "scripts/release.sh runs on Linux x86-64, not on $(uname -sm)." >&2
    exit 1
fi
for tool in git tar gzip zip sha256sum dpkg-deb rpmbuild ${EXTENSION:+npm}; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "scripts/release.sh needs $tool." >&2
        exit 1
    fi
done

VERSION=$(sed -n 's/^alloc VERSION := "\(.*\)"$/\1/p' src/omg.omg)
if ! printf '%s' "$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$'; then
    echo "src/omg.omg has no VERSION like 1.2.3: '$VERSION'" >&2
    exit 1
fi
if [ -n "$(git status --porcelain)" ]; then
    echo "note: there are uncommitted changes here. They are not in the release."
fi

DIST="$PWD/dist"
WORK="${OMG_RELEASE_WORK:-/tmp/omg-release}"
SOURCE="$WORK/omg-$VERSION"
WHEN=$(git log -1 --format=%ct)
WEB=https://github.com/sentrychris/omglang

rm -rf "$DIST" "$WORK"
mkdir -p "$DIST" "$SOURCE"
git archive HEAD | tar -x -C "$SOURCE"
cd "$SOURCE"

echo "== omg $VERSION, from $(git -C "$DIST" rev-parse --short HEAD)"
scripts/build.sh
bin/omg --emit-c src/omg.omg "$WORK/omg.c"
bin/omg --emit-c tools/debugger/debug.omg "$WORK/omg-debug.c"
bin/omg --emit-c tools/pkg/pkg.omg "$WORK/omg-pkg.c"
bin/omg --build src/omg.omg "$WORK/omg-arm64" --target linux-arm64
bin/omg --build src/omg.omg "$WORK/omg-arm64.exe" --target windows-arm64
# Its name is part of its signature.
for kind in macos-arm64 macos-x64; do
    mkdir "$WORK/$kind"
    bin/omg --build src/omg.omg "$WORK/$kind/omg" --target "$kind"
done

# std/ui is made of many files, which lie in tools/ beside std/ as in the
# repository, with fonts for the text of windows. For letters that these
# do not have, a program takes the fonts of its system.
mkdir -p "$WORK/ui/std" "$WORK/ui/tools/draw/fonts"
cp std/ui.omg "$WORK/ui/std/"
bin/omg scripts/imports.omg std/ui.omg | grep '^tools/' | while read -r file; do
    mkdir -p "$WORK/ui/$(dirname "$file")"
    cp "$file" "$WORK/ui/$file"
done
cp tools/draw/fonts/{Inter,LiberationSans,LiberationMono}-*.ttf tools/draw/fonts/{Inter,Liberation}-LICENSE.txt "$WORK/ui/tools/draw/fonts/"

echo "== The programs beside omg"
for system in linux-x64 linux-arm64 macos-arm64 macos-x64 windows-x64 windows-arm64 c; do mkdir -p "$WORK/beside/$system"; done
# beside NAME SOURCE [SYSTEM...]: a program that lies beside omg, for all systems or for these.
beside() {
    local name="$1" source="$2" system exe
    shift 2
    [ $# -gt 0 ] || set -- linux-x64 linux-arm64 macos-arm64 macos-x64 windows-x64 windows-arm64 c
    for system in "$@"; do
        exe=
        case "$system" in
            # Where omg itself is made from C, this is bytecode, which any omg runs.
            c)
                bin/omg --compile "$source" "$WORK/beside/c/$name.omgb"
                printf '#!/bin/sh\nhere=$(dirname "$0")\nexec "$here/omg" "$here/%s.omgb" "$@"\n' "$name" > "$WORK/beside/c/$name"
                chmod +x "$WORK/beside/c/$name"
                continue ;;
            windows-*) exe=.exe ;;
        esac
        bin/omg --build "$source" "$WORK/beside/$system/$name$exe" --target "$system"
    done
}
beside omg-pkg tools/pkg/pkg.omg
beside omg-lsp tools/lsp/lsp.omg
# For the last kind it is a C file too: as bytecode the interpreter would run in an interpreter.
beside omg-debug tools/debugger/debug.omg linux-x64 linux-arm64 macos-arm64 macos-x64 windows-x64 windows-arm64
# What holds machine code for it. Without this the interpreter runs the program.
bin/omg --build --raw tools/debugger/raw/trace.omg "$WORK/beside/linux-x64/omg-trace"

# What every archive of omg holds beside omg itself: it reads these from
# the folder it is in.
# folder SYSTEM: start one, and print its path.
folder() {
    local dir="$WORK/omg-$VERSION-$1"
    mkdir -p "$dir/bin"
    cp -R bin/std bin/x64 bin/omg_rt.h bin/raw_rt.h bin/omg_rt.js "$dir/bin/"
    cp -R "$WORK/ui/." "$dir/bin/"
    cp "$WORK/beside/$1/"* tools/pkg/packages.toml "$dir/bin/"
    cp -R examples "$dir/"
    cp LICENSE CHANGELOG.md "$dir/"
    echo "$dir"
}

# readme DIR HOW-TO-START: the README of an archive.
readme() {
    local debugger=
    [ ! -e "$1/bin/omg-debug" ] && [ ! -e "$1/bin/omg-debug.exe" ] || debugger=" \`omg-debug\` goes through a program line by line."
    cat > "$1/README.md" <<EOF_README
# OMG $VERSION

OMG is a small programming language. This folder has \`omg\`, which runs
programs, builds them into executables and is the whole toolchain,
\`omg-pkg\`, which gets packages that others have written, and \`omg-lsp\`,
the language server for your editor.$debugger

$2

Keep the files in \`bin/\` together: \`omg\` looks for its runtime and the
standard library next to itself.

\`\`\`sh
omg examples/hello_world.omg            # run a program
omg --build examples/hello_world.omg hello   # make it an executable
omg                                     # try things out line by line
omg --help
omg-pkg --help                          # packages for your projects
omg-lsp --help                          # what your editor starts
\`\`\`

- The manual: <$WEB/tree/v$VERSION/docs>
- What to write into the settings of an editor: <$WEB/blob/v$VERSION/tools/lsp/README.md#editors>
- What is new: [CHANGELOG.md](CHANGELOG.md)
- The source, and where to report a problem: <$WEB>
EOF_README
}

# Archives list their files in one order, with one owner and the time of
# the commit, so that they come out the same every time.
stamp() { find "$1" -exec touch -h -d "@$WHEN" {} +; }
pack_tar() {
    stamp "$WORK/$1"
    tar -C "$WORK" --sort=name --owner=0 --group=0 --numeric-owner --format=ustar -cf - "$1" |
        gzip -9 -n > "$DIST/$1.tar.gz"
}
pack_zip() {
    stamp "$WORK/$1"
    (cd "$WORK" && find "$1" | LC_ALL=C sort | TZ=UTC zip -q -9 -X "$DIST/$1.zip" -@)
}

# unix SYSTEM OMG [MORE]: the archive for this kind of machine, with more in
# its README.
unix() {
    local dir
    dir=$(folder "$1")
    cp "$2" "$dir/bin/omg"
    chmod +x "$dir/bin/omg"
    readme "$dir" "Nothing has to be installed. Put \`bin\` on your PATH:

\`\`\`sh
export PATH=\"\$PWD/bin:\$PATH\"
\`\`\`${3:-}"
    pack_tar "omg-$VERSION-$1"
}
echo "== Linux x86-64"
unix linux-x64 bin/omg

echo "== Linux on 64-bit ARM"
unix linux-arm64 "$WORK/omg-arm64"

echo "== macOS"
for kind in macos-arm64 macos-x64; do
    unix "$kind" "$WORK/$kind/omg" "

macOS does not start programs that a browser has downloaded unless Apple knows
who made them. This tells it that you want this one:

\`\`\`sh
xattr -d com.apple.quarantine bin/omg bin/omg-pkg bin/omg-lsp bin/omg-debug
\`\`\`"
done

# windows KIND OMG: the archive for this kind of Windows.
windows() {
    local dir
    dir=$(folder "$1")
    cp "$2" "$dir/bin/omg.exe"
    readme "$dir" "Nothing has to be installed. Put \`bin\` on your PATH, in PowerShell:

\`\`\`powershell
\$env:Path = \"\$PWD\\bin;\$env:Path\"
\`\`\`"
    pack_zip "omg-$VERSION-$1"
}
echo "== Windows"
windows windows-x64 bin/omg.exe
windows windows-arm64 "$WORK/omg-arm64.exe"

echo "== C source, for other systems"
dir=$(folder c)
cp "$WORK/omg.c" "$WORK/omg-debug.c" "$WORK/omg-pkg.c" "$dir/"
readme "$dir" "Here it is one C file, for other systems with a C compiler.
Compile it once, and put \`bin\` on your PATH:

\`\`\`sh
cc -O3 -w omg.c -o bin/omg -lm          # add -ldl if the linker asks for dlopen
export PATH=\"\$PWD/bin:\$PATH\"
\`\`\`

That takes about a quarter of an hour. With \`-O1\` it is done in a third of the time, and
\`omg\` is then about a tenth slower.

\`omg-debug\`, which goes through a program line by line, is another one, if you want it.
\`omg-pkg\` works as it is, but it needs a minute to get anything from the web, and
half a second when it is compiled, too:

\`\`\`sh
cc -O1 -w omg-debug.c -o bin/omg-debug -lm
cc -O1 -w omg-pkg.c -o bin/omg-pkg -lm
\`\`\`

\`omg --build\` uses the C compiler too on these systems."
pack_tar "omg-$VERSION-c"

echo "== Packages for Linux"
scripts/packages.sh linux "$DIST"

# os_folder NAME WHAT: a folder for an image of OMG OS, with what starts it.
os_folder() {
    mkdir -p "$WORK/$1"
    cp tools/os/run-qemu.sh tools/os/run-vbox.ps1 LICENSE "$WORK/$1/"
    cat > "$WORK/$1/README.md" <<EOF
# OMG OS $VERSION

$2

**It was tried in virtual machines only**, and never on a real PC. Nobody outside
the project has reviewed its security. Do not write it to a disk that you need.

Start it in QEMU, on Linux or macOS:

\`\`\`sh
./run-qemu.sh omgos.vhd -m 512M
\`\`\`

Or in VirtualBox, in PowerShell on Windows:

\`\`\`powershell
.\\run-vbox.ps1 -VhdPath omgos.vhd
\`\`\`

What it can do, and how to work on it: <$WEB/blob/v$VERSION/tools/os/README.md>.
How well each part works: <$WEB/blob/v$VERSION/STATUS.md>.
EOF
}

whole_os() {
    echo "== OMG OS"
    os_folder "omg-os-$VERSION" "The whole system: the kernel, the desktop, its programs and commands, and
\`omg\` itself. When it starts for the first time it asks who will use it.

\`LICENSE\` is for what was written for OMG. What comes from others is not under it but
under its own licence, which lies beside it on the disk. \`licenses/\` here has three of them:
those of MediaTek and Intel, whose files for Wi-Fi chips are in \`/usr/lib/firmware\`, and that of
the makers of AV1, whose patents the film player may use."
    # They are on the disk too. They want to be with whatever is given away.
    mkdir "$WORK/omg-os-$VERSION/licenses"
    cp tools/video/AV1-PATENTS.txt tools/wifi/firmware/mt7601u-LICENSE.txt tools/wifi/firmware/iwlwifi-LICENSE.txt tools/bluetooth/firmware/ibt-LICENSE.txt "$WORK/omg-os-$VERSION/licenses/"
    mkdir -p "$WORK/whole"
    bin/omg tools/os/build_system.omg "$WORK/whole/omgos" >/dev/null
    mv "$WORK/whole/omgos.vhd" "$WORK/omg-os-$VERSION/"
    rm -r "$WORK/whole"
    pack_zip "omg-os-$VERSION"

    os_folder "omg-os-kernel-$VERSION" "The kernel alone, on a small disk. It shows its own console, which has
commands for files, disks, programs and the network, and no desktop."
    # Built first and then run: the builder holds a compiler, and as machine
    # code it takes a second and not a minute.
    bin/omg --build tools/os/build_os.omg tools/os/build_os >/dev/null
    tools/os/build_os "$WORK/kernel"
    mv "$WORK/kernel.vhd" "$WORK/omg-os-kernel-$VERSION/omgos.vhd"
    pack_zip "omg-os-kernel-$VERSION"
}
[ -z "$OS" ] || whole_os

if [ -n "$EXTENSION" ]; then
    echo "== VS Code extension"
    cd vscode
    extension=$(sed -n 's/^  "version": "\(.*\)",$/\1/p' package.json)
    npm ci --no-audit --no-fund
    npm run package
    mv omg-language-support.vsix "$DIST/omg-language-support-$extension.vsix"
    cd ..
fi

echo "== Checksums and notes"
(
    cd "$DIST"
    shopt -s nullglob
    LC_ALL=C
    sha256sum -- *.tar.gz *.zip *.vsix *.deb *.rpm > SHA256SUMS
)
scripts/packages.sh lists "$DIST"
heading=$VERSION
if [ -n "$DRAFT" ] && ! grep -Eq "^## ${VERSION//./\\.}( |\$)" CHANGELOG.md; then
    echo "note: CHANGELOG.md has no heading for $VERSION yet, so the notes come from Unreleased."
    heading=Unreleased
fi
bin/omg scripts/release-notes.omg CHANGELOG.md "$heading" "$WEB/blob/v$VERSION/" > "$DIST/notes.md"

rm -rf "$WORK"
echo
cat "$DIST/SHA256SUMS"
