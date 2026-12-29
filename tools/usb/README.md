# Devices on USB: `tools/usb/`

The kernel looks after keyboards, disks, network adapters and sound cards on
USB. Everything else is left to programs, which speak with it through
`/dev/bus/usb` as on Linux (`tools/os/README.md`, "USB devices for programs").
This directory has what a program in OMG needs for that, and the files of
cameras and phones as its first use. Others are printers ([`tools/print/usb`](../print/usb)) and
webcams ([`tools/camera`](../camera/README.md)).

| File | What it is |
| ---- | ---------- |
| [`raw/talk.omg`](raw/talk.omg) | `omg-usb-talk PATH`, a small raw-mode program between the kernel's calls (`ioctl`) and two pipes. The comment at its beginning has the format |
| [`raw/news.omg`](raw/news.omg) | `omg-usb-news`, another one: writes a line whenever something was plugged in or pulled out |
| [`lib/link.omg`](lib/link.omg) | A device for a program in OMG: transfers that call back when they are through |
| [`lib/devices.omg`](lib/devices.omg) | Which devices there are, and what their descriptors say |
| [`lib/ptp.omg`](lib/ptp.omg) | The language of cameras (PTP, ISO 15740) and phones (MTP) |
| [`lib/media.omg`](lib/media.omg) | The files on them by their paths, as a filesystem wants them |

[`omg-folder open usb://1-6`](../folders/README.md) shows these files to all programs, as a
folder below `/net`.

Nothing in `lib/` waits. Each connection says with `wants()` what it waits for,
and goes on with `turn(readable, writable)`, so one program can look after a
device, the kernel and a person at the same time.

## Why there is a program between

`ioctl` with structures full of addresses is nothing for a language without
addresses. `talk.omg` is in raw mode, has no other use and 720 lines. When
the program that uses it ends in whatever way, its input ends, and it gives
everything back.

A webcam sends thousands of small packets in a second, which are of no use one by
one. So `talk.omg` also puts them together: with `film` in `link.omg` a program gets
whole pictures. One that is not read in time is replaced by the next.

## Who may do that

Whoever is in the group `plugdev` may open cameras and phones, that is devices
with an interface for pictures (class 6), for printing (class 7), for films (class 14,
webcams), or with one
that is called "MTP", as phones with older versions of Android have it. All
others belong to root.

## What is different from an ordinary disk

- A phone shows files only while it is unlocked and "File transfer" is chosen
  there. Until then there are no stores, and `say` tells the person what to do.
- PTP can only write whole files. Phones with Android can change a part of one.
  For all others a file is collected in a file without a name and sent when it is
  closed, so errors can come as late as that.
- A file that is replaced stays until all of the new one is there, under a name
  that ends with `.part` until then.
- There are no owners, permissions or links, and nobody can set times.
- Most cameras take no files at all. Many let one remove pictures.

## What it was tried with

With devices that do not exist, in all the ways of [`tests/usb`](../../tests/usb/README.md),
through the kernel of OMG OS and through Linux 6.8, both in QEMU. **Nobody has tried it
with a real camera or phone yet.**
