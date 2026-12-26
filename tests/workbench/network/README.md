# The workbench of the network of OMG OS

Scripts and small programs that the network was built and compared with. They are not part of
the test suites, nobody keeps them up to date, and this branch is not meant for main. They
name places of the container that they were written in (`/tmp/os/...`): read a script before
you run it, and change its paths. What they need from outside (Ubuntu's `linux-image`,
busybox, hostapd, Samba, ...) is not here.

| Directory | What it is for |
| --- | --- |
| `real-programs/` | Programs of Linux on OMG OS and on Linux 6.8, both in QEMU, side by side; VPNs; instructions for each packet. It has a README. `tools/some.py` makes a copy of `tests/os-net.sh` with only some of its machines |
| `linux-peer/` | TCP by hand against Linux over a tap device, with lost, repeated and late packets |
| `long-line/` | A line with a delay, a rate, a queue and losses (`relay3.py`, `wan.sh`), to compare BBR and CUBIC with Linux; 10,500 connections at once |
| `routers/` | Two Linux routers in namespaces with OMG OS behind them, for ping and traceroute |
| `names/` | `namesd` beside Avahi, dig and dnsmasq, and two OMG OS on one cable |
| `wifi-hostapd/` | The real hostapd in a Linux VM with `mac80211_hwsim`; `air.c` carries its frames over TCP to our program |
| `whole-system/` | A small disk with the desktop and Wi-Fi that is built in 8 seconds, driven with keys and the mouse, with pictures of the screen |
| `storm/` | Random system calls in several machines at once, and what memory is left |
| `folders/` | Network folders on OMG OS against Samba and OpenSSH; `calls.omg` makes, moves and removes files AT RANDOM where it stands: only in an empty directory |
| `printing/` | Fills translated texts into the `.po` files again after a rebase |
| `smp/` | Notes about several processor cores and a timer without ticks |
| `merging/` | Helpers for joining branches: the words that a commit changes, "ours" with replacements |
