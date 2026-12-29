# record

Records what the microphone hears.

    record [--time SECONDS] [--rate NUMBER] [--channels 1 | 2] [--quiet] FILE.wav
    record [OPTIONS] -

Without `--time` it records until Ctrl+C. A file that is there already is
replaced. With `-` in place of a file the bare samples go to the next command:
16 bits, the lower ones first.

- `--time SECONDS`: end after so many seconds
- `--rate NUMBER`: so many samples a second, 48000 without this. 16000 is
  enough for speech.
- `--channels 1`: one channel in place of left and right
- `--quiet`: do not say which microphone it is and how loud it was

At the end it says how loud the loudest place was. At 0 dB it is too loud and
sounds broken; below -30 dB it is soft. [volume](volume.md) changes that, and
chooses the microphone if there are several.

## Examples

    record note.wav
    record --time 10 --rate 16000 --channels 1 speech.wav
    volume mic 200

## When it does not work

- "there is no microphone": `cat /proc/asound/cards` shows what the computer
  has. In some notebooks the built-in microphone is wired in a way that OMG OS
  cannot use yet; a headset works.
- "nothing but silence": the microphone is muted, by a switch of its own or
  with `volume mic mute`.
- "only who sits at the computer may do that": somebody who has logged in over
  the network cannot listen to the room.
