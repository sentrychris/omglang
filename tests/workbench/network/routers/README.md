# Two Linux routers in network namespaces

- `lab.sh` (root) makes pa - r1 - r2 - pb: 10.1.0.0/24, 10.2.0.0/24 (MTU 1400), 10.3.0.0/24. No IPv6 where the kernel has none, as in the cloud container.
- `run.sh` starts OMG OS behind r1 (10.4.0.2, a tap device) with the script `inside.sh`, and shows what it said. Paths in it are those of /tmp/os/ping.
- `cmp1.sh` and `cmp2.sh` run `ping` and `traceroute` with the calls of `cases1.txt` and `cases2.txt` in pa, the usual ones and ours, and compare. The usual ones: `apt-get download iputils-ping traceroute`, then `dpkg -x`.
