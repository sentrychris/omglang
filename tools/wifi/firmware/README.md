# Files that makers want loaded into their chips

| File | What it is | Licence |
| ---- | ---------- | ------- |
| `mt7601u.bin` | What the processor inside the MediaTek MT7601U runs, version 34, 45,412 bytes | [`mt7601u-LICENSE.txt`](mt7601u-LICENSE.txt), Copyright (c) 2013, Ralink, A MediaTek Company |

**These two are not under the MIT licence of OMG.** Nobody of OMG wrote them. Both are
unchanged from [linux-firmware](https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git/tree/),
the collection of such files for Linux, as of 24 December 2026 (commit
`6569e83cfaab540272bc7ae4a28957a00e9f8d1a`): `mediatek/mt7601u.bin`, and the licence that
[`WHENCE`](https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git/tree/WHENCE)
there names for it, `LICENSES/LICENCE.ralink-a-mediatek-company-firmware`.

The licence lets everybody use the file and pass it on, for these conditions:

- not changed in any way. `tests/run.sh wifi` compares its SHA-256;
- the copyright notice and the disclaimer go with it. So whoever passes on the file, a disk of
  OMG OS or a program that has it inside passes on `mt7601u-LICENSE.txt` too. On the disk both are
  in `/usr/lib/firmware`, and the archive of a release has the text once more;
- the names of Ralink and its suppliers do not advertise anything made with it;
- nobody takes it apart to see how it works. No test and no tool here does: it goes into the
  chip as it is, and only the 32 bytes in front that say how long its parts are get read.

It also has a licence for the maker's patents, as far as the file needs them alone or together
with an operating system under a licence that the Open Source Initiative has approved. OMG OS is
under such a one, the MIT licence.

A file for another chip needs the same: its licence read at its source, the text beside it, and
a line above.
