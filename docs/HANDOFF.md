# Handoff

For whoever goes on with OMG and OMG OS after 2026-12-26: a person, or a
coding agent of any make. You need this repository and nothing else.

Until that day the work was done by about a dozen agents at once, each
with a part of its own. They stopped at a stable state, not at the end of
the work: everything they finished is on `main`, and the few things that
are not have a [list of their own](#what-is-not-on-main).

**Written 2026-12-26, on the day of version
[0.2.0](https://github.com/sentrychris/omglang/releases/tag/v0.2.0)**, the first
one that was published. What was mended after it stands in [CHANGELOG.md](../CHANGELOG.md) under
"Unreleased". Start at the top of the [backlog](../BACKLOG.md) and
check the [open pull requests](https://github.com/sentrychris/omglang/pulls)
before taking a lane.

**2026-12-27.** The handover [run on `8d1ba893e`](https://github.com/sentrychris/omglang/actions/runs/52018309886)
passed on its second attempt. For a failure on a different host, see the
[test setup](../tests/README.md#running) and the [kernel comparisons](handoff/kernel.md).
For the work since then see [errors in the standard library](handoff/language.md),
[sleep, the lock screen and crash notices](handoff/desktop-and-commands.md) and
[unplugging a phone](handoff/disks-and-devices.md). The network suite now
checks [both directions of the web connection](handoff/network.md#the-browser-in-the-guest)
in QEMU, including the browser itself.
Investigate [the OMGFS warning at startup](handoff/disks-and-devices.md#a-damaged-tree-at-startup)
first in the kernel lane (K54). It happened once in QEMU and remains unexplained.

After the handoff, L44 put the error kinds of ADR 42 to use in the
standard library and the tools. See [the language handoff](handoff/language.md)
for the change to handlers and the next work. L45 covers [sampling a library
on macOS](handoff/language.md#profiling-on-macos). The release tag still
points to the earlier code.

## Start here

1. [AGENTS.md](../AGENTS.md): the rules, the commands, the map of the
   repository. It holds for people too.
2. [STATUS.md](../STATUS.md): what works and how well, with the evidence.
   [BACKLOG.md](../BACKLOG.md): what to do next. [ROADMAP.md](../ROADMAP.md):
   where it leads. [ARCHITECTURE.md](../ARCHITECTURE.md) and the
   [decision records](adr/README.md): why it is as it is.
3. The page for the part you want to work on, in [handoff/](handoff/):
   its state, its traps, what nobody has tried. Every large program has a
   README of its own beside its source as well.

```sh
git clone https://github.com/sentrychris/omglang && cd omglang
bin/omg examples/hello_world.omg    # nothing to install on Linux or Windows x86-64
tests/run.sh conformance syntax     # a few seconds
bin/omg tools/os/build_system.omg /tmp/omgos    # all of OMG OS, in seconds
```

[tools/os/README.md](../tools/os/README.md) says how to start the disk
that comes out in QEMU.

## The five things that cost the most time

- **`bin/` is a binary that is checked in**, and `omg` is built by `omg`.
  Only one branch at a time may change `src/` and `bin/`; two rebuilds
  cannot be merged ([ADR 3](adr/0003-one-writer-for-src-and-bin.md)). When
  you rebase such a branch, take `main`'s `bin/`, put the changes to
  `src/` on it and build again.
- **Main's history is linear.** Rebase, then merge with "Rebase and merge".
  GitHub refuses that above 100 commits. Conflicts between two new lines
  can stay unseen: two branches that both take the next free number
  (`DEV_*`, `FD_*`, `CHAN_*` in the kernel, an ADR, an item of the
  backlog) merge without a word.
- **Tests that measure time fail on slow machines.** GitHub's Linux
  machines differ by a factor of two and stand still for a second now and
  then. Count silence and not total time, wait for what comes last and not
  for the first sign of a change, and let a test say what it does. Before
  calling a failure flaky, find the check that failed and what it waits for:
  about half of them were real mistakes. [What only GitHub's machines
  show](../tests/README.md#what-only-githubs-machines-show) lists the reasons.
- **Machines with macOS are scarce.** A job that was "not acquired by
  Runner" never ran: start it again. To see most of what it would find,
  build with `scripts/build.sh --target c` and clang on Linux, on three
  processors (`taskset`), and run `tests/run.sh macos`.
- **The extension's check sees more than the compiler.** The CI job "VS
  Code extension" reads every `.omg` file of the repository and finds
  writes to an imported module (`module.x := ...`) and procs of one name
  that `omg --check` lets pass. Before you push: `npm ci && npm test` in
  `vscode/`, 40 seconds.

## Test, merge, release

- `tests/run.sh` runs everything, `tests/run.sh NAME...` chosen suites
  ([tests/README.md](../tests/README.md)). Without a terminal give it
  `< /dev/null`. The suites that start machines (`os-boot`, `os-net`,
  `os-system`, `os-install`, `os-unix`, `os-self`) need `qemu-system-x86`,
  `ovmf`, `dosfstools`, `mtools`, `fdisk` and `cryptsetup-bin`; what is
  missing is skipped, unless `OMG_OS_REQUIRE_QEMU=1`. Run them alone.
- `tests/run.sh login desktop-shell` exercises the [desktop](handoff/desktop-and-commands.md)
  with a stand-in for the power service and with battery readings from
  files. Sleep and wake on a real notebook still need to be tried.
- `OMG_NATIVE=/path/to/omg` lets the suites use another compiler. The
  suites for OMG OS use `bin/` of the tree they are in.
- CI runs on pull requests: about 15 minutes for Linux and OMG OS, 25 for Windows;
  macOS takes 20 and often waits for a machine first. The rule so far: a change goes in when
  somebody read it, it is rebased on `main`, and CI is green on that
  version. The maintainer allowed one exception, for the last pull request
  before 0.2.0: its files had passed as a whole, so the repeat after the
  merge before it was left out.
- [docs/agents/releasing.md](agents/releasing.md) has the steps for a
  release. Pushing a tag `vX.Y.Z` publishes, so it is for the maintainer to
  say when.
- **0.2.0** was published in this way on 2026-12-26, from commit `73c28535347f`:
  [nine files](https://github.com/sentrychris/omglang/releases/tag/v0.2.0), which
  were downloaded again afterwards and fit `SHA256SUMS`.
- Updates of OMG OS are signed, and nobody has a key for that yet: decide who
  makes and keeps it (I9 in the backlog) before the first update is given
  out. From 0.2.0 on, every change to the format of the disks or of packages
  needs a way over from the old one.

## What only a person can do

- **Try OMG OS on more real computers, and install it on one.** Nearly
  everything about it was seen in QEMU, and parts in VirtualBox.
  [One laptop](handoff/disks-and-devices.md#the-first-laptop) has run it from
  a stick, and the Anbernic RG35XXSP started from our card and played
  games. No printer, headset, camera, Braille display or network cable of
  the real world was ever used.
- **Have the cryptography and the login looked at by somebody outside.**
  TLS, SSH, LUKS2, passwords and packages were compared with OpenSSL,
  OpenSSH, cryptsetup and public test vectors, and attacked only by those
  who wrote them. Until then: no logins that matter in the browser.
- **Read the translations.** 18 languages, and no native speaker has read
  one of them. Nobody blind has used the screen reader.
- **Ask pool.ntp.org for a name of its own for OMG OS**, or leave it at the
  time server that it asks now ([network](handoff/network.md)). The other
  questions about licences are decided: H.265 is in the repository and in no
  build ([ADR 43](adr/0043-h265-is-left-out-of-builds.md)), the licence of
  AV1's patents lies beside the decoder
  ([Patents](10-video.md#patents)), and MediaTek's file for the Wi-Fi chip
  and Intel's for its cards come with OMG OS, because
  [their licences allow that](../tools/wifi/firmware/README.md).
- **The key for updates**, as above, and any later version.

## What is not on `main`

| What | Branch | What to do with it |
| ---- | ------ | ------------------ |
| `Intl` for scripts in the browser, half done (T29) | `claude/project-thread-2auooj` | Go on with it: its guide says what is missing. nodejs.org and archive.org stop without it |
| Pictures of windows as byte lists, the first step to windows without copying (G31) | `claude/project-thread-mxjy9a` | Two commits that touch every program that draws and no longer apply. Read them before you begin G31, then do it anew |
| The workbench: scripts that the browser, films, commands, emulators and the kernel were compared with others by | the same, in [`tests/workbench/`](https://github.com/sentrychris/omglang/tree/claude/project-thread-mxjy9a/tests/workbench) | Not for `main`: made for one use on one machine. Its README says what each folder is for |
| The same for the network, beside Linux | `claude/net-workbench-17982891247877`, in `tests/workbench/network/` | As above |

The other branches named `claude/...` are what pull requests were made from,
or older copies of it. Their commits were compared by subject with `main`:
nothing is missing. Branches that nobody touched since November 2026 are from
before this work and were not looked at. Nothing was deleted; that is for the
maintainer.

## Ways of working that paid off

- **Compare with the real thing.** Linux for the kernel, GNU's commands,
  dash, vim, git, Chromium, ffmpeg, OpenSSL, Samba, CUPS. Run the same
  input through both and compare every byte. Most of the mistakes that
  were found came from random input to both, not from tests written by
  hand: random programs, system calls, histories, films, documents.
- **Put the mistake back and see the test fail.** A test that passes both
  ways is none. Count what is the same as well as what is different, or a
  typing mistake in the comparison looks like success.
- **No code from projects with other licences.** OMG is under the MIT
  licence. Git, busybox and many test collections are under the GPL: run
  them, compare with them, never copy from them and never check their
  files in.
- **Say what was not tried.** STATUS.md has no rating of 5, and no row
  claims more than somebody can repeat.
