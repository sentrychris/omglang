# Making a release

A release is a tag `vX.Y.Z` on `main`. Pushing the tag starts
[`.github/workflows/release.yml`](../../.github/workflows/release.yml),
which builds the files, tries them on Linux and macOS (x86-64 and ARM) and Windows, and only
then puts them on a GitHub release.

**Pushing a version tag publishes.** People can download the result
minutes later, and what has been downloaded cannot be taken back. Do it
only when the maintainer has said so for this version.

## What is in one

`scripts/release.sh` makes all of it in `dist/`:

| File | For |
| ---- | --- |
| `omg-VERSION-linux-x64.tar.gz` | Linux x86-64: `bin/omg`, [`omg-pkg`](../13-packages.md), [`omg-lsp`](../../tools/lsp/README.md) for editors, [`omg-debug`](../../tools/debugger/README.md), the runtime and standard library they need beside them, the examples |
| `omg-VERSION-linux-arm64.tar.gz` | Linux on 64-bit ARM: the same |
| `omg-VERSION-macos-arm64.tar.gz` | macOS on Apple's processors: the same |
| `omg-VERSION-macos-x64.tar.gz` | macOS on Intel's processors: the same |
| `omg-VERSION-windows-x64.zip` | Windows x86-64: the same with `bin/omg.exe` |
| `omg-VERSION-windows-arm64.zip` | the same for Windows on 64-bit ARM |
| `omg-VERSION-c.tar.gz` | everything else: the same with `omg.c`, one file to compile, and `omg-debug.c`, another one for who wants the debugger. `omg-pkg` and `omg-lsp` are bytecode there, started by scripts; `omg-pkg.c` is for who wants packages from the web, for which an interpreter is slow |
| `omglang_VERSION_{amd64,arm64}.deb` | Debian, Ubuntu and what is made from them: the archive for Linux as a package |
| `omglang-VERSION.{x86_64,aarch64}.rpm` | Fedora, openSUSE and the like: the same |
| `omg-os-VERSION.zip` | OMG OS with its desktop and programs: `omgos.vhd` and the scripts that start it in QEMU and VirtualBox. 180 MB, and 1024 unpacked |
| `omg-os-kernel-VERSION.zip` | The same with the kernel and its console alone |
| `omg-language-support-N.vsix` | the VS Code extension |
| `SHA256SUMS` | checksums of the files above |
| `notes.md` | the text of the release. Not uploaded as a file |
| `publish/` | what other places want to know of this release, [below](#winget-homebrew-and-the-others). Not uploaded either |

`VERSION` is the one in `src/omg.omg`, which `omg --version` prints. The
extension has its own, in `vscode/package.json`, because it changes at
its own pace.

In the repository `std/ui` finds the files that it is made of in `tools/`. In a release they lie
in `bin/tools/`, picked out by `scripts/imports.omg`, with those fonts of `tools/draw/fonts` that
windows are written in. So `bin/std/ui.omg` is in a release and not in the `bin/` of the repository.

`beside` in the script puts a program into the archives, and says for which systems.

Beside `omg-pkg` lies `packages.toml`, the public lists of packages that it
knows without being told. It comes from `tools/pkg/packages.toml`, and
holds only a comment until there is a list
([how one is set up](../14-keeping-a-list.md)).

The script builds a clean export of the last commit in a fixed folder,
so the same commit gives the same bytes on any Linux x86-64 machine with
the same `tar`, `gzip`, `zip`, `dpkg-deb` and `rpmbuild` (`apt install rpm`). Two things are exceptions: the extension, and the
number that the file system of OMG OS takes by chance.

## Steps

1. **Version.** Set `VERSION` in `src/omg.omg`, run `scripts/build.sh`,
   and commit `bin/` in a commit of its own, as after any change to
   `src/`. If `vscode/` changed since the last release, raise the version
   in `vscode/package.json` too (`npm version --no-git-tag-version`).
   Fetch the list of names that nobody owns again for the browser, as
   the beginning of `tools/browser/mksuffixes.omg` says.
2. **Changelog.** In `CHANGELOG.md` turn `## Unreleased` into
   `## X.Y.Z (YYYY-MM-DD)` and put a new, empty `## Unreleased` above it.
   The heading has to start with the number: that is how the notes are
   found. Read them the way they will look:

   ```sh
   bin/omg scripts/release-notes.omg CHANGELOG.md X.Y.Z
   ```

3. **Merge** both, and wait until CI has passed on `main`. That takes a minute when the pull
   request was tested with the same files
   ([ADR 57](../adr/0057-files-are-tested-once.md)).
   Meanwhile, or in the days before, `tests/fuzz/long.sh` runs random programs with the omg that is
   to be released and counts them. There should be 100,000 since the last change of `src/` that is more
   than the version, and none that failed.
4. **Dry run.** Start the Release workflow by hand on `main` (Actions,
   Release, Run workflow). It does everything except publish, shows the
   notes and keeps the files for a week.
5. **Tag**, once the maintainer has agreed:

   ```sh
   git tag -a vX.Y.Z -m "OMG X.Y.Z" COMMIT
   git push origin vX.Y.Z
   ```

   An agent in a container of claude.ai cannot push tags; the maintainer has to.

6. **Keep its programs and its names.** After the tag, on the next branch: `tests/kept/keep.sh vX.Y.Z vBEFORE`
   puts the conformance programs of the version, and a list of what programs could use of it, into
   [`tests/kept/`](../../tests/kept/README.md), so that later ones have to do the same.

The workflow stops before it builds anything if the tag is not the
version in `src/omg.omg`, is not on `main`, or if CI has not passed on
`main` for that commit. It stops before it publishes if a file does not
work on one of the five systems, or if the changelog has nothing for the
version. A version with a dash, such as `0.3.0-beta.1`, becomes a
pre-release.

## winget, Homebrew and the others

`scripts/packages.sh lists` writes `dist/publish/` from the checksums of a release. For one that
is out already, put its `SHA256SUMS` into a folder and name that:

```sh
mkdir out && curl -fsSL -o out/SHA256SUMS https://github.com/sentrychris/omglang/releases/download/vX.Y.Z/SHA256SUMS
scripts/packages.sh lists out
```

It sends nothing anywhere. Each of these places belongs to somebody else and wants an account, so
the maintainer publishes there, or says that an agent may. **Nothing has been published in any of them
yet**, so no page tells people to use them.

| For | What is done with it |
| --- | --- |
| winget (Windows) | a pull request to [microsoft/winget-pkgs](https://github.com/microsoft/winget-pkgs) that adds `winget/*` as `manifests/o/OMGLang/OMG/X.Y.Z/`. Whoever opens it signs Microsoft's agreement for contributors once. Then: `winget install OMGLang.OMG` |
| Homebrew (macOS, Linux) | a public repository `sentrychris/homebrew-omg` with `omglang.rb` in `Formula/`. Then: `brew install sentrychris/omg/omglang`. Homebrew's own collection takes only what it can build from source |
| Scoop (Windows) | a public repository `sentrychris/scoop-omg` with `omglang.json` in `bucket/`. Then: `scoop bucket add omg https://github.com/sentrychris/scoop-omg` and `scoop install omglang` |
| Arch Linux | `aur/PKGBUILD` and `aur/.SRCINFO` pushed to `ssh://aur@aur.archlinux.org/omglang-bin.git`, with an account there. Then: `yay -S omglang-bin` |
| Debian, Ubuntu, Fedora | nothing: people take the `.deb` or `.rpm` of the release. Places that keep them up to date by themselves (Launchpad, Copr) want an account and build from source |

`omglang` is the name of the package everywhere, `omg` the command. `scripts/check-packages.sh`
installs all of these on GitHub's machines with the programs people use, starts `omg`, and takes them
away again. The installers with one line, `scripts/install.sh` and `scripts/install.ps1`, are not
in a release: people get them from `main`, so a change to them reaches everybody at once.
`tests/install.sh` tries them.

## When it goes wrong

- *The job for macOS is cancelled after 15 minutes:* GitHub had no machine for it.
  In the workflow CI it starts again by itself; in this one, start the failed jobs again.
  For 0.2.0 it took three times.
- *Nothing is published yet:* start the failed run again if the fault was
  not in the commit. Otherwise delete the tag
  (`git push origin :vX.Y.Z`), mend it on `main`, and tag again.
- *It is published:* never move a tag or replace a file, because someone
  may have it already. Make the next patch version.

## Trying it without GitHub

```sh
scripts/release.sh --draft     # --draft: notes from "Unreleased" if there is no heading yet
scripts/check-release.sh       # unpack dist/ and use it like a download
scripts/check-release.sh --c   # the C archive, on Linux too
scripts/check-packages.sh --yes   # installs the packages on this computer and removes them again
```

`scripts/check-release.sh` boots the OS image if QEMU is installed.
`--no-extension` leaves out the only part that needs node and the
network, `--no-os` OMG OS, which takes most of the time. A pull request that touches what a release is made with runs the
workflow as a dry run by itself.
