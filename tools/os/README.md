# OMG-OS 2.0

A **64-bit bare-metal x86-64 operating system** written **100% in OMG** — with **zero C compiler, zero NASM/GAS assembler, zero linker, and zero external bootloader**.

Running a single OMG script (`tools/os/build_os.omg`) uses OMG's own native x86-64 compiler backend to emit a flat 64-bit kernel binary from the kernel modules in `tools/os/kernel/`, assembles a 2-stage BIOS bootloader (16-bit Real Mode → VESA VBE 32-bit Linear Framebuffer → Unreal Mode loader → 32-bit Protected Mode → 4 GiB identity paging → 64-bit Long Mode) from raw opcodes, compiles a UEFI loader, also in OMG, formats a persistent 14 MiB **OMGFS 3** disk partition pre-loaded with 14 files, and writes both a 20 MiB raw disk image (`omgos.img`) and a Microsoft Fixed VHD (`omgos.vhd`) ready to boot in **VirtualBox**, **QEMU**, or real x86-64 hardware.

OMG-OS runs **ordinary compiled OMG programs**: the ELF files that `omg --build` writes for Linux, each in ring 3 with an address space of its own (see [Programs](#programs)). One of them can be `omg` itself, which then compiles OMG programs on OMG-OS. Its [filesystem](#filesystem) has directories and files of any size, and losing power at any moment leaves it whole. Inside the booted desktop, OMG-OS 2.0 runs a preemptive hardware-timer multitasking kernel, real CPUID & PIT/RDTSC MHz calibration, PCI Configuration Space bus enumeration, 4-voice polyphonic sound on HD Audio or a Sound Blaster 16 (or, one note at a time, on the PC speaker), PS/2 and USB keyboards and mice, files kept on an IDE, SATA (AHCI), NVMe or USB disk, the **OMG-VM 2.0** in-kernel scripting engine (36 builtins including dynamic integer arrays and a live graphical canvas), and **10 interactive graphical desktop applications** composited at crisp `1024×768×32bpp` color.

---

## Quick Start

### 1. Build the Bootable Disk Images

From the repository root:

```sh
# Linux / macOS
bin/omg tools/os/build_os.omg omgos

# Windows
bin\omg.exe tools\os\build_os.omg omgos
```

This produces `omgos.img` (`20,971,520` bytes, raw disk image) and `omgos.vhd` (`20,972,032` bytes, Fixed VHD with valid `conectix` footer and checksum).

> **Tip (sub-second rebuilds):** Compile the builder once to a native binary beside `tools/os/kernel/` for sub-second kernel iteration:
>
> ```sh
> bin/omg --build tools/os/build_os.omg tools/os/build_os
> ./tools/os/build_os omgos
> ```

You can also package any standalone custom raw-mode OMG kernel with `--kernel`:

```sh
bin/omg tools/os/build_os.omg --kernel path/to/my_kernel.omg [--entry kmain] [--isr isr_dispatch] custom
```

`--map` also writes `<prefix>.map`, the address of every kernel proc, for reading fault reports. `--add <file>[=path]` puts another file, or a directory with all that is in it, on the disk; it may be repeated. [`tools/os/image.omg`](image.omg) does the same with an image that exists already (see [Filesystem](#filesystem)).

`--size <MiB>` makes the disk larger than 20 MiB. `--asks <file>[=path]`, which may be repeated, puts a file into `/usr/lib/boot/unlock.img`, the small filesystem that asks for the password of an [encrypted disk](crypt/README.md); `build_system.omg` does that by itself.

#### All of the system

That disk has the kernel and its own desktop. One with everything, the window server, the shell of the desktop, the applications, the command shell and the tools, comes from a second program:

```sh
bin/omg tools/os/build_system.omg omgos       # about 6 seconds
./tools/os/run-qemu.sh omgos.img -m 256M
```

It compiles the programs listed in [`tools/os/system.toml`](system.toml) and puts them on a disk of 512 MiB, of which about 240 are used (`--size` changes that) together with the fonts, the services and the OMG toolchain. The kernel then starts `/bin/init`, which starts the desktop (see [`tools/init`](../init/) and [`tools/desktop`](../desktop/)). To put a program of yours on the disk, add a line to that file, or `--add FILE=bin/NAME`.

Both programs run on OMG OS too: `omg tools/os/build_os.omg` there makes a disk that starts, and `tests/run.sh os-self` checks that. In QEMU without KVM the plain disk takes 40 seconds and one with all of the system about eight minutes.

### 2. Boot in Oracle VirtualBox (Windows)

Launch an interactive graphical VM (`128 MiB` RAM, VBoxVGA, PS/2 keyboard/mouse, PIIX4 IDE, and **Sound Blaster 16** hardware audio via `--audio-controller sb16`):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/os/run-vbox.ps1 -VhdPath omgos.vhd
```

Run an automated headless boot verification capturing COM1 serial telemetry and a framebuffer PNG screenshot (uses `--audio-driver null` with `--audio-controller sb16` so SB16 ISA DMA IRQs remain live in headless mode, and automatically powers off and unregisters the temporary VM without touching `omgos.vhd`):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/os/run-vbox.ps1 `
    -VhdPath omgos.vhd -Headless -SerialLog boot.log -Screenshot screen.png -WaitSec 8
```

### 3. Boot in QEMU (Linux / macOS / Windows)

```sh
./tools/os/run-qemu.sh omgos.img
```

Add `-M q35` for a machine with a SATA disk instead of an IDE one. For an NVMe disk, call QEMU directly with `-drive if=none,id=os,format=raw,file=omgos.img -device nvme,serial=1,drive=os`, and for the disks that most virtual machines on Linux servers have, `-device virtio-blk-pci,drive=os` or `-device virtio-scsi-pci -device scsi-hd,drive=os`. `run-qemu.sh` adds an HD Audio card (`-device intel-hda -device hda-output`) and forwards any extra arguments directly to `qemu-system-x86_64` (for example `./tools/os/run-qemu.sh omgos.img -enable-kvm` on Linux). Or invoke QEMU directly:

```sh
qemu-system-x86_64 -m 128M -drive format=raw,file=omgos.img -serial stdio -vga std \
    -device intel-hda -device hda-output
```

The same image also starts from UEFI. QEMU's UEFI firmware is the package `ovmf` (`edk2-ovmf` on Fedora and Arch), and where it puts its files differs:

```sh
./tools/os/run-qemu.sh omgos.img -bios /usr/share/ovmf/OVMF.fd
```

#### Network cards

The kernel drives these cards. Each is tested in QEMU on every pull request; none has been tried on a real machine or with another hypervisor yet.

| Card | PCI id | Where it is found | QEMU option |
| ---- | ------ | ----------------- | ----------- |
| 82540EM | `8086:100E` | QEMU's default card, VirtualBox | `-nic user,model=e1000` |
| 82545EM | `8086:100F` | VMware, VirtualBox | `-nic user,model=e1000-82545em` |
| 82544GC | `8086:100C` | | `-nic user,model=e1000-82544gc` |
| 82574L | `8086:10D3` | Real boards, QEMU's default on `-M q35` | `-nic user,model=e1000e` |
| 82576 | `8086:10C9` | Servers, cards with several sockets | `-nic user,model=igb` |
| RTL8139C+ | `10EC:8139`, revision 20 and up | Older computers | `-nic user,model=rtl8139` |
| Virtio | `1AF4:1000`, `1AF4:1041` | Virtual machines: KVM with libvirt or Proxmox, clouds, a choice in VirtualBox | `-nic user,model=virtio` |

**Nobody has tried these yet, not even in QEMU, because it does not have them.** They are close relatives of the cards above, and the drivers were written for them too, by what their makers' documents and other systems' drivers say. Please tell us if you have one, whether it works or not: the lines with `Network` on COM1, or what `net` and `lspci` say.

| Cards | Where they are found |
| ----- | -------------------- |
| Realtek RTL8168, RTL8111, RTL8169, RTL8101 to RTL8106 | Most cheap boards and laptops |
| Intel I217, I218, I219 | Desktops and laptops with Intel's chipsets since 2013 |
| Intel 82566, 82567, 82577, 82578, 82579 | The same, 2006 to 2012 |
| Intel I210, I211, I350, I354, 82575, 82580 | Servers and better boards |
| Intel 82571, 82572, 82573, 82583 | Older cards and boards |

There is no driver for the cards with 2.5 Gbit/s (Realtek RTL8125, Intel I225 and I226) or for wireless ones.

#### Network adapters on USB, and phones

An adapter can be plugged in and pulled out while the system runs, and so can a phone that shares its connection (on Android the setting is called USB tethering). It has to be on an xHCI controller, directly or behind a hub, and to follow one of the standards for this:

| Standard | Who follows it |
| -------- | -------------- |
| CDC ECM | Adapters; some have it as a second configuration next to one for the driver of their maker, and then it is chosen |
| CDC NCM | Adapters for USB 3, newer Android phones |
| RNDIS | Most Android phones |

`lsusb` shows whether it is taken for a `network adapter`. If it is `not used`, it knows only its maker's own way, and there is no driver for that. An iPhone does not work, because Apple has a way of its own too.

**Nobody has tried a real adapter or phone.** The tests use QEMU's adapter (`-device qemu-xhci -netdev user,id=n0 -device usb-net,netdev=n0`), which speaks ECM and RNDIS, and a program that imitates others: NCM with USB 3, one with two configurations, a phone, and one that sends nonsense. Please tell us how it goes with yours.

#### Several cards

If there are several cards, one is used at a time: the first that has a cable in it. When that is pulled out, the others are tried after five seconds, and at once when it was an adapter on USB and is gone. An adapter that is plugged in while another card has a cable waits for its turn. `net` says which one is in use.

Cards on PCI Express interrupt by message (MSI), because what UEFI says about interrupt lines is often nothing at all. If a card's interrupts do not arrive, the kernel notices, says so on COM1, and looks at the card a hundred times a second.

### 4. Boot on Real x86-64 Hardware

`omgos.img` is a raw disk image with an MBR partition table that starts both ways: from a legacy BIOS (or a UEFI firmware's CSM), with VESA VBE 32bpp graphics, and from UEFI, through `\EFI\BOOT\BOOTX64.EFI` on its second partition. Secure Boot has to be off, because that file is not signed. A PC whose chipset has the old 8254 timer switched off, which is common with UEFI, gets its clock from the processor's own timer. UEFI has been tried in QEMU only, not on a real machine. Keyboards and mice can be on PS/2 or on USB, behind hubs too, if the PC has an xHCI (USB 3) controller, as nearly all have since about 2012; on older ones the BIOS may make a USB keyboard look like a PS/2 one. `lsusb` in the terminal lists what is plugged in. The USB driver has run in QEMU only, not on a real machine; slow devices behind a USB 2.0 hub in particular are untested, because QEMU has no such hub. On an x86-64 machine, write `omgos.img` directly to a spare disk or USB flash drive (e.g., `dd if=omgos.img of=/dev/sdX bs=1M status=progress` on Linux — **double-check `/dev/sdX` carefully**, as writing to the wrong device destroys data!). If SB16 ISA hardware is not present, audio falls back seamlessly to the PC speaker.

Files are kept on the disk that holds the image, if that is an IDE disk, a SATA disk whose controller is in AHCI or IDE mode, an NVMe disk with 512-byte sectors, which nearly all have as delivered, a USB stick or USB disk with 512-byte sectors on an xHCI controller, or a disk of a virtual machine, virtio or virtio SCSI, with 512-byte sectors. There is no driver for RAID mode yet: the system starts from it but shows no files and saves none. `lsdisk` in the terminal says what was found.

A stick can be pulled out while the system runs. Then saving says that it failed, and once the stick is plugged in again, into any port, its files can be used as before. Wait until saving has finished before you pull it out. The same goes for the card in a card reader; what was going to the old card is never written to the new one. Of a reader with several slots only the first is used. Another stick with OMGFS on it takes the place of one that is gone, but a disk that was there all the time does not. When the system starts, it looks for its files on USB only if no other disk holds the same kernel, because sticks take a second or so to turn up.

Other disks are only read, to see whether they hold OMGFS and how they are divided, until somebody [mounts](#disks-from-other-systems) them or [installs](#5-install-it-on-a-disk) on them. The partitions of USB sticks are mounted by themselves. `reboot` and `shutdown` let the disks finish first. The SATA, NVMe, USB and virtio drivers have so far run in QEMU only.

### 5. Install It on a Disk

`Install OMG OS` in the list of programs, or `admin omg-install` in the terminal, puts the system on another disk of the computer, which then starts by itself, from a BIOS and from UEFI. It shows all disks and what is on them, and **everything on the chosen one is lost**. On Linux the same program makes an image file of any size. [`install/README.md`](install/README.md) says how it works and what keeps the other disks safe. Installing has been tested in QEMU only.

An installed disk has room for two systems. `admin omg-update FILE` puts a new one beside the one that is running, which starts once and has to prove itself; if it does not, the old one comes back by itself. A disk that does not start any more is repaired from a stick. See [`update/README.md`](update/README.md).

The files on an installed disk can be encrypted: the installer asks, and then the computer asks for a password whenever it starts. [`crypt/README.md`](crypt/README.md) says how to change it, and [decision 15](../../docs/adr/0015-encrypted-disks.md) what it protects from and what not. Nobody outside the project has reviewed that code.

---

## Architecture

### Source Layout

OMG-OS 2.0 compiles these bare-metal kernel modules into a single flat 64-bit binary loaded at `0x0010_0000`:

| File | Role |
| ---- | ---- |
| [`tools/os/build_os.omg`](build_os.omg) | Zero-dependency OS image builder: inline 16/32/64-bit x86 machine-code assembler (Stage 1 MBR + Stage 2 VBE/Unreal/PM32/LM64 bootloader), bare-metal kernel build driver (`native-x64.omg` `generate_bare`), the starter files (one of them a compiled program), and Fixed VHD writer |
| [`tools/os/omgfs.omg`](omgfs.omg) | OMGFS 3 from the outside: makes, reads, changes and checks the filesystem in a disk image |
| [`tools/os/image.omg`](image.omg) | The command for that: `ls`, `get`, `put`, `rm`, `check`, `mend` and `older` |
| [`tools/os/install/`](install/) | The installer `omg-install`, for a disk of the computer or an image file: see its [README](install/README.md) |
| [`tools/os/update/`](update/) | `omg-update`, update files and the keys that sign them, and the record of which system starts: see its [README](update/README.md) |
| [`tools/os/crypt/`](crypt/), [`tools/os/unlock/`](unlock/) | Encrypted disks: LUKS2, the passwords and `omg-disk`, and the program that asks for the password when the computer starts: see their [README](crypt/README.md) |
| [`tools/os/build_update.omg`](build_update.omg) | Makes keys, and update files from the image of a system |
| [`tools/os/kernel/trial.omg`](kernel/trial.omg) | A new system that has to prove itself, and `/dev/watchdog` |
| [`tools/os/kernel/hal.omg`](kernel/hal.omg) | Hardware Abstraction Layer: `BootInfo` & E820 parsing, COM1 serial (`0x3F8`) logging, 8259A dual PIC remapping, 256-entry 64-bit IDT, turning interrupts off and on together with the kernel lock, 100 Hz PIT timer, CMOS RTC, non-blocking PC speaker (`beep_start`), formatting utilities, and reboot/shutdown |
| [`tools/os/kernel/klog.omg`](kernel/klog.omg) | The kernel's log: what goes to COM1, kept in memory for `/dev/kmsg` |
| [`tools/os/kernel/timing.omg`](kernel/timing.omg) | Microsecond waits and time limits from the time stamp counter, usable before interrupts are on |
| [`tools/os/kernel/walltime.omg`](kernel/walltime.omg) | The steady clock and the time of day, how one is steered and the other set, and the clock chip |
| [`tools/os/kernel/adjtime.omg`](kernel/adjtime.omg) | `clock_settime`, `settimeofday`, `adjtimex` and `clock_adjtime`: how fast the clock goes, leap seconds |
| [`tools/os/kernel/cpu.omg`](kernel/cpu.omg) | CPU control: privileged instructions raw mode has no intrinsic for (`rdmsr`, `wrmsr`, `cr0`, `cr4`, `ltr`, `fxsave`, `xsave`, `xsetbv`, `rdrand` and the like), assembled into one page at boot; the x87, SSE, AVX and AVX-512 registers of programs; the kernel's GDT and TSS; the `SYSCALL` entry point |
| [`tools/os/kernel/pmm.omg`](kernel/pmm.omg) | Physical memory: a bitmap of 4 KiB pages made from the firmware's E820 map, up to 512 GiB. Programs and the kernel get memory above 4 GiB first, devices always below |
| [`tools/os/kernel/heap.omg`](kernel/heap.omg) | The kernel's own memory in any size (`kmalloc`, `kcalloc`, `kfree`), aligned to 16 bytes. It takes the same time however much is given out, grows by whole pages when it is full, and gives them back |
| [`tools/os/kernel/mem_sched.omg`](kernel/mem_sched.omg) | Up to 1024 tasks, with 16 KiB of stack each, and one idle task for each core: starting and ending them, changing from one to another (on IRQ 0 and `__yield`), `sched_wait` and `sched_wake` to sleep until something happens |
| [`tools/os/kernel/turns.omg`](kernel/turns.omg) | Who runs next: each task has a clock of its own that runs while it does, faster the nicer it is, and the one furthest behind is next. Also who wakes up when |
| [`tools/os/kernel/vmm.omg`](kernel/vmm.omg) | Virtual memory: the kernel's page tables (nothing is both writable and executable, page 0 is absent), mapping and unmapping 4 KiB pages, kernel stacks with guard pages |
| [`tools/os/kernel/lapic.omg`](kernel/lapic.omg) | The 100 Hz clock from the processor's own timer (local APIC), for PCs whose 8254 timer is switched off |
| [`tools/os/kernel/fault.omg`](kernel/fault.omg) | CPU exceptions: ends the task that faulted, or stops the machine with a panic report on COM1 and on the screen |
| [`tools/os/kernel/drivers.omg`](kernel/drivers.omg) | PS/2 Keyboard (IRQ 1, Scancode Set 1 + `E0` extended keys + Shift/Ctrl/Alt/CapsLock), PS/2 Mouse (IRQ 12, 3-byte & 4-byte Microsoft IntelliMouse scroll-wheel packet decoder), ATA PIO Primary Master (LBA28 R/W, as many sectors at a time as the disk offers, cache flush) |
| [`tools/os/kernel/hw_ext.omg`](kernel/hw_ext.omg) | Extended bare-metal hardware drivers: real **CPUID** vendor/brand/feature detection & PIT/RDTSC calibrated MHz, **PCI Configuration Space** bus enumerator (`0xCF8`/`0xCFC`, all 256 buses, up to 128 devices), **Sound Blaster 16** ISA DMA Channel 1 driver (base `0x220`, IRQ 5, 11,025 Hz 8-bit auto-init PCM), and 4-voice polyphonic synthesizer (`Sine`/`Square`/`Saw`/`Tri`) for either sound card, with live 128-sample oscilloscope and PC speaker fallback |
| [`tools/os/kernel/pci.omg`](kernel/pci.omg) | What PCI drivers share: finding a device by id or class, BAR addresses (also above 4 GiB), switching a device on, DMA memory, and interrupt lines with several handlers |
| [`tools/os/kernel/acpi.omg`](kernel/acpi.omg) | The firmware's ACPI tables: finds and checks them, lists processors and interrupt controllers, switches the machine off, restarts it, and takes the power button |
| [`tools/os/kernel/cores.omg`](kernel/cores.omg) | More than one processor core: starts the others, waits for the kernel lock, and passes work and the clock from one core to another ([Processor Cores](#processor-cores)) |
| [`tools/os/kernel/random.omg`](kernel/random.omg) | Random numbers nobody can predict, for what a network must not be able to guess: `RDRAND` where the CPU has it and the timing of interrupts, stretched with ChaCha20 (no outside review) |
| [`tools/os/kernel/msi.omg`](kernel/msi.omg) | Interrupts that PCI devices send as messages (MSI, MSI-X), and waiting for them: a task that waits for a disk sleeps, and the driver goes on by looking when they get lost |
| [`tools/os/kernel/ahci.omg`](kernel/ahci.omg) | SATA disks behind AHCI controllers: every port of every controller, DMA with 28-bit and 48-bit sector numbers, retries, and recovery when a disk stops answering |
| [`tools/os/kernel/hda.omg`](kernel/hda.omg) | HD Audio, the sound of PCs made after 2004: 48,000 Hz 16-bit stereo to every analog output of the first codec that has one, for the kernel's own notes and for a program. Fed from the timer tick, so it needs no interrupt. Tested in QEMU, and its way through a codec against the published descriptions of about 1,000 real ones, but never on real hardware. Left out: HDMI and digital outputs, recording, more than two channels, muting the loudspeakers when headphones are plugged in, and what only one maker's laptops need |
| [`tools/os/kernel/sound.omg`](kernel/sound.omg) | The sound card as a file for programs, `/dev/dsp`: who has it, other rates and formats, and the requests of `ioctl` |
| [`tools/os/kernel/nvme.omg`](kernel/nvme.omg) | NVMe disks: every namespace of every controller that has 512-byte sectors, one pair of queues, retries, a restart when a controller stops answering, and the notice it wants before the power goes |
| [`tools/os/kernel/virtio.omg`](kernel/virtio.omg) | What all virtio devices have in common: their registers in both dialects (1.x and legacy), features, queues |
| [`tools/os/kernel/virtio_blk.omg`](kernel/virtio_blk.omg) | Virtio disks with 512-byte sectors: one command at a time, retries, a restart when a disk stops answering |
| [`tools/os/kernel/virtio_scsi.omg`](kernel/virtio_scsi.omg) | What is different for the disks at a virtio SCSI controller, as Proxmox uses it: how a command and its answer look, and finding the disks |
| [`tools/os/kernel/virtio_rng.omg`](kernel/virtio_rng.omg) | Random numbers from the host of a virtual machine, taken in once at the start |
| [`tools/os/kernel/xhci.omg`](kernel/xhci.omg) | USB controllers (xHCI): starting them, taking them over from the firmware, their rings and ports |
| [`tools/os/kernel/usb.omg`](kernel/usb.omg) | USB devices: the task `sys/usbd` finds them, also behind hubs, gives them an address, asks what they are, and notices when they are unplugged |
| [`tools/os/kernel/usb_hid.omg`](kernel/usb_hid.omg) | USB keyboards (boot protocol, key repeat, Caps Lock light) and mice and tablets (from their report descriptors) |
| [`tools/os/kernel/usb_disk.omg`](kernel/usb_disk.omg) | USB sticks and disks (bulk-only transport, SCSI commands): retries, starting over when the two sides disagree, and being pulled out |
| [`tools/os/kernel/usb_net.omg`](kernel/usb_net.omg) | Network adapters on USB and phones that share their connection: which standard one follows (ECM, NCM or RNDIS), its transfers, news about its cable, and putting right what went wrong |
| [`tools/os/kernel/usb_rndis.omg`](kernel/usb_rndis.omg) | The messages of RNDIS, which phones want to be set up with |
| [`tools/os/kernel/disk.omg`](kernel/disk.omg) | The list of disks, whichever driver runs them, finding the one that has the files, and `disk_read` / `disk_write` for the file system |
| [`tools/os/kernel/checksum.omg`](kernel/checksum.omg) | CRC-32C, with the processor's instruction for it where there is one, and the hash of names |
| [`tools/os/kernel/fstree.omg`](kernel/fstree.omg) | The tree of **OMGFS 3**, in which everything about files is: finding, changing and removing items, blocks that are never written over, and the commit that makes all of it permanent |
| [`tools/os/kernel/fsfree.omg`](kernel/fsfree.omg) | Which blocks of a volume are free, a bit for each, in groups that are read when they are needed |
| [`tools/os/kernel/fsents.omg`](kernel/fsents.omg) | What is known about files and directories, their names, and removing them in steps |
| [`tools/os/kernel/fsdisk.omg`](kernel/fsdisk.omg) | OMGFS volumes as a whole: mounting, room, commits, and what happens when the disk refuses one |
| [`tools/os/kernel/files.omg`](kernel/files.omg) | Open files with their pages in memory: reading ahead, writing to new blocks, and giving memory back |
| [`tools/os/kernel/fs.omg`](kernel/fs.omg) | Files and directories for programs and the rest of the kernel, on whatever volume they are: paths, links, names, removing and renaming |
| [`tools/os/kernel/fs_test.omg`](kernel/fs_test.omg) | The self-test of the filesystem |
| [`tools/os/kernel/fat.omg`](kernel/fat.omg) | FAT32, FAT16 and FAT12, for disks that other systems use too: the order in which changes are written, long names, and directories, which are read when somebody looks into them |
| [`tools/os/kernel/mount.omg`](kernel/mount.omg) | Partition tables (MBR with logical partitions, GPT), which volume is at which directory, and the task `sys/diskd`, which finishes the changes on FAT disks a second or so after the last one |
| [`tools/os/kernel/crypt.omg`](kernel/crypt.omg) | Encrypted partitions as disks, `/dev/crypt`, and the system that waits for its password |
| [`tools/os/kernel/aes.omg`](kernel/aes.omg) | AES-256-XTS, with the processor's instructions or without them |
| [`tools/os/kernel/blockdev.omg`](kernel/blockdev.omg) | Disks and partitions as files (`/dev/sda`, `/dev/nvme0n1p2`), and what `/proc/partitions` and `/sys/block` say about them |
| [`tools/os/kernel/e1000.omg`](kernel/e1000.omg) | Intel gigabit Ethernet driver: 82540EM, 82545EM, 82544GC, 82574L and the ones in Intel's chipsets, interrupt driven, 128 receive and 256 send buffers |
| [`tools/os/kernel/igb.omg`](kernel/igb.omg) | The same for Intel's cards with several queues: 82576, I210, I350 and others |
| [`tools/os/kernel/realtek.omg`](kernel/realtek.omg) | Realtek's: RTL8139C+, RTL8169, RTL8168 and others |
| [`tools/os/kernel/virtio_net.omg`](kernel/virtio_net.omg) | Virtio network card, interrupt driven, 128 receive and 128 send buffers |
| [`tools/os/kernel/card.omg`](kernel/card.omg) | The network card in use, whichever driver it has |
| [`tools/os/kernel/net.omg`](kernel/net.omg) | The network interface: the `sys/netd` task that takes frames from the card, counters, the lock of the network code |
| [`tools/os/kernel/ip.omg`](kernel/ip.omg) | ARP with a cache, IPv4, UDP sockets, and packets to the machine itself. No multicast |
| [`tools/os/kernel/icmp.omg`](kernel/icmp.omg) | ICMP: answers pings, reports closed ports, tells the socket whose packet did not arrive, and the sockets of `ping` and `traceroute` |
| [`tools/os/kernel/ip6.omg`](kernel/ip6.omg) | IPv6 and ICMPv6 |
| [`tools/os/kernel/frag.omg`](kernel/frag.omg) | Packets that arrive in pieces, IPv4 and IPv6 |
| [`tools/os/kernel/nd.omg`](kernel/nd.omg) | How the machine finds its way in an IPv6 network by itself: its own addresses, routers, neighbours, and the groups it is in |
| [`tools/os/kernel/tcp.omg`](kernel/tcp.omg) | TCP: calls in both directions, window scaling, retransmission after a timeout, and the defences against forged packets of RFC 5961 |
| [`tools/os/kernel/tcp_loss.omg`](kernel/tcp_loss.omg) | What TCP has lost and how fast it may send: selective acknowledgements, loss detection by time (RACK), a probe for the last segments of a row, and the rate after a loss. NewReno for an other side without selective acknowledgements |
| [`tools/os/kernel/dns.omg`](kernel/dns.omg) | The address behind a name: asks the DNS servers that DHCP, an IPv6 router or `/etc/network` named, over UDP and, for long answers, TCP, and remembers 16 names |
| [`tools/os/kernel/net_test.omg`](kernel/net_test.omg) | The network's part of the boot self-test, and the services that `tests/os-net` talks to with `net=echo` |
| [`tools/os/kernel/dhcp.omg`](kernel/dhcp.omg) | DHCP client: asks for an address when the link comes up, renews the lease, and gives the address up when it ends |
| [`tools/os/kernel/netcfg.omg`](kernel/netcfg.omg) | Where the address comes from: the `sys/address` task does what `/etc/network` says, or asks by DHCP, and checks that nobody else has the address |
| [`tools/os/kernel/firewall.omg`](kernel/firewall.omg) | Who may call this machine and whom it may call: the rules in `/etc/firewall`, and answers to datagrams, which need no rule |
| [`tools/os/kernel/omg_vm.omg`](kernel/omg_vm.omg) | Self-contained in-kernel **OMG-VM 2.0** interpreter (lexer, brace/proc pre-scanner, precedence-climbing evaluator over fixed pre-allocated arenas: 256 KiB string pool, 64 dynamic `i64` arrays / 32,768 slots, `384×260×32bpp` shared graphics canvas, 36 OS/math/audio/gfx builtins, and runaway step guards) |
| [`tools/os/kernel/vt.omg`](kernel/vt.omg) | The screen of OMG Terminal: lines of characters with colours, scrollback, a second screen for full-screen programs, and xterm's escape sequences |
| [`tools/os/kernel/apps_ext.omg`](kernel/apps_ext.omg) | Shared clipped 2D/3D rasterization primitives (Bresenham line, midpoint circle, scanline-filled triangle) plus 4 extended apps: **OMG Synth**, **OMG Calc**, **OMG 3D**, and the **OMG App** live graphical canvas host |
| [`tools/os/kernel/gui.omg`](kernel/gui.omg) | Hardware-accelerated (`__memset32`/`__memcpy64`) scissor-clipped dirty-rectangle desktop compositor (`1024×768×32bpp`, adaptive to `800×600`/`640×480`), `14×18` direct-VRAM cursor fast path, 4 switchable wallpaper themes, resizable/maximizable window manager, taskbar, Start Menu, right-click desktop menu, shared clipboard, and the 6 core apps (`Terminal`, `OMG Edit`, `Files`, `SysMon`, `Paint`, `Snake`) |
| [`tools/os/kernel/uvm.omg`](kernel/uvm.omg) | Address spaces of programs: which ranges a program may use, memory given to it on first use, pages that two programs share after a `fork` until one writes to them, and copying to and from it with every address checked |
| [`tools/os/kernel/maps.omg`](kernel/maps.omg) | Files in the memory of programs, and memory that programs share: reading a page when it is touched, telling the file which pages have changed, taking pages back when memory is short or the file ends earlier, and the system calls for memory |
| [`tools/os/kernel/proc.omg`](kernel/proc.omg) | Programs: the ELF loader, starting (`fork` and `execve` too), ending and killing them, their descriptors, and the console between them and OMG Terminal |
| [`tools/os/kernel/threads.omg`](kernel/threads.omg) | Threads: what they share and what each has for itself, starting one, ending one or all, and `execve` in the middle of it |
| [`tools/os/kernel/futex.omg`](kernel/futex.omg) | What the locks of threads wait on: `futex`, and locks whose thread has ended |
| [`tools/os/kernel/timers.omg`](kernel/timers.omg) | Timers that a program can wait for like for a file (`timerfd`), and those that send it a signal (`timer_create`) |
| [`tools/os/kernel/limits.omg`](kernel/limits.omg) | What a program may use at most (`setrlimit`), and the table of its open files |
| [`tools/os/kernel/cputime.omg`](kernel/cputime.omg) | How long programs have used the processor, to the cycle: `getrusage`, `times`, the clocks for it, and the timers of `setitimer` that go by it |
| [`tools/os/kernel/users.omg`](kernel/users.omg) | Users and groups: who a program runs as, what the permissions of a file allow it, and the system calls about both |
| [`tools/os/kernel/signal.omg`](kernel/signal.omg) | Signals: sending them, holding them back, and what each does |
| [`tools/os/kernel/handlers.omg`](kernel/handlers.omg) | Handlers for signals: the way into one and back, a stack of its own for it, faults that become signals, and alarms |
| [`tools/os/kernel/locks.omg`](kernel/locks.omg) | Locks on files that programs agree on: on whole ones (`flock`) and on parts of them (`fcntl`) |
| [`tools/os/kernel/jobs.omg`](kernel/jobs.omg) | Programs that are stopped and go on, waiting for them, process groups, sessions, and who may use a terminal |
| [`tools/os/kernel/pipe.omg`](kernel/pipe.omg) | Pipes |
| [`tools/os/kernel/pty.omg`](kernel/pty.omg) | Pseudo-terminals: echo, line editing, Ctrl+C, Ctrl+Z and Ctrl+D between a terminal emulator and the programs in it |
| [`tools/os/kernel/dev.omg`](kernel/dev.omg) | The names in `/dev`, and the simple devices |
| [`tools/os/kernel/screen.omg`](kernel/screen.omg) | The screen as a file, and who has it: the desktop or a program |
| [`tools/os/kernel/memfs.omg`](kernel/memfs.omg) | `/dev/shm`: files that are only in memory |
| [`tools/os/kernel/events.omg`](kernel/events.omg) | The keyboard and the mouse as files |
| [`tools/os/kernel/text.omg`](kernel/text.omg) | Files that the kernel writes when they are read, such as the size of the screen |
| [`tools/os/kernel/procfs.omg`](kernel/procfs.omg) | The files in `/proc`, and the counting of processor time and load for them |
| [`tools/os/kernel/nettab.omg`](kernel/nettab.omg) | Those of them that tell about the network: open sockets, routes, neighbours, addresses |
| [`tools/os/kernel/listing.omg`](kernel/listing.omg) | The directories of all these files |
| [`tools/os/kernel/local.omg`](kernel/local.omg) | Sockets between programs on the same machine |
| [`tools/os/kernel/rights.omg`](kernel/rights.omg) | Open files that programs hand to each other through these, and who has sent something |
| [`tools/os/kernel/local_msg.omg`](kernel/local_msg.omg) | Those of these sockets that keep messages apart |
| [`tools/os/kernel/syscall.omg`](kernel/syscall.omg) | The system calls, with Linux's numbers and structures |
| [`tools/os/kernel/epoll.omg`](kernel/epoll.omg) | Waiting for many open files at once (`epoll`), and a number to wait for (`eventfd`) |
| [`tools/os/kernel/syssock.omg`](kernel/syssock.omg) | The system calls for sockets: TCP, UDP and ICMP over IPv4 and IPv6 |
| [`tools/os/kernel/sockmsg.omg`](kernel/sockmsg.omg) | What goes through them: messages in one or several pieces, and control messages |
| [`tools/os/kernel/sockopt.omg`](kernel/sockopt.omg) | Their options |
| [`tools/os/kernel/netif.omg`](kernel/netif.omg) | What programs can ask about the network cards with `ioctl` |
| [`tools/os/kernel/netlink.omg`](kernel/netlink.omg) | Netlink sockets: cards, addresses, routes and neighbours, as `ip` and `getifaddrs` ask for them |
| [`tools/os/programs/`](programs/) | OMG programs that `build_os.omg` compiles onto the disk |
| [`tools/os/kernel/net_cmds.omg`](kernel/net_cmds.omg) | The terminal's network commands, each run as a task so that the desktop goes on while it waits |
| [`tools/os/kernel/linux.omg`](kernel/linux.omg) | System calls that programs of other compilers make (`brk`, `clone`, `openat`, `writev`, ...) |
| [`tools/os/kernel/linux_rest.omg`](kernel/linux_rest.omg) | Linux calls that programs seldom make, or that have little to do here: `statx`, `close_range`, extended attributes (there are none), wishes about memory and processor time |
| [`tools/os/kernel/shares.omg`](kernel/shares.omg) | `setpriority`, `sched_setscheduler` and `sched_setaffinity` with their opposites: how much of the processor a program gets, and which cores |
| [`tools/os/kernel/main.omg`](kernel/main.omg) | `kernel_main` initialization sequence, `isr_dispatch` (spurious-IRQ-safe PIC dispatch for IRQ 0/1/5/12), background preemptive daemons (`sys/clockd`, `sys/sysmond`), startup polyphonic chime, and automated COM1 boot self-test |
| [`tools/os/run-vbox.ps1`](run-vbox.ps1) | VirtualBox launcher for Windows with Sound Blaster 16 audio (`--audio-controller sb16`), interactive GUI mode, and automated `-Headless` boot/screenshot/serial capture with safe VM teardown |
| [`tools/os/run-qemu.sh`](run-qemu.sh) | QEMU x86-64 launcher (`128 MiB` RAM, raw disk image, serial stdio, standard VBE VGA, `-device sb16`) |
| [`tools/os/efi/firmware.omg`](efi/firmware.omg) | What the two programs for UEFI share: the firmware's calls, messages, memory |
| [`tools/os/efi/chooser.omg`](efi/chooser.omg) | On an installed disk, the program for UEFI that chooses which of two systems is started. The one for a BIOS is `build_chooser` in `build_os.omg` |
| [`tools/os/efi/loader.omg`](efi/loader.omg) | The UEFI loader, not part of the kernel: chooses a graphics mode, turns the firmware's memory map into the BIOS's format, ends the firmware's services, and puts the kernel, page tables, GDT and `BOOT_INFO` where the BIOS boot loader puts them |

### Network

One task, `sys/netd`, does all the work on packets. It sleeps until the card interrupts, takes the frames out of the receive ring, and passes each up through ARP, IP and TCP or UDP. It also runs the timers. Packets to the machine itself go through a queue: whoever sent a datagram works through it before the call returns, and `sys/netd` does it for connections. Tasks that send or receive call procs of `ip.omg` and `tcp.omg`, which work on the same data. `net_lock` keeps them apart: whoever holds it may use everything in these files, and interrupt handlers never take it. A task that waits for the network sleeps on `CHAN_NET_EVENT` and looks again when anything happens.

A packet from this machine to itself goes into a queue and not straight up again, so that TCP never calls itself.

What tasks use:

| | |
| --- | --- |
| UDP | `udp_open`, `udp_send`, `udp_recv`, `udp_close` |
| Names | `dns_lookup` |
| TCP | `stream_open`, `stream_connect`, `stream_bind`, `stream_listen`, `stream_accept`, `stream_send`, `stream_recv`, `stream_poll`, `stream_shutdown`, `stream_close` |

They return a count, 0, or an error, which is the negative of Linux's number for it. Those that can wait take a limit in ticks of 10 ms: 0 never waits, -1 waits for as long as it takes. When a task ends, the kernel closes its sockets.

Programs use the network through Linux's socket calls ([Programs](#programs)), so everything in OMG that needs a network works in them: the `tcp_` and `udp_` builtins, `tools/lib/http.omg`, `tools/site/http_server.omg`. Encryption (TLS) is a matter for programs too. `fetch` uses the one of the OMG browser and accepts a server when one of the authorities built into it vouches for the server, or one in the file `/etc/ca.pem`.

Inside the kernel an address is 16 bytes of memory, and an IPv4 address is one that starts with `::ffff:`, as programs see it on a socket for both. So UDP, TCP and names have one path for both kinds, and only `ip_send` and what is below it tell them apart.

A datagram can be longer than a packet on the line. It is split then, and put together at the other end, up to 65,507 bytes for UDP. A program can forbid it, with `IP_MTU_DISCOVER`, `IPV6_MTU_DISCOVER` and `IPV6_DONTFRAG`. Pieces of up to 64 packets can wait for the rest at once, in at most 1 MiB, for 30 seconds or with IPv6 for 60. Packets whose pieces overlap are dropped.

Not there yet: multicast for programs, DHCPv6, redirects from routers, and time stamps in TCP.

The address comes from DHCP, or from the text file `/etc/network`:

```
# one thing to a line
address 192.168.1.20/24
gateway 192.168.1.1
dns 192.168.1.1
```

`address dhcp` is the same as no address. With DHCP the file can still name the DNS server; the gateway comes from DHCP. When a line makes no sense, nothing in the file counts, and `net` says which line it is. Changing the file is all it takes to change the network: the kernel reads it again within a second or so after something was written to the disk. The command `net` with an address writes it. Connections survive when the address stays the same.

Before it uses an address, the kernel asks the network three times, in 0.6 seconds, whether somebody has it. If so, it refuses the address (to the DHCP server, too) and tries again after 10 seconds. When another machine takes the address later, the kernel keeps it, contradicts at most every 10 seconds, and `net` names the other one.

With IPv6 nobody has to set anything up. The kernel makes an address for this network out of the number of the card (`fe80::…`) and asks for a router. If one says which network this is, the kernel takes one more address there. Its second half is random and changes with every start, so that nobody can recognise the machine by it. The router can name DNS servers too. A second one is used when the first does not answer, and so are other routers. Before it uses an address, the kernel asks for a second whether somebody has it. It makes up another random one in that case, up to three times. `/etc/network` can say more, on lines of their own:

```
address 2001:db8::20/64
gateway fe80::1
dns 2001:db8::53
```

With an IPv6 address in the file the kernel makes up none, but keeps the one for this network. `ipv6 off` switches all of it off. A program that asks for a name gets an IPv6 address first when there is one and the machine has a way out for it.

Programs can read `/proc/net/status`, which has a word and its value on each line:

| | |
| --- | --- |
| `card`, `mac`, `link` | The model (or `none`, and then nothing else follows), its Ethernet address, `up` or `down` |
| `from` | `dhcp` or `file` |
| `state` | `none` (no link), `asking` (by DHCP), `checking` (whether somebody has it), `taken` (the one in the file is), `ok` |
| `address`, `gateway`, `dns`, `lease` | What is in use, and for how many more seconds DHCP granted it. A line is missing when there is no such thing |
| `address6`, `gateway6`, `dns6` | The same for IPv6. There can be several `address6`, the one for this network only last, and several `dns6`. After an address stands `checking` or `taken` when it is not in use for that reason |
| `ipv6` | `off`: `/etc/network` has switched it off |
| `rival` | The Ethernet address of another machine with our address, seen in the last ten minutes |
| `error` | `line 3`: the line of `/etc/network` that makes no sense |

The file `/etc/firewall` says who may call this machine, and whom it may call. The first rule that fits counts, and what none fits is allowed:

```
# in or out, allow or refuse or ignore, what, from or to whom
in allow ping from network
in allow tcp 22 from 192.168.1.0/24
in allow udp 5000-5010 from 2001:db8:7::/64
out refuse tcp 25
in refuse
```

- What: `tcp` or `udp`, with a port or several if you like, `ping`, or `any`, which can be left out.
- From whom (`in`) or to whom (`out`): an address, an address with the number of bits that have to be the same, or `network`, all machines that are reached without a router. Without it, everybody.
- `refuse` answers as if nobody were there. `ignore` says nothing, also where nobody listens.

Only the beginning of something is looked at. A connection that exists goes on when the rules change, and answers to a datagram need no rule for two minutes, in either direction. Programs on the machine can always call each other. DHCP, DNS and what IPv6 needs to find its neighbours are not concerned either. Raw sockets, which only root can open, hear everything.

As long as there is no `/etc/firewall`, the rules in `/usr/lib/firewall` count. A disk with [all of the system](#all-of-the-system) has that file: it lets nobody in but answers a ping from the same network. The plain disk has neither file, and then everything is allowed. The kernel looks again within a second or so after something was written to the disk. When a line makes no sense, the rules from before go on. If there are none, nobody can call the machine. The command [`firewall`](../unix/) shows the rules and changes them. It reads what the kernel says in `/proc/net/firewall`:

| | |
| --- | --- |
| `state` | `off` (there is no file), `on`, or `closed` (the first file made no sense, and nobody can call) |
| `file` | Where the rules are from |
| `error` | `line 3`: the line that makes no sense, or `it cannot be read` |
| `rule` | How often it was the one that counted, and the rule |
| `turned` | How often somebody was turned away, how many seconds ago the last time, `in` or `out`, what, the port, and the other machine. The last eight |

Random numbers for the network and for programs come from ChaCha20. Its key takes in `RDRAND`, where the CPU has it, and the exact time of every interrupt, and is replaced after every use, so that a later look at the kernel's memory does not tell what earlier numbers were. Without `RDRAND`, programs that ask for random numbers in the first 2.6 seconds after the start wait until enough interrupts have come in. Neither this code nor the browser's TLS has been reviewed by a cryptographer.

### Power

The kernel reads the ACPI tables that the firmware leaves in memory. A table is used only when it lies where the kernel can read it, has a sensible length, and adds up to its checksum. To switch the machine off, the kernel needs two numbers from the package `\_S5`. That package is in the part of the tables that is a program (AML), which a full ACPI system would run. The kernel does not: it looks for the bytes of the package. So a machine whose firmware has to prepare something before it goes off may not do so properly.

The power button shuts the system down as `shutdown` does. All of this is tested in QEMU, on its PC and Q35 boards and on one without ACPI tables. **It has not been tried on a real machine.**

### Processor Cores

The kernel uses up to 16 of the processor cores that the ACPI tables name. All of them take the next ready task from one list, so a program can run on one core now and on another later, unless it has tied itself to some of them (`sched_setaffinity`). Whose turn it is goes by how much each has had: a program that computes all the time and one that is `nice` come after one that mostly waits.

Kernel code that must not be interrupted has one lock for all cores ([decision 6](../../docs/adr/0006-several-cores.md)). Programs run without it, and so does most of the work that a system call makes. So programs that compute, take new memory or make many small system calls gain from more cores: four of them at once ran 2 to 2.7 times as fast on four cores as on one, in QEMU. Four that only read files took as long, and four that only pass bytes through pipes took longer, because the kernel does nearly all of that work. `lscpu` shows how busy each core is, and how often and how long it waited for the kernel.

A core stays off when it does not start, or when its clock differs from the first one's by more than 1,000 cycles, because time would jump for a program that changes cores. All others stay off when the processor has no local APIC, or when the firmware still needs the page of memory in which cores start. The machine then goes on with those it has, and says so on COM1. The option `cpus=1` leaves the others off.

This is tested in QEMU with up to 16 cores, started by a BIOS, and with 4, started by UEFI. QEMU ran on a computer without hardware virtualisation, where its cores are threads of an emulator. **It has not been tried on a real machine**, where memory is shared between cores in ways that an emulator does not show in full.

### Memory Protection

The bootloader maps the first 4 GiB onto itself, all of it writable and executable. `vmm_init` replaces that map early in the boot:

| Virtual Address | What | Access |
| --------------- | ---- | ------ |
| `0x0000_0000_0000_0000` – `0x0000_0000_003F_FFFF` | The low 4 MiB, same virtual as physical, only the pages in use | Kernel code: read, execute. Kernel data, TSS, DMA buffer, boot stack: read, write. GDT, IDT, E820 map, BootInfo, BIOS area: read. Everything else, page 0 included: absent |
| `0x0000_0000_0040_0000` – `0x0000_3FFF_FFFF_FFFF` | The running program, if there is one ([Programs](#programs)). Different for each | As the program's areas say, never both write and execute |
| `0x0000_4000_0040_0000` – `0x0000_407F_FFFF_FFFF` | The direct map: physical 4 MiB – 4 GiB, and above that what the firmware calls free, up to 512 GiB. Pages from `pmm_alloc_page` and the heap are used through it (`phys_to_virt`, `virt_to_phys`) | Read, write |
| `0x0000_4080_0000_0000`+ | Kernel stacks, one per 64 KiB: 16 KiB of stack at the top, nothing below it | Read, write |
| `0x0000_4100_0000_0000`+ | The screen (writes are gathered), and registers of devices that lie above 4 GiB (not cached) | Read, write |

No page is both writable and executable (on CPUs with NX; the kernel prints `no-execute=1`), and ring 0 obeys read-only pages (`CR0.WP`). Double faults, NMIs and machine checks run on stacks of their own, so a kernel stack that overflows is reported instead of resetting the machine.

When a task faults, the kernel ends that task, frees the disk lock if it held it, prints a `[FAULT]` report on COM1 and a line in OMG Terminal, and goes on. It stops the machine (`[PANIC]`, and a red box on the screen) when the fault is in the desktop task or happened with interrupts off, because kernel data may then be half-changed. The addresses in a report can be looked up in the file that `build_os.omg --map` writes.

The desktop, its built-in apps, the OMG-VM and the drivers all run in ring 0 and share the kernel's memory. Between them this protects against bugs, not against hostile code. Programs are kept apart from the kernel and from each other by the CPU.

### Programs

A program is a static x86-64 ELF file, such as `omg --build` writes on Linux. Build one, put it on the disk image, and type its name in OMG Terminal:

```sh
bin/omg --build hello.omg hello
bin/omg tools/os/build_os.omg --add hello omgos
```

Each program has page tables of its own and runs in ring 3. Memory it asks for costs nothing until it is touched; its stack can grow to 64 MiB. A program that touches anything outside its memory is stopped with exit code 139, one that `Ctrl+C` ended with 130, and one that `kill` or `Ctrl+Shift+C` ended with 137. When it ends, for whatever reason, its files are closed and all of its memory is given back.

The x87, SSE, AVX and AVX-512 registers belong to the program that uses them: no other program gets to see what is in them, and a handler for a signal starts with empty ones and gives back the old ones, as on Linux. AMX and protection keys are switched off, and so is everything after SSE on a processor without `XSAVE`.

While a program runs in the foreground, the terminal is its screen and keyboard. Input goes to it a line at a time; `Ctrl+D` is the end of input. With `&` at the end of the command it runs in the background, with its input at its end from the start.

A program can also have single keys and the whole screen, as an editor or a game needs. `stdin_set_raw(true)` works as on Linux (the terminal settings are read and set with `ioctl`), and special keys arrive as the sequences xterm sends. The terminal understands xterm's usual escape sequences (`TERM` is `xterm-256color`): moving the cursor, erasing, inserting and deleting, a scroll region, 16, 256 and 24-bit colours, inverse, hiding the cursor, the alternate screen, and asking where the cursor is. It has 80 columns and 28 lines unless its window is resized. Not supported: bold, italic and underlined letters (bold makes the 8 basic colours bright), mouse reports, and characters of double width. The font has ASCII; line drawing, block and circle characters are drawn, accented Latin letters are shown without the accent, and the rest as `?`. `tools/nano.omg` and the games in `examples/games/` run unchanged:

```sh
bin/omg --build tools/nano.omg nano
bin/omg --build examples/games/tetris.omg tetris
bin/omg tools/os/build_os.omg --add nano --add tetris omgos
```

`Ctrl+C` sends SIGINT to the program in the foreground and those it has started (its process group), which ends them unless they ignore it or, like a program that calls `interrupted()`, take it over. `Ctrl+Shift+C` ends them whatever they do. `Ctrl+Z` stops the job that a shell has started, until the shell lets it go on (`fg` and `bg`). It does nothing to a program that was started from OMG Terminal itself, because nobody could continue that one.

Programs can start others: `subprocess`, `fork` and `pty_spawn` work as on Linux, with `PATH` set to `/bin`. After a `fork` the two share their memory until one of them writes to it. A pseudo-terminal (`/dev/ptmx` and `/dev/pts/N`) does what the terminal of a Unix system does: it shows what is typed, lets the line be corrected with Backspace, Ctrl+W and Ctrl+U, and turns Ctrl+C and Ctrl+Z into signals. Other devices are `/dev/null`, `/dev/zero`, `/dev/full`, `/dev/random`, `/dev/urandom` and `/dev/tty`. `stat` of `/dev/fd/N` says what is behind descriptor N of the program that asks; it cannot be opened by that name.

A program can take over the screen, which is how a window server can be an ordinary program:

- `/dev/fb0` holds the pixels, row by row, four bytes each: blue, green, red and one that means nothing. `/sys/class/graphics/fb0/virtual_size` has the width and the height (`1024,768`), `stride` the bytes from one row to the next, `bits_per_pixel` is 32.
- `/dev/input/event0` is the keyboard and `/dev/input/event1` the mouse. Both give Linux's records of 24 bytes (`struct input_event`): keys by where they are on the keyboard, movements of the mouse, its buttons and its wheel. A tablet, or the mouse of a virtual machine, says where it is instead (`EV_ABS`, from 0 to 32767 across the screen and down). Every program that opens one gets all of them, and `poll` waits for them.
- Who opens `/dev/fb0` for writing has the screen. The desktop then stops drawing and gets no more keys, until the last such file is closed; that also happens when the program ends or crashes. `Ctrl+Alt+Backspace` ends every program that has the screen.
- `ioctl` and `mmap` do not work on these files.

On a PC with HD Audio a program plays sound by writing samples to `/dev/dsp`, as with the Open Sound System on Linux:

- Without being asked for anything else the file takes 48,000 frames a second of 16-bit stereo, the card's own format. (On Linux it starts with 8,000 of 8 bits.) `ioctl` sets others: 4,000 to 192,000 a second, 8 or 16 bits, one or two channels. The kernel makes the card's format of them in the simplest way.
- One program has it at a time; a second one gets `EBUSY`. The [sound server](../desktop/sound/README.md), which `/bin/init` starts, has it on a whole system, and plays what all the others send.
- 170 milliseconds fit into it. Then a write waits, or fails with `EAGAIN` if the file was opened with `O_NONBLOCK`; `poll` says when there is room again. `SNDCTL_DSP_GETODELAY` tells how much has not been heard yet, and so does `delay` in `/proc/asound/card0/pcm0p/sub0/status`, for programs that cannot use `ioctl`.
- Closing it does not wait, and what is left is still played. There is no recording and no `/dev/mixer`. The Sound Blaster 16 plays only the kernel's own notes, so without HD Audio the file does not exist.

`/dev/watchdog` restarts the machine when nobody has written to it for a minute, as on Linux. It runs from the moment that a program opens it, only one can, and it stops when the last thing written before the file is closed is a `V`. For a system [on trial](update/README.md) it runs from the start.

What the machine and its programs are doing is in files below `/proc`, in the format that Linux has for them, so that a program that shows it works on both:

- `uptime`, `loadavg`, `stat` (processor time in hundredths of a second, switches between tasks, when the machine started), `meminfo`, `cpuinfo`, `version`, `mounts`, `net/status` ([Network](#network)), and in `sys/kernel` the names `hostname`, `ostype` and `osrelease`.
- `cpuinfo` has a block for each processor core that runs, and `/sys/devices/system/cpu` has the files `online`, `present` and `possible`.
- `net/tcp`, `net/udp`, `net/raw` and `net/icmp`, each with a `6` behind it for IPv6, have a line for each socket, and `net/unix` for those between programs. `net/route`, `net/ipv6_route`, `net/if_inet6`, `net/arp`, `net/dev` and `net/sockstat` are there too. `netstat`, `route` and `arp` from Linux read these. The number that stands for a socket is the one that `fstat` gives (`st_ino`).
- For the program with PID N, `N/stat`, `N/statm`, `N/status`, `N/cmdline`, `N/comm`, `N/limits` and `N/environ` (the variables that it was started with, only for its user and for root), and the links `N/exe` and `N/cwd` to its file and its directory. `self` is a link to the directory of the program that asks. The tasks of the kernel are there too, without arguments and memory; the desktop is the exception, its PID is 0.
- Reading such a file from its start again gives the present state. What the kernel does not count, such as page faults, is 0 where the format has a place for it, and otherwise the line is not there. Processor time is known to the nanosecond, but how much of it was in the kernel is an estimate from what the 100 ticks in a second find.

`/dev/kmsg` is the kernel's log: the lines that it writes to COM1, except what the terminal shows and what `/bin/init` prints. There is room for the newest 15 KiB. Each `read` gives one line in Linux's format, `6,17,1204000,-;the text`, and waits for the next one at the end. What a program writes there becomes a line of the log and appears on COM1.

What a program reads from a file stays in memory after the file is closed, so the next program that needs it does not wait for the disk, and running programs share the pages of their file with it. This takes at most a quarter of the memory, and is given back when programs or the kernel need it; it counts as free, and `mem` shows how much it is. What the kernel remembers of directories and the tree of the disk is kept the same way. `1` written to `/proc/sys/vm/drop_caches` gives back the contents of files at once, `2` the rest, and `3` both.

A letter written to `/proc/sysrq-trigger` does something to the machine: `s` writes everything to the disk, `o` does that and switches the machine off, `b` does that and starts it again. The kernel's files show up in listings of their own directories, but `/dev`, `/proc` and `/sys` are not in the listing of `/`, and a program cannot `chdir` there.

If the disk has a program `/bin/init`, the kernel starts it as `/bin/init --boot` when the desktop is up. It is there to start everything else. It has process number 1, which no other program ever gets, no input, and what it prints appears in the terminal and on COM1. As long as it runs, that terminal and the desktop of the kernel take no keys and no clicks: every command there is root's, and nobody was asked for a password. As on Linux, no signal ends it, not even one from itself; it only gets those that it has a handler for or holds back to read them. The programs it starts are ordinary ones, and a program whose parent has ended has no parent (`getppid` gives 0): `/bin/init` does not get to see those. When it ends or crashes, all other programs are ended, and the desktop of the kernel, with its terminal, is what is left. The option `init=none` on the [kernel command line](#kernel-command-line) leaves it out.

Programs of other compilers run too, linked statically or dynamically: the kernel starts the program that an ELF file names as its interpreter (`ld.so`), which then maps the libraries. The disk has no C library of its own; it has to be put there with the programs that need it. The system calls itself Linux 3.2, because glibc refuses to run on less. `subprocess` and its like in C (`posix_spawn`, `vfork`) let the child run in its parent's memory until it starts its program, as on Linux.

The kernel answers these Linux system calls:

- Files: `read`, `write`, `pread64`, `pwrite64`, `readv`, `writev`, `preadv`, `pwritev`, `preadv2`, `pwritev2`, `open`, `creat`, `close`, `stat`, `lstat`, `fstat`, `lseek`, `truncate`, `ftruncate`, `fsync`, `fdatasync`, `sync_file_range`, `syncfs`, `flock`, `getdents64`, `getcwd`, `chdir`, `mkdir`, `rmdir`, `rename`, `unlink`, `mount` and `umount2` (the kernel sees itself which filesystem it is; the only flag is the one for reading only), `statfs`, `fstatfs`, `sync`, `chmod`, `fchmod`, `umask`, `access`, `utimensat`, `utimes`, `utime` (the time of the last change), `fchdir`, `symlink`, `readlink`, `link`, `dup`, `dup2`, `dup3`, `close_range`, `fcntl` (flags, copies of descriptors, and locks on parts of files, of programs and of open files), `poll`, `ppoll`, `select`, `pselect6`, `epoll_create1`, `epoll_ctl`, `epoll_wait`, `epoll_pwait`, `epoll_pwait2`, `eventfd2`, `timerfd_create` and its two others, `pipe`, `pipe2`, `ioctl` (terminals: settings, size, the group that has the keyboard)
- The same with a directory to start from: `openat`, `mkdirat`, `newfstatat`, `statx`, `linkat`, `unlinkat`, `renameat`, `renameat2` (with `RENAME_NOREPLACE`), `symlinkat`, `readlinkat`, `fchmodat`, `fchmodat2`, `futimesat`, `faccessat`, `faccessat2`
- Programs: `fork`, `vfork`, `clone` (for these two and for threads as `pthread_create` makes them), `futex` (all but the kinds that pass on a priority), `set_robust_list`, `get_robust_list`, `membarrier`, `execve`, `exit`, `exit_group`, `wait4`, `waitid`, `getpid`, `gettid`, `getppid`, `getpgid`, `getpgrp`, `setpgid`, `getsid`, `setsid`, `sched_yield`, `getpriority`, `setpriority`, `sched_getaffinity`, `sched_setaffinity`, `sched_getscheduler`, `sched_setscheduler` (`SCHED_OTHER`, `SCHED_BATCH` and `SCHED_IDLE`; nothing runs in real time), `getcpu`, `prctl` (the name), `arch_prctl` (the register `fs`), `set_tid_address`, `getrusage` and `times` (processor time only, to the nanosecond, divided into program and kernel by where the ticks of the clock find it)
- Users: `getuid`, `getgid`, `geteuid`, `getegid`, `getresuid`, `getresgid`, `getgroups`, `setuid`, `setgid`, `setreuid`, `setregid`, `setresuid`, `setresgid`, `setgroups`, `chown`, `fchown`, `lchown`, `fchownat`
- Signals: `kill`, `tkill`, `tgkill`, `rt_sigqueueinfo`, `rt_sigaction`, `rt_sigreturn`, `sigaltstack`, `rt_sigprocmask`, `rt_sigpending`, `rt_sigsuspend`, `pause`, `rt_sigtimedwait`, `signalfd4`, `alarm`, `setitimer` and `getitimer` (all three timers), `timer_create` and its four others
- Sockets, for TCP and UDP over IPv4 and IPv6 and between programs on the machine (`AF_UNIX`): `socket`, `socketpair` (the second kind), `bind`, `listen`, `accept`, `accept4`, `connect`, `sendto`, `recvfrom`, `sendmsg`, `recvmsg`, `sendmmsg`, `recvmmsg`, `shutdown`, `getsockname`, `getpeername`, `setsockopt` and `getsockopt`. The options are time limits, `SO_KEEPALIVE` and its times, `SO_LINGER`, `SO_BROADCAST`, `TCP_NODELAY`, how many routers a packet may pass, the type of service, and the control messages that tell about those two and the address a datagram came to. Buffers have a fixed size: the program can ask for another one, and `getsockopt` says what it has. Programs can send echo requests with `SOCK_DGRAM` and `IPPROTO_ICMP` or `IPPROTO_ICMPV6`, and root whole ICMP messages with `SOCK_RAW`; there are no raw sockets for other protocols. With `IP_RECVERR` a program finds out why a datagram did not arrive and who said so, with `recvmsg` and `MSG_ERRQUEUE`. Through a local socket a program can hand open files to another one (`SCM_RIGHTS`), at most 253 with a message and 1024 on the way for a user other than root, and with `SO_PASSCRED` it learns who has sent something. Local sockets come as streams and in two kinds that keep messages apart, `SOCK_DGRAM` and `SOCK_SEQPACKET`, with at most 212,960 bytes in a message and 256 KiB waiting at one socket. The questions of `ifconfig` and `arp` about network cards (`SIOCGIFCONF`, `SIOCGIFFLAGS`, `SIOCGIFADDR` and the like) have answers, and so have those that `ip` and `getifaddrs` ask on a netlink socket (`AF_NETLINK`), about cards, addresses, the main table of routes and neighbours. Settings cannot be changed either way, only in `/etc/network`, and a program cannot wait for news about them there
- The rest: `brk`, `mmap`, `munmap`, `mprotect` (no memory can be both written and run), `mremap`, `msync`, `madvise` (`MADV_DONTNEED` and `MADV_FREE`, other advice is only accepted), `mincore`, `mlock` and its others (memory never leaves for a disk here), `memfd_create`, `getrlimit`, `setrlimit`, `prlimit64`, `nanosleep`, `clock_nanosleep`, `clock_gettime`, `clock_getres`, `clock_settime`, `clock_adjtime`, `adjtimex`, `gettimeofday`, `settimeofday`, `time`, `uname`, `sysinfo`, `getrandom`

A local socket has a path as its name, which appears on the disk and stays there until somebody removes it, or a name that starts with a NUL and is not on the disk. A program that looks up names on the network reads `/etc/resolv.conf`; when there is no such file, the kernel makes one up with the name server that DHCP or `/etc/network` named. Any other call fails with "function not implemented", so in a program sound raises an error.

A program can have a handler for a signal, which runs as on Linux: with the registers, the signal mask and the reason where a C library looks for them, on a stack of its own if the program wants that, and a call that waits is cut short (`EINTR`) or made again (`SA_RESTART`). A fault in a program is a signal too: `SIGSEGV`, `SIGBUS`, `SIGFPE`, `SIGILL` or `SIGTRAP`. Without a handler for it the program ends, and the terminal shows what went wrong and where. Of each signal one can wait at a time; Linux keeps several of those from 32 on.

Limits to know about:

- What a program writes to a file is safe on the disk after `fsync`, `sync` or a write with `O_SYNC`, at `reboot` and `shutdown`, and otherwise within two seconds after it closed the file (see [Filesystem](#filesystem)). What the apps of the desktop save is there at once.
- A program can have 1,024 open files, the three of the console among them, and up to 4,096 if it raises that limit (`setrlimit`). All programs together can have 512 files of the disk open and, with the kernel, 128 sockets of the network.
- About 1,000 programs and threads can run at once if there is memory for them. More than 64 are only started while a sixteenth of the memory is free. The terminal itself starts at most 8.
- Programs may not use the last 1 MiB of free memory, so that the kernel can still end them.
- The time of day comes from the clock chip (RTC), which is taken to be in UTC. Root can set it, and the chip is then set too. It can also be steered (`adjtimex`), so that it becomes right without a jump. No sleep or timeout moves when the time is set, only waits until a time of day, as on Linux. Clocks count nanoseconds. A program that waits for a time (`nanosleep`, `poll`, `select`, `epoll_wait`, a futex, a signal, timers and alarms) is never woken too early, and a few microseconds late where the processor's own timer is free for that. On a computer without the old 8254 timer the first core needs it for the ticks, of which there are 100 in a second, and with only that core a wait ends with the next tick. Time limits of sockets always do. A timer that comes again and again interrupts the machine at most 10,000 times a second, and counts what it left out.

A program can have a file in its memory (`mmap`), for itself or shared with everybody who has the file, as on Linux: what one writes the others see at once, also with `read`, and it gets to the disk with `msync`, with `fsync`, or on its own like anything else that is written. Only the pages that a program touches are read, so a file can be larger than the memory of the machine. Behind the end of the file is `SIGBUS`. Programs also share memory without a file, with `MAP_SHARED` and `MAP_ANONYMOUS` or with `memfd_create`; a child inherits it. From a FAT disk a program gets a copy of each page, so a mapping that is shared and written to is refused there (`ENODEV`). The files in `/dev` cannot be mapped, except `/dev/zero`.

When the CPU offers them, SMEP, SMAP and UMIP are on: the kernel cannot run or touch a program's pages by mistake, and a program cannot read where the kernel's tables are. There is no protection against side channels such as Meltdown and Spectre: the kernel stays mapped while programs run.

### Filesystem

The format is called OMGFS 3 and described in [OMGFS.md](OMGFS.md), with the reasons in [decision 24](../../docs/adr/0024-filesystem.md). Names have up to 255 bytes, as on Linux, in UTF-8. There can be as many files as there is room for, and each may take up all of the disk that is free. A disk can have up to 55 TiB, and a file without any contents of its own, or with up to 1 KiB of them, takes no block for itself.

Everything about files is in one tree of blocks. Nothing that is in use is ever written over: a change goes to free blocks, those of the tree that lead there are written anew too, and last comes one block that says where the tree now begins. There are two places for that one, which take turns, and it has a number and a checksum. When the machine starts, the newest that is whole is the one that counts. So a power cut leaves the files as they were before the change or after it, never in between. Starting takes the same time however many files there are.

Changes are collected for one to two seconds and then become permanent together, all or none. Making, renaming and removing files therefore does not wait for the disk. After a power cut the disk has all files as they were at one moment of the last two seconds, or later if something called `fsync` or `sync`: a change is never there without the ones before it. If the disk refuses to take the changes, all since the last ones that it took are gone, `fsync` and `close` say so, and the system goes on from there. Only when it refuses four times in a row is nothing more written until a restart. What a program writes to a file counts as a change when it closes the file, and for one that stays open for long after half a minute.

Every block has a checksum, also those with the contents of files, and it is kept in the block that leads there. So what a disk has damaged, or has said to have written and has not, is noticed when it is read: a program gets an error (`EIO`) and never the wrong bytes. There is no second copy to repair it from. If the beginning of the tree is damaged, the state before that is used, but only for reading, because blocks that it leads to may have been used again since. `image.omg older` makes it the one that counts. The first block of the disk has a copy at the end, and which blocks are free can be known from the files. `image.omg mend` makes both again, and so does the installer when it repairs a system.

A program sees the disk as Linux would show it: paths with `/`, `.` and `..`, a current directory, `rename` that replaces what was there, and files that can still be read after they were removed. Every file has an owner and permissions: see [Users and Permissions](#users-and-permissions).

There are symbolic links, which can lead anywhere, also to another disk, to `/dev` or `/proc`, or to nothing. A path can go through 40 of them, as on Linux, and has at most 1023 characters with what they say put in. `ls` in OMG Terminal shows where a link leads, and OMG Files goes there. 

A file can have several names (hard links), all of them equal, also in several directories. It is gone when the last name is removed and nobody has it open any more. The two kinds of links are what `ln` and `ln -s` make.

Without a disk, the volume is 1 MiB of memory and is gone at the end.

### Users and Permissions

Every program runs as a user and in some groups, which are numbers from 0 to 65534, and every file has a user, a group and permissions. The rules are Linux's: the owner, the group and all others can each be allowed to read, to write and to run a file or go through a directory; making and removing files is up to the directory; in one with the sticky bit, such as `/tmp` should be, only the owner of a file removes it; in one with the setgid bit new files get the directory's group. A program can only signal programs of its own user, and only see where those are (`/proc/PID/cwd` and `exe`).

User 0 is root, who may do everything. The kernel starts `/bin/init` and all programs of OMG Terminal as root, so without a program that logs people in, everything runs as root. Such a program changes to the user with `setgroups`, `setgid` and `setuid`, and there is no way back from that: the setuid bit, which gives a program the rights of its file's owner on Linux, does not exist here, and `chmod` refuses it. A program of an ordinary user that needs something done that only root may do has to ask one that runs as root, through a local socket. `SO_PEERCRED` says there who is asking.

Only root can mount disks, write to `/proc/sysrq-trigger`, `/proc/sys/vm/drop_caches` and `/dev/kmsg`, and listen on ports below 1024. The screen, the keyboard and the mouse are for root and group 44, a new pseudo terminal for the user who made it. The kernel does not know the names of users and groups; programs look them up in `/etc/passwd` and `/etc/group`. There are no limits on how much memory, disk or processor time a user may take, and no access control lists or capabilities.

The time of the last change of a file is kept with nanoseconds, from the year 1697 to 2242. The time of the last access is not kept.

### Disks From Other Systems

A USB stick or a memory card that Linux, Windows, a Mac or a camera has formatted with FAT32, FAT16 or FAT12 can be used as well. When it is plugged in, or was when the system started, each of its partitions gets a directory below `/media`, with the label of the partition as its name, and the terminal says so:

```
sdb1, 14 GiB, FAT32, HOLIDAY is at /media/HOLIDAY
```

Partitions of other disks are listed by `lsdisk` and mounted only when somebody asks: `mount sda2` puts one below `/media`, `mount sda2 /data` at `/data`. An OMGFS partition can be mounted too, so one system can look into another one's disk. Disks are called `sda`, `sdb` and so on in the order in which they were found, NVMe disks `nvme0n1`, virtio disks `vda` and `vdb`, and their partitions as on Linux: `sda1`, `nvme0n1p1`. All programs find the files on such a disk by their paths, and those that make Linux's system calls can use `mount`, `umount2`, `statfs` and `sync`.

What was changed is on the disk after `fsync`, when a program closes the file, after `sync`, and otherwise after a second or two without changes. From then on the disk is marked as in order and can be pulled out without `umount`. A program that is in one of its directories then is nowhere: whatever it looks for or makes there is an error, until it goes to another directory. If it is pulled out earlier, or the power fails, what was finished before stays, and no file gets a part of another one, but space can be left that belongs to no file. The system says when that may have happened, the next time it sees the disk, and `fsck.fat` on Linux or "Error checking" on Windows gives the space back; OMG OS cannot do that itself.

What FAT cannot do, or does differently: a file has less than 4 GiB. `HOLIDAY` and `holiday` are the same name. A name cannot have any of `\ : * ? " < > |` in it or a dot or space at its end, and has up to 255 characters. The only permission is whether a file can be written to, and files have no owners: all of the disk belongs to who owns the directory where it is mounted. That is root, until root gives it to somebody with `chown`. A program's local socket cannot have its name there, and there are no links. Times are taken to be in UTC, because the clock of the PC is.

Left out: exFAT, which sticks and cards above 32 GiB are usually sold with, NTFS, ext4 and other filesystems, sectors that are not 512 bytes, making partitions, and formatting. At most 15 volumes can be mounted besides the one with the root directory. All of this was tested with disks made by `mkfs.fat`, `mcopy` and `sfdisk` and checked by `fsck.fat`, after thousands of random changes and power cuts, and in QEMU, but never with a real stick, nor with one that Windows, a Mac or a camera has formatted.

### Disks as Files

A whole disk is a file in `/dev`, and so is each of its partitions, with the same names as above: `/dev/sda`, `/dev/sda1`. Their bytes can be read and written at any place, and a write returns when they are on the disk. `/proc/partitions` lists them, and `/sys/block/sda` has the files `size` (in units of 512 bytes), `removable`, `ro` and `device/model`.

They belong to root and group 6. Writing to a disk with something on it that is mounted is refused (`EBUSY`), and so is writing to a partition that is mounted. That is asked for every write, also when the disk was opened before. Linux lets root do this; here even root cannot damage the running system that way. When a disk is pulled out, a program that has it open gets an error from then on, also when another disk gets the same name.

`/dev/crypt` makes an encrypted partition a disk of its own, `/dev/crypt0`, when root tells it the key. [How that is done](crypt/README.md#an-encrypted-disk-by-hand).

### Files in an Image

Files can be moved in and out of an image while no machine is running from it. That can also be the image of an installed disk, with a GPT:

```sh
bin/omg tools/os/image.omg ls omgos.img
bin/omg tools/os/image.omg put omgos.img hello bin/hello
bin/omg tools/os/image.omg get omgos.img notes.txt
bin/omg tools/os/image.omg link omgos.img hello bin/hi
bin/omg tools/os/image.omg check omgos.img
```

Disks and images with OMGFS 2, from before December 2026, cannot be read any more. They are refused with a message and not changed. Build a new one, and take files out of the old one with an `image.omg` of that time.

To compile OMG programs on OMG-OS, put `omg` and its runtime on the disk (tested in a machine with 128 MiB of memory):

```sh
bin/omg tools/os/build_os.omg --add bin/omg=bin/omg --add bin/x64=bin/x64 omgos
```

Then `omg --build hello.omg hello` in OMG Terminal makes a program, and `./hello` runs it. `omg hello.omg` and the other commands that need only files and the console work too.

### Physical Memory Map

This is the layout the bootloader leaves. Addresses below 4 MiB are also their virtual addresses.

| Physical Address | Size | Purpose |
| ---------------- | ---- | ------- |
| `0x0000_0500` | 1 B | BIOS boot drive number saved by Stage 1 |
| `0x0000_0600` – `0x0000_09FF` | 1 KiB | VESA VBE controller info (`0x0600`) & selected `ModeInfoBlock` (`0x0800`) |
| `0x0000_5000` – `0x0000_5C03` | ~3 KiB | BIOS INT 15h E820 memory map (`0x5000` count + up to 128 × 24 B entries at `0x5004`) |
| `0x0000_6000` – `0x0000_60FF` | 256 B | `BOOT_INFO` handoff block (`!OMGOS64` magic, VBE LFB address/geometry/RGB masks, E820 count, kernel/BSS sizes, OMGFS bounds, from UEFI the address of the ACPI RSDP at `+0x50`, 0 when unknown, and which disk this came from: a GUID at `+0x58`, what kind of GUID at `+0x68`, the kernel's sector at `+0x70`, and on an installed disk which system this is at `+0x69` and its seconds on trial at `+0x6A`) |
| `0x0000_7C00` – `0x0000_7DFF` | 512 B | Stage 1 MBR bootloader |
| `0x0000_7E00` – `0x0000_8DFF` | 4 KiB | Stage 2 bootloader (Real Mode → VBE → Unreal → PM32 → LM64) |
| `0x0001_0000` – `0x0001_3FFF` | 16 KiB | Stage 2 INT 13h disk bounce buffer (32 sectors per read) |
| `0x0002_0000` – `0x0002_5FFF` | 24 KiB | 64-bit page tables: PML4 (`0x20000`), PDPT (`0x21000`), 4× PD (`0x22000`–`0x25FFF` → 2,048 × 2 MiB identity pages = 4 GiB) |
| `0x0002_8000` – `0x0002_8219` | 538 B | 64-bit GDT (`0x28000`), with a TSS descriptor for each processor core, its GDTR (`0x28200`) and the IDTR (`0x28210`); the bootloader's own GDTR is at `0x28030` |
| `0x0002_9000` – `0x0002_9FFF` | 4 KiB | 256-entry 64-bit IDT |
| `0x0002_A000` – `0x0002_AFFF` | 4 KiB | Hand-assembled privileged instructions (`cpu.omg`) |
| `0x0002_B000` – `0x0002_BFFF` | 4 KiB | A TSS for each processor core, and the kernel lock (`0x2BA00`) |
| `0x0002_C000` – `0x0002_FFFF` | 16 KiB | The kernel's log (`klog.omg`) |
| `0x0003_0000` – `0x0003_0FFF` | 4 KiB | **Sound Blaster 16 ISA DMA** Channel 1 auto-init ring buffer (two 2,048-byte half-buffers in low DMA-addressable RAM, page `0x03`, offset `0x0000`) |
| `0x0003_1000` – `0x0003_1FFF` | 4 KiB | Where the other processor cores start, in 16-bit mode (`cores.omg`) |
| `0x0006_0000` – `0x0009_EFFF` | 252 KiB | Stack of the desktop task, which `kernel_main` becomes (starts at `0x9F000`, or at `0x9D000` when started by UEFI, since many firmwares keep the pages above that, and grows down; the page below it is absent) |
| `0x0010_0000` – `0x003F_FFFF` | ≤ 3 MiB | Flat 64-bit OMG kernel binary (`_start` → `kernel_main`), `.data`, and zeroed `.bss` (total image + `.bss` bounded below `0x0040_0000`) |
| `0x0040_0000`+ | 32 KiB per GiB | The bitmap of free pages. It goes into the first free piece of memory above 4 MiB that is large enough, which is nearly always here |
| behind it | dynamic | PMM-allocated physical pages: kernel heap (1–8 MiB at the start, more when it is needed), GUI double-buffer & pre-rendered wallpaper, OMG-VM arenas, task stacks |
| MMIO (VBE LFB) | ~3 MiB | VESA VBE 32-bit Linear Framebuffer (identity-mapped within 0–4 GiB) |

Started by UEFI, the kernel finds the same things in the same places, except those that belong to the BIOS boot loader (below `0x5000`, and Stage 1, Stage 2 and the bounce buffer). `0x0002_6000` holds one more page table then, if the firmware put the loader above 4 GiB.

### 20 MiB Disk & Fixed VHD Map

This is the image that `build_os.omg` makes. A disk that was [installed](install/README.md#how-the-disk-is-divided) is divided in another way.

| Sector (LBA) | Byte Offset | Size | Contents |
| ------------ | ----------- | ---- | -------- |
| `0` | `0x000000` | 512 B | Stage 1 MBR bootloader, the sector of stage 2 in its bytes 432 to 439, active partition #1 (`0x80`, type `0x83`, LBA `4096`, `28,672` sectors), partition #2 (type `0xEF`, LBA `32768`, `8,192` sectors), signature `0x55AA` |
| `1` – `8` | `0x000200` | 4 KiB | Stage 2 bootloader (Real Mode → VBE → Unreal → PM32 → LM64) |
| `9` – `15` | `0x001200` | 3.5 KiB | Reserved |
| `16` – `4095` | `0x002000` | ≤ 2,040 KiB | 64-bit OMG kernel flat binary (loaded to `0x0010_0000`, starts with `0xFC` `cld`) |
| `4096` – `32767` | `0x200000` | 14 MiB | The [OMGFS 3](#filesystem) filesystem, 3,584 blocks of 4 KiB: superblock (block 0, and a copy in the last one), the two places for the state (1 and 2), what is known about free blocks (16 – 19), and the tree and the contents of files in the rest |
| `32768` – `40959` | `0x1000000` | 4 MiB | EFI system partition: FAT16 with `\EFI\BOOT\BOOTX64.EFI`, a PE file with the loader and the same kernel as at LBA `16` |
| *(VHD only)* | `0x1400000` | 512 B | Microsoft Fixed VHD footer (`"conectix"`, v1.0, disk type `2`, CHS `602/4/17`, deterministic kernel-derived UUID v4, one's-complement checksum) |

---

## Performance & Desktop UX Highlights

- **Hardware-Accelerated Dirty-Rect Compositor:** Uses raw x86-64 `__memset32` (`rep stosd`) fills and `__memcpy64` (`rep movsq`) / `__memcpy32` scanline blits with scissor-clipped dirty rectangles so only changed regions are re-rendered and blitted to VRAM. When there is nothing to do, the desktop sleeps and the idle task halts the CPU until the next interrupt.
- **14×18 Direct-VRAM Cursor Fast Path:** The backbuffer stays 100% cursor-free; pointer movement restores the old `14×18` cursor patch from the backbuffer and stamps the arrow directly into VRAM without triggering a full-screen redraw.
- **Modern Window Management:** Draggable Z-ordered windows with **Minimize**, **Maximize/Restore** (titlebar button or double-click), a `14×14` **bottom-right corner resize grip**, **Tile Windows**, **Cascade Windows**, and **`Ctrl+Tab`** window cycling.
- **4 Live-Switchable Wallpaper Themes:** **0** *Midnight Nebula*, **1** *Synthwave Sunset*, **2** *Emerald Matrix*, and **3** *Solar Amber* — switchable anytime via the Start Menu, right-click context menu, or `theme 0..3` in Terminal.
- **Right-Click Desktop Context Menu & Upgraded Taskbar:** Right-clicking empty desktop opens a floating context menu (*Open Terminal*, *Open OMG Synth*, *Open OMG 3D*, *Next Wallpaper*, *Tile Windows*, *Cascade Windows*, *About OMG-OS*); the taskbar shows open window tabs, a live **RAM % | Tasks** pill, CMOS RTC clock (`HH:MM:SS`), and the **OMG Start Menu** (`Esc` dismisses menus).
- **IntelliMouse Scroll Wheel & Shared Clipboard:** Automatic Microsoft IntelliMouse 4-byte wheel detection scrolls Terminal, OMG Edit, OMG Files, and SysMon's PCI/E820 views. A 2 KiB shared desktop clipboard (`Ctrl+C` / `Ctrl+V`) copies and pastes text seamlessly between OMG Terminal and OMG Edit.

---

## Built-In Desktop Applications (10 Apps)

### 1. OMG Terminal (`omgshell 2.0`)

Interactive bare-metal shell (`omg@bare:/$ `) with 16-command history (`Up`/`Down`), scrollback (`PageUp`/`PageDown` or mouse wheel), shared clipboard (`Ctrl+C` copies current input or last output line and clears the prompt; `Ctrl+V` pastes), and `Ctrl+L` to clear.

| Command | Description |
| ------- | ----------- |
| `help` | List all built-in shell commands and starter demos |
| `ls [directory]` | List the files and directories there, with the sizes of files |
| `cd [directory]` / `pwd` | Go to a directory (`/` if there is none given), or show which one this is |
| `mkdir <directory>` / `rmdir <directory>` | Make a directory, or remove an empty one |
| `cat <file>` | Print the contents of a file |
| `write <file> <text>` | Create or overwrite a file |
| `cp <src> <dst>` | Copy a file, also into a directory |
| `mv <old> <new>` | Rename a file or directory, or move it into another directory. Between two disks a file is copied and then deleted |
| `touch <file>` | Create an empty file on OMGFS if it does not already exist |
| `rm <file>` | Delete a file from OMGFS |
| `df` | Show how much of each disk that is mounted is in use |
| `mount [<partition> [<directory>]]` | Show what is mounted, or mount a partition, such as `sdb1`: in the directory, or below `/media` with its label for a name |
| `umount <directory>` | Write what is left and take a volume out again |
| `edit [file]` | Open **OMG Edit** (optionally loading or creating `<file>`) |
| `run <file.omg>` | Execute an OMG script from OMGFS on **OMG-VM 2.0** (CLI or live **OMG App** canvas) |
| `<program> [arguments] [&]` | Run a compiled program from the current directory or `/bin` ([Programs](#programs)), such as `about`; `run <program>` does the same. `Ctrl+C` stops it, and `Ctrl+Shift+C` one that takes over the keyboard |
| `eval <code>` | Evaluate an inline OMG snippet directly on **OMG-VM 2.0** |
| `ps` | Show all preemptive kernel tasks (`PID`, state, ticks, name). With several processor cores `RUN/2` is a task that runs on core 2 |
| `kill <pid>` | Terminate a program or a background task (PID 0 `kernel/wm` is protected) |
| `mem` | Inspect E820 physical RAM pages, coalescing kernel heap stats and the closed files kept in memory |
| `lscpu` | Display real CPUID vendor, brand string, calibrated MHz, and CPU feature flags; with several processor cores also how busy each one is and how long it waited for the kernel |
| `lspci` | List all PCI devices (`B:D.F`, `VID:DID`, vendor, class, IRQ) |
| `acpi` | List the ACPI tables, the processors and the interrupt controllers that they name, and say whether the machine can switch itself off |
| `lsusb` | List what is plugged into USB, and where the pointer is |
| `lsdisk` | List the disks: how each is connected, its model and size, which one has the files, and the partitions |
| `net` | Show the network card, the link, the address and where it comes from, and how much was sent and received |
| `net <address>/<bits> [gateway] [dns]` | Use this address from now on, such as `net 192.168.1.20/24 192.168.1.1 192.168.1.1`, or the same with IPv6. What the file says about the other kind stays. `net dhcp` leaves everything to the network again. Both write `/etc/network` |
| `arp` | List the neighbours whose Ethernet address is known |
| `sockets` | List what listens and what is connected, how many bytes wait there to be read and to be acknowledged, and whose it is |
| `ping <name> [count]` | Send echo requests, one a second (default 4), and show how long each answer took. Takes a name or an address |
| `host <name>` | Look up the address of a name |
| `e820` | Dump the BIOS INT 15h E820 physical memory map |
| `cpu` / `info` | Display combined CPU, uptime, RDTSC, VBE framebuffer, and mouse wheel status |
| `uptime` | Show formatted uptime (`h m s`), PIT ticks, and preemptive context switches |
| `date` | Show current CMOS RTC date and time |
| `audio` | Show the sound card (HD Audio codec, outputs and gaps in the sound, or Sound Blaster 16 DSP version & DMA IRQ count) or the PC speaker fallback, and play a polyphonic C-major test chord |
| `beep [hz]` | Play a tone via the synth/speaker (default `660` Hz, clamped to `100`–`4000` Hz) |
| `theme [0..3]` | Switch desktop wallpaper theme (`0` Nebula, `1` Synthwave, `2` Matrix, `3` Solar; cycles if omitted) |
| `synth` / `calc` / `3d` / `paint` / `snake` / `files` / `sysmon` | Launch desktop apps directly from the shell |
| `clear` | Clear terminal output |
| `reboot` | Restart the machine, through the reset register of the ACPI tables or else the keyboard controller |
| `shutdown` / `halt` | Switch the machine off. The power button does the same. A machine that cannot switch itself off says when it is safe to do so |

### 2. OMG Edit

Syntax-highlighted multi-line code and text editor (any text file up to 64 KiB) highlighting OMG keywords, string literals, numeric literals, and `#` comments, with line numbers, live `Ln, Col` indicator, mouse click-to-position cursor, IntelliMouse wheel scrolling, `Ctrl+C` (copy current line) / `Ctrl+V` (paste from shared clipboard), `Arrow` / `Home` / `End` / `Tab` (4 spaces) / `Backspace` / `Delete` editing, and a live output pane at the bottom:

- **Save (`Ctrl+S`)** — writes the buffer to the disk and plays a confirmation chime.
- **Run (`Ctrl+R`)** — executes the open buffer directly in **OMG-VM 2.0** (streaming `emit` output into the bottom pane or opening the live **OMG App** canvas for `gfx_*` scripts).
- **New** — opens a fresh `untitled.omg` template.

### 3. OMG Files

Visual file manager with color-coded `DIR` / `OMG` / `TXT` badges, filenames, and byte sizes, with mouse wheel and keyboard navigation (`Up`/`Down`/`PageUp`/`PageDown`/`Enter`, and `Backspace` to go up a directory). Click a selected directory to go into it. Select any file and click **Open** (opens in OMG Edit), **Run** (executes in OMG Terminal / OMG App), **Delete**, or **Refresh**.

### 4. System Monitor (`SysMon`)

Real-time 3-tab hardware and kernel telemetry dashboard driven by the preemptive `sys/sysmond` background daemon:

- **Overview** — real CPUID processor model + calibrated MHz, `HD Audio` / `SB16 DMA` / `PC Spkr` audio badge, **E820 Physical RAM** and **Kernel Heap** gauges, uptime & preemptive context-switch counters, 64-sample live activity sparkline, and the live kernel task table (`PID`, `RUN`/`RDY`/`SLP`/`DED`, ticks, task name).
- **PCI Bus** — scrollable inventory of all discovered PCI devices (`B:D.F`, `VID:DID`, vendor name, class description, IRQ).
- **E820 Map** — scrollable BIOS physical memory map (`BASE`, `SIZE`, `Usable`/`Reserved`/`ACPI`/`Other`).

### 5. OMG Paint

Interactive `320×220` pixel-art studio featuring a 16-color retro palette, 5 drawing tools (**Pen** freehand with smooth line interpolation, iterative heap-stack 4-way **Flood Fill**, **Line**, **Rect**, and **Circ** with live drag previews), **1px / 3px / 6px** brush sizes, **Clear**, and persistent **Save / Load** to `art.pic` on OMGFS (compact 4-bit indexed `"OPIC"` format, `35,208` bytes — survives reboot!).

### 6. OMG Snake

Playable `22×16` arcade game with live **SCORE** and **BEST** counters (high scores persist across reboots in `snake.hi` on OMGFS), progressive speed scaling, and sound effects when eating apples or crashing. Control with **Arrow keys** or **WASD**, and restart with **R**, **Enter** (on game over), or the **Restart** button.

### 7. OMG Synth

4-voice polyphonic synthesizer on HD Audio or a Sound Blaster 16 (with automatic PC speaker fallback) featuring:

- **Waveforms:** **Sine**, **Square**, **Saw**, and **Triangle** (clickable or keys `1`–`4`)
- **Built-in Sequencer Presets:** **Chime**, **Ode**, **Space**, and **Arcade**, plus **Stop** (`Space`)
- **Live 128-Sample Oscilloscope:** real-time `11 kHz` waveform display and active voice readout (`Voices: N/4`) with an `HD Audio` / `SB16 DMA` / `PC Spkr` hardware status badge
- **Interactive 2-Octave Piano Keyboard:** `C4`–`B5` (14 white + 10 black keys), clickable with the mouse or playable on the computer keyboard (`A W S E D F T G Y H U J K O L P`)

### 8. OMG Calc

Programmer calculator with a simultaneous multi-base LCD readout showing **Decimal**, **32-bit Hexadecimal (`0x...`)**, and **16-bit nibble-grouped Binary**, controlled via a 5×5 clickable button grid or keyboard (`0`–`9`, `+`, `-`, `*`, `/`, `%`, `&`, `|`, `^`, `<` for `<<`, `>` for `>>`, `=`/`Enter`, `Backspace`, `C`/`Esc`).

### 9. OMG 3D

Real-time bare-metal fixed-point software 3D renderer featuring:

- **3 Interactive Meshes:** **Cube**, **Octahedron**, and **Hexagonal Prism** (toolbar buttons or keys `1`–`3`)
- **Solid & Wireframe Modes:** backface-culled, directional-lit, painter's-algorithm depth-sorted scanline triangles or glowing neon wireframe (`W`)
- **3D Perspective Starfield & Controls:** 48-star moving starfield, live **FPS** counter, **Auto-spin** toggle (`Space`), and smooth click-drag or arrow-key orbit rotation

### 10. OMG App (`OMG App Canvas`)

Live graphical application host (`64×64` up to `384×260×32bpp`) automatically opened whenever an OMG-VM 2.0 script invokes `gfx_open(...)`. Displays the script title, canvas dimensions, and a red **Stop** button, blits each frame with hardware-accelerated scanline copies, forwards live mouse coordinates/buttons and keyboard input back to the running script, and stops cleanly on **Stop**, `[X]`, or **`Esc`**.

---

## Embedded OMG-VM 2.0 Scripting & 36 OS Builtins

OMG-OS 2.0 includes a zero-leak, arena-backed **OMG-VM 2.0** interpreter (`tools/os/kernel/omg_vm.omg`) that executes OMG scripts directly inside the kernel — runnable from `OMG Terminal` (`run` / `eval`), `OMG Edit` (`Ctrl+R`), and `OMG Files` (**Run**).

**Supported language subset:** `;;;omg` header, `alloc`, `proc` (recursion up to depth 32), `return`, `if`/`elif`/`else`, `loop`, `break`, `continue`, `emit`, `true`/`false`/`none`, `and`/`or`/`not`, decimal/hex (`0x...`)/binary (`0b...`)/octal (`0o...`) integers with `_` digit separators, booleans, strings, `:=`, `+=`, `-=`, `*=`, arithmetic (`+`, `-`, `*`, `/`, `//`, `%`), bitwise (`&`, `|`, `^`, `~`, `<<`, `>>`), comparisons (`==`, `!=`, `<`, `<=`, `>`, `>=`), a 200,000-step guard for CLI scripts, and a 2,000,000-step per-frame budget for graphical canvas scripts (reset on every `gfx_present()`).

### System, I/O & Utility Builtins (13)

| Builtin | Description |
| ------- | ----------- |
| `ticks()` | Current 100 Hz PIT timer tick count |
| `uptime()` | System uptime in whole seconds |
| `mem_free()` | Free physical RAM in bytes |
| `mem_total()` | Total physical RAM in bytes |
| `tasks()` | Number of active scheduler tasks |
| `files()` | Number of active files on OMGFS |
| `beep(hz, ms)` | Play a tone on HD Audio, or on the PC speaker without it, and sleep for its duration (`ms`, capped at 2 s) |
| `sleep(ms)` | Sleep preemptively via the kernel scheduler (capped at 5 s) |
| `read_file(name)` | Read a file from persistent OMGFS (`""` if not found) |
| `write_file(name, text)` | Write text persistently to OMGFS (`1` on success, `0` on failure) |
| `abs(x)` | Absolute value of integer `x` |
| `str(x)` | Convert integer, boolean, or string to string |
| `length(s)` | Length of string `s` in bytes |

### Dynamic Integer Array Builtins (4)

Arena-backed arrays (up to 64 arrays per eval, 32,768 total `i64` slots, zero heap leaks):

| Builtin | Description |
| ------- | ----------- |
| `arr_new(n)` | Allocate a zero-initialized `i64` array of length `n` (`0..16384`) and return its handle ID |
| `arr_len(id)` | Return the length of array `id` |
| `arr_get(id, idx)` | Read element `idx` of array `id` (`0` if out of bounds) |
| `arr_set(id, idx, val)` | Write `val` to element `idx` of array `id` and return `val` |

### Math, Color, Hardware & Audio Builtins (7)

| Builtin | Description |
| ------- | ----------- |
| `rand(hi)` | Pseudo-random integer in `0 .. hi-1` (xorshift64 seeded from RDTSC; `0` if `hi <= 0`) |
| `sin256(deg)` | Fixed-point sine of `deg` (degrees), scaled by `256` (`-256..+256`) |
| `cos256(deg)` | Fixed-point cosine of `deg` (degrees), scaled by `256` (`-256..+256`) |
| `rgb(r, g, b)` | Pack clamped `0..255` RGB channels into a `0x00RRGGBB` 24-bit color integer |
| `cpu_mhz()` | PIT/RDTSC calibrated CPU speed in MHz |
| `pci_count()` | Number of PCI devices discovered during boot bus scan |
| `synth_play(hz, ms, wave)` | Trigger a non-blocking polyphonic note (`wave`: `0`=Sine, `1`=Square, `2`=Saw, `3`=Tri) on the sound card (or PC speaker fallback) |

### Live Graphical Canvas Builtins (12)

Hosted in the **OMG App** window (`64×64` up to `384×260×32bpp`):

| Builtin | Description |
| ------- | ----------- |
| `gfx_open(title, w, h)` | Open/resize the live **OMG App** canvas window (`64..384` × `64..260`) |
| `gfx_clear(col)` | Fill the entire canvas with `0x00RRGGBB` color `col` |
| `gfx_pixel(x, y, col)` | Plot a single pixel at `(x, y)` |
| `gfx_rect(x, y, w, h, col)` | Draw a clipped filled rectangle (`__memset32` accelerated) |
| `gfx_line(x0, y0, x1, y1, col)` | Draw a clipped Bresenham line |
| `gfx_circle(cx, cy, r, col)` | Draw a clipped filled circle |
| `gfx_text(x, y, val, col)` | Draw text (or formatted integer/bool) using the 8×12 bitmap font |
| `gfx_present()` | Blit the canvas to the desktop, poll mouse/keyboard events, sleep 1 tick, and reset per-frame step budget (`1` running, `0` stopped) |
| `gfx_key()` | Pop the latest key code (`0` if none; `27` for `Esc`) |
| `gfx_mouse_x()` | Current mouse X coordinate relative to the canvas |
| `gfx_mouse_y()` | Current mouse Y coordinate relative to the canvas |
| `gfx_mouse_btn()` | Current mouse button bitmask (bit 0 = left, bit 1 = right) |

### Pre-Installed Starter Files

Every freshly built image has these files:

1. `readme.txt` — OMG-OS 2.0 welcome guide and command quick-reference
2. `hello.omg` — prints live uptime ticks and free physical RAM
3. `fib.omg` — recursive Fibonacci (`fib(15) = 610`, verified during boot self-test)
4. `primes.omg` — prime sieve up to 100
5. `melody.omg` — retro chiptune melody
6. `notes.txt` — scratchpad for testing ATA PIO disk persistence across reboots
7. `plasma.omg` — animated `240×160` retro plasma wave in the **OMG App** live canvas (`sin256`, `cos256`, `rgb`, `gfx_*`)
8. `mandelbrot.omg` — fixed-point (`scale = 256`) multi-color `240×180` Mandelbrot fractal renderer
9. `bounce.omg` — interactive `320×220` neon bouncing orbs with `arr_*` physics, mouse magnet attraction (`gfx_mouse_*`), and SB16 `synth_play` chimes
10. `sysinfo.omg` — full hardware/OS telemetry report (`cpu_mhz()`, `pci_count()`, RAM, tasks, OMGFS, uptime — also verified during boot self-test)
11. `bin/about` — a compiled program ([`programs/about.omg`](programs/about.omg)) that says where and when it runs (run by the boot self-test)
12. `bin/fetch` — a program that gets a file from the web ([`programs/fetch.omg`](programs/fetch.omg))
13. `bin/omg-install` — [the installer](install/README.md), and in `usr/lib/boot` what it writes to a disk: `bios.bin` and `bootx64.efi`, the boot loaders with the kernel, and `choose.bin` and `choose.efi`, which choose one of [two systems](update/README.md). On the disk with all of the system `unlock.img` is there too

---

## Running the Test Suite

Run the fast OMG-OS 2.0 build and binary disk-image verification suite (~40 seconds, zero Python/Node dependencies — verifies `--check`, default & custom `--kernel` builds, exact image sizes, MBR signature & partition table, Stage 2 bootloader, kernel entry stub & `< 2,040 KiB` size budget, OMGFS 3 and all starter files, read by a second program that knows only the description of the format, `image.omg` and `omgfs.omg`, the kernel's code for files as a Linux program (compared with a model, with thousands of power cuts, failing and hostile disks), Fixed VHD footer & checksum, and `run-qemu.sh` syntax + `-device sb16`):

```sh
tests/run.sh os
```

Boot it for real in QEMU with no window (~80 seconds; needs `qemu-system-x86_64` and OVMF, and skips itself without them). CI runs this on every pull request:

```sh
tests/run.sh os-boot
```

It drives one machine like a person would (boot, self-test, commands typed on the emulated keyboard, a file that is still there after `reboot`, `shutdown`), checks that tasks which misbehave are stopped and nothing else, that the desktop is on the screen, runs compiled OMG programs on a second machine (input, memory, three at once, and ones that reach for the kernel's memory) and on a third (files and directories, a full disk, and `omg` compiling a program that then runs), cuts machines off in the middle of writing and looks at their disks from outside, boots five differently built machines (32 MiB, 5 GiB, every CPU feature, a Q35 board with no sound card and a disk the kernel has no driver for, a PC without the 8254 timer), does the same with SATA and NVMe disks (the self-test, a file that survives a reboot, the right disk among several, a disk that reports errors), types on a USB keyboard and moves a USB mouse, unplugs one, starts from a USB stick and pulls it out and plugs it in again, starts the same image from UEFI on a board with nothing old on it, makes the kernel panic, and checks that a deliberately broken kernel is reported as a failure.

### Boot Self-Test

The kernel tests itself on every boot and prints one line per check on COM1, then a verdict. A check is skipped when what it needs is missing, such as a sound card:

```
[SELFTEST] ok   pmm
[SELFTEST] ok   preempt
[SELFTEST] skip omgfs-write
[SELFTEST] RESULT PASS ok=15 fail=0 skip=2
```

### Kernel Command Line

Under QEMU the kernel reads options, separated by spaces, from the `opt/omgos/cmdline` fw_cfg file:

```sh
tools/os/run-qemu.sh omgos.img -fw_cfg 'name=opt/omgos/cmdline,string=console=serial selftest=full'
```

| Option | Effect |
| ------ | ------ |
| `console=serial` | Every line OMG Terminal prints also goes to COM1, as `[TERM] ...` |
| `selftest=full` | The boot self-test may write to the disk (it creates, copies, renames and deletes files, and uses the space of the last two if nothing is there), cuts the power to a small filesystem in memory at every one of its writes, sets the clock chip to other years for a moment, and starts seven tasks that break the rules to see that each is stopped |
| `net=echo` | For tests: send back what arrives on UDP and TCP port 7, call whoever asks for it on UDP port 8, and look up the names that arrive on UDP port 9 |
| `net=deaf` | For tests: a network card that never interrupts |
| `init=none` | `/bin/init` is not started, if there is one |
| `terminal=root` | For tests: OMG Terminal takes commands also while `/bin/init` runs. All of them are root's |
| `cpus=2` | Use no more than two processor cores |
| `fault=panic` | Once the desktop is up, the kernel faults on purpose and panics |

There is no way to set them on real hardware or in VirtualBox yet.

### VirtualBox

On Windows with Oracle VirtualBox installed, enable the optional live headless hypervisor boot check (boots `omgos.vhd` via `run-vbox.ps1 -Headless`, verifies COM1 self-test output for real CPUID/MHz, PCI enumeration, PIT preemption, `OMG-VM fib.omg (rc=0) -> fib(15) = 610`, `OMG-VM sysinfo.omg (rc=0)`, `SB16: present=1`, `Desktop ready`, and valid framebuffer PNG capture):

```sh
OMG_OS_LIVE_BOOT=1 tests/run.sh os
```
