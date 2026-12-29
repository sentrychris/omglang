#!/bin/bash
# What the package managers of each system want, made from the files of a
# release in a folder (dist/ if none is given):
#
#   scripts/packages.sh linux [DIR]
#       omglang_VERSION_{amd64,arm64}.deb and omglang-VERSION.{x86_64,aarch64}.rpm,
#       from the archives for Linux. Needs dpkg-deb and rpmbuild.
#   scripts/packages.sh lists [DIR] [--at ADDRESS]
#       publish/, from SHA256SUMS alone, so also for a release that is out:
#         winget/      three files for github.com/microsoft/winget-pkgs
#         omglang.rb   a formula for a tap of Homebrew
#         PKGBUILD     and .SRCINFO, for the AUR of Arch Linux
#         omglang.json for Scoop on Windows
#       ADDRESS is where the archives are, if not in the release at GitHub.
#
# Nothing is sent anywhere. docs/agents/releasing.md says what is done with
# these files, and by whom.
#
# The packages are called omglang and the command in them omg. Everything is in
# one folder, because omg looks for its runtime and std/ beside itself, and it
# finds that folder also when it is started through a link.
set -eu
REPO=$(cd "$(dirname "$0")/.." && pwd)
WEB=https://github.com/sentrychris/omglang
# The programs in bin/ of an archive that people start.
COMMANDS="omg omg-debug omg-lsp omg-pkg"
WHAT="Programming language with a compiler that needs no other tools"
# No line longer than 80 with the blank in front that some formats want.
ABOUT="omg runs programs written in OMG, checks them, formats them, and builds
them into executables for Linux, Windows and macOS, on any of these systems
and without a C compiler, an assembler or a linker. The standard library is
in the package."

usage() { sed -n '4,16s/^# \{0,1\}//p' "$0" >&2; exit 1; }
fail() { echo "scripts/packages.sh: $*" >&2; exit 1; }

[ $# -gt 0 ] || usage
MODE=$1
shift
DIST=$REPO/dist
AT=
while [ $# -gt 0 ]; do
    case "$1" in
        --at) [ $# -gt 1 ] || usage; AT=$2; shift 2 ;;
        -*) usage ;;
        *) DIST=$1; shift ;;
    esac
done
DIST=$(cd "$DIST" && pwd)

# The version, by the name of an archive that every release has.
version_of() { sed -n 's/^omg-\(.*\)-linux-x64\.tar\.gz$/\1/p' | head -n 1; }

