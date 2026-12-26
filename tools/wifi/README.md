# Wi-Fi

`omg-wifi` keeps a computer in a wireless network. It is a service of OMG OS that starts with the system, and the command to talk to it. On the desktop the same is behind the icon in the bar, and in the settings under Network.

```
$ omg-wifi
None of the networks that this computer knows is here.

  network  strength  protection
  Home      -48 dBm  WPA2 and WPA3
  Cafe      -70 dBm  no password
$ omg-wifi join Home
Password of Home:
Connected with Home.
```

It drives the adapter, speaks IEEE 802.11 with the access points and does the encryption, all in ordinary OMG with checked memory, and none of it is in the kernel: [ADR 0037](../../docs/adr/0037-wifi-as-a-program.md) says why.

**Nobody has tried it with a real adapter yet.** It was written and tested with an adapter that a program imitates. Its radio was connected with the access point that Linux has (`hostapd`), also a program, and with one of our own for the tests. A real chip and real air are less patient. If you try it, `/var/log/wifi.log` says how far it got.

## What works

| | |
| --- | --- |
| Adapters | USB sticks with the chip MediaTek MT7601U, which are small and cheap. 2.4 GHz only, and for now with the rates of 802.11g: up to 54 Mbit/s in the air, although the chip could do more (802.11n). Cards inside a notebook do not work: they reach into the memory of the computer, which only a driver in the kernel may ask them to do |
| Networks | Open, WPA2 and WPA3 with a password, WPA2 and WPA3 mixed. "WPA/WPA2" as well, where only the frames for everybody use the old cipher. Networks that hide their name |
| Not | WEP and the first WPA, which protect nobody. Networks that want a name and a password for each person (802.1X, "enterprise"). "Enhanced open" (OWE). Being an access point |

The computer joins by itself the networks that it was in before, the strongest first, and the one that it was in last if there is not much difference. It looks for another access point of the same network when the signal gets weak, follows one that goes to another channel, takes new keys when they come, and is back after the computer has slept. A cable that is plugged in comes first.

## The file of the maker

The chip has no program of its own: it has to be given one each time it is switched on. That file, `mt7601u.bin`, belongs to MediaTek, whose licence lets everybody pass it on unchanged. OMG OS has it in `/usr/lib/firmware`, with the text of that licence: [`firmware/`](firmware/README.md) says where both come from and what the conditions are.

Whoever would rather have another version of it, or has built a system without it, can hand one in: in the settings under Network when the file is missing, or with

```sh
omg-wifi firmware /media/STICK/mt7601u.bin
```

It is kept in `/var/lib/wifi/firmware` and used instead of the other one, also after an update of the system.

## The command

| | |
| --- | --- |
| `omg-wifi` | How it is, and which networks are here |
| `omg-wifi join NAME` | Into this network. The password is asked for, or read from the input, unless it is known. `--hidden` for one that does not say its name |
| `omg-wifi leave` | Out of it, and into none until somebody wants that |
| `omg-wifi known` | The networks that this computer joins by itself |
| `omg-wifi forget NAME` | Not this one any more, and forget its password |
| `omg-wifi off`, `on` | The radio stays off, also after a restart |
| `omg-wifi firmware FILE` | The file of the maker, see above |

Root and whoever sits at the computer may use it, without a password of the system: they could plug in a cable as well. Others may only look how it is.

Other programs talk to the service on the socket `/run/wifi`, with a line of JSON for each thing: [`service.omg`](service.omg) begins with what can be said there, and [`client.omg`](client.omg) says it.

## What protects what

- Passwords are in `/var/lib/wifi/networks.json`, which only root can read. The service never tells them to anybody, not even to the desktop. They are there as they were typed, because WPA3 needs them like that each time.
- A network that was joined with a password is never joined without one, and one that was only seen with WPA3 not with less. Anybody can call their access point "Home".
- With WPA3, and with WPA2 where the access point can do that, the frames that throw somebody out of a network are protected too (802.11w).
- A network without a password is what it says: whoever is near can hear what programs do not encrypt themselves.
- What comes through the air is taken apart by a program with checked memory. A mistake there ends the service, which starts again, and not the computer. The service runs as root, because it has to open the device and make a network card. It could give up more than it does.

## How it works

```
access point ))) adapter -USB- omg-usb-talk - omg-wifi - omg-tap - kernel: eth0, TCP/IP
```

| File | What it does |
| ---- | ------------ |
| [`wifi.omg`](wifi.omg) | The command, and how the service begins |
| [`service.omg`](service.omg) | Waits for an adapter, answers programs, hears when the computer sleeps |
| [`client.omg`](client.omg) | How programs talk to the service |
| [`lib/keeper.omg`](lib/keeper.omg) | Which network, and what to do when it is gone |
| [`lib/known.omg`](lib/known.omg) | The networks that are known, and their file |
| [`lib/station.omg`](lib/station.omg) | Looks for access points, joins one, sends and gets frames. It knows no chip |
| [`lib/frames.omg`](lib/frames.omg) | The frames of 802.11 |
| [`lib/security.omg`](lib/security.omg) | What protects a network, and the handshake that makes the keys |
| [`lib/sae.omg`](lib/sae.omg) | Joining with a password in WPA3 |
| [`lib/ccmp.omg`](lib/ccmp.omg), [`lib/tkip.omg`](lib/tkip.omg) | The cipher, and the old one, only to open frames for everybody |
| [`lib/rates.omg`](lib/rates.omg) | How fast to send |
| [`lib/adapter.omg`](lib/adapter.omg) | An adapter from the device to the network card, and which chips there are |
| [`lib/mt7601.omg`](lib/mt7601.omg) | The MediaTek MT7601U. How it is switched on follows the driver `mtw` of OpenBSD |
| [`lib/firmware.omg`](lib/firmware.omg), [`firmware/`](firmware/README.md) | Where the files of the makers are, and those that come with OMG OS |
| [`lib/work.omg`](lib/work.omg), [`lib/jobs.omg`](lib/jobs.omg) | Orders for a chip one after the other, and things to do later |
| [`raw/tap.omg`](raw/tap.omg) | The network card, `wlan0`: a few system calls that the language has no name for |

Nothing in it waits. Every part says what it wants to hear of and how long it can wait, and one loop does the waiting (`Service.turn`). So the tests can run an hour of it in a second, with a clock of their own.

The kernel knows nothing of radio. It sees a network card that a program has made (`/dev/net/tun`), and one more call says that this card is the computer's connection to the outside: see [the guide of the kernel](../os/README.md).

To add a chip, write a radio as `station.omg` describes it and add it to `CHIPS` in `adapter.omg`.

## Tests

`tests/run.sh wifi` takes less than a minute. It checks the ciphers against the numbers in the standards, and sends the station through some twenty situations among access points that are programs: wrong passwords, one that is switched off, goes to another channel or has new keys or another password, somebody who calls theirs the same, up to 70 per cent of all frames lost. A thousand networks are made up at random to see whether anything breaks.

`tests/run.sh os-net` has a machine with an adapter that [a program imitates](../../tests/fixtures/os/usb_wifi.omg) through QEMU's `usb-redir`, and `tests/run.sh os-system` one where somebody joins a network on the whole system. Linux's own driver for the chip works with that imitation too, which is how we know that it is a fair one.
