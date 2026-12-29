# omg-bluetooth

Keyboards, mice and headphones on Bluetooth: which ones this computer knows, and getting to know others.

    omg-bluetooth
    omg-bluetooth look
    omg-bluetooth pair DEVICE
    omg-bluetooth connect DEVICE
    omg-bluetooth leave DEVICE
    omg-bluetooth forget DEVICE
    omg-bluetooth on | off
    omg-bluetooth firmware FILE

Without anything it says how the adapter is, and lists the devices that this computer knows. A
DEVICE is meant by its name or by its address, such as `C4:0F:08:12:34:56`.

- `look`: which devices are near and want to be found, for two minutes or until `Ctrl+C`. Most have to
  be told so: hold their button for Bluetooth, or that for switching on, until a light blinks
- `pair DEVICE`: gets to know this one. A keyboard mostly wants a number, which is shown here and
  typed there, with Enter behind it. From then on it comes back by itself, also after a restart.
  Some keyboards want no number, or one of an older kind. The list then says `not paired safely`: somebody nearby
  who was listening at that moment could read what is typed on it. Where others are near, forget it and pair
  it at another place. A device that had a number before is not taken without one, until it is forgotten
- `connect DEVICE`: this one shall be here now
- `leave DEVICE`: not now, until somebody says `connect` or the computer starts again
- `forget DEVICE`: this computer does not know it any more. To use it again, it has to be paired anew
- `off`: the radio stays off until somebody says `omg-bluetooth on`, also after a restart
- `firmware FILE`: keeps the file of its maker that an adapter needs, see below

Whoever sits at the computer may do all this, and root. The same is on the page "Bluetooth" of the
[settings](../programs/settings.md).

## What works

**Nothing of this has been tried with a real adapter yet.** It was tested with adapters and devices
that programs imitate, among them Google's Bluetooth program Bumble.

- Keyboards and mice, those with Bluetooth LE and older ones
- Headphones and loudspeakers. They are a sound card, which [volume](volume.md) and the loudspeaker in the bar
  list as soon as they are connected, and new ones play at once. Their volume is the one in the bar, and their
  buttons for play, pause, next and previous are for the music player. Films wait for the sound, which
  arrives a little later there. The microphone in a headset cannot be used yet, and neither can those
  that know only "LE Audio"
- Adapters on USB; those inside of notebooks are on USB as well. An adapter from Intel, such as that of the
  Wireless-AC 9461, 9462 and 9560, needs a file of its maker. The one for these three, `ibt-17-16-1.sfi`,
  comes with OMG OS, in `/usr/lib/firmware/intel`, with the licence of Intel beside it. For the
  Wireless-AC 8260, 8265 and 9260 and the Wi-Fi 6 AX200 and AX201 `omg-bluetooth` says which file is
  missing and where it is. Newer ones of Intel, such as the AX210, do not work yet. Adapters of other
  makers work when they need no file
- With two adapters the first one that works is used, so another one can be plugged in when that inside of
  the computer does not work
- Everything goes encrypted. A device that wants to speak without that is turned away

The keys of the devices are in a file that only root may read. What strangers send by radio is read by a
program of its own, which has no rights and sees no files.

The password of an encrypted disk is asked for before Bluetooth is there: that takes the keyboard
of the computer, or one with a cable.

`admin service log bluetooth` shows what happened, see [service](service.md).
