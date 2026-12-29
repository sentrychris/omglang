# Handoff

For whoever works on OMG and OMG OS, from today or in a year: a person, or a
coding agent of any make. You need this repository and nothing else.

**On 30 December 2026 the project was handed over, and nobody works on it any more but you.** Until
then about thirty agents did, each with a part of its own. Everything that they made is on GitHub:

| | |
| --- | --- |
| What is on `main` | this page, and [a page for each part](handoff/README.md) |
| **What is not on `main` yet, and in which order to bring it there** | **[what waits on branches](handoff/waiting/README.md)**: a table of every branch, with what was tested and what not |
| What to do after that | [backlog](../BACKLOG.md), and [what OMG lacks for production](handoff/waiting/production-gaps.md) |
| What only the owner can do | [below](#what-only-a-person-can-do) |

**One pull request is open: [218](https://github.com/sentrychris/omglang/pull/218)**, the last of OMG OS, the browser and the programs.
Its second run on GitHub was still going when work stopped, with none of its jobs red. It lacks a rebase on `main` and a green run on that version. Merge it first: the language's next steps stand on it.

These pages belong to the work: whoever changes a part changes its page in the same pull request.

**The language comes first**, by the owner's wish of 29 December: it should become fit for production
([milestone 8](../ROADMAP.md#8-a-language-for-production)). OMG OS, the browser and the other programs rest. They are
the best tests that the language has.

**State of `main`, 30 December 2026.** Its tests are green on Linux, Windows, ARM and macOS. Published are
[0.2.0](https://github.com/sentrychris/omglang/releases/tag/v0.2.0) of 26 December,
[0.3.0](https://github.com/sentrychris/omglang/releases/tag/v0.3.0) of 29 December and
[0.3.1](https://github.com/sentrychris/omglang/releases/tag/v0.3.1) of 30 December, which everybody should take who has
one of the others. On `main` since 0.3.1 are the pull requests 214 and 215: types with names, kinds of errors with parts,
columns in errors, the debugger, the language server, packages from Git, a guide and a page for each module of `std/`.
Before that, since 0.2.0:

- [One laptop](handoff/disks-and-devices.md#the-first-laptop) has OMG OS on its
  disk, with its [touchpad](../tools/touchpad/README.md) and its
  [Wi-Fi](handoff/network.md).
- [Sleep locks the screen, and a crash says so on the desktop](handoff/desktop-and-commands.md).
- [Errors of the standard library have kinds](handoff/language.md), which changes
  what a handler may expect.
- The network suite opens a page over HTTPS
  [with the browser on OMG OS](handoff/network.md#the-browser-in-the-guest), in QEMU.
- [Starting could damage the disk](handoff/disks-and-devices.md#a-damaged-tree-at-startup),
  rarely and mostly without a warning, and no longer does (K54).

The rest is in [CHANGELOG.md](../CHANGELOG.md).

## Start here

1. [AGENTS.md](../AGENTS.md): the rules, the commands, the map of the
   repository. It holds for people too.
2. [STATUS.md](../STATUS.md): what works and how well, with the evidence.
   [BACKLOG.md](../BACKLOG.md): what to do next. [ROADMAP.md](../ROADMAP.md):
   where it leads. [ARCHITECTURE.md](../ARCHITECTURE.md) and the
   [decision records](adr/README.md): why it is as it is.
3. [What waits on branches](handoff/waiting/README.md), before you begin anything in the language: much of what you may
   want to write is there.
4. The page for the part you want to work on, in [handoff/](handoff/README.md):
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
  Runner" never ran. When all others have passed it is started again by itself, up to
  three times; after that, start it by hand. To see most of what it would find,
  build with `scripts/build.sh --target c` and clang on Linux, on three
  processors (`taskset`), and run `tests/run.sh macos`.
- **The language server sees more than the compiler.** The suite `lsp`
  reads every `.omg` file of the repository and finds writes to an imported
  module (`module.x := ...`) and procs of one name that `omg --check` lets
  pass. Before you push: `tests/run.sh lsp`, 16 seconds.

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
- CI runs on pull requests: about a quarter of an hour, on twenty machines that share the suites.
  macOS often waits for a machine first. After the merge `main` has the same files, and
  they are not tested again ([ADR 57](adr/0057-files-are-tested-once.md)). A change goes in when
  somebody read it, it is rebased on `main`, and CI is green on that
  version, [one after the other by their numbers](../AGENTS.md#starting-work).
- [docs/agents/releasing.md](agents/releasing.md) has the steps for a
  release. Pushing a tag `vX.Y.Z` publishes, so it is for the maintainer to
  say when.
- **0.2.0** was published in this way on 2026-12-26, from commit `73c28535347f`:
  [nine files](https://github.com/sentrychris/omglang/releases/tag/v0.2.0), which
  were downloaded again afterwards and fit `SHA256SUMS`. **0.3.0** followed on 2026-12-29, from
  commit `c981283b4`, with [as many](https://github.com/sentrychris/omglang/releases/tag/v0.3.0), and **0.3.1** on
  2026-12-30, from commit `96a466c9a`. The tag has to be on a commit of `main` whose own run of CI is green, or
  the workflow refuses it.
- Updates of OMG OS are signed, and nobody has a key for that yet: decide who
  makes and keeps it (I9 in the backlog) before the first update is given
  out. From 0.2.0 on, every change to the format of the disks or of packages
  needs a way over from the old one.

## What only a person can do

- **Try OMG OS on more real computers.** Nearly
  everything about it was seen in QEMU, and parts in VirtualBox.
  [One laptop](handoff/disks-and-devices.md#the-first-laptop) has it
  installed, and the Anbernic RG35XXSP started from our card and played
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
  and Intel's for its cards and for Bluetooth come with OMG OS, because
  [their licences allow that](../tools/wifi/firmware/README.md).
- **The key for updates**, as above, and any later version.
- **Set up the public list of packages** (15 minutes, two keys that no agent may see). The owner said yes to it;
  [the steps](handoff/waiting/packages.md) are written down.
- **Switch on private vulnerability reporting** in the settings of the repository. Then a `SECURITY.md` that is
  written can go in ([where it is](handoff/waiting/language-rules.md)).
- **Give the list of findings of the HTTPS review to whoever checks its repairs.** It is not in the repository, since it
  says how to use what may still be open ([https-review.md](handoff/waiting/https-review.md)).
- **Put the last OMG OS on the laptop's stick and the handheld's card**, once pull request 218 is merged. The kernel has
  changed since the card was written ([handheld](handoff/handheld.md)).
- **Say when 1.0 comes**, and for how long older versions get repairs ([language-rules.md](handoff/waiting/language-rules.md)).

## What is not on `main`

All of it, with every branch, is in [what waits on branches](handoff/waiting/README.md). The older things, from before 29 December:

| What | Branch | What to do with it |
| ---- | ------ | ------------------ |
| `Intl` for scripts in the browser, half done (T29) | `claude/project-thread-2auooj` | Go on with it: its guide says what is missing. nodejs.org and archive.org stop without it |
| Presentations (G68): `.pptx` and `.odp` read and drawn, `.pptx` written; no window yet | `claude/project-thread-e5yw0n` | Go on with it: [its guide](https://github.com/sentrychris/omglang/blob/claude/project-thread-e5yw0n/tools/apps/slides/README.md) says how it works, how good it is and what comes next. [ADR](adr/README.md) 70 is kept free for it. Its first commits also teach printing to draw shapes and gradients, and the word processor to read files of OpenOffice.org 2 |
| The workbench: scripts that the browser, films, commands, emulators and the kernel were compared with others by | `claude/project-thread-mxjy9a`, in [`tests/workbench/`](https://github.com/sentrychris/omglang/tree/claude/project-thread-mxjy9a/tests/workbench) | Not for `main`: made for one use on one machine. Its README says what each folder is for |
| The same for the network, beside Linux | `claude/net-workbench-17982891247877`, in `tests/workbench/network/` | As above |

Nothing was deleted; that is for the owner.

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
