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

- Cards inside notebooks (PCIe) do not work, which is most of them. They need a driver that
  sets up memory for them. The part above it would be the same.
- Each frame goes through three programs. In QEMU without KVM that was 0.6 MB/s.
  The cipher alone does 22 MB/s on one core at 2.1 GHz, which is enough for the 7 MB/s of
  802.11g. Nobody has measured the whole way on a real computer.
- Linux's tools for wireless networks (`iw`, `nmcli`) find nothing here.
- Nobody has tried it with a real adapter. The chip was imitated by a program, which
  Linux's driver takes for a real one, and the other side was the access point that Linux
  has.
