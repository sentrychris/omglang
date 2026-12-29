# omg-touchpad

Tells which touchpads this computer has, and whether they work.

    omg-touchpad

It is about the touchpads of newer notebooks, which are on a small bus of the board (I2C).
One that behaves like a mouse on PS/2 or USB works without this, and is not in the list.

| Fingers | What happens |
| ------- | ------------ |
| one moves | the pointer moves, further when the finger is quick |
| one touches it shortly | a click |
| one touches it shortly, comes back and stays | something is dragged |
| two touch it shortly | a click with the right button |
| three touch it shortly | a click with the middle button |
| two move | what is on the screen moves with them, up and down or to the sides |
| the surface is pressed down | a click; near the right lower corner, or with two fingers, one with the right button |

- `--service`: look after the touchpads. The system starts that by itself:
  `admin service log touchpad` shows what it has seen

Each user can have it otherwise, on the page "Touchpad" of the
[settings](../programs/settings.md). It counts at once, and as long as that user is logged in.

What holds for everybody else, and for the login screen, is in the file `/etc/touchpad.toml`:

    tap = true
    natural = true
    speed = 5
    typing = true

- `tap`: a short touch is a click
- `natural`: scrolling moves what is on the screen, as on a phone. With `false` it moves the
  other way, as the wheel of a mouse does
- `speed`: how far the pointer goes, from 1 to 10
- `typing`: what touches it while somebody types does not count

After a change in this file, `admin service restart touchpad` reads it again.

**One real touchpad has been tried so far**, the ELAN1200 of an Asus X1500E: moving, clicking,
dragging and scrolling up and down work. Scrolling to the sides, and all other touchpads, were
only tested with ones that a program imitates.

See also [omg-power](omg-power.md), which finds them, and [service](service.md).
