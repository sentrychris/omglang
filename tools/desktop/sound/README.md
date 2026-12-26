# The sound server

Programs that play sound do not open the sound card. They connect to a
sound server, which plays all of them at once and gives each a volume.
On a Linux desktop that is PipeWire or PulseAudio. This is one written in
OMG, for [OMG OS](../../os/). It is an ordinary program, without raw
mode. On OMG OS `/bin/init` starts it as the service `sound`; it runs on
Linux as well.

```sh
bin/omg --build tools/desktop/sound/soundd.omg soundd
bin/omg --build tools/desktop/sound/volume.omg volume

./soundd --socket /tmp/sound/socket --out play &   # heard through this system
export PULSE_SERVER=unix:/tmp/sound/socket

./play film.mp4 &          # any program that uses the audio_ builtins
./volume                   # who is playing, and how loud
./volume 1 40              # program 1 at 40 %
./volume mute
./volume cards             # which sound cards there are
./volume card usb-headset  # play on that one
```

Build it: interpreted, it is too slow for more than one program.

## What it does

- Plays up to 32 streams of 64 programs at once. Each has a volume for
  left and right and can be muted, and so has the sum.
- Takes 16-bit sound with one or two channels at any rate from 4,000 to
  192,000 a second, and brings it to the rate of the output (48,000,
  `--rate` changes it). What that adds to a wave at 44,100 is 80
  decibels below it up to 15,000 Hz, and 50 at 19,000 Hz. What is at
  the output's rate already and at full volume arrives bit for bit.
- Volumes work as in PulseAudio: 50 % is an eighth of the wave. They
  change over a hundredth of a second, so that nothing clicks.
- Holds (`audio_pause`), counts what was heard (`audio_played`), and
  plays the last bit of a sound however short it is.

`--out` says where the sound goes:

| `--out`    | |
| ---------- | --- |
| `none`     | Nowhere; time passes all the same. The default. |
| `/dev/dsp` | The [sound cards](#several-sound-cards) of OMG OS ([how they work there](../../os/README.md#programs)). |
| `play`     | Through the `audio_` builtins: to the sound server of a Linux desktop, or to another one of these. |
| `FILE.wav` | A sound file with everything that was played. |
| `FILE`     | Bare samples, for a device or a pipe: `./soundd --out /dev/stdout \| aplay -f S16_LE -c 2 -r 48000`. |

The output is kept 40 milliseconds ahead of what is heard, the card 60
and `play` 200 (`--lead` changes it). That is how long a change of volume or a pause
takes to be heard.

`--state FILE` keeps the volume of each sound card in a file, so that it
is the same after a restart.

Without `--socket` it listens where programs look by themselves:
`$PULSE_SERVER`, `$PULSE_RUNTIME_PATH/native` or
`$XDG_RUNTIME_DIR/pulse/native`. Only its owner can open the socket, and
that is all the protection there is: the secret ("cookie") that programs
send is not looked at. Stop it with Ctrl-C or SIGTERM.

## Several sound cards

With `--out /dev/dsp` it plays on one card at a time and looks once a
second for others (`/proc/asound/cards`). Programs notice nothing of a
change: they go on playing, and what the old card had not played yet,
less than a tenth of a second, is lost.

- **A new card** that it has never seen is played on at once, because
  somebody has just plugged it in. It begins at half volume, or lower if
  the sound was lower, since nobody knows how loud it is. If the sound
  was muted, it stays so.
- **A card that it knows** has the volume that it had. The one chosen
  last comes before all others, whenever it is there: a headset that was
  played on before is played on again when it is plugged in, unless
  another card has been chosen since.
- **When the card that plays is pulled out**, the one chosen before it
  takes over. If the sound was muted, that one is muted too: a meeting
  should not hear music because a cable came loose.
- **`volume card NAME`**, or the window behind the loudspeaker in the bar,
  chooses one. That is remembered as well.
- **Without a card** it goes on as if it played, and `volume cards` says
  that there is none. It looks for one all the same.

To PulseAudio's programs each card is a sink, and the one that plays is
the default: `pactl set-default-sink NAME` works.

## The files

| File | What is in it |
| ---- | ------------- |
| `soundd.omg` | The server: connections, commands, the loop |
| `wire.omg`   | The packets of PulseAudio's protocol, written and read |
| `mixer.omg`  | Streams, other rates, volumes, the sum. No sockets and no clock in it |
| `out.omg`    | The outputs |
| `cards.omg`  | Several sound cards: which one plays, and the volume of each |
| `client.omg` | For programs that show or set volumes, such as a control on the desktop: `connect`, `programs`, `set_volume`, `set_muted`, `outputs` and `choose` for the cards, and `changed` to hear of changes |
| `controls.omg` | Sliders for all volumes, and the choice of a card, for windows made with [`tools/ui`](../../ui/README.md). The bar of the desktop and the settings show them |
| `volume.omg` | The command, made with `client.omg` |

`client.omg` and `volume.omg` work with a real PulseAudio as well.

## The protocol

It is PulseAudio's "native" protocol, version 13, because that is what
the runtime of every built OMG program speaks
([how the sound gets to the loudspeakers](../../../docs/10-video.md#how-the-sound-gets-to-the-loudspeakers)).
All commands that the runtime sends are answered, and those that list
programs and set volumes, so PulseAudio's `pactl` and `pacat` can be used
with it. Other programs made for PulseAudio may find something missing:
there is no recording, there are no sample formats but one, and no
memory is shared.

A program is asked for more sound when a step of what it wanted to have
waiting has been played. It can send too much, send nonsense, stop half
way through a packet, or never read its answers: others do not notice.
Sound beyond a stream's room is dropped and the program told; a packet
that is none ends the connection; so do 256 KB of answers not read.

## What it costs

On one core of a cloud machine, built, playing into nothing:

| Programs | Rate | Processor | Memory |
| -------: | ---: | --------: | -----: |
| 1        | 48,000 | 1 %  | 1.3 MB |
| 1        | 44,100 | 3 %  | 1.3 MB |
| 10       | 48,000 | 6 %  | 4.3 MB |
| 10       | 44,100 | 21 % | 4.3 MB |

With nothing playing it wakes up once a second.

## What is missing

- **Real cards.** `/dev/dsp` was tried on OMG OS with QEMU's HD Audio and
  with imitated USB headsets, and never on a real machine. `--out FILE` was tried with files and pipes,
  and goes by the computer's clock: a device whose clock is faster will
  run dry for a moment now and then.
- **Volumes of programs are forgotten** when they end. Those of the cards
  are kept with `--state`.
- **One card at a time.** A program cannot have a card of its own, and
  two cards cannot play the same.
- Too much at once is cut off at 16 bits, without a limiter.

## Tests

`tests/run.sh sound`, see [`tests/sound.sh`](../../../tests/sound.sh):
the mixer by itself on three back ends, and the server for real, with
programs whose every sample is found again in the sum, one that is
killed half way, sound cards that come and go, and 3,000 damaged conversations
(`OMG_FUZZ_SEED=7 tests/run.sh sound` for others).
`OMG_TEST_SOUND=omg tests/run.sh video` runs the video player's checks
against this server in place of PulseAudio.
