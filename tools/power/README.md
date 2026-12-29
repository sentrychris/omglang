# Battery, lid, power button and sleep

`omg-power` knows how full the battery is, whether the cable is in and the lid is closed, and what to do when somebody presses the power button. It has the computer sleep when the lid is closed, tells the kernel how deeply the processor can sleep between two things that it has to do, and sets how bright the screen is. It is a service of OMG OS, and the command that asks it:

```
$ omg-power
battery: 71%, in use
mains: not connected
lid: open
light of the screen: 60%
```

On every model of a computer these things are wired differently. So whoever made it has put procs into the *tables* of its firmware (ACPI) that say, for example, how full the battery is, in a machine language of their own, AML. Linux and Windows have an interpreter for it inside the kernel. Here it is an ordinary program: what a table does wrong can stop the service, but not the computer.

## What it does

- Every program can read `/sys/class/power_supply/BAT0/` as on Linux: `capacity`, `status`, `energy_now` and the others. The bar of the desktop does.
- Who wants to hear of changes connects to the socket `/run/power` and gets a line of JSON at once, and another at each change:

  ```json
  {"mains":false,"lid":"open","percent":71,"used":true}
  {"button":"power"}
  ```

  `mains` and `lid` are `null` on a computer that has none, and `percent` where there is no battery. `"light":60` is there only where the brightness of the screen can be changed.