linux() {
    local tool version kind work size when
    for tool in dpkg-deb rpmbuild tar; do
        command -v "$tool" >/dev/null 2>&1 || fail "this needs $tool"
    done
    version=$(ls "$DIST" | version_of)
    [ -n "$version" ] || fail "there is no omg-VERSION-linux-x64.tar.gz in $DIST"
    # In there 0.3.0-beta.1 is 0.3.0~beta.1, which comes before 0.3.0. The names
    # of the files keep the dash, because GitHub does not keep a tilde.
    local plain=${version//-/\~}
    work=$(mktemp -d)
    # shellcheck disable=SC2064
    trap "rm -rf '$work'" EXIT
    # packages OURS DEB RPM: for the processor with these three names.
    packages() {
        local ours=$1 deb=$2 rpm=$3
        local command from="$work/$ours/omg-$version-linux-$ours" root="$work/$ours/root"
        mkdir -p "$work/$ours" "$root/usr/bin" "$root/usr/lib" "$root/usr/share/doc/omglang"
        tar -C "$work/$ours" -xzf "$DIST/omg-$version-linux-$ours.tar.gz"
        # omg-debug starts omg-trace, which people do not. There is one for x86-64 only.
        command=$(cd "$from/bin" && find . -maxdepth 1 -type f -perm -100 | sed 's|^./||' | grep -vx omg-trace | LC_ALL=C sort | xargs)
        [ "$command" = "$COMMANDS" ] || fail "bin/ of omg-$version-linux-$ours.tar.gz has the programs $command. COMMANDS in scripts/packages.sh has to say the same"
        # The time of what is in it, so that the same archive gives the same package.
        when=$(stat -c %Y "$from/LICENSE")
        mv "$from/bin" "$root/usr/lib/omglang"
        for command in $COMMANDS; do ln -s "../lib/omglang/$command" "$root/usr/bin/$command"; done
        mv "$from/examples" "$root/usr/share/doc/omglang/"
        cp "$from/LICENSE" "$root/usr/share/doc/omglang/copyright"
        cp "$from/CHANGELOG.md" "$root/usr/share/doc/omglang/"
        find "$root" -type d -exec chmod 755 {} +
        find "$root" -type f -exec chmod 644 {} +
        for command in $COMMANDS; do chmod 755 "$root/usr/lib/omglang/$command"; done
        [ ! -f "$root/usr/lib/omglang/omg-trace" ] || chmod 755 "$root/usr/lib/omglang/omg-trace"

        size=$(du -sk --apparent-size "$root" | cut -f 1)
        mkdir "$root/DEBIAN"
        cat > "$root/DEBIAN/control" <<EOF_CONTROL
Package: omglang
Version: $plain
Architecture: $deb
Maintainer: OMG <sentrychris@users.noreply.github.com>
Installed-Size: $size
Section: devel
Priority: optional
Homepage: $WEB
Description: $WHAT
$(printf '%s\n' "$ABOUT" | sed 's/^/ /')
EOF_CONTROL
        (cd "$root" && find usr -type f | LC_ALL=C sort | xargs -d '\n' md5sum) > "$root/DEBIAN/md5sums"
        chmod 644 "$root/DEBIAN/"*
        find "$root" -exec touch -h -d "@$when" {} +
        SOURCE_DATE_EPOCH=$when dpkg-deb --root-owner-group -Zxz --build "$root" "$DIST/omglang_${version}_$deb.deb" >/dev/null
        rm -r "$root/DEBIAN"

        # rpmbuild is not to look into what is there: it would strip omg, and ask
        # for the programs that examples name.
        cat > "$work/$ours/omglang.spec" <<EOF_SPEC
%global debug_package %{nil}
%global __os_install_post %{nil}
%global _build_id_links none
%global use_source_date_epoch_as_buildtime 1
%global clamp_mtime_to_source_date_epoch 1
%global _buildhost omglang
Name: omglang
Version: $plain
Release: 1
Summary: $WHAT
License: MIT
URL: $WEB
AutoReqProv: no
%description
$ABOUT
%install
cp -a "$root/." "%{buildroot}/"
%files
$(printf '/usr/bin/%s\n' $COMMANDS)
/usr/lib/omglang
%doc /usr/share/doc/omglang
EOF_SPEC
        SOURCE_DATE_EPOCH=$when rpmbuild -bb --quiet --target "$rpm" \
            --define "_topdir $work/$ours/rpm" --define "_rpmdir $DIST" \
            --define "_rpmfilename omglang-$version.$rpm.rpm" "$work/$ours/omglang.spec" >"$work/$ours/rpm.log" 2>&1 ||
            { cat "$work/$ours/rpm.log" >&2; fail "rpmbuild has failed"; }
        echo "omglang_${version}_$deb.deb, omglang-$version.$rpm.rpm"
    }
    packages x64 amd64 x86_64 &
    kind=$!
    packages arm64 arm64 aarch64
    wait "$kind"
}

lists() {
    local version out sums kind
    [ -f "$DIST/SHA256SUMS" ] || fail "there is no SHA256SUMS in $DIST"
    version=$(sed 's/^[0-9a-f]* [ *]//' "$DIST/SHA256SUMS" | version_of)
    [ -n "$version" ] || fail "$DIST/SHA256SUMS has no omg-VERSION-linux-x64.tar.gz"
    AT=${AT:-$WEB/releases/download/v$version}
    out=$DIST/publish
    # sum KIND: the checksum of the archive with this end of its name.
    sum() {
        local found
        found=$(sed -n "s/^\([0-9a-f]\{64\}\) [ *]omg-${version//./\\.}-$1\$/\1/p" "$DIST/SHA256SUMS")
        [ -n "$found" ] || fail "SHA256SUMS has nothing for $1"
        printf '%s' "$found"
    }
    for kind in linux-x64.tar.gz linux-arm64.tar.gz macos-arm64.tar.gz macos-x64.tar.gz windows-x64.zip windows-arm64.zip; do
        sum "$kind" >/dev/null
    done
    rm -rf "$out"
    mkdir -p "$out/winget" "$out/aur"

    local id=OMGLang.OMG
    cat > "$out/winget/$id.yaml" <<EOF_VERSION
# yaml-language-server: \$schema=https://aka.ms/winget-manifest.version.1.10.0.schema.json
PackageIdentifier: $id
PackageVersion: $version
DefaultLocale: en-US
ManifestType: version
ManifestVersion: 1.10.0
EOF_VERSION
    # Through a link in a folder that is on the PATH already.
    cat > "$out/winget/$id.installer.yaml" <<EOF_INSTALLER
# yaml-language-server: \$schema=https://aka.ms/winget-manifest.installer.1.10.0.schema.json
PackageIdentifier: $id
PackageVersion: $version
MinimumOSVersion: 10.0.17763.0
InstallerType: zip
NestedInstallerType: portable
Commands:
$(printf -- '- %s\n' $COMMANDS)
UpgradeBehavior: uninstallPrevious
Installers:
$(for chip in x64 arm64; do
    echo "- Architecture: $chip
  InstallerUrl: $AT/omg-$version-windows-$chip.zip
  InstallerSha256: $(sum "windows-$chip.zip" | tr a-f A-F)
  NestedInstallerFiles:"
    for c in $COMMANDS; do
        echo "  - RelativeFilePath: omg-$version-windows-$chip\\bin\\$c.exe
    PortableCommandAlias: $c"
    done
done)
ManifestType: installer
ManifestVersion: 1.10.0
EOF_INSTALLER
    cat > "$out/winget/$id.locale.en-US.yaml" <<EOF_LOCALE
# yaml-language-server: \$schema=https://aka.ms/winget-manifest.defaultLocale.1.10.0.schema.json
PackageIdentifier: $id
PackageVersion: $version
PackageLocale: en-US
Publisher: OMGLang
PublisherUrl: $WEB
PublisherSupportUrl: $WEB/issues
PackageName: OMG
PackageUrl: $WEB
License: MIT
LicenseUrl: $WEB/blob/v$version/LICENSE
ShortDescription: $WHAT.
Description: |-
$(printf '%s\n' "$ABOUT" | sed 's/^/  /')
Tags:
- compiler
- interpreter
- omg
- programming-language
ReleaseNotesUrl: $WEB/releases/tag/v$version
ManifestType: defaultLocale
ManifestVersion: 1.10.0
EOF_LOCALE

    cat > "$out/omglang.json" <<EOF_SCOOP
{
    "version": "$version",
    "description": "$WHAT",
    "homepage": "$WEB",
    "license": "MIT",
    "architecture": {
        "64bit": {
            "url": "$AT/omg-$version-windows-x64.zip",
            "hash": "$(sum windows-x64.zip)",
            "extract_dir": "omg-$version-windows-x64"
        },
        "arm64": {
            "url": "$AT/omg-$version-windows-arm64.zip",
            "hash": "$(sum windows-arm64.zip)",
            "extract_dir": "omg-$version-windows-arm64"
        }
    },
    "env_add_path": "bin",
    "checkver": { "github": "$WEB" },
    "autoupdate": {
        "architecture": {
            "64bit": {
                "url": "$WEB/releases/download/v\$version/omg-\$version-windows-x64.zip",
                "extract_dir": "omg-\$version-windows-x64"
            },
            "arm64": {
                "url": "$WEB/releases/download/v\$version/omg-\$version-windows-arm64.zip",
                "extract_dir": "omg-\$version-windows-arm64"
            }
        },
        "hash": { "url": "\$baseurl/SHA256SUMS" }
    }
}
EOF_SCOOP

    # brew takes the version from the address.
    cat > "$out/omglang.rb" <<EOF_BREW
class Omglang < Formula
  desc "$WHAT"
  homepage "$WEB"
  license "MIT"

$(for kind in macos linux; do
    echo "  on_$kind do"
    for chip in arm:arm64 intel:x64; do
        echo "    on_${chip%:*} do"
        echo "      url \"$AT/omg-$version-$kind-${chip#*:}.tar.gz\""
        echo "      sha256 \"$(sum "$kind-${chip#*:}.tar.gz")\""
        echo "    end"
    done
    echo "  end"
done | sed 's/^    end$/&\n/' | sed -e ':a' -e 'N' -e '$!ba' -e 's/\n\n  end/\n  end/g' -e 's/  end\n  on_linux/  end\n\n  on_linux/')

  def install
    libexec.install Dir["bin/*"]
$(printf '    bin.install_symlink libexec/"%s"\n' $COMMANDS)
    pkgshare.install "examples"
  end

  test do
    (testpath/"hello.omg").write <<~OMG
      ;;;omg
      import "std/str" as str
      emit str.to_upper("hello")
    OMG
    assert_equal "HELLO", shell_output("#{bin}/omg hello.omg").strip
    system bin/"omg", "--build", "hello.omg", "hello"
    assert_equal "HELLO", shell_output("./hello").strip
  end
end
EOF_BREW

    local arch=${version//-/_}
    cat > "$out/aur/PKGBUILD" <<EOF_ARCH
# Maintainer: OMG <$WEB>
pkgname=omglang-bin
pkgver=$arch
pkgrel=1
pkgdesc="$WHAT"
arch=('x86_64' 'aarch64')
url="$WEB"
license=('MIT')
provides=('omglang')
conflicts=('omglang')
options=('!strip' '!debug')
source_x86_64=("$AT/omg-$version-linux-x64.tar.gz")
source_aarch64=("$AT/omg-$version-linux-arm64.tar.gz")
sha256sums_x86_64=('$(sum linux-x64.tar.gz)')
sha256sums_aarch64=('$(sum linux-arm64.tar.gz)')

package() {
  cd omg-$version-linux-*/          # the folder: the archive lies beside it
  install -d "\$pkgdir/usr/bin" "\$pkgdir/usr/lib" "\$pkgdir/usr/share/doc/omglang" "\$pkgdir/usr/share/licenses/omglang-bin"
  cp -r bin "\$pkgdir/usr/lib/omglang"
$(for c in $COMMANDS; do echo "  ln -s ../lib/omglang/$c \"\$pkgdir/usr/bin/$c\""; done)
  cp -r examples CHANGELOG.md "\$pkgdir/usr/share/doc/omglang/"
  install -m644 LICENSE "\$pkgdir/usr/share/licenses/omglang-bin/LICENSE"
}
EOF_ARCH
    cat > "$out/aur/.SRCINFO" <<EOF_SRCINFO
pkgbase = omglang-bin
	pkgdesc = $WHAT
	pkgver = $arch
	pkgrel = 1
	url = $WEB
	arch = x86_64
	arch = aarch64
	license = MIT
	provides = omglang
	conflicts = omglang
	options = !strip
	options = !debug
	source_x86_64 = $AT/omg-$version-linux-x64.tar.gz
	sha256sums_x86_64 = $(sum linux-x64.tar.gz)
	source_aarch64 = $AT/omg-$version-linux-arm64.tar.gz
	sha256sums_aarch64 = $(sum linux-arm64.tar.gz)

pkgname = omglang-bin
EOF_SRCINFO
    echo "$out: winget/, omglang.json, omglang.rb, aur/"
}

case "$MODE" in
    linux) linux ;;
    lists) lists ;;
    *) usage ;;
esac
