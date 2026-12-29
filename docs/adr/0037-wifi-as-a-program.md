# 37. Wi-Fi is a program, not a part of the kernel

Accepted, December 2026.

## Context

A computer without a cable needs Wi-Fi: a driver for the adapter, the frames of IEEE
802.11, finding and joining networks, and the ciphers. In Linux nearly all of this is in
the kernel, more than a hundred thousand lines, and it reads what anybody in the street
sends. In 2022 it turned out that a made-up announcement of a network could write into the
memory of every kernel near it that was looking for one (CVE-2022-41674).

The kernel of OMG OS is written in raw mode, where nothing checks memory. Its programs
for USB devices are ordinary OMG ([tools/usb](../../tools/usb/README.md)), and a program
can make a network card (`/dev/net/tun`).

## Decision

**One program does all of it**: `omg-wifi` in [tools/wifi](../../tools/wifi/README.md). It
switches the adapter on over USB, looks for networks, joins them, encrypts and decrypts, and
gives the kernel Ethernet frames through a network card that it has made. It is ordinary
OMG, with checked memory. A mistake there ends a service, which `/bin/init` starts again.

**The kernel learns one thing:** a card that a program has made can be the computer's
connection (`TUNSETOUTSIDE`). It then has DHCP, IPv6 and the firewall like any other. A
cable that is plugged in comes first.

**The parts do not know each other's insides.** The driver of a chip is a "radio" that
can go to a channel and send and hear a frame. What joins networks knows no chip, and
what decides which network knows no frames. So all of it runs in a test without an adapter.

**What protects nobody is left out**: WEP and the first WPA.

**Who sits at the computer decides**, without a password of the system: they could plug in
a cable as well. The passwords of networks stay with the service.

**Chips on USB come first**, and of them the MT7601U: it is cheap, common, and there is a
driver with a free licence to learn its registers from (OpenBSD's `mtw`).

**A file that a maker wants loaded into its chip is in the repository only if its licence
plainly allows that**, unchanged and with the text of the licence. At first there was none, and
whoever had such an adapter brought the file. On 26 December 2026 the owner of OMG decided
that MediaTek's file for the MT7601U comes with OMG OS, whose
[licence allows it](../../tools/wifi/firmware/README.md). A file that somebody brings is still
taken, and used first.

## Why not something else

- **In the kernel**, as in Linux and the BSDs. It would be faster, and it is the only way for
  cards that read and write the memory themselves. But it would put the code that
  strangers talk to into the one place where a mistake costs everything.
- **Linux's `wpa_supplicant` and drivers unmodified.** The drivers need Linux's kernel around
  them. The program without them needs `nl80211`, which would be a second large interface to
  build, and it is C again.
- **An adapter that does all of it itself** ("full MAC"), or a phone that shares its
  connection over USB. The second works already, without any of this.

## Consequences

- Cards inside notebooks (PCIe) did not work at first, which is most of them. See below.
- Each frame goes through three programs. In QEMU without KVM that was 0.6 MB/s.
  The cipher alone does 22 MB/s on one core at 2.1 GHz, which is enough for the 7 MB/s of
  802.11g. Nobody has measured the whole way on a real computer.
- Linux's tools for wireless networks (`iw`, `nmcli`) find nothing here.
- Nobody has tried it with a real adapter on USB. The chip was imitated by a program, which
  Linux's driver takes for a real one, and the other side was the access point that Linux
  has.

## Later: 802.11n

On 29 December 2026 Intel's cards got 802.11n. The program that is in the card does the
sending: which rate, and how many frames at a time. What comes in is put in order by our own
program, before the cipher, because the number that protects a frame from being sent twice may
only go up. The cipher stayed with us as well, although the card has one. A key in two places
would be a second thing to get wrong, and the program locks about 210 and opens 240 Mbit/s on
one core of a server at 2.3 GHz, more than one antenna can carry. The price is that the card cannot
ask for sending many at a time where that question has to be locked (WPA3).

Nobody has seen it with a real card yet. So it must be able to fail: without an answer the
station goes back to the older rates by itself, and after two failures of the card the service
does.

802.11ac came on the same day, with up to 433 Mbit/s in the air. Then the cipher can be what is
slowest on one core, and that is the next reason to give it to the card.

## Later: the cipher in the card

That was done on the same day. Our part of a frame of 1,400 bytes went from 33 to 52
millionths of a second to 1 for sending and 2 to 3 for receiving, on one core of a server at
2.3 GHz, and the card can ask for many at a time with WPA3.

The key is in two places now, and what we feared about that is real: a number used twice, or
frames opened with the wrong one of two keys. So the station remains the one that has the keys
and decides. It lends them to the card, with numbers far from its own, takes them back
before a new key can be used, and goes on alone meanwhile. All of it also works
without the card, which is what happens when nothing comes back, when the card fails twice, and
with every radio that cannot do it. Linux puts the new key in the place of the old one at
once and warns that this is not safe. We lose three seconds of the card's help each time
instead, which is once in an hour or a day.

## Later: cards inside the computer

On 27 December 2026 Intel's Wireless-AC 9461 was added, for a notebook that has neither a
cable nor anything else. It stayed a program. The kernel learned a second thing, which has
nothing to do with radio: root can drive a PCI device that the kernel has no driver for, by
its files in `/dev/bus/pci` (registers, a piece of memory for both, and interrupts:
[`pci_files.omg`](../../tools/os/kernel/pci_files.omg)). It is what Linux has as VFIO, without
the part that keeps the device inside its memory (the IOMMU). So a mistake in the driver that
gives the card a wrong address can still destroy anything, as in a driver of the kernel. But
only the few lines that make addresses can do that, and none of them reads what strangers send.

Such a card does part of the work by itself. It looks for networks on all channels, and stays
with an access point. The "radio" can say so, and the part above leaves that to it. The
ciphers stayed in the program at first (see above).

How strongly such a card may send, so close to a person, only the maker of the computer knows,
and has written it into the tables of the firmware. The service of the battery, `omg-power`,
reads those tables already, so `omg-wifi` asks it and does not read them itself.

More of these cards followed on 29 December 2026, and with them fifteen more files of Intel, 18 MB.
All of them come with the system, although nearly every computer needs one or none: whoever has no
network yet cannot fetch the one that is missing.

## Later: two programs

Since 29 December 2026 what reads the frames of strangers is a program of its own that has no
rights: [decision 50](0050-what-strangers-send-has-no-rights.md).
