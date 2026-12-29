# Bluetooth

`omg-bluetooth` gives OMG OS keyboards, mice and headphones without a cable. It is a service, and the command that asks it:

```console
$ omg-bluetooth
Bluetooth is on.

  Keys-To-Go    C4:0F:08:12:34:56  keyboard    connected, battery 87 %
  Travel mouse  00:1F:20:AB:CD:EF  mouse       not here
  Headphones    00:1B:66:12:34:56  headphones  connected
```

The page "Bluetooth" of the [settings](../apps/settings/README.md) has the same for people. For
those who use it there is [a page in the help](../help/pages/en/commands/omg-bluetooth.md).

**No real adapter and no real device has been tried.** It has worked with Google's
[Bumble](https://github.com/google/bumble), a whole Bluetooth stack that others have written, and with
adapters and devices that programs of ours imitate, also in a whole machine in QEMU. How:
[tests/bluetooth](../../tests/bluetooth/README.md).

## What it can do

| | |
| - | - |
| Bluetooth LE | Keyboards and mice ("HID over GATT"), Secure Connections and the older way of pairing, addresses that change, the battery |
| Classic Bluetooth | Keyboards and mice ("Human Interface Device Profile"), pairing with and without comparing numbers, and that from before Bluetooth 2.1 with a number |
| Sound | Headphones and loudspeakers ("Advanced Audio Distribution Profile", with the codec SBC that all of them know), their volume, their buttons, and how late they are |
| Adapters | On USB, as Bluetooth's specification has them, which goes for most sticks and for those inside of notebooks. Those of Intel get [their program](firmware/README.md) first |
| Not there | Microphones of headsets, and calls. Better codecs than SBC (AAC, aptX, LDAC, LC3), and headphones that know only Bluetooth LE Audio. Files, phones, controllers of games. The file for adapters of other makers that need one (Realtek, MediaTek, Broadcom). The keyboard before the password of an encrypted disk, when no service runs yet. Waking the computer |

## Sound

Headphones that are here are a sound card of the [sound server](../desktop/sound/README.md) with a volume of its own, and are
chosen like any other. Nothing of this needs a setting.

- **How good it is.** 48,000 moments a second with two channels become 345 kbit/s, the best that the profile
  proposes for this codec. When the radio does not get everything through, fewer bits are sent for a while, in three
  steps down to 183 kbit/s. Only what waits longer than about a fifth of a second is left out.
- **How late it is.** Newer headphones say so; for others we take 150 ms. The sound server counts that in, so that a film
  waits for them. Four seconds after the last sound they are told to rest, because their radio costs them their
  battery. Until they have woken up again no sound is lost.
- **Volume.** That of the headphones is the one in the bar, and their buttons move it. Those that have none, or do not say so,
  get sound that is quieter already.
- **Buttons** arrive as keys of a keyboard: play, pause, next and previous are for the
  [music player](../apps/music/README.md).
- A device that has been a pair of headphones is only that: one that says later that it is a keyboard as
  well gets no further.

## Who may what

- A device is only remembered when a person has asked for this one, now. A keyboard that says "I am
  your keyboard" types whatever it likes.
- Nobody whom the computer does not know gets a connection, and nobody gets anywhere before the
  connection is encrypted with the key that both have. A key shorter than 7 bytes is refused: somebody
  in between can talk two devices into that.
- Whoever sits at the computer may do all that the command does, without a password, as with Wi-Fi.
- The keys are in `/var/lib/bluetooth/devices.json`, which only root can read. The log has numbers for
  devices, and neither names nor addresses.
- A device that can neither show nor type a number is paired without one. Who is near at that moment
  and prepared for it can be in between. That is how those devices are made. The old ways of pairing (LE
  before Bluetooth 4.2, classic before 2.1) have a number that whoever listens can find out. `sure` in
  the answers of the service says where neither is so. For keyboards, on which there is something to read, the command and
  the settings say it as well. Whoever had a number once is not taken without one in the place of the old one.
- A classic device that calls has to show that it has the key, also when it has had us show ours and has switched the
  encryption on.
- Whoever has the address of a device that is known, and not its key, gets no further. The real one is
  called again all the same, with pauses of up to a minute.

What strangers send is read by a second program, `omg-bluetooth --worker`, which runs as the user
`bluetooth` and has given up all rights but two pipes ([decision 68](../../docs/adr/0068-bluetooth-in-two-programs.md)). It
does not get the keys either: the service puts them in when a command goes to the adapter. What is left to
somebody who takes that program over is typing, as a keyboard could, hearing what is played on headphones, and being the one
device that a person is just getting to know.

## Which file does what

| File | |
| --- | - |
| [`bluetooth.omg`](bluetooth.omg) | the command, and where the service and its other half begin |
| [`service.omg`](service.omg) | the service: adapters that come and go, who may ask, the socket `/run/bluetooth`. What can be said there is at its top |
| [`client.omg`](client.omg) | how programs talk to it |
| [`lib/adapter.omg`](lib/adapter.omg) | an adapter on USB, through `omg-usb-talk` |
| [`lib/intel.omg`](lib/intel.omg) | gives Intel's chips their program |
| [`lib/apart.omg`](lib/apart.omg) | the two programs, and what one believes of the other |
| [`lib/host.omg`](lib/host.omg) | the computer's side: looking around, pairing, being there for those that it knows |
| [`lib/hci.omg`](lib/hci.omg), [`l2cap.omg`](lib/l2cap.omg), [`smp.omg`](lib/smp.omg), [`att.omg`](lib/att.omg), [`sdp.omg`](lib/sdp.omg) | the protocols, each named as in the specification |
| [`lib/secrets.omg`](lib/secrets.omg) | what two devices compute to have a secret together |
| [`lib/input.omg`](lib/input.omg), [`hid.omg`](lib/hid.omg), [`keys.omg`](lib/keys.omg) | keyboards and mice, and what their messages mean |
| [`lib/sound.omg`](lib/sound.omg), [`stream.omg`](lib/stream.omg), [`sbc.omg`](lib/sbc.omg) | headphones: what they are, the way of the sound to them, and how it is made small |
| [`lib/buttons.omg`](lib/buttons.omg) | their buttons and their volume |
| [`lib/hands.omg`](lib/hands.omg) | the way to `/dev/input/event0` and `event1` |
| [`lib/known.omg`](lib/known.omg) | the devices that this computer knows |

Everything waits through [`jobs.omg`](../wifi/lib/jobs.omg), as Wi-Fi does, so that tests have a clock of their
own. Numbers and names are those of the Bluetooth Core Specification, the HID profiles and the
Assigned Numbers. The way to load Intel's chips was learned from FreeBSD's `iwmbtfw` (BSD licence). No
code of other projects is in here.

## When it does not work

`omg-bluetooth` says how the adapter is, and `admin service log bluetooth` what has happened. A line for the
adapter stands there as soon as one is found.

| It says | |
| ------- | - |
| There is no adapter for Bluetooth | None on USB says of itself that it is one (class E0, 01, 01). `cat /sys/bus/usb/devices/*/product` shows what is there |
| NAME needs a file of its maker | It is one of Intel's for which OMG OS has no file. The next lines say which one and where it is |
| it does not take its program | The chip has refused the file, or has not answered after it |
| it does not know this computer any more | The device was paired with somebody else since, or has forgotten. Forget it here, and pair it again. Or another one has its address, which ends by itself |
| it cannot be written to the disk | The disk is full, or `/var/lib/bluetooth` cannot be written. All works until the computer starts again |
| it plays for somebody else | Headphones mostly stay with the phone that they were with before. End that there |
| it knows somebody else already | It wants to be told with its button that it is to be found |

For a report of a real computer the log and `omg-bluetooth` are what matters. The addresses in the latter are those of
your devices: change them before you show it to others.
