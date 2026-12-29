# Handing over: the network of OMG OS

State of 26 December 2026. What the network can do is described in
[`tools/os/README.md`](../../tools/os/README.md#network), and how to work on each program in
[`docs/agents/big-programs.md`](../agents/big-programs.md). This page has what is written nowhere
else: what is left, which rules hold, what went wrong before, and how things were tested.

## Where everything is

| Part | Where |
| --- | --- |
| IPv4, IPv6, TCP (CUBIC, BBR 3, time stamps), UDP, sockets as on Linux, raw and packet sockets, firewall, groups of machines, cards that programs make (`/dev/net/tun`), netlink | the kernel, `tools/os/kernel` |
| The clock, and the page that programs read it from (vDSO) | `timing.omg`, `walltime.omg`, `adjtime.omg`, `pmtimer.omg`, `vdso.omg` there |
| Wi-Fi (item K50, [decision 37](../adr/0037-wifi-as-a-program.md)) | [`tools/wifi/`](../../tools/wifi/README.md) |
| `ip`, `ss`, `net`, `nc`, `curl`, `wget`, `ping`, `traceroute`, `host` | [`tools/unix/`](../../tools/unix/README.md) |
| Names, and computers on the same network | [`tools/names/`](../../tools/names/README.md) |
| The time from the network | [`tools/timed/`](../../tools/timed/README.md) |
| SSH, both sides | [`tools/ssh/`](../../tools/ssh/README.md) |
| Printing (item G33) | [`tools/print/`](../../tools/print/README.md) |
| Network folders (item G35, [decision 31](../adr/0031-folders-of-other-computers.md)) | [`tools/folders/`](../../tools/folders/README.md) |

One branch is not for main: `claude/net-workbench-17982891247877` has the scripts for comparing
with Linux, for slow lines and for Wi-Fi with a real hostapd, with a README.

## What nobody has tried

Everything was tried in QEMU without KVM, or on Linux. On real hardware only [one laptop's
Wi-Fi card](disks-and-devices.md#the-first-laptop) was, for minutes. **Never tried**: a network
card with a cable, a USB adapter, a printer, no phone, no real IPv6 network, no Windows, Mac or
NAS on the other side. Drivers for cards that QEMU does not have (I210 to I350, I217 to I219,
8168, 8169) were written from data sheets and OpenBSD's drivers and have never run.
The cryptography of SSH, SMB, Wi-Fi and TLS is ours and no outsider has reviewed it.
Translations were not read by native speakers.

## Wi-Fi: what the next person needs

- There are two drivers. That for Intel's Wireless-AC 9461 inside of notebooks came on 27 December
  2026, after this page was written: [`tools/wifi/README.md`](../../tools/wifi/README.md) has all of it.
  The other is for the MT7601U (cheap USB sticks, 2.4 GHz). It follows OpenBSD's `mtw(4)`,
  whose ISC licence and notice must stay. Nothing was copied from Linux's GPL driver.
- The chip needs a file of its maker, `mt7601u.bin`. OMG OS brings it along since 26 December 2026, by
  decision of the owner: its licence allows passing it on unchanged, together with the licence.
  [`tools/wifi/firmware/`](../../tools/wifi/firmware/README.md) has both, where they come from, and what to
  look at before a file for another chip goes there. It was only tried with the imitated chip.
- To try it for real: a stick with that chip (USB numbers in `lib/mt7601.omg`), and
  `service log wifi`. Most likely to be wrong are values that the imitation does not check: transmit
  power, calibration, how strong a signal is.
- It works against the real hostapd (imitated air) with WPA2, WPA3 and without a password. Intel's
  cards do 802.11n and 802.11ac (up to 433 Mbit/s in the air) since 29 December 2026, so far only with
  the imitated card, and the card does the cipher since the same day; the MT7601U still has the rates of 802.11g (54 Mbit/s).
- Since 29 December there are also the AX101 and AX201 beside processors of the 10th and 11th generation, and the
  AX200, with two antennas (867 Mbit/s) and seven files instead of one. **No real one has been tried.** Linux's
  driver takes the imitated ones for real and gives them the same orders. When somebody has one: `wifi.log`
  names the kind (`kind 354, radio 10a100` is an AX201, `kind 340` an AX200, `radio …105…` a 9560,
  which has two antennas as well), and `802.11ac, 80 MHz, two antennas` in the story of a try says that it works
  as it should.
- The AX210, the AX211 and everything beside processors of the 12th generation and later came the same day
  (`kind 420` is an AX210, `kind 370` or `430` with `radio …10d…` an AX211). They start in another way, need a
  newer file and most a second one with values for their radio: "The newer cards" in
  [`tools/wifi/README.md`](../../tools/wifi/README.md). **No real one has been tried**, but Linux 7.3.11 works
  with the imitated ones without any change, and what it tells them was compared with ours. In a log look for
  `values for its radio: 2 parts for …`. `the file has none for …` means a card that is not in Intel's file.
  `why` in `needs()` of `lib/intel.omg` is what somebody with a later card reads (BE200, `radio … 10e…`).
- Next: how fast the real 9461 is (`omg-wifi` says it, and the line
  `after a minute` in the log), then 802.11ax, which all cards from the AX200 on can do, other chips (RTL8188EU, AR9271, MT7612U), OWE.
- What reads frames of strangers is a program without rights since the same day (`omg-wifi
  --station`, [decision 50](../adr/0050-what-strangers-send-has-no-rights.md)). A new thing that the
  station wants from a radio, or the keeper from the station, needs a message in `lib/apart.omg` and
  a check of its form there. `networks.omg --apart` finds what was forgotten. (A card that finds out
  in which country it is has other channels then. The station did not hear of it at first, and was
  thrown out as soon as it spoke of one that was gone.)
- Heavy traffic in both directions stopped Wi-Fi for good until 29 December 2026, also in 0.2.0 and in what
  is on the first laptop: `omg-tap` waited for the service and the service for `omg-tap`. `flood` in
  `os-net` tries that.
- Intel's cards are told how strongly the maker of the computer lets them send, since the same day
  (`lib/limits.omg`; `omg-power` reads it from the tables). Tried in QEMU with made-up numbers. The
  first laptop has such tables, but its report does not show the numbers in them: its `wifi.log`
  will say whether there are limits.
- Since the same day Intel's cards sleep between beacons while the computer runs on its battery
  (`Radio.save`, `omg-wifi saving`). The orders are those of Linux byte for byte, the imitated card
  really sleeps, and nobody has seen a real one do it. If Wi-Fi is bad only on the battery, this is
  the first thing to switch off. Not there: sleeping longer than from beacon to beacon, and a
  switch in the settings.
- "The password is wrong" is only said when the access point has acknowledged our proof twice and
  did not go on. A first failure does not count, or the computer ends in a weaker network and
  stays there.

## Rules

- Linux 6.8 is the reference for every call, also for error numbers and their order. The
  `.expected` files in `tests/os-net` are what a real Linux printed. A new call gets the same.
- The object of another program (socket, card) is only looked at with interrupts off. Network code
  runs under `net_lock`, which sleeps. Fields of a connection that nobody inherits lie behind
  `SK_SAID_END`; look for a free offset before you add one.
- A clock never goes back, on no core, nor between the page and the call. Whoever changes how a
  clock goes calls `vdso_close()` first. `pit_ticks` can rise by 100 at once: compare with `>=`.
  `net_life()` also counts the time that the computer sleeps, for leases and routers.
- The kernel itself reads packets of strangers. After a change to its network code try a few hundred
  seeds of `tests/os/net.omg` (built by the `os` suite; `net 6000 SEED` takes about a second and
  is the same each time). A new kind of packet or socket gets a place in `some_packet` or `opens`.
- A limit or a counter that all connections share must not show in what one stranger gets: he
  learns from it what others do. Tables that strangers can fill make room for whom we heard last.
- The other side also decides how many packets it sends and what they say. None may cost as much as all that a
  connection has: `test_work` in `tests/os/net.omg` counts how often a segment is looked at.
- What reads messages from strangers has no rights (`names`), or is an ordinary program. The logic
  of names, clock and Wi-Fi touches no clock and no socket, but asks `world`; the tests have a
  made-up one, where an hour takes a second. New ideas go there first.
- Certificates are always checked: there is no `-k`. Passwords are never in arguments or logs.
- What a program does not do, it refuses with a message, as `sshd` does with unknown words.

### Socket timeouts

In [one QEMU run](https://github.com/sentrychris/omglang/actions/runs/52045828669/job/160925058112)
`umsg` measured 49 ms for a 60 ms read. The old kernel reproduces this in
[`tests/os/timing.omg`](../../tests/os/timing.omg) when the wait begins 21 ms
after the last timer interrupt. The next interrupt accounts for seven ticks,
including two from before the call. The fixed kernel still waits at 49 and
59 ms and ends the wait at 60 ms in that test.

K55 keeps the socket options in ticks of 10 ms. For a finite wait, `sock_until`
and `sock_linger` now give `wait_left` a deadline on `clock_ns()`. Only the
remaining time is rounded up to ticks for the scheduler. Each wake checks
the clock again. Keep 0 for a call that cannot wait and 1 for no limit.
The `os` suite tries delayed ticks. `os-net` compares socket calls over IPv4
and IPv6 with the Linux results.

### TCP time stamps in the opening exchange

In [one QEMU run](https://github.com/sentrychris/omglang/actions/runs/52086282472/job/161054374596)
only the first echo check in [`ustamps`](../../tests/os-net/ustamps.omg)
differed from Linux. The log did not include the packets. The test kept
the last stamp from each side, so it compared the reply to the caller's
final ACK. That ACK can already have a later stamp.

In a replay with a SYN stamped 100 and a final ACK stamped 109, the old
check rejected an echo of 100 and accepted 109. Compare the SYN-ACK's
echo with the SYN while both are in hand. Keep the final ACK for the
checks that measure elapsed time. The Linux reference stays the same.

### The browser in the guest

With OpenSSL installed, `tests/run.sh os-net` builds the same browser as
the desktop and runs it with `--dump --ca-file /etc/ca.pem` in QEMU.
Two local servers offer the same HTML. Its script writes the full address
into a paragraph. Only the trusted port should appear there. The other
server must give a certificate error. Both commands exit successfully
because the browser can also print an error page.

The same guest serves files to the host with `http_server`. These are the
two checks for [milestone 5](../../ROADMAP.md#5-on-the-network-reached-in-qemu).
They use neither a public site nor a physical network card.

## Traps

- `tests/run.sh os-system` hears traffic from the host network. Compare every
  firewall rule in order, leaving out the optional `once` or `N times` at the
  end. The separate `os-net` test makes a known call and checks the refusal.
  QEMU's `hostfwd` takes one call at a time; test many from inside.
- If both comparisons of `tests/os-net/usys.omg` differ at "a family
  that does not exist", run the same raw executable outside the container,
  once without arguments and once with `6`. Docker returned `-1` (EPERM)
  here. On the same WSL kernel outside Docker both runs returned `-97`
  (EAFNOSUPPORT) and all 131 and 253 lines matched the guest.
- The clock test starts three servers on separate ports. Check that only the
  one set 90 seconds fast is dropped. On a busy machine the measured gap
  rounded to 90.1 seconds even though the right one was dropped.
- A machine on a busy computer loses ticks and stands still for a second. Wait 10 s for what must
  come, never count for a fixed time, and wait for the guest, not for this computer's clock.
- Writing `RCTL` of QEMU's e1000 makes it deaf for a second. QEMU 8.2 and 10.2 have other
  addresses for `usb-net`. `usb-redir` needs `nodelay=on`.
- What TCP holds back for more data must never hold back something that is sent again.
- `uvdso all`, `uvdso set` and `date -s` set the clock: only in a virtual machine.
- An outline of a window (`--outline`, `said` files) does not show what is drawn. Look at a picture
  once when something on the screen is new.
- The container that this was made in has TCP BBR itself. Compare with Linux in QEMU, not with it.

## Known faults

- `sftp-server` can shorten a file only to zero and sets only the modification
  time. Its `change` proc still needs to use `file_truncate` and `file_set_times`,
  both available in the language.
- With two processors the kernel's one lock limits servers: nginx with new connections does 480
  in a second where Linux does 805. With one processor OMG OS is not slower.

## Not there

DHCPv6, redirects, routing from one card to another (so no VPN server, no router), nftables and
iptables, groups only for certain senders, ECN, `PACKET_TX_RING`, `PACKET_FANOUT`, `SO_TIMESTAMPING`,
`MSG_ZEROCOPY`, eBPF, checksums and segments by the card, 2.5 Gbit/s cards; SOCKS and HTTP/2 in `curl`,
`wget -r`; `ssh-agent`, RSA and ECDSA keys of one's own, `Match`, `ControlMaster`; DNS over TLS, DNSSEC,
announcing services of this computer; NTS; an SMB server; printers with passwords, or whose
certificate they made themselves.

## What I would do next

1. Try a real computer: a wired card first, then a stick with an MT7601U.
2. Measure 802.11ac on the real Intel card, and look whether it does the cipher: the log says so when it
   was given up (`nothing comes back since the card does the cipher`, `it has failed with`). How keys
   go to the card and back is in [`tools/wifi/README.md`](../../tools/wifi/README.md#the-cipher-in-the-card);
   whoever changes `_hand` or `_take_back` in `station.omg` has to think of the numbers first. Then a second chip.
3. The time servers of pool.ntp.org want an application from whoever gives out a system
   (ntppool.org/vendors). `timed` asks `time.cloudflare.com` until somebody has done that.
4. The runtime of OMG could read the clock from the page too (now it makes the call).
