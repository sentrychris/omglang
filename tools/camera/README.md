# Webcams

Shows what a camera on USB sees, takes photos, and changes the camera's settings. Nearly all
webcams, and the cameras in notebooks, follow one standard (USB Video Class, 1.0 to 1.5), so
none needs a driver of its own. **No real camera has been tried** (2026-12-29).

```sh
bin/omg --build tools/camera/camera.omg omg-camera      # the window
ln -s omg-camera camera                                 # the command, when it is called so

./camera                              # which cameras there are
./camera show                         # the sizes of its pictures, and what can be set
./camera photo cat.jpg
./camera photo -s 1280x720 cat.png
./camera set brightness=20 mains=50   # until it is unplugged
```

The options are in the [help](../help/pages/en/commands/camera.md), and what the window has is in
[its page](../help/pages/en/programs/camera.md).

## A camera in a program of your own

```omg
;;;omg
import "tools/camera/lib/camera.omg" as camera
import "tools/camera/lib/photo.omg" as photo

alloc cam := none
alloc done := false
cam := camera.Camera(camera.all()[0], {
    ready: proc() { return cam.start(640, 480, 30) },
    picture: proc(p) {                          # one of them; p.number counts all
        photo.write("cat.jpg", photo.jpeg(p, 92))
        done := true
    },
    trouble: proc(why) { panic(why) },          # no pictures; it could be started again
    lost: proc(why) { panic(why) },             # it cannot be used, or was unplugged
})
loop not done {
    alloc [r, w, ms] := cam.wants()
    alloc [readable, writable] := tcp_poll(r, w, ms)
    cam.turn(readable, writable)
}
cam.end()
```

Nothing waits in there, so the same loop can look after a window or a connection.
`pixels.read(p.kind, p.data, p.from, p.width, p.height)` makes a picture for
[`tools/draw`](../draw/README.md) of what the camera has sent.

## How pictures get here

1. The kernel lets programs read the endpoints of a USB device, also those that keep time
   ("isochronous"), as most webcams have them: [`usb_iso.omg`](../os/kernel/usb_iso.omg).
2. `omg-usb-talk` ([`talk.omg`](../usb/raw/talk.omg)) is a small program in raw mode for each
   camera in use. It always has about 60 ms of transfers on their way, and puts the pieces of a
   picture together. A picture with a piece missing is left out. It hands over the newest whole one,
   so a slow program misses pictures and does not fall behind.
3. [`lib/camera.omg`](lib/camera.omg) agrees with the camera on a size and takes room on the bus. When
   there is none, it asks for less: fewer pictures in a second, or compressed ones.
4. [`lib/pixels.omg`](lib/pixels.omg) makes colours of them.

Of several formats it takes the one that is not compressed if that is fast enough. A photo of a
camera that sends JPEGs is that JPEG, to the last byte. Only the codes that many leave
out are put back, and what comes after the end is cut off.

## What it is ready for

These have all been tried with a camera that is a program, `tests/fixtures/os/usb_webcam.omg`:

- Cameras of 2005, with a shorter record for what is agreed on, and those that have bulk endpoints.
- Notebooks with a second camera that sees infrared in grey only: the one with colours is taken.
- A camera that chooses another size than the one it was asked for.
- Pictures that stop: it is started again up to three times by itself.
- Too little room on the bus, a controller that cannot do such transfers, another program that has
  the camera, a camera that never answers, one that is pulled out.
- Descriptors with anything in them. Sizes and lengths come from the other side, so there are limits
  for all of them.

## Files

| File | |
| ---- | - |
| [`camera.omg`](camera.omg) | The program: the window, or the command when it is called `camera` |
| [`command.omg`](command.omg) | The command |
| [`window.omg`](window.omg) | Opens the window; what is in it: [`lib/view.omg`](lib/view.omg), [`lib/finder.omg`](lib/finder.omg) (the picture) |
| [`lib/camera.omg`](lib/camera.omg) | A camera for a program |
| [`lib/uvc.omg`](lib/uvc.omg) | What a camera says about itself, and what one says to it |
| [`lib/pixels.omg`](lib/pixels.omg) | YUY2, UYVY, NV12, I420, YV12 and grey as colours |
| [`lib/photo.omg`](lib/photo.omg) | A picture as a file |
| [`lib/keep.omg`](lib/keep.omg) | What the window remembers: the camera, the size, the mirror. Never a picture |

`tests/run.sh camera` tries it with [cameras that do not exist](../../tests/camera/README.md).

## Limits

- It takes photos, and records no films. For that it needs an encoder that is fast enough.
- H.264 and other films out of a camera are not read. Cameras that have them send JPEGs too.
- Computers from before USB 3 have less time to give away for transfers like these. Where there is not
  enough for a size, the camera is told to send less: fewer pictures, or smaller ones.
- Cameras in newer notebooks that are not on USB but on MIPI (Intel's IPU6) have no driver.
- Any program of a user who is in the group `plugdev` can use the camera, as on Linux. A
  [red camera in the bar](../desktop/README.md#who-listens-and-looks) says that one does, but not which. The
  light next to the camera, if it has one, is switched by the camera.
- One program at a time. Pages in the [browser](../../docs/11-browser.md) cannot have it, because there is
  no `getUserMedia`.
