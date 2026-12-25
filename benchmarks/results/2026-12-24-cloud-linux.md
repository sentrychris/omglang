# Benchmarks

- Date: 2026-12-24
- Commit: ab3afbc
- Machine: Linux x86_64, Intel(R) Xeon(R) Processor @ 2.10GHz, 4 cores
- omg: omg-native-build: v0.2.0
- cc: cc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0
- node: v22.24.0

## The language, on every back end

Milliseconds. The last two columns do 1/20 of the work of the first two.

| Benchmark | x86-64 | C | VM, 1/20 | JavaScript, 1/20 |
| --------- | -----: | -: | -------: | ---------------: |
| calls | 54 | 60 | 1991 | 204 |
| int_loop | 177 | 78 | 4136 | 451 |
| float_loop | 308 | 116 | 2727 | 2861 |
| lists | 68 | 32 | 730 | 115 |
| bytes | 51 | 19 | 1714 | 228 |
| dicts | 68 | 3382 | 33 | 19 |
| strings | 208 | 254 | 384 | 63 |
| trees | 81 | 101 | 22 | 11 |

Checksums agree on every back end that ran.

## The toolchain

| What | Result |
| ---- | -----: |
| Compile `src/omg.omg` (26177 lines with its modules) to bytecode | 306 ms |
| Build `src/omg.omg` into an executable | 1207 ms |
| Build hello world into an executable | 126 ms |
| Size of `omg` | 5800760 bytes |
| Size of hello world | 26936 bytes |
| Start and run hello world, built | 2 ms |
| Start and run hello world on the VM | 2 ms |

## OMG OS

| What | Result |
| ---- | -----: |
| Build the disk image (native builder) | 257 ms |
| Size of the kernel image | 209840 bytes |
| Power on to desktop (QEMU, no KVM, self-test included) | 624 ms |

