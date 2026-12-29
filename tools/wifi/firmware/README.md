# Files that makers want loaded into their chips

| File | What it is | Licence |
| ---- | ---------- | ------- |
| `mt7601u.bin` | What the processor inside the MediaTek MT7601U runs, version 34, 45,412 bytes | [`mt7601u-LICENSE.txt`](mt7601u-LICENSE.txt), Copyright (c) 2013, Ralink, A MediaTek Company |
| `iwlwifi-QuZ-a0-jf-b0-77.ucode` | What the processors inside an Intel Wireless-AC 9461, 9462 or 9560 in a Tiger Lake or Comet Lake run, version 77 of its interface (74.3cda2a2c.0), 1,323,380 bytes | [`iwlwifi-LICENSE.txt`](iwlwifi-LICENSE.txt), Copyright (c) 2006-2021, Intel Corporation |
| `iwlwifi-QuZ-a0-hr-b0-77.ucode` | The same for a Wi-Fi 6 AX101 or AX201 there, the same version, 1,406,720 bytes | the same |
| `iwlwifi-Qu-b0-jf-b0-77.ucode`, `iwlwifi-Qu-c0-jf-b0-77.ucode` | For a 9461 to 9560 in an Ice Lake or Jasper Lake, whose chip there is in two versions, 1,323,296 and 1,323,312 bytes | the same |
| `iwlwifi-Qu-b0-hr-b0-77.ucode`, `iwlwifi-Qu-c0-hr-b0-77.ucode` | For an AX101 or AX201 there, 1,406,576 and 1,406,592 bytes | the same |
| `iwlwifi-cc-a0-77.ucode` | For an AX200, 1,368,100 bytes | the same |
| `iwlwifi-ty-a0-gf-a0-89.ucode`, `iwlwifi-so-a0-gf-a0-89.ucode`, `iwlwifi-ma-b0-gf-a0-89.ucode` | For a Wi-Fi 6E AX210, and for an AX211 beside a processor of the 12th to 14th generation and a first Core Ultra, version 89 (89.5afa0ea1.0), 1,679,180, 1,737,112 and 1,753,076 bytes | the same |
| `iwlwifi-ty-a0-gf-a0.pnvm`, `iwlwifi-so-a0-gf-a0.pnvm`, `iwlwifi-ma-b0-gf-a0.pnvm` | Values for the radio of each of those, 55,020, 55,208 and 55,128 bytes | the same |
| `iwlwifi-so-a0-hr-b0-89.ucode`, `iwlwifi-ma-b0-hr-b0-89.ucode` | For an AX101 or AX201 beside such processors, version 89, 1,527,004 and 1,539,836 bytes | the same |
| `iwlwifi-so-a0-jf-b0-77.ucode` | For a 9461 to 9560 beside one of the 12th to 14th generation, version 77, 1,447,372 bytes | the same |

**These are not under the MIT licence of OMG.** Nobody of OMG wrote them. All are
unchanged from [linux-firmware](https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git/tree/),
the collection of such files for Linux, as of 24 December 2026 (commit
`6569e83cfaab540272bc7ae4a28957a00e9f8d1a`; those for Intel's other cards were added on
29 December): `mediatek/mt7601u.bin` and those of `intel/iwlwifi/`, and the licences that
[`WHENCE`](https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git/tree/WHENCE)
there names for them, `LICENSES/LICENCE.ralink-a-mediatek-company-firmware` and
`LICENSES/LICENCE.iwlwifi-firmware`.

Both licences say the same in nearly the same words. They let everybody use the file and pass
it on, for these conditions:

- not changed in any way. `tests/run.sh wifi` compares its SHA-256;
- the copyright notice and the disclaimer go with it. So whoever passes on the file, a disk of
  OMG OS or a program that has it inside passes on its licence too. On the disk they are
  in `/usr/lib/firmware`, and the archive of a release has the texts once more;
- the names of Ralink, Intel and their suppliers do not advertise anything made with it;
- nobody takes it apart to see how it works. No test and no tool here does: it goes into the
  chip as it is, and only what says how long its parts are, where they go and which orders it
  knows gets read, as every driver has to.

They also have a licence for the maker's patents, as far as the file needs them alone or together
with an operating system under a licence that the Open Source Initiative has approved. OMG OS is
under such a one, the MIT licence.

A file for another chip needs the same: its licence read at its source, the text beside it, and
a line above.
