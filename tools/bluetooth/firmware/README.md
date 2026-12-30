# Files that makers want loaded into their chips

| File | What it is | Licence |
| ---- | ---------- | ------- |
| `ibt-17-16-1.sfi` | What the processor for Bluetooth inside an Intel Wireless-AC 9461, 9462 or 9560 runs, when the rest of that card is in the processor of a computer ("Jefferson Peak"), 675,500 bytes | [`ibt-LICENSE.txt`](ibt-LICENSE.txt), Copyright (c) 2014, Intel Corporation |
| `ibt-17-16-1.ddc` | Two settings for it, 9 bytes | the same |

**These are not under the MIT licence of OMG.** Nobody of OMG wrote them. All are
unchanged from [linux-firmware](https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git/tree/),
the collection of such files for Linux, as of 24 December 2026 (commit
`6569e83cfaab540272bc7ae4a28957a00e9f8d1a`): `intel/ibt-17-16-1.sfi` and `intel/ibt-17-16-1.ddc`,
and the licence that
[`WHENCE`](https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git/tree/WHENCE)
there names for them, `LICENCE.ibt_firmware`.

What it wants is the same as with [the files for Wi-Fi](../../wifi/firmware/README.md): the file is not
changed, which `tests/run.sh bluetooth` compares by its SHA-256; the text of the licence is wherever the file
is, on the disk of OMG OS in `/usr/lib/firmware/intel` and in the archive of a release; Intel's name
advertises nothing; and nobody takes the file apart to see how it works. The driver reads how long
its parts are and at which address the program begins, which it has to tell the chip.

Other adapters of Intel need other files, whose names the service says (`omg-bluetooth`). Most adapters
for a USB port need none.
