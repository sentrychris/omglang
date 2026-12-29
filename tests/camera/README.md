# Webcams that do not exist

`tests/camera.sh` tries [`tools/camera`](../../tools/camera/README.md) with
cameras that are programs. **No real camera has been tried** (2026-12-29).

| File | What it is |
| --- | --- |
| [`camera_test.omg`](camera_test.omg) | the program that uses the driver as a window would, and checks what comes |
| [`stand_in.omg`](stand_in.omg) | a webcam and `omg-usb-talk` in one program: no kernel, no USB |
| [`../fixtures/os/usb_webcam.omg`](../fixtures/os/usb_webcam.omg) | the camera itself, and its moods. The boot tests have it behind QEMU's USB controller (`usb-redir`) |
| [`../fixtures/os/webcam_picture.omg`](../fixtures/os/webcam_picture.omg) | its pictures: bars of colour with a number, so that every one can be told from the others |
| [`command_test.omg`](command_test.omg) | the command `camera` with these cameras; `command.expected` is what it says |
| [`view_test.omg`](view_test.omg) | the window without a screen. `LOOK=FOLDER` leaves pictures of it, and with a seed and a number of steps somebody presses anything |
| `ends.expected` | what is said when there are no pictures. `CAMERA_KEEP=1 tests/run.sh camera` writes it and `command.expected` again |

How the numbers were compared:

- The pixels of each format with those of ffmpeg 6.1 (`-pix_fmt yuyv422` and
  so on, BT.601): 1 away at most, over a photo and over bytes of every value.
  Only where blue is above 511 before it is cut to 255 does ffmpeg give 0.
- What puts the pictures together in `omg-usb-talk` has a program of its
  own, [`tests/usb/films.omg`](../usb/films.omg), in the suite `usb`.
- `camera_test --damaged SEED ROUNDS` tries more damaged descriptors:
  400,000 raised nothing.

On OMG OS in QEMU, with the camera as USB device 2 of the first bus, the
same test goes through the kernel:

```sh
camera_test /bin/omg-usb-talk webcam:jpeg@/dev/bus/usb/001/002
```
