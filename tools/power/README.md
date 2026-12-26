# Battery, lid and power button

`omg-power` knows how full the battery is, whether the cable is in and the lid is closed, and what to do when somebody presses the power button. It is a service of OMG OS, and the command that asks it:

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
- The power button switches the computer off, after all services have ended.
- So does a battery that is down to 2 %. One that has never said more than that since the computer was started does not count: it may just be old.
- A computer whose tables tell of none of these needs no service. It ends, and the kernel looks after the power button.

What it says is in `/var/log/power.log`: the devices that it has found, and what goes wrong in the tables, each kind of trouble once an hour.

## The parts

| File | What it does |
| ---- | ------------ |
| [`power.omg`](power.omg) | The service and the command: who hears of what, when to switch off |
| [`machine.omg`](machine.omg) | Finds the devices in the tables, answers events, keeps what they say |
| [`supplies.omg`](supplies.omg) | What a battery says in the words of Linux, and what to do about wrong numbers |
| [`controller.omg`](controller.omg) | The embedded controller, the small computer in a notebook that knows most of it |
| [`hardware.omg`](hardware.omg) | Tables, ports, registers and events, as the kernel has them |
| [`aml.omg`](aml.omg) | The interpreter of the tables, with [`values.omg`](values.omg) and [`numbers.omg`](numbers.omg) |

The kernel's side is in [`acpidev.omg`](../os/kernel/acpidev.omg) (events and the lock shared with the firmware, `/dev/acpi`), [`rawio.omg`](../os/kernel/rawio.omg) (ports and registers) and [`supply.omg`](../os/kernel/supply.omg) (`/sys/class/power_supply`).

## Trying it

`machine.omg` gets the computer as a dict of procs, so all of it also runs on Linux, on a notebook that is made up: see [`tests/power`](../../tests/power/). To see what an interpreter makes of the tables of a real computer, take them from `/sys/firmware/acpi/tables` of a Linux:

```sh
bin/omg tests/power/run.omg DSDT.aml SSDT1.aml '\_SB.LID0._PRW' '\_SB.BAT0._BIF'
```

Tests: `tests/run.sh power`, and the part `acpi` of `os-boot`.

## Limits

- **No real computer has run it.** It was tested with the tables of five notebooks (Asus, Dell, Lenovo, a ThinkPad and a Toshiba) and a controller made of software, and in QEMU. On a real one something may be missing.
- Events that arrive through a pin of the chipset (GPIO), as on tablets, are not heard. The battery is still looked at every ten seconds.
- Batteries behind SMBus or I2C are not known.
- The computer cannot sleep yet, and closing the lid is only told.
- Keys for the brightness do nothing.
