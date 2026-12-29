# volume

Shows how loud the programs are, and changes it.

    volume
    volume [PROGRAM] NUMBER | +NUMBER | -NUMBER | mute | unmute
    volume cards
    volume card NAME
    volume mics
    volume mic NAME | NUMBER | +NUMBER | -NUMBER | mute | unmute

The number is out of a hundred. Without the number of a program, which the
list says, it is about all of them.

`cards` lists the sound cards, and `card` with a name from this list has
everything play on that one.

`mics` lists the microphones, and which programs record. The one with the star
is listened to. `mic` chooses another one by its name, or changes how loud it
is: up to 400, for one that is too soft.

## Examples

    volume 40
    volume +10
    volume 3 mute
    volume mic 150
    volume mic mute

The bar of the desktop and the settings, under Sound, do the same for what is
played.

See also [record](record.md).
