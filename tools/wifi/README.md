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

**One real card has been tried, on one evening:** a Wireless-AC 9461 in an Asus X1500EA, on 27 December 2026. It heard 67 access points on both bands and joined the hotspot of a phone, with WPA2 on 2.4 GHz. The network of the building refused it four times. Two hours later it let it in at once, on 5 GHz. Num Lock was on by then, the keyboard could be chosen beside the password and the password be shown, but which of these it was nobody knows; [how a try went](#how-a-try-went) was added to the log because of it. No speed was measured. **Nobody has tried a real adapter on USB.** Everything else was written and tested with cards and adapters that programs imitate. The radio of the adapter was connected with the access point that Linux has (`hostapd`), also a program, and with one of our own for the tests.

## What works

| | |
| --- | --- |
| Inside the computer | Intel Wireless-AC 9461, 9462 and 9560 and Wi-Fi 6 AX101 and AX201 in notebooks with a processor of the 10th or 11th generation (Comet Lake, Ice Lake, Jasper Lake, Tiger Lake: the devices 8086:02f0, 06f0, 34f0, 3df0, 4df0, a0f0 and 43f0). The same and the AX211 beside one of the 12th to 14th (51f0, 51f1, 54f0, 7a70, 7af0, 7f70), and the AX201 and AX211 with a first Core Ultra (7e40). The AX200 and AX210 in any computer (2723, 2725). 2.4 and 5 GHz. **Only a 9461 is known to work**; the others were tried with an imitated card. A later one, as the BE200, does not work: `omg-wifi` says so when it knows the device |
| On USB | Sticks with the chip MediaTek MT7601U, which are small and cheap. 2.4 GHz only. When one is plugged in as the system starts, it is used and not the card inside |
| How fast | Intel's cards with one antenna: up to 433 Mbit/s in the air with 802.11ac, on four channels of 5 GHz at once; up to 150 with 802.11n on two channels there, and 72 on 2.4 GHz. With two antennas (9560, AX200, AX201, AX210, AX211) twice as much, unless the card says that its maker wants one frame at a time. Not 802.11ax, which "Wi-Fi 6" stands for, and not on 6 GHz: an access point with 802.11ax speaks 802.11ac with us. The card also does the cipher. **That was only tried with an imitated card**; the real one has worked with the older rates so far, and with the cipher in our program. The MT7601U with the rates of 802.11g, up to 54 Mbit/s. About half of such a number gets through |
| Saving power | Intel's cards sleep between beacons while the computer runs on its battery, see [below](#sleeping-between-beacons). **Only tried with an imitated card** |
| Networks | Open, WPA2 and WPA3 with a password, WPA2 and WPA3 mixed. "WPA/WPA2" as well, where only the frames for everybody use the old cipher. Networks that hide their name |
| Not | WEP and the first WPA, which protect nobody. Networks that want a name and a password for each person (802.1X, "enterprise"). "Enhanced open" (OWE). Being an access point |

The computer joins by itself the networks that it was in before, the strongest first, and the one that it was in last if there is not much difference. It looks for another access point of the same network when the signal gets weak, follows one that goes to another channel, takes new keys when they come, and is back after the computer has slept. A cable that is plugged in comes first.

## The file of the maker

These chips have no program of their own: they have to be given one each time they are switched on. The files, `mt7601u.bin` for the one on USB and thirteen of the kind `iwlwifi-QuZ-a0-jf-b0-77.ucode` for Intel's cards, one for each pair of a chip and a radio, belong to MediaTek and Intel, whose licences let everybody pass them on unchanged. OMG OS has them in `/usr/lib/firmware`, with the texts of those licences: [`firmware/`](firmware/README.md) says where they come from and what the conditions are.

Whoever would rather have another version of it, or has built a system without it, can hand one in: in the settings under Network when the file is missing, or with

```sh
omg-wifi firmware /media/STICK/mt7601u.bin
```

It is kept in `/var/lib/wifi/firmware` and used instead of the other one, also after an update of the system.

An AX210 or AX211 needs a second file, which ends with `.pnvm`: values for its radio. If both are missing, the first is asked for first.

## The command

| | |
| --- | --- |
| `omg-wifi` | How it is, and which networks are here |
| `omg-wifi join NAME` | Into this network. The password is asked for, or read from the input, unless it is known. `--hidden` for one that does not say its name |
| `omg-wifi leave` | Out of it, and into none until somebody wants that |
| `omg-wifi known` | The networks that this computer joins by itself |
| `omg-wifi forget NAME` | Not this one any more, and forget its password |
| `omg-wifi off`, `on` | The radio stays off, also after a restart |
| `omg-wifi saving battery`, `always`, `never` | When the radio may sleep between beacons. As long as nobody has said anything: on the battery |
| `omg-wifi firmware FILE` | The file of the maker, see above |

Root and whoever sits at the computer may use it, without a password of the system: they could plug in a cable as well. Others may only look how it is.

Other programs talk to the service on the socket `/run/wifi`, with a line of JSON for each thing: [`service.omg`](service.omg) begins with what can be said there, and [`client.omg`](client.omg) says it.

## What protects what

- Passwords are in `/var/lib/wifi/networks.json`, which only root can read. The service never tells them to anybody, not even to the desktop. They are there as they were typed, because WPA3 needs them like that each time.
- A network that was joined with a password is never joined without one, and one that was only seen with WPA3 not with less. Anybody can call their access point "Home". That is so as well when somebody chooses it in the list: whoever has really made their network weaker forgets it first (`omg-wifi forget`).
- With WPA3, and with WPA2 where the access point can do that, the frames that throw somebody out of a network are protected too (802.11w).
- A network without a password is what it says: whoever is near can hear what programs do not encrypt themselves.
- What comes through the air is taken apart by a program with checked memory. It is a program of its own (`omg-wifi --station`), which runs as the user `wifi`, has five pipes open and [has given up all other rights](../../docs/adr/0050-what-strangers-send-has-no-rights.md). The service, which runs as root because it has to open the device, make a network card and keep the passwords, looks at everything that this program says before it does something with it. A mistake there ends that program, and the service begins again. It knows the password of the network that the computer is in, and no others.
- A card inside the computer reads and writes the memory by itself, where the service tells it to. The service only tells it about the piece that the kernel has set aside for the two, but nothing holds the card to that: a card, or a program in it, that is broken or bad can reach all of the memory, as on every system that does not use the computer's IOMMU.

## How it works

```
access point ))) adapter -USB- omg-usb-talk - omg-wifi - omg-wifi --station - omg-tap - kernel: eth0, TCP/IP
access point ))) card -PCI- omg-wifi - omg-wifi --station - omg-tap - kernel: eth0, TCP/IP
```

The way to a card is `/dev/bus/pci` ([`tools/lib/pci.omg`](../lib/pci.omg)): its registers, a piece of memory that both can reach, and a wait until it interrupts. When the service ends, however it ends, the kernel takes the card off the memory.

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
| [`lib/ccmp.omg`](lib/ccmp.omg), [`lib/tkip.omg`](lib/tkip.omg) | The cipher, where the card does not do it, and the old one, only to open frames for everybody |
| [`lib/heaps.omg`](lib/heaps.omg) | 802.11n: puts frames that come many at a time in order |
| [`lib/rates.omg`](lib/rates.omg) | How fast to send, when the radio does not know it better |
| [`lib/apart.omg`](lib/apart.omg) | The station as a program without rights: its two halves, and what they say to each other |
| [`lib/adapter.omg`](lib/adapter.omg) | An adapter from the device to the network card, and which chips there are |
| [`lib/mt7601.omg`](lib/mt7601.omg) | The MediaTek MT7601U. How it is switched on follows the driver `mtw` of OpenBSD |
| [`lib/intel.omg`](lib/intel.omg) | Intel's cards. What they are told and when follows the drivers `iwx` of OpenBSD and `iwlwifi` of Linux, the parts under a BSD licence |
| [`lib/limits.omg`](lib/limits.omg) | How strongly an Intel card may send in this computer |
| [`lib/firmware.omg`](lib/firmware.omg), [`firmware/`](firmware/README.md) | Where the files of the makers are, and those that come with OMG OS |
| [`lib/work.omg`](lib/work.omg), [`lib/jobs.omg`](lib/jobs.omg) | Orders for a chip one after the other, and things to do later |
| [`raw/tap.omg`](raw/tap.omg) | The network card, `wlan0`: a few system calls that the language has no name for |

Nothing in it waits. Every part says what it wants to hear of and how long it can wait, and one loop does the waiting (`Service.turn`). So the tests can run an hour of it in a second, with a clock of their own.

The kernel knows nothing of radio. It sees a network card that a program has made (`/dev/net/tun`), and one more call says that this card is the computer's connection to the outside: see [the guide of the kernel](../os/README.md).

To add a chip, write a radio as `station.omg` describes it and add it to `CHIPS` in `adapter.omg`, or to `CARDS` when it is on PCI.

### Intel's cards

The program inside such a card does a good part of the work. It goes through the channels by itself when it is told to look for networks, comes back in between when we are in one, stays with an access point, sends a frame again until it has arrived, and knows what is allowed in which country. So a radio can say that it `looks` by itself, and then `station.omg` leaves that to it. It also does [the cipher](#the-cipher-in-the-card).

802.11n and 802.11ac are fast because of three things. The rates are higher, and on 5 GHz a second channel can go with the first, or with 802.11ac three more. And up to 64 frames go out together and get one answer. When we send, the card does all of that: it finds the best rate, asks the access point whether it takes many at a time, and sends again what is missing. We only put ordinary traffic into a queue of its own, where the number of each frame has to be that of its place. When we receive, the access point asks *us*: the station answers, tells the card to write down what arrives (`radio.heap`), and puts the frames in order (`lib/heaps.omg`), because one that was sent again comes behind others.

An access point says in its beacons how many channels it uses, in one way for 802.11n and in another for 802.11ac. `frames.fast` makes of it what both sides can do. Whoever says that he knows 802.11ac is spoken to on all channels that the access point uses. So we only say it when we can use them all: when the card may do that in this country (it says so when it is told the country), and when what the access point says of itself fits together. Otherwise it is 802.11n.

The third thing is a second antenna. The AX200, AX201, AX210 and AX211 have two, and send another frame from each at the same time when the access point also has two (`rates_2` and `high_2` in `frames.fast`). An access point can let one of its antennas sleep, and says so. Then it gets one frame at a time. The maker of the computer can forbid it as well, and the card tells us. What we send at a rate of our own choice, to join, goes out from one antenna, and after a frame that nobody has acknowledged from the other one: somebody may have a hand on the first.

Cards and access points can disagree about this, so there are ways back. If ten frames get no answer and nothing has come for 20 seconds, the station joins once more and does without 802.11ac at this access point, and if that was not it, without 802.11n. If the card itself fails twice while it does the cipher, the service does that itself until the next start, after two more times it does without 802.11ac, and after two more without 802.11n.

An antenna in a notebook lies on somebody's lap. So the maker of the computer measures how strongly the card may send there, and writes that into the tables of the firmware (ACPI, methods `WRDS` and `WGDS`). The card does not know it and the driver has to tell it. `omg-wifi` asks [`omg-power`](../power/README.md), which can read those tables, before it starts such a card, and what they say is in the log:

```
Intel wireless card: the maker of the computer limits the transmitter: 14.375 to 14.5 dBm on 2.4 GHz, 11.375 to 13 dBm on 5 GHz, other ones in some countries
```

The other line that is possible there is that the maker has set no limits. Those for each country, which the card knows itself, hold as well. If `omg-power` has said nothing after ten seconds, the card starts without limits, and gets them when they come. Nobody has measured whether a real card keeps to them, and we could not.

What is not there:

- Eight channels at once, and sending in one direction ("beamforming"), which only helps with an access point that has several antennas. Two channels on 2.4 GHz are left out on purpose: there they are in the way of nearly everybody.
- The cipher in the MT7601U, which could do it as well. At 54 Mbit/s it is not worth much.
- Saving power with an adapter on USB. It stays awake. While the computer sleeps it is in no network, whatever the adapter.
- Other tables of the maker of the computer. `PPAG` would let the card send more than usual, and Linux only follows it on computers of some makers. `EWRD` has more sets of limits for programs that know where the computer lies. Linux also looks for the limits in variables of the firmware, where some newer computers have them; we do not.
- 802.11ax and the channels on 6 GHz, which an AX210 or AX211 could use. On 6 GHz everything has to be told in the way of 802.11ax. What came after these cards (BE200 and later) needs another driver in Linux as well.
- One antenna while nothing comes, and both only for a frame that needs them. That would save some power in a card with two.

#### The newer cards

What came with the AX210, and every card beside a processor of the 12th generation or later, starts in another way. The older ones get a list of the parts of their program. These first get a small program that comes in the same file and loads the rest. A list for what they hear has places of 16 bytes, orders and frames are counted with 16 bits instead of 8, and the descriptions of frames have another shape. In the driver that is `later`.

The programs for them are newer as well, version 89 instead of 77, but for the radios of the 9461 to 9560. They know two things where the older ones know one: a network in which we are, and a link, which is the way to speak there (`O_NETWORK`, `O_LINK`, `O_PEER`). That is for access points that are on several channels at once, which we do not do. And they look after their memory for what comes themselves. In the driver that is `links`.

An AX210 or AX211 says when it starts what is burned into it: three numbers for the kind of its radio. The second file has values for several kinds, and the driver gives it those for the right one. The log says how many, as the first line about such a card:

```
Intel wireless card: values for its radio: 2 parts for d11006000000000000000000
```

If the file has none for a card, it is told so and starts all the same, as with Linux. How well it sends then we do not know.

Two of the numbers in the answer about the country mean something else with these radios: before, a mark forbids two channels at once, and now another one allows them. The imitated card had it wrong at first, as we had, and so our tests saw nothing. It was seen when Linux used only 802.11n with the imitated AX211.

#### The cipher in the card

Our program encrypts a frame of 1,400 bytes in 35 to 45 millionths of a second, on one core of a server at 2.3 GHz, and opens one in 33 to 52. That is about what 802.11ac carries through one antenna, so one core would do nothing else. When the card does it (CCMP, order `O_KEY`), what is left of our part is 1 for sending and 2 to 3 for receiving. There is a second reason. The card asks the access point by itself whether it may send many at a time. With WPA3 that question has to be encrypted, and without the key the card could not ask.

The station still has all keys, and everything works without the card. It gives them to the radio (`radio.key`) when the computer is in, goes on by itself until the card says that it has them, and can take them back at any time:

- **No number twice.** Each frame has a number, and with one that has been there before the cipher is worth nothing. The card counts by itself, and nobody can ask it how far it has come. So it begins 65,536 numbers behind ours, and we stop before that. When it gives a key back, we go on 2^44 numbers further. A key goes to the card eight times at most, because there are only 2^48.
- **New keys.** When the access point begins to give us a new one, the card has to give back the old one: it would open the first new frames with it, and make nonsense of them. For three seconds our program does everything, with both keys, and then the card gets the new one. The driver takes a key away only after the last frame that needs it.
- **What is opened is looked at.** The card says of each frame whether the proof was right, and leaves the number there. That the numbers only go up is still checked by the station, also for the parts of a frame that holds several.
- **Frames for everybody and proofs** use keys of their own. The card gets those too, but the station checks the proofs itself as well. If the access point uses the old cipher (TKIP) for everybody, the card gets no key at all.
- **When nothing comes back** after ten frames and five seconds, while nothing has ever come with this key, the station takes the key back. If something comes then, it does the cipher itself at this access point until the next start. Both are in the log.

Nobody has seen a real card do any of this.

#### Sleeping between beacons

An access point sends a beacon ten times in a second, and in it says for whom it has kept something. So a radio can tell it that it sleeps, wake up for the beacons, and fetch what is there. The program inside the card does all of that: it only has to know when the beacons come and that it may (`radio.save`). It sleeps when there was nothing to send or to hear for a tenth of a second. What somebody else sends to the computer then arrives up to a tenth of a second later, or three tenths where the access point says so; answers to what the computer has asked do not wait, because the card is awake then. Traffic is as fast as before.

The service lets the card do that while the computer runs on its battery, which [`omg-power`](../power/README.md) tells it, and not with the cable, when a tenth of a second is worth more. `omg-wifi saving` changes that, for a server on a notebook or when somebody suspects that an access point does not get along with it. The log says when it begins and ends. In no network the card sleeps as well.

What the card is told are the same 40 bytes that Linux tells it. Linux does that all the time, not only on the battery. In a quiet minute the imitated card sleeps 95 per cent of the time, and hears every beacon that it wakes up for. How much longer a battery lasts nobody has measured.

When something goes wrong the service begins again, after five seconds at first and then less and less often. `/var/log/wifi.log` is all that somebody far away gets to see, so it has what they would ask for: the kinds of the card and of its radio, how many access points it hears 15 seconds after the start, why a network could not be joined, and for a fault the registers 0, 0x24, 8 and 0x10 of the card, how far its two processors have come, or the numbers that its program leaves behind and the last six orders.

### How a try went

Each time that the computer has tried to join a network there is a line like this one:

```
network 1, channel 6, -50 dBm, wpa2 (2 4, for all 4, able 28), we take 2, rates 12 24: 2 auth 0.2: 0, 4 taken: 0, 4 key 1, another key, 5 arrived, 1004 key 1, another key, 1005 arrived, 2004 key 1, another key, 2005 arrived, 3004 key 1, another key, not in
```

It has no name, no address and nothing about the password. Networks have numbers, in the order in which they were tried since the service began.

| | |
| --- | --- |
| `wpa2 (2 4, for all 4, able 28)` | What the access point offers: the ways to join (2 is WPA2, 4 the same with 802.11r, 6 with SHA-256, 8 is WPA3), the cipher for everybody (4 is CCMP), and its abilities as a hexadecimal number |
| `we take 2` | The way that we chose, `with proofs` when management frames are protected |
| `rates 12 24` | The rates that everybody has to know, in Mbit/s. Our messages before we are in go at the lowest of them |
| `2 auth 0.2: 0` | After 2 ms: login of kind 0 (3 is WPA3), its second message, and the answer 0, which is yes |
| `402 again` | The access point has not answered for 400 ms, and we ask again |
| `4 taken: 0` | The access point has taken us in, or another number why it has not |
| `4 key 1` | The first message of the handshake. `our key` or `another key` after it: some access points say which main key they mean, and it is ours or not. When it is not, the password is another one, or the network has one for each device |
| `5 arrived`, `5 lost` | Our answer, and whether the access point has acknowledged it |
| `6 key 3` | The third message: the access point has found our proof right |
| `802.11ac, 80 MHz` | We do 802.11ac together, on four channels, or `802.11n`, on two (`40 MHz`) or one (`20 MHz`). Without this it is the older way |
| `802.11ac there is 012a000000` | It is 802.11n, although the access point knows 802.11ac: either this card may not use four channels there, or what the access point says does not fit together. This is what it says: the first byte is 0 for up to two channels and 1 for four or more, the second one the number in the middle of the four |
| `without 802.11ac, because nothing came back with it` | We were in with 802.11ac, and nothing got through. The next time it can say the same of 802.11n |
| `7000 thrown out: 15` | It has sent us away, with its reason |
| `in`, `not in` | How it ended |

An access point that says `key 1` again and again while our answers arrive finds our proof wrong. That is a wrong password, or a network that wants to know each device first and does the same with those that it does not know. The settings show the address of the adapter, on the page Network, for whoever has to tell it to such a network.

A minute after we are in there is another line, once each time:

```
Intel wireless card: after a minute: sends at 150 Mbit/s, hears at 135, 5210 frames sent, 9120 got, 12 twice, 0 bad
```

The rates are those of the last frames. `twice` came a second time although we had it, and `bad` could not be opened. `omg-wifi` shows the rates as well.

Three more lines tell that something was given up, because it did not work:

```
nothing comes back since the card does the cipher, so it does not do that for now
now something does, so with this access point the card does no cipher until the next start
it has failed with WHAT, so it is used without that until the next start
```

## Tests

`tests/run.sh wifi` takes about a minute. It checks the ciphers against the numbers in the standards, and sends the station through some twenty situations among access points that are programs: wrong passwords, one that is switched off, goes to another channel or has new keys or another password, somebody who calls theirs the same, up to 70 per cent of all frames lost, a building with fifteen access points of one name and none of the slow rates. A thousand networks are made up at random to see whether anything breaks. [`strangers.omg`](../../tests/wifi/strangers.omg) has the access points and frames that are made for harm: each was a fault once.

The same situations run a second time with the driver for Intel's cards and [a card that a program imitates](../../tests/fixtures/wifi/intel_chip.omg), and then what goes wrong with such a card: the radio is switched off, its program stops or hangs, it is another card or another file. With 802.11n: one and two channels, an access point that changes that, goes to another channel or band, or names two channels that do not belong together, two antennas on our side or on both, or one of them covered, frames that come out of order, late or never, one that acknowledges everything and passes nothing on, and a card that does not send any more. With the cipher in the card: new keys under full load, twenty times in a row, and for everybody, the same frame sent once more, one that holds several, and a card that uses another key than it was given or stops when it gets one. The imitated card really sleeps when it may: it hears nothing but the beacons that it was told to wake up for. So everything runs once more like that, and frames for us and for everybody have to come in time. All of the networks are joined once more with a card that has two antennas, and with an AX211. For the newer cards there are values for the wrong radio or none, numbers that begin anew behind 65,535, all kinds of channels and countries, and every other card that starts like them. The limits for the transmitter come from [tables of a computer that nobody has built](../../tests/wifi/limits.asl).

`tests/run.sh os-net` has a machine with an adapter that [a program imitates](../../tests/fixtures/os/usb_wifi.omg) through QEMU's `usb-redir`, and `tests/run.sh os-system` one where somebody joins a network on the whole system. Linux's own driver for the chip works with that imitation too, which is how we know that it is a fair one.

### The imitated Intel card in a virtual computer

QEMU has no such card, and none whose inside is another program. [`pci_wire.c`](../../tests/fixtures/os/pci_wire.c) is one. It has to be built into QEMU, so no test runs with it by itself. In the source of QEMU 9.2:

```sh
cp tests/fixtures/os/pci_wire.c QEMU/hw/misc/
echo "system_ss.add(files('pci_wire.c'))" >> QEMU/hw/misc/meson.build
```

Then three programs belong together: the card, an access point, and QEMU, where the card is the fourth function of a device, as in a notebook:

```sh
pci_wifi 7201 7202 tools/wifi/firmware/iwlwifi-QuZ-a0-jf-b0-77.ucode    # tests/fixtures/os/pci_wifi.omg
point 7202 Home wpa2/wpa3 "a good password" 36 faster 1                  # tests/wifi/point.omg
qemu-system-x86_64 -M q35 ... -device qemu-xhci,addr=14.0,multifunction=on -device pci-wire,addr=14.3,port=7201
```

In December 2026 this was run with OMG OS and with Linux 7.3.11, whose own driver takes the card for a Wireless-AC 9461 and works with it. What both drivers wrote to it, all orders and registers, was compared, and where ours differed without a reason it was corrected. Linux tells newer cards about networks with newer orders, and this one too. OpenBSD uses the older ones with the same file, and so do we. For the comparison Linux was made to use them as well, by one line (`iwl_mvm_has_mld_api`). With 802.11n and 802.11ac both give the same orders in the same order now, except that Linux takes longer frames. The comparison showed one that we had wrong: that many frames come at a time is told to this file with an order of its own (`O_HEAP`), and the older way is for older files. The orders about keys are the same 80 bytes, at the same places. Linux gives a new key at once in place of the old one, says itself that this is not safe (`Rekeying PTK for STA ... but driver can't safely do that`), and lost one of eight pings there; we wait as described above. And one that both the driver and the imitation did not know: whether four channels are allowed is not only a mark of each channel, but also one in the answer about the country.

`pci_wifi` can also be one of the newer cards: `ax201` or `ax200` behind the file for that, and for the second one `device=0x2723` behind `pci-wire`; and `two` behind the other arguments of `point` gives the access point two antennas. Linux's driver says "Detected Intel(R) Wi-Fi 6 AX201 160MHz" and "AX200" of them, and joins with 780 Mbit/s. It gives both the same orders as the 9461, of the same lengths, and so do we; only what stands in them about antennas, rates and the computer differs, and there OMG OS and Linux agree. `9560`, and `9560b` beside a newer processor, is the 9560: the program and the lengths of a 9461, with two antennas. The AX200 is no part of the processor and is started a little differently, which was compared register by register. In their file one order, about the limits in some countries, has eight groups of them instead of three. We took that from Linux's source: no computer with such tables was tried with Linux and one of these cards.

The newer cards are `ax210 VALUES`, `ax211 VALUES`, `ax201b` (an AX201 beside a newer processor) and `9461b`, where `VALUES` is the file that ends with `.pnvm`. An AX211 is `device=0x51f0,rev=0x01` behind `pci-wire`, and an AX210 `device=0x2725,rev=0x1a`. Linux 7.3.11 says "Wi-Fi 6E AX210 160MHz", "Wi-Fi 6E AX211 160MHz", "Wi-Fi 6 AX201 160MHz" and "Wireless-AC 9461", and joins with 867 Mbit/s, or 390 for the last one, and with the AX211 also with WPA3. For these it needs no change in its source, because it tells them about networks in the same way as we do. All four were compared with OMG OS in the same machine, order by order. What still differs is meant to: Linux looks at 6 GHz as well, asks for statistics and the temperature, leaves the end of a look for networks to the card, and lets Bluetooth ask for the antenna in another way. The comparison showed three things that we had wrong and that no test of ours had seen: the marks for the country, whether a network proves its messages about the connection, and an order about memory that the newer programs do not want.

With `-acpitable file=pci_wifi.aml`, made from [`pci_wifi.asl`](../../tests/fixtures/os/pci_wifi.asl), the computer has limits for the transmitter of this card. Linux and OMG OS tell them to the card with the same 44 and 32 bytes.

Linux's driver also works with this card when it sleeps (`iw dev wlan0 set power_save on`). In both systems the card slept, missed no beacon, and a question of the access point to everybody (`ask`, for `point`) was answered after 100 ms at most.

An imitation knows what its author knew. It cannot tell whether a real card needs something that neither driver says why it does.
