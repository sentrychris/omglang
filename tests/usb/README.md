# Files of cameras and phones on USB

`tests/run.sh usb` tries [`tools/usb`](../../tools/usb/README.md) with a camera
and a phone that do not exist (`tests/fixtures/os/usb_media.omg`).

| File | What it is |
| ---- | ---------- |
| `stand_in.omg` | One of those devices together with what stands in for `omg-usb-talk`. With `rough=SEED` transfers fail at random, with `gone=N` it is pulled out after N of them, with `anew=N` it starts again then |
| `files_test.omg` | Asks for everything that a filesystem can ask for, or does things at random as three programs at once and compares what is there with what has to be there. `odd NAME` is a device that misbehaves in one way, and what must not come of it (`ODD` in the file) |
| `folder.omg` | Shows the files of such a device in a directory, as `omg-folder` does, for `tests/folders/mounted.sh`. Needs root and `/dev/fuse` |
| `lively.omg` | Puts a file on the phone between the two events for its own photo. Checks which file disappears, even if a program already removed the photo |

```sh
bin/omg tests/usb/files_test.omg phone:apart:slow
bin/omg tests/usb/files_test.omg odd swaps
bin/omg tests/usb/files_test.omg random 7 300 phone:rough=7
```

What a device can be odd in, such as `apart` and `slow`, is written in
`usb_media.omg`. Each of these is something that real ones do, as the sources of
libmtp and libgphoto2 say.

## Through a kernel

`tests/fixtures/os/usb_thing.omg` gives the same devices to a machine in QEMU,
which needs `-device usb-redir`. `tests/os-boot.sh`, part `phones`, does that with
OMG OS. In a machine with Linux the programs are the same, linked statically:

```sh
bin/omg --build tests/fixtures/os/usb_thing.omg usb_thing
qemu-system-x86_64 ... -device qemu-xhci -chardev socket,id=c,path=usb.sock,server=on,wait=off \
    -device usb-redir,chardev=c &
./usb_thing usb.sock phone
# inside:
files_test phone /dev/bus/usb/001/002 /bin/omg-usb-talk
```

## Where the answers come from

The devices are made after the standard and must not be trusted only because
`tools/usb` gets on with them. So the programs that others have written were
tried on them too, on Linux and on OMG OS (Ubuntu 24.04, gphoto2 2.5.28 and
mtp-tools 1.1.21): `gphoto2 --list-files`, `--get-file` and
`--delete-file`, `mtp-folders`, `mtp-getfile`, `mtp-newfolder` and `mtp-sendfile`
work and find the same files.
