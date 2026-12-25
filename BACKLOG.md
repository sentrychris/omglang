# Backlog

Work to do, most valuable first within each lane. An item is meant to
fit one thread of work and one or a few pull requests. The order comes
from what blocks other work, then from what hurts users most.
[ROADMAP.md](ROADMAP.md) says where it all leads.

**Lanes.** Items in different lanes can run at the same time. Items in
one lane touch the same files, so they run one after another.

| Lane | Touches | Rule |
| ---- | ------- | ---- |
| L, language | `src/`, `bin/`, `std/`, `vscode/` | One thread at a time: `bin/` is a committed binary and two rebuilds cannot be merged ([ADR 3](docs/adr/0003-one-writer-for-src-and-bin.md)) |
| K, kernel | `tools/os/kernel/` except drivers in files of their own | One thread at a time |
| D, drivers | A new file each in `tools/os/kernel/`, and one call from `main.omg` | Several at once |
| T, tests and tooling | `tests/`, `.github/`, `scripts/`, `benchmarks/` | Several at once |

**Size.** S: hours. M: a day or so of agent time. L: several pull
requests; split it before starting.

**State.** *open*, *taken* (with the pull request once there is one), or
*blocked by* another item. Finished items move to
[CHANGELOG.md](CHANGELOG.md).

## Ready now

These depend on nothing that is unfinished. One from each lane can start
today.

| Item | What | Size | State |
| ---- | ---- | ---- | ----- |
| L1 | Free class instances | M | open |
| L2 | Hash lookup for dicts in C builds | S | open |
| K1 | Memory protection | M | taken by the OS thread |
| K3 | Refuse to save half a file | S | open |
| K4 | AHCI disk driver (lane D) | M | open |
| T1 | Tests for the newest apps in CI | M | taken, #139 |
| T2 | A fuzzing suite for the compiler | S | open |
| T3 | Sanitizer job for the C runtime | S | open |
| T6 | Versioned releases | M | open |

## Language

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| L0 | S | taken, #138 | **Numbers from text agree on every back end.** Fixes the macOS CI job |
| L1 | M | open | **Free class instances.** Every instance of a class with at least one method leaks: 229 bytes each on x86-64, 571 through C. The instance holds its bound methods and they hold the instance, and cycles are never freed. Bind a method when it is looked up instead of when the object is made. Done when 200,000 instances leave memory flat on x86-64 and C, with a test |
| L2 | S | open | **Hash lookup for dicts in C builds.** `omg_dict_find_nh` compares with every key. 400,000 keys take 83 s against 0.17 s on x86-64, and on macOS the toolchain itself runs on this. Done when `dicts` in `benchmarks/run.sh` is within twice x86-64 |
| L3 | M | open | **Stop the leaks in C builds.** Per turn of a loop: 97 bytes for an f-string and a slice, 150 for a dict literal, 96 for a caught error. Done when T3 runs with leak checking on |
| L4 | S | open | **A file that ends inside a list or dict literal** crashes the compiler with an IndexError from `skip_newlines`. Done when it is a SyntaxError and a case in `tests/syntax.sh` |
| L5 | S | open | **Shortest text for a Float everywhere.** The VM and x86-64 print `5e-324` as `4.9406564584124654e-324`; JavaScript prints `5e-324` |
| L8 | M | open | **Better diagnostics.** Column numbers, the source line with a marker, and more than one syntax error per run. The language server's tests compare its messages with the compiler's |
| L10 | M | open | **Named layouts in raw mode.** The kernel and the runtime read fields as `__peek64(p + TASK_STATE)`. Add a record declaration that raw mode turns into the same load, with sizes checked. Needs a decision record. Helps every K item after it |
| L12 | M | open | **Run programs at full speed by default.** `omg foo.omg` interprets, 200 to 700 times slower than built on loops. A build costs 126 ms, most of it compiling the same runtime again. Keep the runtime compiled, then run the built program unless asked not to |
| L9 | L | open | **Optional types.** Annotations that `--check` verifies and the back ends can use. Decision record first: what is checked, what an unannotated value means, how generics look |
| L11 | L | blocked by L1 | **More than one core.** Counts in the runtime are not atomic, so the likely shape is workers with a heap each and messages between them. Decision record first |
| L14 | L | open | **Faster loops on x86-64.** The C route is 2.2 to 2.7 times faster on the Int, Float and byte loops. Keep loop variables in registers |
| L15 | M | open | **Debug information and a profiler.** Line tables that `gdb` and `perf` read, and `omg --profile` |
| L16 | L | open | **Packages.** A manifest (`std/toml` can read one), versions, a lock file, a folder of fetched packages. Decision record first |
| L17 | S | open | **Buffered files** in the x86-64 runtime |
| L18 | M | open | **Shared libraries from a normal Linux build.** `ffi_open` works only with `--target c` there |

