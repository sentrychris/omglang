# Battery, lid, power button and sleep

`omg-power` knows how full the battery is, whether the cable is in and the lid is closed, and what to do when somebody presses the power button. It has the computer sleep when the lid is closed. It is a service of OMG OS, and the command that asks it:

```
$ omg-power
battery: 71%, in use
mains: not connected
lid: open
```

On every model of a computer these things are wired differently. So whoever made it has put procs into the *tables* of its firmware (ACPI) that say, for example, how full the battery is, in a machine language of their own, AML. Linux and Windows have an interpreter for it inside the kernel. Here it is an ordinary program: what a table does wrong can stop the service, but not the computer.

## What it does

- Every program can read `/sys/class/power_supply/BAT0/` as on Linux: `capacity`, `status`, `energy_now` and the others. The bar of the desktop does.
- Who wants to hear of changes connects to the socket `/run/power` and gets a line of JSON at once, and another at each change:

  ```json
  {"mains":false,"lid":"open","percent":71,"used":true}
  {"button":"power"}
  ```

  `mains` and `lid` are `null` on a computer that has none, and `percent` where there is no battery.
- The power button switches the computer off, after all services have ended. While the computer sleeps, it only wakes it up.
- So does a battery that is down to 2 %. One that has never said more than that since the computer was started does not count: it may just be old.
- When the lid is closed, somebody chooses "Sleep" in the launcher, presses the sleep button, or root says `omg-power sleep`, the computer sleeps: see below.
- A computer without ACPI has nothing of all this. The service ends there, and in 1.8 MB of memory it waits on one that has tables but no battery.

`/etc/power.toml` can have some of it otherwise. The first of each is what happens without the file:

```toml
lid = "sleep"       # or "nothing"
button = "off"      # or "sleep", "nothing"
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

The [login service](../login/README.md) listens during a session. It sends `wait` on each connection and `ready` once the window server has covered a screen that needs a password. It also forwards the launcher's request to sleep. The bar listens for changes on its own connection. Both connect again if the service restarts.

`echo mem > /sys/power/state` does the same, as on Linux, and comes back when the computer is awake again.

## The parts

| File | What it does |
| ---- | ------------ |
| [`power.omg`](power.omg) | The service and the command: who hears of what, when to switch off |
| [`client.omg`](client.omg) | Reads changes for the login service and the bar |
| [`sleep.omg`](sleep.omg) | When the computer sleeps, who is asked before, and when it goes on |
| [`machine.omg`](machine.omg) | Finds the devices in the tables, answers events, keeps what they say |
| [`pointing.omg`](pointing.omg) | Finds touchpads, their bus and its controller, and switches them on |
| [`wireless.omg`](wireless.omg) | Reads how strongly a wireless card may send |
| [`supplies.omg`](supplies.omg) | What a battery says in the words of Linux, and what to do about wrong numbers |
| [`controller.omg`](controller.omg) | The embedded controller, the small computer in a notebook that knows most of it |
| [`hardware.omg`](hardware.omg) | Tables, ports, registers and events, as the kernel has them |
| [`aml.omg`](aml.omg) | The interpreter of the tables, with [`values.omg`](values.omg) and [`numbers.omg`](numbers.omg) |

The kernel's side is in [`acpidev.omg`](../os/kernel/acpidev.omg) (events and the lock shared with the firmware, `/dev/acpi`), [`rawio.omg`](../os/kernel/rawio.omg) (ports and registers), [`rest.omg`](../os/kernel/rest.omg) (sleep) and [`supply.omg`](../os/kernel/supply.omg) (`/sys/class/power_supply`).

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
- Asleep, a notebook uses more than with S3, the deeper sleep of older firmware: the memory, the graphics card and the disks stay on, and so does the light behind a black screen. How much more nobody has measured.
- Keys for the brightness do nothing.
