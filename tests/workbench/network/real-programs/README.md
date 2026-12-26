# Programs of Linux on OMG OS, unmodified

About 30 network programs of Ubuntu 24.04 on one disk. The same script asks them the same
questions on OMG OS and on Linux 6.8, both in QEMU, and the answers are compared.

The scripts name places in /tmp/os of the container that they were written in. What each
needs is at its top. In short:

1. `prep.sh` makes the directory `t` with the programs (from packages that `apt-get
   download` brought and `dpkg-deb -x` unpacked into `root`). It takes the longest.
2. `make.sh` makes lin.img for Linux, `OUT=name make.sh WORKTREE` name.img for OMG OS.
3. `lin.sh LOG PART`, `IMG=name C=2 T=80 omg.sh LOG PART`: a part is a function of real.sh
   (web, tls, python, shell, small, tools, diag, caps; sniff: tcpdump, nmap and others on
   the machine's own network; wire: the same, arping, dhclient and ethtool on a cable;
   foreign: with tools/foreign.py, who sees what is for other machines).
4. `diff` of the lines that begin with "real". OMG OS's terminal cuts lines at 80 columns.

tk/ compares one of the test programs tests/os-net/u*.omg: `lin.sh NAME TAG` asks Linux,
`ENDS="TAG done" omg.sh NAME TAG 60` OMG OS, `regb.sh NAME...` and `reg.sh NAME...` run
several against their .expected, `one.sh NAME TAG END` on a machine without a card.

tools/: `linux-run.sh` boots Linux 6.8 (Ubuntu's linux-image, busybox as init, the modules
in the directory mod), `typed.sh` types into OMG OS's terminal, `peer.sh` and `peern.sh`
run one hostile network, `some.py` makes a copy of tests/os-net.sh with only some of its
machines (one minute instead of six), `foreign.sh` and `hear.sh` try a card.

vpn/: OpenVPN and WireGuard. `keys.sh` makes keys for these tests only, `there.sh NS` starts
the other side in a network namespace (vl for Linux, vo for OMG OS), `both.sh PART` runs a
part of real.sh on both systems (ovpn, wgo, wgspeed, lease for dhclient), `one.sh l|o PART`
on one alone, `stop.sh` ends the other sides. The images need `ifaces` and later, see the
branch made-nets. `ccmp.sh change` and `change6` (in tk/) compare ip, ifconfig, route, arp
and ip monitor without a network card.

tk/: `both.sh NAME TAG` runs a test program on both at once, `par2.sh NAME...` several
against their .expected (WT=worktree), `par1.sh` those that need a machine without a card
(ucounts, uraw, udiag, utun, uchange, uscope), `wild.sh ROUNDS SEED` and `wild3.sh` (three
programs at once) the wild messages, `still.sh` on a machine that keeps standing still,
`ptcp.py WORKTREE TEST...` peer_tcp with only these tests. tools/alone.sh runs the machine of
os-net without a card, addr2.sh those with peer_addr, peer_fire and peer_hear.

count/: instructions for each packet, with count.c and diff.py of ../../os-kernel/servers:
`co.sh PART` on OMG OS, `cl.sh PART` on Linux (KSYM=1 the first time), `files.py` sums them
up by file of the kernel.