## OMG OS

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K0 | S | taken, #137 | **Boot in QEMU on every pull request**, with a verdict from the kernel |
| K1 | M | taken by the OS thread | **Memory protection.** Address 0 not mapped, code not writable, data not executable, guard pages under stacks, and a fault ends the task instead of the machine |
| K2 | L | blocked by K1 | **User mode.** Load the static ELF files that `omg --build` writes, each in its own address space, and answer the Linux system calls they use ([ADR 2](docs/adr/0002-programs-on-omg-os.md)). Save floating-point registers on a switch. Done when `tools/unix/wc.omg`, built on Linux, runs from the OMG OS terminal |
| K3 | S | open | **Refuse to save half a file.** `fs_write` cuts anything over 64 KiB and reports success: a script that saved 69,632 bytes was told it worked and read back 65,536. Done when it fails and says so. K5 removes the limit |
| K5 | L | open | **OMGFS 2.** Folders, files of any size, long names, a free map, permissions, and an order of writes that survives losing power. Behind an interface that other file systems can use. Done when a test that stops QEMU during writes never loses an older file |
| K7 | M | blocked by K1 | **All of the memory.** 512 MiB is the most it uses; memory above 4 GiB is not mapped |
| K8 | L | blocked by K1 | **APIC and more than one core** |
| K11 | L | blocked by K2 | **Applications as programs.** A window server that programs talk to, then move the built-in ones out of the kernel one at a time |
| K14 | M | blocked by K2, K5 | **The toolchain on OMG OS.** Done when `omg --build` run inside the OS builds a program that runs there |

### Drivers

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K4 | M | open | **AHCI.** Without it there is no disk on QEMU's `q35` board or on most SATA machines. Done when the OS boots and keeps a file on `q35` |
| K6 | L | open | **UEFI boot.** `native-x64.omg` already writes PE files. Done when OVMF starts the same image that the BIOS does |
| K9 | L | open | **Network.** First a driver (virtio-net or e1000), ARP, IPv4, UDP, ICMP and DHCP; then TCP; then the socket calls of K2. Done when `tools/site/http_server.omg` serves a page from the OS |
| K10 | L | open | **USB keyboard and mouse** (xHCI) |
| K13 | M | open | **NVMe** |

## Tests and tooling

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| T1 | M | taken, #139 | **Tests for the newest apps in CI** (OMG-Craft, OMG-GPT, Pulse, OMG-DOOM) |
| T2 | S | open | **A fuzzing suite.** Damage real programs and check that the compiler answers with a SyntaxError and never a traceback or a hang. The audit did 47,000 cases in 45 seconds on two cores. A fixed seed in CI, a random one by hand |
| T3 | S | open | **Sanitizers.** The corpus through C under AddressSanitizer and UndefinedBehaviorSanitizer. Clean today apart from leaks, so start with those off (L3) |
| T4 | S | open | **`check-bin.sh` covers `std/`.** `bin/std` is a copy that nothing compares, so it can go stale unnoticed |
| T5 | M | open | **Watch the speed.** Run `benchmarks/run.sh` in CI on the pull request and on main in the same job, and report what moved by more than a tenth |
| T6 | M | open | **Versioned releases.** There are no tags. A workflow that builds `omg`, `omg.exe`, the extension and the OS image from a tag, with checksums and the matching part of the changelog |
| T7 | S | open | **A quicker test run.** `conformance` takes 222 s of a 640 s run, one program at a time |
| T8 | M | open | **Check the cryptography** in `tools/browser` against the Wycheproof vectors, and write down which parts take time that depends on secrets |
| T9 | S | open | **Say which hardware works.** A page of machines, filled in only by people who tried them. Needs someone with a machine |