- The power button switches the computer off, after all services have ended. While the computer sleeps, it only wakes it up.
- So does a battery that is down to 2 %. One that has never said more than that since the computer was started does not count: it may just be old.
- The keys for the brightness, `omg-power light 60` for root, and the sun in the bar of the desktop change how bright the screen is: see [below](#the-light-of-the-screen).
- When the lid is closed, somebody chooses "Sleep" in the launcher, presses the sleep button, or root says `omg-power sleep`, the computer sleeps: see below.
- A computer without ACPI has nothing of all this. The service ends there, and in 1.8 MB of memory it waits on one that has tables but no battery.

`/etc/power.toml` can have some of it otherwise. The first of each is what happens without the file:

```toml
lid = "sleep"       # or "nothing"
button = "off"      # or "sleep", "nothing"
idle = "deep"       # or "light", "hlt": see "The processor"
speed = "auto"      # or "quick", "saving", "fixed", "firmware"
```

What it says is in `/var/log/power.log`: the devices that it has found, and what goes wrong in the tables, each kind of trouble once an hour.

## Sleep

All programs stand still, the screen is black, sound and network card are off, and the processor waits. Everything has been written to the disks before. That is what Linux calls suspend to idle, and the kernel does it ([`rest.omg`](../os/kernel/rest.omg)). It goes on when the lid is opened, with the power or sleep button, and with any key unless the lid is closed. Every ten minutes the service looks at the battery, every minute when less than 10 % is left, and switches the computer off before it is empty.

Programs that listen at `/run/power` get two more lines:

```json
{"sleep":"soon"}
{"awake":true,"rested":true}
```

`rested` is false when there was no sleep in the end, because the lid was opened again or a program did not stand still. A program that has to do something before, such as locking the screen, can write lines as well:

| Line | Meaning |
| ---- | ------- |
| `{"wait": true}` | Once: do not begin without me |
| `{"ready": true}` | After each `"soon"`: now I am ready. Two seconds later it begins anyway |
| `{"do": "sleep"}` | Sleep, please. Only root may. The answer is `{"ok": true}` or `{"ok": false, "why": "..."}` |
| `{"do": "touchpads"}` | Which touchpads do the tables tell of? Only root may ask. They are switched on, and the answer has the bus and the address of each: `{"touchpads": [...], "windows": [...]}`. For the [driver](../touchpad/README.md) |
| `{"do": "wireless", "place": "0000:00:14.3"}` | How strongly may the wireless card at this place on the PCI bus send? Only root may ask. The answer is what the tables say about it, `{"limits": {"WRDS": [1, [7, 1, 116, ...]], "WGDS": [...]}}`, or `{"limits": {}}`. For the [driver](../wifi/README.md#intels-cards) |
| `{"do": "light", "to": 60}` | How bright the screen is, from 1 to 100. Or `"by": 1` for a step up and `-1` for one down, or `"dark": true` for no light at all, until `false` or until this connection ends. Only root may; the [login service](../login/README.md) passes on what the user wants |

The [login service](../login/README.md) listens during a session. It sends `wait` on each connection and `ready` once the window server has covered a screen that needs a password. It also forwards the launcher's request to sleep, and what the bar wants of the light. The bar listens for changes on its own connection. Both connect again if the service restarts.

`echo mem > /sys/power/state` does the same, as on Linux, and comes back when the computer is awake again.

## The processor

A processor that has nothing to do for a moment can do more than stop. It can empty the caches of a core and take the power from it, and when all cores sleep like that, from most of the rest of the chip. Which such *depths* there are, how long the processor needs to come back from each and how to ask for them stands in the tables, and some computers load that part of the tables only when the system has said what it understands. This program does both ([`processor.omg`](processor.omg)) and tells the kernel, which chooses a depth each time a core has nothing to do ([`idle.omg`](../os/kernel/idle.omg), [decision 58](../../docs/adr/0058-how-deeply-a-processor-sleeps.md)). Newer processors of Intel also choose their speed by themselves (HWP). They are told whether to be quick or to save power.

| Setting | |
| ------- | --- |
| `idle = "deep"` | as deeply as the tables and the processor allow |
| `idle = "light"` | no deeper than C1E, from which a core comes back at once |
| `idle = "hlt"` | as before all this: the core stops, and nothing else |
| `speed = "auto"` | in the middle between quick and saving with the cable in, nearer to saving without |
| `speed = "quick"`, `"saving"` | always the same |
| `speed = "fixed"` | always the speed that it had at the start, as before all this |
| `speed = "firmware"` | whatever the firmware has set |

**A computer that does not come back.** Firmware can say something that is not true. Then the computer stands still, and no program can notice that until the next start. So before the processor sleeps deeply for the first time, `/var/lib/power/deep-idle` says so, and the file is deleted when the computer has gone on for two minutes or was switched off as it should be. When it was still there twice in a row, the processor sleeps only lightly, and the log says why. Another version of the system tries again, and so does one whose file was deleted or whose `/etc/power.toml` says `idle = "deep"` itself. A system from a stick forgets all of this when it ends: there `idle=hlt` in `OMGOS\OPTIONS.TXT` helps.

**Does it help?** `omg-power processor` shows what the processor does now:

```
$ admin omg-power processor
it can sleep as deeply as: C1E, C6, C10
it chooses its speed: 192, where 0 is quick and 255 saves power
44 °C, 900 MHz, 3.3 W, asleep 92 % (C10 88 %)
The battery gives 5.3 W.
```

The numbers of this example are made up: no real computer has said them yet. `admin omg-power compare` measures it. For eight minutes, or as many as it is told, the processor goes without all this, with it, with it and without it, and at the end stand the watts of the battery both ways. The cable has to be out, and the computer left alone. The report of [a system from a stick](../os/stick/README.md) has a line about the processor each minute.

The kernel's option `idle=hlt` turns the depths off whatever this program says, and `idle=6` allows none deeper than C6.

## The light of the screen

In a notebook that does next to nothing the light behind the screen takes the most from the battery. [`light.omg`](light.omg) knows two ways to change it:

- **Intel's graphics.** Most notebooks since 2012 leave it to the driver of the graphics card, and there is none here. But only two registers matter: the light is switched on and off some hundred times a second or more, and they say how long that takes and how long it is on. Where they are has changed twice since 2010, and the board's bridge says which kind it is.
- **The tables**, on older notebooks: a list of levels, and a method that sets one (`_BCL`, `_BCM`). These are used when the tables have never asked whether the system is Windows 8 or newer, because otherwise that method often does nothing.

The keys arrive in one of two ways. Those of a notebook go to its controller, and its tables tell us that a *display* has something to say. Tables made for Intel's graphics do that only after a driver has written into a piece of shared memory (the OpRegion) which displays there are, so this program does it. The keys of a USB keyboard go to the desktop like any others, which asks for a step.

A step is 10, or 5 below 20, and 1 is the least. It is not dark: that is two per cent of the light. How bright it was is in `/var/lib/power/light` for the next start.

There is no light at all while the computer sleeps, while the lid is closed, and when a minute has gone since the desktop [locked the screen](../desktop/README.md). It comes back when whoever wanted it dark has ended, also by a crash. At the login screen it stays on, however long nobody is there.

## The parts

| File | What it does |
| ---- | ------------ |
| [`power.omg`](power.omg) | The service and the command: who hears of what, when to switch off |
| [`client.omg`](client.omg) | Reads changes for the login service and the bar |
| [`sleep.omg`](sleep.omg) | When the computer sleeps, who is asked before, and when it goes on |
| [`machine.omg`](machine.omg) | Finds the devices in the tables, answers events, keeps what they say |
| [`processor.omg`](processor.omg) | How deeply the processor can sleep, and what the kernel is told about that and its speed |
| [`trial.omg`](trial.omg) | Whether the computer came back from it |
| [`measure.omg`](measure.omg) | What `/proc/idle` and the batteries say, for people: watts, degrees, MHz |
| [`compare.omg`](compare.omg) | `omg-power compare` |
| [`light.omg`](light.omg) | How bright the screen is, and the keys for it |
| [`pointing.omg`](pointing.omg) | Finds touchpads, their bus and its controller, and switches them on |
| [`wireless.omg`](wireless.omg) | Reads how strongly a wireless card may send |
| [`supplies.omg`](supplies.omg) | What a battery says in the words of Linux, and what to do about wrong numbers |
| [`controller.omg`](controller.omg) | The embedded controller, the small computer in a notebook that knows most of it |
| [`hardware.omg`](hardware.omg) | Tables, ports, registers and events, as the kernel has them |
| [`aml.omg`](aml.omg) | The interpreter of the tables, with [`values.omg`](values.omg) and [`numbers.omg`](numbers.omg) |

The kernel's side is in [`acpidev.omg`](../os/kernel/acpidev.omg) (events and the lock shared with the firmware, `/dev/acpi`), [`rawio.omg`](../os/kernel/rawio.omg) (ports and registers), [`rest.omg`](../os/kernel/rest.omg) (sleep) and [`supply.omg`](../os/kernel/supply.omg) (`/sys/class/power_supply`), [`idle.omg`](../os/kernel/idle.omg) (the depths, the speed, `/proc/idle`).

## Trying it

`machine.omg` gets the computer as a dict of procs, so all of it also runs on Linux, on a notebook that is made up: see [`tests/power`](../../tests/power/). To see what an interpreter makes of the tables of a real computer, take them from `/sys/firmware/acpi/tables` of a Linux:

```sh
bin/omg tests/power/run.omg DSDT.aml SSDT1.aml '\_SB.LID0._PRW' '\_SB.BAT0._BIF'
```

Tests: `tests/run.sh power`, and the part `acpi` of `os-boot`.

## Limits

- **One real computer has run it**, an Asus X1500E: the cable and the battery are read, the events of its controller arrive, and it switches off. The lid is found, but was not tried, nor was sleep. Beyond that it was tested with the tables of five notebooks (Asus, Dell, Lenovo, a ThinkPad and a Toshiba) and a controller made of software, and in QEMU.
- Events that arrive through a pin of the chipset (GPIO), as on tablets, are not heard. The battery is still looked at every ten seconds.
- Batteries behind SMBus or I2C are not known.
- Asleep, a notebook uses more than with S3, the deeper sleep of older firmware: the memory, the graphics card and the disks stay on. The light behind the screen is off where this program can change it. How much more nobody has measured.
- **No real processor has slept deeply yet**, nor chosen its speed here. The depths were tried with a processor for QEMU that is made up ([`idle_cpu.c`](../../tests/fixtures/os/idle_cpu.c)), and the search for them with made-up tables that do it in the three ways that we know of. Whether a battery lasts longer with this, nobody has measured.
- Only the instruction MWAIT, so Intel's processors and newer ones of AMD. Depths behind a port (older AMD) and the tables `_LPI` and `_PSS` are not used. AMD's own way to choose a speed (CPPC) is not there.
- The chip as a whole only gets to its deepest sleep when other parts of the board let it: the graphics card, the disk, USB. Nobody tells those anything yet.
- **No real screen has got brighter or darker by this yet.** The registers were tried as plain memory, laid out as Linux's driver has them for three generations of boards, and the keys with tables made up after those of an Asus X1500E. Screens that are told over their data line how bright to be, as many OLEDs are, do not change, and nothing notices that. Nor is it known there how little light the maker allows. Graphics of AMD and NVIDIA are left to the tables. On a computer where the sun is not in the bar, `power.log` has a line about it when it has graphics of Intel.
