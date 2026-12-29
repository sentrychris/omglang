# OMG-OS 2.0

A **64-bit bare-metal x86-64 operating system** written **100% in OMG** — with **zero C compiler, zero NASM/GAS assembler, zero linker, and zero external bootloader**.

Running a single OMG script (`tools/os/build_os.omg`) uses OMG's own native x86-64 compiler backend to emit a flat 64-bit kernel binary from the kernel modules in `tools/os/kernel/`, assembles a 2-stage BIOS bootloader (16-bit Real Mode → VESA VBE 32-bit Linear Framebuffer → Unreal Mode loader → 32-bit Protected Mode → 4 GiB identity paging → 64-bit Long Mode) from raw opcodes, compiles a UEFI loader, also in OMG, formats a persistent 14 MiB **OMGFS 3** disk partition with a few files on it, and writes both a 20 MiB raw disk image (`omgos.img`) and a Microsoft Fixed VHD (`omgos.vhd`) ready to boot in **VirtualBox**, **QEMU**, or real x86-64 hardware.

OMG-OS runs **ordinary compiled OMG programs**: the ELF files that `omg --build` writes for Linux, each in ring 3 with an address space of its own (see [Programs](#programs)). One of them can be `omg` itself, which then compiles OMG programs on OMG-OS. Its [filesystem](#filesystem) has directories and files of any size, and losing power at any moment leaves it whole. The kernel has preemptive tasks on [several processor cores](#processor-cores), PS/2 and USB keyboards and mice, files on an IDE, SATA (AHCI), NVMe or USB disk, sound on HD Audio or a Sound Blaster 16 (or, one note at a time, on the PC speaker), and a [network](#network).

What people see of it are programs as well: the window server, the login screen, the shell of the desktop and the applications ([All of the system](#all-of-the-system)). Without them, the kernel shows a plain [console](#the-console).

---

## Quick Start

To see it without building anything, take `omg-os-VERSION.zip` from the
[releases](https://github.com/sentrychris/omglang/releases): a disk with all of the
system, and scripts that start it in QEMU and VirtualBox.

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

`--map` also writes `<prefix>.map`, the address of every kernel proc. `--add <file>[=path]` puts another file, or a directory with all that is in it, on the disk; it may be repeated. [`tools/os/image.omg`](image.omg) does the same with an image that exists already (see [Filesystem](#filesystem)).

`--size <MiB>` makes the disk larger than 20 MiB. `--asks <file>[=path]`, which may be repeated, puts a file into `/usr/lib/boot/unlock.img`, the small filesystem that asks for the password of an [encrypted disk](crypt/README.md); `build_system.omg` does that by itself.

#### All of the system

That disk has the kernel, its console and three programs. One with everything, the window server, the shell of the desktop, the applications, the command shell and the tools, comes from a second program:

```sh
bin/omg tools/os/build_system.omg omgos       # about 6 seconds
./tools/os/run-qemu.sh omgos.img -m 256M
```

It compiles the programs listed in [`tools/os/system.toml`](system.toml) and puts them on a disk of 1024 MiB, of which about 650 are used (`--size` changes that) together with the fonts, the services and the OMG toolchain. The kernel then starts `/bin/init`, which starts the desktop (see [`tools/init`](../init/) and [`tools/desktop`](../desktop/)). To put a program of yours on the disk, add a line to that file, or `--add FILE=bin/NAME`.

Both programs run on OMG OS too: `omg tools/os/build_os.omg` there makes a disk that starts, and `tests/run.sh os-self` checks that. In QEMU without KVM the plain disk takes 40 seconds and one with all of the system about eight minutes.

### 2. Boot in Oracle VirtualBox (Windows)

If you have an **OVA**, choose **File → Import Appliance** in VirtualBox,
select the file and start the imported machine. An unused full desktop disk
asks who will use the computer. Create your account there.

If you have a **VHD**, the launcher makes a VM with 512 MiB of RAM, VBoxVGA,
a PS/2 keyboard and mouse, PIIX4 IDE and Sound Blaster 16 audio.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/os/run-vbox.ps1 -VhdPath omgos.vhd
```

The machine stays in VirtualBox Manager as `OMG-OS-Live`. Start it there
next time. To run another disk, use `-VmName` with a new name. The launcher
leaves an existing machine alone.

For a boot check, `-Headless` gives the temporary VM a unique name by
default. It records the serial output and a screenshot with the options
below, then removes the VM and keeps the disk. Choose unused filenames
for both outputs. The guest can write to the disk, so use a copy if
you need to preserve its contents.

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

An adapter can be plugged in and pulled out while the system runs, and so can a phone that shares its connection (on Android the setting is called USB tethering). It can be on [any USB controller](#usb-controllers), directly or behind a hub, and has to follow one of the standards for this:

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

To find out how it gets on with a computer, start it [from a stick](stick/README.md): it runs in memory, never writes to the computer's own disks, and leaves a report on the stick.

`omgos.img` is a raw disk image with an MBR partition table that starts both ways: from a legacy BIOS (or a UEFI firmware's CSM), with VESA VBE 32bpp graphics at the size that the screen says it has, else the largest one of its shape, else 1024x768, and from UEFI, through `\EFI\BOOT\BOOTX64.EFI` on its second partition. Secure Boot has to be off, because that file is not signed. A PC whose chipset has the old 8254 timer switched off, which is common with UEFI, gets its clock from the processor's own timer. UEFI has been tried in QEMU and on [one laptop](../../docs/handoff/disks-and-devices.md#the-first-laptop). Keyboards and mice can be on PS/2 or on USB, behind hubs too, if the PC has an xHCI (USB 3) controller, as nearly all have since about 2012; on older ones the BIOS may make a USB keyboard look like a PS/2 one. `lsusb` in the terminal lists what is plugged in. The USB driver has run in QEMU, and on that laptop with a stick; slow devices behind a USB 2.0 hub in particular are untested, because QEMU has no such hub. On an x86-64 machine, write `omgos.img` directly to a spare disk or USB flash drive (e.g., `dd if=omgos.img of=/dev/sdX bs=1M status=progress` on Linux — **double-check `/dev/sdX` carefully**, as writing to the wrong device destroys data!). If SB16 ISA hardware is not present, audio falls back seamlessly to the PC speaker.

Files are kept on the disk that holds the image, if that is an IDE disk, a SATA disk whose controller is in AHCI or IDE mode, an NVMe disk, a USB stick or USB disk on [any USB controller](#usb-controllers), or a disk of a virtual machine, virtio or virtio SCSI. Their sectors can have 512 or [4096 bytes](#disks-with-sectors-of-4096-bytes), those of an IDE or SATA disk only 512. The disk can also be [behind Intel's VMD](#disks-behind-intels-vmd). There is no driver for RAID: from a volume of several disks the system starts but shows no files and saves none. `lsdisk` in the terminal says what was found.

A stick can be pulled out while the system runs. Then saving says that it failed, and once the stick is plugged in again, into any port, its files can be used as before. Wait until saving has finished before you pull it out. The same goes for the card in a card reader; what was going to the old card is never written to the new one. Of a reader with several slots only the first is used. Another stick with OMGFS on it takes the place of one that is gone, but a disk that was there all the time does not. When the system starts, it looks for its files on USB only if no other disk holds the same kernel, because sticks take a second or so to turn up.

Other disks are only read, to see whether they hold OMGFS and how they are divided, until somebody [mounts](#disks-from-other-systems) them or [installs](#5-install-it-on-a-disk) on them. The partitions of USB sticks are mounted by themselves. `reboot` and `shutdown` let the disks finish first. The drivers for NVMe and for USB have run on one laptop, those for SATA and virtio in QEMU only.

### 5. Install It on a Disk

`Install OMG OS` in the list of programs, or `admin omg-install` in the terminal, puts the system on another disk of the computer, which then starts by itself, from a BIOS and from UEFI. It shows all disks and what is on them, and **everything on the chosen one is lost**, unless you let it use only the space that is free there. Then it lives [beside Windows or Linux](install/README.md#beside-another-system), and the computer asks at the start which one you want. Nobody has tried that on a real computer yet, so make a backup first. On Linux the same program makes an image file of any size. [`install/README.md`](install/README.md) says how it works and what keeps the other disks safe. Installing is tested in QEMU, and was done on [one real laptop](../../docs/handoff/disks-and-devices.md#the-first-laptop).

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
| [`tools/os/firmware/`](firmware/) | `omg-start`: which system the firmware of the computer starts: see its [README](firmware/README.md) |
| [`tools/os/foreign/`](foreign/) | `omg-mount`, which reads the disks of Windows (NTFS, BitLocker), Linux (ext4, btrfs, XFS, LUKS, LVM) and Macs (APFS, HFS+): see its [README](foreign/README.md). It runs on Linux too |
| [`tools/os/install/`](install/) | The installer `omg-install`, for a disk of the computer or an image file: see its [README](install/README.md) |
| [`tools/os/sticks/`](sticks/) | `omg-sticks`, which opens, ejects and erases USB sticks: see its [README](sticks/README.md) |
| [`tools/os/update/`](update/) | `omg-update`, update files and the keys that sign them, and the record of which system starts: see its [README](update/README.md) |
| [`tools/os/crypt/`](crypt/), [`tools/os/unlock/`](unlock/) | Encrypted disks: LUKS2, the passwords and `omg-disk`, and the program that asks for the password when the computer starts: see their [README](crypt/README.md) |
| [`tools/os/build_update.omg`](build_update.omg) | Makes keys, and update files from the image of a system |
| [`tools/os/kernel/trial.omg`](kernel/trial.omg) | A new system that has to prove itself, and `/dev/watchdog` |
| [`tools/os/kernel/hal.omg`](kernel/hal.omg) | Hardware Abstraction Layer: `BootInfo` & E820 parsing, COM1 serial (`0x3F8`) logging, 8259A dual PIC remapping, 256-entry 64-bit IDT, turning interrupts off and on together with the kernel lock, 100 Hz PIT timer, CMOS RTC, non-blocking PC speaker (`beep_start`), formatting utilities, and reboot/shutdown |
| [`tools/os/kernel/klog.omg`](kernel/klog.omg) | The kernel's log: what goes to COM1, kept in memory for `/dev/kmsg` |
| [`tools/os/kernel/laststop.omg`](kernel/laststop.omg) | How the machine stopped the last time: the log of the kernel before this one |
| [`tools/os/kernel/timing.omg`](kernel/timing.omg) | Microsecond waits and time limits from the time stamp counter, usable before interrupts are on. The clock as a straight line over it, compared with the ticks twice a second |
| [`tools/os/kernel/pmtimer.omg`](kernel/pmtimer.omg) | The timer of ACPI, which says how fast the processor counts and how long a tick of its own timer is, also on a virtual machine that does not run all the time |
| [`tools/os/kernel/walltime.omg`](kernel/walltime.omg) | The steady clock and the time of day, how one is steered and the other set, and the clock chip |
| [`tools/os/kernel/vdso.omg`](kernel/vdso.omg) | The clock that programs read without a system call, as on Linux: a page that says what time it is, and a small library that reads it (`[vvar]` and `[vdso]`) |
| [`tools/os/kernel/adjtime.omg`](kernel/adjtime.omg) | `clock_settime`, `settimeofday`, `adjtimex` and `clock_adjtime`: how fast the clock goes, leap seconds |
| [`tools/os/kernel/cpu.omg`](kernel/cpu.omg) | CPU control: privileged instructions raw mode has no intrinsic for (`rdmsr`, `wrmsr`, `cr0`, `cr4`, `ltr`, `fxsave`, `xsave`, `xsetbv`, `rdrand` and the like), assembled into one page at boot; the x87, SSE, AVX and AVX-512 registers of programs; the kernel's GDT and TSS; the `SYSCALL` entry point |
| [`tools/os/kernel/pmm.omg`](kernel/pmm.omg) | Physical memory: a bitmap of 4 KiB pages made from the firmware's E820 map, up to 512 GiB. Programs and the kernel get memory above 4 GiB first, devices always below |
| [`tools/os/kernel/heap.omg`](kernel/heap.omg) | The kernel's own memory in any size (`kmalloc`, `kcalloc`, `kfree`), aligned to 16 bytes. It takes the same time however much is given out, grows by whole pages when it is full, and gives them back |
| [`tools/os/kernel/tasklock.omg`](kernel/tasklock.omg) | Locks for tasks, which sleep until it is their turn: the one of the filesystem and one for each disk |
| [`tools/os/kernel/mem_sched.omg`](kernel/mem_sched.omg) | Up to 1024 tasks, with 16 KiB of stack each, and one idle task for each core: starting and ending them, changing from one to another (on IRQ 0 and `__yield`), `sched_wait` and `sched_wake` to sleep until something happens |
| [`tools/os/kernel/idle.omg`](kernel/idle.omg) | How deeply a core sleeps that has nothing to do, how the processor chooses its speed, and `/proc/idle`, which says what comes of it |
| [`tools/os/kernel/turns.omg`](kernel/turns.omg) | Who runs next: each task has a clock of its own that runs while it does, faster the nicer it is, and the one furthest behind is next. Also who wakes up when |
| [`tools/os/kernel/urgent.omg`](kernel/urgent.omg) | Tasks that have to run at once, `SCHED_FIFO` and `SCHED_RR`: they go before all others, and on each core have no more than 950 ms of a second while others wait |
| [`tools/os/kernel/vmm.omg`](kernel/vmm.omg) | Virtual memory: the kernel's page tables (nothing is both writable and executable, page 0 is absent), mapping and unmapping 4 KiB pages, kernel stacks with guard pages |
| [`tools/os/kernel/lapic.omg`](kernel/lapic.omg) | The 100 Hz clock from the processor's own timer (local APIC), for PCs whose 8254 timer is switched off |
| [`tools/os/kernel/apart.omg`](kernel/apart.omg) | Programs without the kernel in their page tables, for processors with Meltdown: the way in and out that changes the tables |
| [`tools/os/kernel/guesses.omg`](kernel/guesses.omg) | What processors guess (Spectre) and leave behind (MDS), what is done against it, and what `/sys` says about that |
| [`tools/os/kernel/fault.omg`](kernel/fault.omg) | CPU exceptions: ends the task that faulted, or stops the machine with a panic report on COM1 and on the screen |
| [`tools/os/kernel/drivers.omg`](kernel/drivers.omg) | PS/2 Keyboard (IRQ 1, Scancode Set 1 + `E0` extended keys + Shift/Ctrl/Alt/CapsLock), PS/2 Mouse (IRQ 12, 3-byte & 4-byte Microsoft IntelliMouse scroll-wheel packet decoder), ATA PIO Primary Master (LBA28 R/W, as many sectors at a time as the disk offers, cache flush) |
| [`tools/os/kernel/ps2.omg`](kernel/ps2.omg) | Setting up the controller for PS/2 keyboards and mice, which a firmware may have left in any state, and asking it by the clock until its interrupts come |
| [`tools/os/kernel/hw_ext.omg`](kernel/hw_ext.omg) | Extended bare-metal hardware drivers: real **CPUID** vendor/brand/feature detection, **PCI Configuration Space** bus enumerator (`0xCF8`/`0xCFC`, all 256 buses, up to 128 devices), **Sound Blaster 16** ISA DMA Channel 1 driver (base `0x220`, IRQ 5, 11,025 Hz 8-bit auto-init PCM), and the notes of the kernel itself, four at once |
| [`tools/os/kernel/pci.omg`](kernel/pci.omg) | What PCI drivers share: finding a device by id or class, BAR addresses (also above 4 GiB), switching a device on, DMA memory, and interrupt lines with several handlers |
| [`tools/os/kernel/acpi.omg`](kernel/acpi.omg) | The firmware's ACPI tables: finds and checks them, lists processors and interrupt controllers, switches the machine off, restarts it, and takes the power button |
| [`tools/os/kernel/handover.omg`](kernel/handover.omg) | What firmware may leave switched on: lines of the I/O APICs, and IOMMUs (Intel VT-d, AMD) |
| [`tools/os/kernel/cores.omg`](kernel/cores.omg) | More than one processor core: starts the others, waits for the kernel lock, and passes work and the clock from one core to another ([Processor Cores](#processor-cores)) |
| [`tools/os/kernel/random.omg`](kernel/random.omg) | Random numbers nobody can predict, for what a network must not be able to guess: `RDRAND` where the CPU has it and the timing of interrupts, stretched with ChaCha20 (no outside review) |
| [`tools/os/kernel/msi.omg`](kernel/msi.omg) | Interrupts that PCI devices send as messages (MSI, MSI-X), and waiting for them: a task that waits for a disk sleeps, and the driver goes on by looking when they get lost |
| [`tools/os/kernel/irqs.omg`](kernel/irqs.omg) | How often each device has interrupted which processor core: `/proc/interrupts` and the line `intr` of `/proc/stat` |
| [`tools/os/kernel/ahci.omg`](kernel/ahci.omg) | SATA disks behind AHCI controllers: every port of every controller, DMA with 28-bit and 48-bit sector numbers, retries, and recovery when a disk stops answering |
| [`tools/os/kernel/hda.omg`](kernel/hda.omg) | HD Audio, the sound of PCs made after 2004: 48,000 Hz 16-bit stereo to every analog output of the first codec that has one, for the kernel's own notes and for a program. The loudspeakers are silent while something is plugged into a socket for headphones. Fed from the timer tick, so it needs no interrupt. Tested in QEMU, and its way through a codec against the published descriptions of about 1,000 real ones. On real hardware it plays on one notebook, an Asus X1500E; that was before it knew of sockets. Left out: HDMI and digital outputs, more than two channels, and what only one maker's laptops need |
| [`tools/os/kernel/hda_in.omg`](kernel/hda_in.omg) | Recording with HD Audio: the way from the microphone that is plugged in, or else the one that is built in, or else a line input, to a program. Tested in QEMU, whose microphone hears nothing, and never on real hardware. Left out: microphones that are wired to the chipset and not to the codec, as in many newer notebooks |
| [`tools/os/kernel/pcm.omg`](kernel/pcm.omg) | What all sound cards have in common: which there are, and for each a ring of samples between a program and the hardware, and another one for its microphone |
| [`tools/os/kernel/sound.omg`](kernel/sound.omg) | The sound cards as files for programs, `/dev/dsp`, `/dev/dsp1` and so on: who has one, playing and recording, other rates and formats, and the requests of `ioctl` |
| [`tools/os/kernel/nvme.omg`](kernel/nvme.omg) | NVMe disks: every namespace of every controller whose sectors have 512 or 4096 bytes, one pair of queues, retries, a restart when a controller stops answering, and the notice it wants before the power goes |
| [`tools/os/kernel/vmd.omg`](kernel/vmd.omg) | [Disks behind Intel's VMD](#disks-behind-intels-vmd): finds what is on the buses that only such a device leads to, gives everything there its place, and passes interrupts on |
| [`tools/os/kernel/virtio.omg`](kernel/virtio.omg) | What all virtio devices have in common: their registers in both dialects (1.x and legacy), features, queues |
| [`tools/os/kernel/virtio_blk.omg`](kernel/virtio_blk.omg) | Virtio disks: one command at a time, retries, a restart when a disk stops answering |
| [`tools/os/kernel/virtio_scsi.omg`](kernel/virtio_scsi.omg) | What is different for the disks at a virtio SCSI controller, as Proxmox uses it: how a command and its answer look, and finding the disks |
| [`tools/os/kernel/virtio_rng.omg`](kernel/virtio_rng.omg) | Random numbers from the host of a virtual machine, taken in once at the start |
| [`tools/os/kernel/xhci.omg`](kernel/xhci.omg) | USB controllers (xHCI): starting them, taking them over from the firmware, their rings and ports |
| [`tools/os/kernel/usb_old.omg`](kernel/usb_old.omg) | USB controllers from before xHCI: an xHCI controller in software in front of them, so that the drivers of the devices need not know. Cuts transfers into pieces, gives devices their addresses, and shares out the time for interrupts |
| [`tools/os/kernel/old_iso.omg`](kernel/old_iso.omg) | Isochronous transfers on these: the moment for each packet of sound or of a webcam, and what became of it |
| [`tools/os/kernel/ehci.omg`](kernel/ehci.omg) | EHCI, for fast devices, and for slow ones behind a hub that translates |
| [`tools/os/kernel/ehci_iso.omg`](kernel/ehci_iso.omg) | Their rows in EHCI's lists, also for slow devices behind a hub that translates |
| [`tools/os/kernel/ohci.omg`](kernel/ohci.omg) | OHCI, for slow devices, beside EHCI in PCs with a chipset from AMD, ATI or NVIDIA |
| [`tools/os/kernel/uhci.omg`](kernel/uhci.omg) | UHCI, for slow devices, beside EHCI in PCs with a chipset from VIA, or from Intel before 2009 |
| [`tools/os/kernel/usb.omg`](kernel/usb.omg) | USB devices: the task `sys/usbd` finds them, also behind hubs, gives them an address, asks what they are, and notices when they are unplugged |
| [`tools/os/kernel/usb_hid.omg`](kernel/usb_hid.omg) | USB keyboards (boot protocol, key repeat, Caps Lock light), mice and tablets, and the keys for volume, playing and the like on keyboards and headsets (from their report descriptors) |
| [`tools/os/kernel/usb_disk.omg`](kernel/usb_disk.omg) | USB sticks and disks (bulk-only transport, SCSI commands): retries, starting over when the two sides disagree, giving up when it is silent, and being pulled out |
| [`tools/os/kernel/usb_uas.omg`](kernel/usb_uas.omg) | [USB disks that take several commands at a time](#fast-usb-disks) (UASP), and going back to the older way when one gets into trouble |
| [`tools/os/kernel/usb_net.omg`](kernel/usb_net.omg) | Network adapters on USB and phones that share their connection: which standard one follows (ECM, NCM or RNDIS), its transfers, news about its cable, and putting right what went wrong |
| [`tools/os/kernel/usb_rndis.omg`](kernel/usb_rndis.omg) | The messages of RNDIS, which phones want to be set up with |
| [`tools/os/kernel/usb_sound.omg`](kernel/usb_sound.omg) | Headsets, loudspeakers and adapters on USB (USB Audio 1.0 and 2.0): the way through a device, the best of its settings, its volume, and its own clock |
| [`tools/os/kernel/usb_mic.omg`](kernel/usb_mic.omg) | Their microphones, and those that are a device of their own |
| [`tools/os/kernel/usb_files.omg`](kernel/usb_files.omg) | USB devices for programs: what a device says about itself, a line of transfers for each endpoint, and mending it after an error or when something is called off |
| [`tools/os/kernel/usb_iso.omg`](kernel/usb_iso.omg) | Isochronous transfers for programs, in which webcams send their pictures: a packet in each interval, and what became of every one |
| [`tools/os/kernel/usb_calls.omg`](kernel/usb_calls.omg) | What programs ask of a device that they have open, with the numbers and records of Linux (`usbdevfs`) |
| [`tools/os/kernel/usb_tree.omg`](kernel/usb_tree.omg) | Which devices there are, in `/dev/bus/usb` and `/sys/bus/usb`, and news when one comes or goes |
| [`tools/os/kernel/kinds.omg`](kernel/kinds.omg) | The kinds of filesystems: for each a table of the procs that open, name, read and change files on such a volume, which the rest of the kernel calls |
| [`tools/os/kernel/writes.omg`](kernel/writes.omg) | Writing to disks in the background: a queue for each disk and the task `sys/writer` that empties it, in an order that keeps every state of the files whole |
| [`tools/os/kernel/disk.omg`](kernel/disk.omg) | The list of disks, whichever driver runs them, finding the one that has the files, and `disk_read` / `disk_write` for the file system |
| [`tools/os/kernel/guest.omg`](kernel/guest.omg) | OMG OS from a stick, as a [guest](stick/README.md) on somebody's computer: the disk in memory, and what may be written to at all |
| [`tools/os/kernel/checksum.omg`](kernel/checksum.omg) | CRC-32C, with the processor's instruction for it where there is one, and the hash of names |
| [`tools/os/kernel/fstree.omg`](kernel/fstree.omg) | The tree of **OMGFS 3**, in which everything about files is: finding, changing and removing items, blocks that are never written over, and the commit that makes all of it permanent |
| [`tools/os/kernel/fsfree.omg`](kernel/fsfree.omg) | Which blocks of a volume are free, a bit for each, in groups that are read when they are needed |
| [`tools/os/kernel/held.omg`](kernel/held.omg) | A volume as it was at one moment, for a program that reads all of it while others go on writing: [`fsck`](check/README.md) |
| [`tools/os/kernel/fsents.omg`](kernel/fsents.omg) | What is known about files and directories, their names, and removing them in steps |
| [`tools/os/kernel/fsattrs.omg`](kernel/fsattrs.omg) | Extended attributes on those volumes: small things that programs keep with a file, each under a name |
| [`tools/os/kernel/fsdisk.omg`](kernel/fsdisk.omg) | OMGFS volumes as a whole: mounting, room, commits, and what happens when the disk refuses one |
| [`tools/os/kernel/files.omg`](kernel/files.omg) | Open files with their pages in memory: reading ahead, writing to new blocks, and giving memory back |
| [`tools/os/kernel/atimes.omg`](kernel/atimes.omg) | When files were used last: what counts as use, and how it gets to the disk without making it write each time |
| [`tools/os/kernel/fs.omg`](kernel/fs.omg) | Files and directories for programs and the rest of the kernel, on whatever volume they are: paths, links, names, removing and renaming |
| [`tools/os/kernel/fs_test.omg`](kernel/fs_test.omg) | The self-test of the filesystem |
| [`tools/os/kernel/fat.omg`](kernel/fat.omg) | FAT32, FAT16 and FAT12, for disks that other systems use too: the order in which changes are written, long names, and directories, which are read when somebody looks into them |
| [`tools/os/kernel/exfat.omg`](kernel/exfat.omg) | What is different on exFAT disks: the map of clusters in use, files in one piece, and entries that take several slots with a checksum |
| [`tools/os/kernel/mount.omg`](kernel/mount.omg) | Partition tables (MBR with logical partitions, GPT), which volume is at which directory, and the task `sys/diskd`, which finishes the changes on FAT disks a second or so after the last one |
| [`tools/os/kernel/remount.omg`](kernel/remount.omg) | Mounted volumes that nobody writes to any more, or again, and what is on the disk when somebody has repaired it meanwhile |
| [`tools/os/kernel/crypt.omg`](kernel/crypt.omg) | Encrypted partitions as disks, `/dev/crypt`, and the system that waits for its password |
| [`tools/os/kernel/aes.omg`](kernel/aes.omg) | AES-256-XTS, with the processor's instructions or without them |
| [`tools/os/kernel/blockdev.omg`](kernel/blockdev.omg) | Disks and partitions as files (`/dev/sda`, `/dev/nvme0n1p2`), and what `/proc/partitions` and `/sys/block` say about them |
| [`tools/os/kernel/blocktree.omg`](kernel/blocktree.omg) | Disks and partitions in `/sys/block`, `/sys/class/block` and `/sys/dev/block`, as `lsblk` reads them |
| [`tools/os/kernel/e1000.omg`](kernel/e1000.omg) | Intel gigabit Ethernet driver: 82540EM, 82545EM, 82544GC, 82574L and the ones in Intel's chipsets, interrupt driven, 128 receive and 256 send buffers |
| [`tools/os/kernel/igb.omg`](kernel/igb.omg) | The same for Intel's cards with several queues: 82576, I210, I350 and others |
| [`tools/os/kernel/realtek.omg`](kernel/realtek.omg) | Realtek's: RTL8139C+, RTL8169, RTL8168 and others |
| [`tools/os/kernel/virtio_net.omg`](kernel/virtio_net.omg) | Virtio network card, interrupt driven, 128 receive and 128 send buffers |
| [`tools/os/kernel/card.omg`](kernel/card.omg) | The network card in use, whichever driver it has |
| [`tools/os/kernel/ifaces.omg`](kernel/ifaces.omg) | The places where packets leave and come in: the machine itself (`lo`), the network card (`eth0`) and those that programs have made |
| [`tools/os/kernel/routes.omg`](kernel/routes.omg) | Our addresses with IPv4, and which way a packet goes |
| [`tools/os/kernel/routes6.omg`](kernel/routes6.omg) | The same way for IPv6, as far as programs have set it |
| [`tools/os/kernel/rules.omg`](kernel/rules.omg) | Several tables of routes, and which of them counts for which packet |
| [`tools/os/kernel/net.omg`](kernel/net.omg) | The network interface: the `sys/netd` task that takes frames from the card, counters, the lock of the network code |
| [`tools/os/kernel/ip.omg`](kernel/ip.omg) | ARP with a cache, IPv4, UDP sockets, and packets to the machine itself |
| [`tools/os/kernel/sockets.omg`](kernel/sockets.omg) | All sockets of the network, and how one is found among very many: by port, and by both ends of a connection |
| [`tools/os/kernel/icmp.omg`](kernel/icmp.omg) | ICMP: answers pings, reports closed ports, tells the socket whose packet did not arrive, and the sockets of `ping` |
| [`tools/os/kernel/rawip.omg`](kernel/rawip.omg) | Raw sockets: programs that make packets themselves, down to the IP header, and get all that come in for a protocol, as `traceroute` and `nmap` do |
| [`tools/os/kernel/bpf.omg`](kernel/bpf.omg) | Filters that programs give to a socket, small programs in the language of BPF: checking them, and running them for each packet |
| [`tools/os/kernel/packet.omg`](kernel/packet.omg) | Sockets of the family `AF_PACKET`, which see every frame that comes in or goes out, and send frames of their own, as `tcpdump` and `arping` do; what the card listens to for them |
| [`tools/os/kernel/packet_ring.omg`](kernel/packet_ring.omg) | The memory in which such a program finds its frames without a system call for each (`PACKET_RX_RING`), in the three versions that Linux has |
| [`tools/os/kernel/ip6.omg`](kernel/ip6.omg) | IPv6 and ICMPv6 |
| [`tools/os/kernel/frag.omg`](kernel/frag.omg) | Packets that arrive in pieces, IPv4 and IPv6 |
| [`tools/os/kernel/nd.omg`](kernel/nd.omg) | How the machine finds its way in an IPv6 network by itself: its own addresses, routers and neighbours |
| [`tools/os/kernel/groups.omg`](kernel/groups.omg) | Multicast: which groups of machines the programs have joined, for both kinds of IP. Tells the network card, and with IGMP and MLD the routers and switches |
| [`tools/os/kernel/tcp.omg`](kernel/tcp.omg) | TCP: calls in both directions, window scaling, retransmission after a timeout, what waits for more data and what does not, the timers of all connections on one wheel, and the defences against forged packets of RFC 5961 |
| [`tools/os/kernel/tcp_memory.omg`](kernel/tcp_memory.omg) | The buffers of TCP: they grow with what a connection needs, up to 4 MiB, and are given back when it is silent |
| [`tools/os/kernel/tcp_cookie.omg`](kernel/tcp_cookie.omg) | Calls that nobody has to remember (SYN cookies), when very many come at once |
| [`tools/os/kernel/tcp_loss.omg`](kernel/tcp_loss.omg) | What TCP has lost: selective acknowledgements, loss detection by time (RACK) and a probe for the last segments of a row. NewReno for an other side without selective acknowledgements |
| [`tools/os/kernel/tcp_rate.omg`](kernel/tcp_rate.omg) | How much TCP may have on its way at once: HyStart++ at first, CUBIC or NewReno after a loss, and an even way down (PRR). Which of the ways a connection takes |
| [`tools/os/kernel/tcp_pace.omg`](kernel/tcp_pace.omg) | How fast it may go out, for BBR and `SO_MAX_PACING_RATE`: a little at a time, with waits of less than a tick |
| [`tools/os/kernel/tcp_speed.omg`](kernel/tcp_speed.omg) | How fast it arrives on the other side, measured with every acknowledgement |
| [`tools/os/kernel/tcp_bbr.omg`](kernel/tcp_bbr.omg) | BBR, version 3: finds out how much the line takes and how long it is, and sends just that |
| [`tools/os/kernel/tcp_info.omg`](kernel/tcp_info.omg) | What a program can ask about a connection (`TCP_INFO`) |
| [`tools/os/kernel/tcp_stamps.omg`](kernel/tcp_stamps.omg) | Time stamps in segments: old ones are thrown away, and a repair that was not needed is taken back |
| [`tools/os/kernel/tcp_urgent.omg`](kernel/tcp_urgent.omg) | Urgent data: `MSG_OOB`, `SIOCATMARK`, `SO_OOBINLINE`, `SIGURG` |
| [`tools/os/kernel/dns.omg`](kernel/dns.omg) | The address behind a name: asks the DNS servers that DHCP, an IPv6 router or `/etc/network` named, over UDP and, for long answers, TCP, and remembers 16 names. While the service [`namesd`](../names/) runs, it asks only that |
| [`tools/os/kernel/net_test.omg`](kernel/net_test.omg) | The network's part of the boot self-test, and the services that `tests/os-net` talks to with `net=echo` |
| [`tools/os/kernel/dhcp.omg`](kernel/dhcp.omg) | DHCP client: asks for an address when the link comes up, renews the lease, asks after a sleep whether the address is still right, and gives it up when its time ends |
| [`tools/os/kernel/netcfg.omg`](kernel/netcfg.omg) | Where the address comes from: the `sys/address` task does what `/etc/network` says, or asks by DHCP, and checks that nobody else has the address |
| [`tools/os/kernel/firewall.omg`](kernel/firewall.omg) | Who may call this machine and whom it may call: the rules in `/etc/firewall`, and answers to datagrams, which need no rule |
| [`tools/os/kernel/vt.omg`](kernel/vt.omg) | What is on the console: lines of characters with colours, scrollback, a second screen for full-screen programs, and xterm's escape sequences |
| [`tools/os/kernel/draw.omg`](kernel/draw.omg) | Rectangles and the letters of an 8 by 12 font, drawn into memory and copied to the screen from there |
| [`tools/os/kernel/bootlines.omg`](kernel/bootlines.omg) | What the kernel says while it starts, on the screen, for a photograph |
| [`tools/os/kernel/console.omg`](kernel/console.omg) | [The console](#the-console): what is on the screen until a program takes it, and the commands one can type there |
| [`tools/os/kernel/uvm.omg`](kernel/uvm.omg) | Address spaces of programs: which ranges a program may use, memory given to it on first use, pages that two programs share after a `fork` until one writes to them, and copying to and from it with every address checked |
| [`tools/os/kernel/usercopy.omg`](kernel/usercopy.omg) | Copying between the kernel and the program that has called it, straight at the program's addresses and without a lock |
| [`tools/os/kernel/images.omg`](kernel/images.omg) | Which files the memory of a program came from, for `/proc/N/maps` and core files |
| [`tools/os/kernel/maps.omg`](kernel/maps.omg) | Files in the memory of programs, and memory that programs share: reading a page when it is touched, telling the file which pages have changed, taking pages back when memory is short or the file ends earlier, and the system calls for memory |
| [`tools/os/kernel/memfile.omg`](kernel/memfile.omg) | Files in memory that have no name (`memfd_create`), their mode and owner, and seals: what programs that share one promise not to do with it any more |
| [`tools/os/kernel/pinned.omg`](kernel/pinned.omg) | Memory that has to stay: `mlock`, `mlockall` and their opposites, how much a program may have of that, and `VmLck` in `/proc` |
| [`tools/os/kernel/proc.omg`](kernel/proc.omg) | Programs: the ELF loader, starting (`fork` and `execve` too), ending and killing them, their descriptors, and what goes between them and the console |
| [`tools/os/kernel/threads.omg`](kernel/threads.omg) | Threads: what they share and what each has for itself, starting one, ending one or all, and `execve` in the middle of it |
| [`tools/os/kernel/futex.omg`](kernel/futex.omg) | What the locks of threads wait on: `futex`, also several words at once, and locks whose thread has ended |
| [`tools/os/kernel/lending.omg`](kernel/lending.omg) | Locks that lend: their owner is as urgent as the most urgent one of those who wait for them (priority inheritance, `LOCK_PI`) |
| [`tools/os/kernel/timers.omg`](kernel/timers.omg) | Timers that a program can wait for like for a file (`timerfd`), and those that send it a signal (`timer_create`) |
| [`tools/os/kernel/limits.omg`](kernel/limits.omg) | What a program may use at most (`setrlimit`), and the table of its open files |
| [`tools/os/kernel/cputime.omg`](kernel/cputime.omg) | How long programs have used the processor, to the cycle: `getrusage`, `times`, the clocks for it, and the timers of `setitimer` that go by it |
| [`tools/os/kernel/usage.omg`](kernel/usage.omg) | What programs have used besides time: page faults, memory at most, bytes read and written, turns; for `getrusage`, `wait4`, `/proc/N/io` and `status` |
| [`tools/os/kernel/rseq.omg`](kernel/rseq.omg) | Pieces of code that begin again when their thread had to leave the processor (`rseq`), and barriers for all threads of a program (`membarrier`) |
| [`tools/os/kernel/users.omg`](kernel/users.omg) | Users and groups: who a program runs as, what the permissions of a file allow it, and the system calls about both |
| [`tools/os/kernel/signal.omg`](kernel/signal.omg) | Signals: sending them, holding them back, and what each does |
| [`tools/os/kernel/handlers.omg`](kernel/handlers.omg) | Handlers for signals: the way into one and back, a stack of its own for it, faults that become signals, and alarms |
| [`tools/os/kernel/locks.omg`](kernel/locks.omg) | Locks on files that programs agree on: on whole ones (`flock`) and on parts of them (`fcntl`) |
| [`tools/os/kernel/jobs.omg`](kernel/jobs.omg) | Programs that are stopped and go on, waiting for them, process groups, sessions, and who may use a terminal |
| [`tools/os/kernel/pipe.omg`](kernel/pipe.omg) | Pipes |
| [`tools/os/kernel/fifo.omg`](kernel/fifo.omg) | Pipes that have a name in a directory (`mkfifo`), and `mknod` |
| [`tools/os/kernel/notify.omg`](kernel/notify.omg) | Telling programs what happens to files (inotify) |
| [`tools/os/kernel/pty.omg`](kernel/pty.omg) | Pseudo-terminals: echo, line editing, Ctrl+C, Ctrl+Z, Ctrl+D, Ctrl+S and Ctrl+Q between a terminal emulator and the programs in it |
| [`tools/os/kernel/termios.omg`](kernel/termios.omg) | How a terminal is set, in the three forms that programs ask for it: `termio`, `termios` and `termios2`, which the C library of 2025 uses |
| [`tools/os/kernel/dev.omg`](kernel/dev.omg) | The names in `/dev`, and the simple devices |
| [`tools/os/kernel/rawio.omg`](kernel/rawio.omg) | Registers of devices for programs that look after hardware: `/dev/port`, `/dev/mem` and the configuration of PCI devices |
| [`tools/os/kernel/acpidev.omg`](kernel/acpidev.omg) | `/dev/acpi`: buttons, events and the lock of the firmware, for the program that runs the procs in its tables |
| [`tools/os/kernel/rest.omg`](kernel/rest.omg) | The computer at rest: programs stand still, the screen is black, the clocks and the timer stop, until that program says "go on" |
| [`tools/os/kernel/supply.omg`](kernel/supply.omg) | `/sys/class/power_supply`: batteries and mains, as that program tells |
| [`tools/os/kernel/screen.omg`](kernel/screen.omg) | The screen as a file, and who has it: the console or a program |
| [`tools/os/kernel/memfs.omg`](kernel/memfs.omg) | Files that are only in memory: `/dev/shm`, and directories that `mount -t tmpfs` makes |
| [`tools/os/kernel/fuse.omg`](kernel/fuse.omg) | Volumes that a program looks after, and waiting for what it says |
| [`tools/os/kernel/fuse_change.omg`](kernel/fuse_change.omg) | The same volumes: open files, names, permissions, and what is written |
| [`tools/os/kernel/fuse_dev.omg`](kernel/fuse_dev.omg) | `/dev/fuse` itself: what the program reads there, and taking in its answers |
| [`tools/os/kernel/events.omg`](kernel/events.omg) | The keyboard and the mouse as files |
| [`tools/os/kernel/text.omg`](kernel/text.omg) | Files that the kernel writes when they are read, such as the size of the screen |
| [`tools/os/kernel/efi.omg`](kernel/efi.omg) | The variables of a UEFI firmware as files in `/sys/firmware/efi/efivars`: calling the firmware from a running kernel, and what may be written there |
| [`tools/os/kernel/procfs.omg`](kernel/procfs.omg) | The files in `/proc`, and the counting of processor time and load for them |
| [`tools/os/kernel/procfd.omg`](kernel/procfd.omg) | The open files and the memory of a program in `/proc/N/fd` and `/proc/N/maps`, and `/dev/fd`, `/dev/stdin` and so on |
| [`tools/os/kernel/progfs.omg`](kernel/progfs.omg) | More about a program: how its files were opened (`/proc/N/fdinfo`), and how much of each area of its memory is there (`smaps`, `smaps_rollup`) |
| [`tools/os/kernel/machine.omg`](kernel/machine.omg) | Files in `/proc` about the machine: `diskstats`, `vmstat`, `locks`, `filesystems`, `devices`, `swaps`, `modules` |
| [`tools/os/kernel/cputree.omg`](kernel/cputree.omg) | How the processor is made, in `/sys/devices/system`: which cores are threads of one, caches and who shares them, the memory as one node |
| [`tools/os/kernel/nettab.omg`](kernel/nettab.omg) | Those of them that tell about the network: open sockets, routes, neighbours, addresses |
| [`tools/os/kernel/counters.omg`](kernel/counters.omg) | And about what has happened there how often, for `netstat -s`, `nstat` and `ss -s` |
| [`tools/os/kernel/sysctl.omg`](kernel/sysctl.omg) | The settings that root can change in `/proc/sys`, above all those of the network, and the limits that programs read there |
| [`tools/os/kernel/listing.omg`](kernel/listing.omg) | The directories of all these files |
| [`tools/os/kernel/sysfs.omg`](kernel/sysfs.omg) | Directories in `/sys` with an entry for each table of the firmware, battery and PCI device |
| [`tools/os/kernel/pci_files.omg`](kernel/pci_files.omg) | PCI devices for programs that are their drivers: registers, memory that the device can reach, and interrupts, all by reading and writing `/dev/bus/pci/0000:02:00.0` |
| [`tools/os/kernel/pcilist.omg`](kernel/pcilist.omg) | What `lspci` reads: the files of each PCI device, and how much memory it has |
| [`tools/os/kernel/local.omg`](kernel/local.omg) | Sockets between programs on the same machine |
| [`tools/os/kernel/rights.omg`](kernel/rights.omg) | Open files that programs hand to each other through these, and who has sent something |
| [`tools/os/kernel/local_msg.omg`](kernel/local_msg.omg) | Those of these sockets that keep messages apart |
| [`tools/os/kernel/syscall.omg`](kernel/syscall.omg) | The system calls, with Linux's numbers and structures |
| [`tools/os/kernel/epoll.omg`](kernel/epoll.omg) | Waiting for many open files at once (`epoll`): who is told, in which order and how often; and a number to wait for (`eventfd`) |
| [`tools/os/kernel/syssock.omg`](kernel/syssock.omg) | The system calls for sockets: TCP, UDP and ICMP over IPv4 and IPv6 |
| [`tools/os/kernel/sockmsg.omg`](kernel/sockmsg.omg) | What goes through them: messages in one or several pieces, and control messages |
| [`tools/os/kernel/dgheld.omg`](kernel/dgheld.omg) | One datagram from several calls (`MSG_MORE`, `UDP_CORK`), and many from one (`UDP_SEGMENT`) |
| [`tools/os/kernel/sockopt.omg`](kernel/sockopt.omg) | Their options: those of all sockets, of TCP and of UDP |
| [`tools/os/kernel/sockopt_ip.omg`](kernel/sockopt_ip.omg) | Those of IPv4 and IPv6, and groups |
| [`tools/os/kernel/netif.omg`](kernel/netif.omg) | What programs can ask about the network cards with `ioctl`, and change at them |
| [`tools/os/kernel/netset.omg`](kernel/netset.omg) | What they can change, this way or with netlink: cards, addresses, routes, rules, neighbours |
| [`tools/os/kernel/news.omg`](kernel/news.omg) | Telling programs what has changed in the network, as `ip monitor` shows it |
| [`tools/os/kernel/tun.omg`](kernel/tun.omg) | `/dev/net/tun`: network cards that a program makes, and whose packets it reads and writes. A VPN is such a program |
| [`tools/os/kernel/cardinfo.omg`](kernel/cardinfo.omg) | What `ethtool` and others can find out about a card: its speed, its driver and where it is plugged in, and the files in `/sys/class/net` |
| [`tools/os/kernel/netlink.omg`](kernel/netlink.omg) | Netlink sockets: cards, addresses, routes, rules and neighbours, as `ip` and `getifaddrs` ask for them |
| [`tools/os/kernel/sockdiag.omg`](kernel/sockdiag.omg) | The other kind of them: lists of sockets with what TCP knows about each, and ending connections, as `ss` asks for it |
| [`tools/os/programs/`](programs/) | OMG programs that `build_os.omg` compiles onto the disk |
| [`tools/os/kernel/net_cmds.omg`](kernel/net_cmds.omg) | The console's network commands, each run as a task so that the console goes on while it waits |
| [`tools/os/kernel/linux.omg`](kernel/linux.omg) | System calls that programs of other compilers make (`brk`, `clone`, `openat`, `writev`, ...) |
| [`tools/os/kernel/linux_rest.omg`](kernel/linux_rest.omg) | Linux calls that programs seldom make, or that have little to do here: `statx`, `close_range`, wishes about memory and processor time |
| [`tools/os/kernel/attrs.omg`](kernel/attrs.omg) | The calls for extended attributes (`setxattr` and what belongs to it), and who may read, write and see which of them |
| [`tools/os/kernel/land.omg`](kernel/land.omg) | Programs that shut themselves in (Landlock): sets of rules about the files and the ports of TCP that a program may still use |
| [`tools/os/kernel/named.omg`](kernel/named.omg) | Files by something else than a path of their own: descriptors that only name one (`O_PATH`), numbers that stay a file's (`name_to_handle_at`), one more name for an open file, files that are made without a name (`O_TMPFILE`) |
| [`tools/os/kernel/ways.omg`](kernel/ways.omg) | `openat2`: opening a file only if no link and no `..` leads out of a directory on the way to it |
| [`tools/os/kernel/linux_more.omg`](kernel/linux_more.omg) | More of those: starting a program that is open already (`execveat`), `reboot`, the kernel's log by `syslog`, an open file of another program (`pidfd_getfd`), whether two programs share something (`kcmp`), and `ioprio_set`, which is kept and has no effect |
| [`tools/os/kernel/copying.omg`](kernel/copying.omg) | From one open file to another in one call: `sendfile`, `copy_file_range` |
| [`tools/os/kernel/splice.omg`](kernel/splice.omg) | The same through a pipe, without the bytes ever being in the program: `splice`, `tee`, `vmsplice` |
| [`tools/os/kernel/ipc.omg`](kernel/ipc.omg) | What shared memory, semaphores and messages of System V have in common: keys, numbers, owners, and `/proc/sysvipc` |
| [`tools/os/kernel/segments.omg`](kernel/segments.omg) | Shared memory of the old kind: `shmget`, `shmat`, `shmdt`, `shmctl` |
| [`tools/os/kernel/semaphores.omg`](kernel/semaphores.omg) | Semaphores of the old kind: `semget`, `semop`, `semtimedop`, `semctl`, and what is taken back when a program ends |
| [`tools/os/kernel/letters.omg`](kernel/letters.omg) | Messages of the old kind: `msgget`, `msgsnd`, `msgrcv`, `msgctl` |
| [`tools/os/kernel/mqueue.omg`](kernel/mqueue.omg) | Message queues of POSIX: `mq_open`, `mq_send`, `mq_receive`, `mq_notify`, `mq_unlink` |
| [`tools/os/kernel/privileges.omg`](kernel/privileges.omg) | What a program may do beyond its user, and says about itself: capabilities (`capget`, `capset`) and `prctl` |
| [`tools/os/kernel/seccomp.omg`](kernel/seccomp.omg) | System calls that a program gives up for good: `seccomp` with the filters of `prctl(PR_SET_SECCOMP)`, small programs that see each call before it is made |
| [`tools/os/kernel/pidfd.omg`](kernel/pidfd.omg) | Descriptors that stand for a program: `pidfd_open`, `pidfd_send_signal` |
| [`tools/os/kernel/trace.omg`](kernel/trace.omg) | Programs that others look into, as `gdb` and `strace` do: where a traced thread stops, who hears of it and how it goes on |
| [`tools/os/kernel/ptrace.omg`](kernel/ptrace.omg) | What those others can ask for: `ptrace`, `process_vm_readv`, and who may |
| [`tools/os/kernel/coredump.omg`](kernel/coredump.omg) | What a program leaves behind that a signal ends: a core file, or a program that reads it |
| [`tools/os/kernel/shortage.omg`](kernel/shortage.omg) | What happens when memory is used up: which program has to end, `/proc/N/oom_score_adj`, and asking for more than there is |
| [`tools/os/kernel/sigio.omg`](kernel/sigio.omg) | A signal when a file has something to say: `O_ASYNC`, `F_SETOWN`, `F_SETSIG` |
| [`tools/os/kernel/shares.omg`](kernel/shares.omg) | `setpriority`, `sched_setscheduler` and `sched_setaffinity` with their opposites: how much of the processor a program gets, and which cores |
| [`tools/os/kernel/main.omg`](kernel/main.omg) | `kernel_main` initialization sequence, `isr_dispatch` (spurious-IRQ-safe PIC dispatch for IRQ 0/1/5/12), the task `sys/clockd`, which keeps the clock right, the chime at the start, and automated COM1 boot self-test |
| [`tools/os/run-vbox.ps1`](run-vbox.ps1) | VirtualBox launcher for Windows with Sound Blaster 16 audio (`--audio-controller sb16`), interactive GUI mode, and automated `-Headless` boot/screenshot/serial capture with safe VM teardown |
| [`tools/os/run-qemu.sh`](run-qemu.sh) | QEMU x86-64 launcher (`128 MiB` RAM, raw disk image, serial stdio, standard VBE VGA, `-device sb16`) |
| [`tools/os/efi/firmware.omg`](efi/firmware.omg) | What the two programs for UEFI share: the firmware's calls, messages, memory |
| [`tools/os/efi/chooser.omg`](efi/chooser.omg) | On an installed disk, the program for UEFI that chooses which of two systems is started, and shows the systems of others when there are some. The one for a BIOS is `build_chooser` in `build_os.omg` |
| [`tools/os/efi/loader.omg`](efi/loader.omg) | The UEFI loader, not part of the kernel: sets the size that the screen says it has, turns the firmware's memory map into the BIOS's format, ends the firmware's services, and puts the kernel, page tables, GDT and `BOOT_INFO` where the BIOS boot loader puts them |

### Network

One task, `sys/netd`, does all the work on packets. It sleeps until the card interrupts, takes the frames out of the receive ring, and passes each up through ARP, IP and TCP or UDP. It also runs the timers. Packets to the machine itself go through a queue, and whoever sent them works through it before the call returns. Tasks that send or receive call procs of `ip.omg` and `tcp.omg`, which work on the same data. `net_lock` keeps them apart: whoever holds it may use everything in these files, and interrupt handlers never take it. A task that waits for a socket sleeps until something happens to that one.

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

A program can join groups of machines (multicast) with the calls of Linux: `IP_ADD_MEMBERSHIP`, `IPV6_JOIN_GROUP` or `MCAST_JOIN_GROUP`, and say how far and from which card its own datagrams to a group go. Several programs can share a port with `SO_REUSEADDR` and all get what is sent to a group or to everybody, or share the work of a port with `SO_REUSEPORT`. Routers and switches are told with IGMP 3 and MLD 2, or the versions before them if that is what they speak. `/proc/net/igmp`, `igmp6` and `dev_mcast` list the groups. Joining a group only for certain senders is not there.

How many connections there can be is a question of memory: an eighth of it at most is for sockets, and a quarter for what waits in the buffers of TCP. A buffer begins with nothing and grows while the connection needs more, so a silent one costs a little more than 2 KiB. A server can let up to 4,096 finished calls wait for `accept`. When more callers than that have not answered yet, the next ones get an answer that needs no memory here (SYN cookies). Such a connection has no selective acknowledgements and no window above 64 KiB, unless the caller sends time stamps.

Segments of TCP carry time stamps (RFC 7323) when the other side wants them too. What is older than a segment that has arrived already is thrown away, and when an answer was only late, TCP notices that nothing was lost and goes on as fast as before. Where the clock begins is different for each connection. `/proc/sys/net/ipv4/tcp_timestamps` turns them off, or with 2 leaves that out.

How fast TCP sends is found out in one of three ways, and `/proc/sys/net/ipv4/tcp_congestion_control` or a program (`TCP_CONGESTION`) says which. `cubic`, the usual one, sends more and more until something gets lost, and `reno` does the same more slowly. `bbr` (version 3, from draft-ietf-ccwg-bbr-05) measures how much the line takes and how long a round trip is, and has only that much on its way. So it hardly slows down when something gets lost for another reason than a full queue, on radio for example, and does not fill the queues on the way, which others wait in too. Where more than 2 of 100 segments get lost it slows down as well. On simulated lines, with OMG OS in QEMU, 20 MB took this long (one to five runs, and what gets lost when makes a large difference to `cubic`):

| Line | `cubic` | `bbr` |
| ---- | ------- | ----- |
| 100 Mbit/s, round trip 25 ms, 5 of 1,000 lost in each direction | 7 to 16 s | 2.4 to 3.2 s |
| 50 Mbit/s, round trip 200 ms, 1 of 1,000 lost in each direction | 7 to 50 s | 5.7 to 6.1 s |
| 5 Mbit/s, round trip 25 ms, nothing lost | 33.6 s, and 220 ms in the queue | 34.5 s, and 68 ms in the queue |

Who may have which port follows the rules of Linux. Connections to different places can come from the same port, so there can be more of them than ports. What is left of a connection that has ended keeps its port for a minute, and a server that is started again within that time has to set `SO_REUSEADDR`, as OMG programs do by themselves. A new call to the same place can use such a port, when the time stamps of both show which segment belongs to which connection (`tcp_tw_reuse`).

Programs with the right to do that (root, `CAP_NET_ADMIN`) can change the network as on Linux, with netlink or `ioctl`: switch cards on and off, give them addresses, set routes, use several tables of routes with rules that say who looks in which, and set neighbours. So `ip`, `ifconfig`, `route` and `arp` of a Linux work here with all of that, and `ip monitor` shows what changes. It counts until the machine is switched off. What `/etc/network` and DHCP have to say goes on beside it. But when a program takes away the address of `eth0`, or `dhclient` looks after it, the kernel leaves the card alone from then on, until `/etc/network` is written or another card is there. `/proc/net/status` says `from program` meanwhile.

A program can also make a network card of its own, by opening `/dev/net/tun`. What is sent through such a card the program reads, and what it writes there has arrived. Programs for VPNs do that, and those for Linux run here unmodified: OpenVPN 2.6 (over UDP with `tun`, and over TCP with `tap` and all traffic through it) and WireGuard (`wireguard-go` with `wg` and `wg-quick`) were tried against a Linux at the other end, in QEMU, and printed what they print on Linux.

Such a card can also be the computer's connection to the outside, which Linux does not have: `ioctl(fd, TUNSETOUTSIDE, &one)` with the number `0x400454F0`, on a card with Ethernet headers (`IFF_TAP`), and with the right to change the network. Then `eth0` goes through it as through a card that the kernel has a driver for, with its Ethernet address, DHCP, IPv6 and the rules of `/etc/firewall`, as soon as the program says that somebody is at the other end (`TUNSETCARRIER`). A cable that is plugged in comes first, and what is in use stays in use until it is gone. That is how [Wi-Fi](../wifi/README.md) gets into the system: the driver is an ordinary program.

On a disk with [all of the system](#all-of-the-system) the service [`namesd`](../names/) finds the addresses behind names for all programs and for the kernel. It also knows the computers on the same network that no name server knows: `ping laptop.local`. They find this one by the name in `/etc/hostname`, which DHCP tells the router too, and as `bare.local` as long as there is no such file. On the plain disk the kernel asks the name servers itself, and a name that ends in `.local` has no address.

Not there yet: DHCPv6, redirects from routers, sending packets on from one card to another, so that this machine could be the server of a VPN or a router, and the filters of Linux for packets (nftables, iptables). `wg-quick` needs those to send everything through the tunnel (`AllowedIPs = 0.0.0.0/0`). At cards of programs the kernel does not say which groups it has joined, and asks for no router.

The address comes from DHCP, or from the text file `/etc/network`:

```
# one thing to a line
address 192.168.1.20/24
gateway 192.168.1.1
dns 192.168.1.1
```

`address dhcp` is the same as no address. With DHCP the file can still name the DNS server; the gateway comes from DHCP. When a line makes no sense, nothing in the file counts, and `net` says which line it is. Changing the file is all it takes to change the network: the kernel reads it again within a second or so after something was written to the disk. The command `net` with an address writes it. Connections survive when the address stays the same.

In the terminal of the desktop `net` does the same, and says how the network is; `admin net dhcp` for somebody who is not root. `ip` and `ss` show it as on Linux, `nc`, `curl` and `wget` use it. They are [commands like the others](../unix/README.md#the-network), and `tests/os-unix/network.sh` tries them in a machine.

Before it uses an address, the kernel asks the network three times, in 0.6 seconds, whether somebody has it. If so, it refuses the address (to the DHCP server, too) and tries again after 10 seconds. When another machine takes the address later, the kernel keeps it, contradicts at most every 10 seconds, and `net` names the other one.

While the computer sleeps, its network card is off, so that packets for others do not wake it. Afterwards it may be in another place. The kernel asks whoever gives out the addresses there whether its own is still right, and all connections go on meanwhile: the time of the sleep does not count for them. For the address it does. If its time has run out, or this is another network, the kernel gives it up and asks for a new one, and says that it would like to have the same again. With IPv6 it looks for routers and checks its addresses, as when somebody plugs in the cable. When nobody answers, everything stays as it was for as long as it was granted.

With IPv6 nobody has to set anything up. The kernel makes an address for this network out of the number of the card (`fe80::…`) and asks for a router. If one says which network this is, the kernel takes one more address there. Its second half is random and changes with every start, so that nobody can recognise the machine by it. The router can name DNS servers too. A second one is used when the first does not answer, and so are other routers. Before it uses an address, the kernel asks for a second whether somebody has it. It makes up another random one in that case, up to three times. `/etc/network` can say more, on lines of their own:

```
address 2001:db8::20/64
gateway fe80::1
dns 2001:db8::53
```

With an IPv6 address in the file the kernel makes up none, but keeps the one for this network. `ipv6 off` switches all of it off. A program that asks for a name gets an IPv6 address first when there is one and the machine has a way out for it.

How the network behaves is in the files of `/proc/sys/net`, which have the names, the values and the limits that they have on Linux: how large the buffers of a socket may be, which ports are given away, how often and how long TCP tries again, how it finds its speed, which port is the first that everybody may listen on, whether anybody gets an answer to `ping`. Everybody can read them, and root can change them, with the `sysctl` of Linux or by hand; a change counts from then on and until the machine is switched off:

```
echo 1024 > /proc/sys/net/core/somaxconn
echo "40000 49999" > /proc/sys/net/ipv4/ip_local_port_range
```

There are only the files that do something here. A few say what cannot be changed, and take only the value that they have: this kernel sends no packets on from one network to another (`ip_forward`), and does not answer a `ping` to everybody.

Programs can read `/proc/net/status`, which has a word and its value on each line:

| | |
| --- | --- |
| `card`, `mac`, `link` | The model (or `none`, and then nothing else follows), its Ethernet address, `up` or `down` |
| `from` | `dhcp`, `file` or `program` |
| `state` | `none` (no link), `asking` (by DHCP), `checking` (whether somebody has it), `taken` (the one in the file is), `ok` |
| `address`, `gateway`, `dns`, `lease` | What is in use, and for how many more seconds DHCP granted it. A line is missing when there is no such thing |
| `time` | A time server that DHCP named. There can be up to four |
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

As long as there is no `/etc/firewall`, the rules in `/usr/lib/firewall` count. A disk with [all of the system](#all-of-the-system) has that file: it answers a ping from the same network and lets its computers ask for this one's name, and nobody can call. The plain disk has neither file, and then everything is allowed. The kernel looks again within a second or so after something was written to the disk. When a line makes no sense, the rules from before go on. If there are none, nobody can call the machine. The command [`firewall`](../unix/) shows the rules and changes them. It reads what the kernel says in `/proc/net/firewall`:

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

The power button shuts the system down as `shutdown` does. All of this is tested in QEMU, on its PC and Q35 boards and on one without ACPI tables. [One real laptop](../../docs/handoff/disks-and-devices.md#the-first-laptop) switches off, too; no other real machine has been tried.

A core that has nothing to do sleeps until its next interrupt. At first that is `hlt`. When the service `omg-power` has read in the tables which deeper sleeps the processor has ([its page](../power/README.md#the-processor)), the kernel chooses among them ([`idle.omg`](kernel/idle.omg)): the deepest that is worth it for the time until the core's timer, and that most of the last sleeps were long enough for. It does this only when the timer and the clock of the processor go on in all depths. It also passes on to the processor whether it should be quick or save power. `/proc/idle` says how often and how long each core was how deep, how warm and how fast it is and, for root, how much energy it has used; the temperature is in `/sys/class/thermal/thermal_zone0` as well. No real processor has slept deeply under this kernel yet.

### Processor Cores

The kernel uses up to 16 of the processor cores that the ACPI tables name. All of them take the next ready task from one list, so a program can run on one core now and on another later, unless it has tied itself to some of them (`sched_setaffinity`). Whose turn it is goes by how much each has had: a program that computes all the time and one that is `nice` come after one that mostly waits.

Kernel code that must not be interrupted has one lock for all cores ([decision 6](../../docs/adr/0006-several-cores.md)). Programs run without it, and so does most of the work that a system call makes. So programs that compute, take new memory or make many small system calls gain from more cores: four of them at once ran 2 to 2.7 times as fast on four cores as on one, in QEMU. Four that only read files took as long, and four that only pass bytes through pipes took longer, because the kernel does nearly all of that work. `lscpu` shows how busy each core is, and how often and how long it waited for the kernel.

A core stays off when it does not start, or when its clock differs from the first one's by more than 1,000 cycles, because time would jump for a program that changes cores. Some firmware adds something else to the clock of each core (`IA32_TSC_ADJUST`), and the kernel first gives all of them what the first one has. All others stay off when the processor has no local APIC, or when the firmware still needs the page of memory in which cores start. The machine then goes on with those it has, and says so on COM1. The option `cpus=1` leaves the others off.

This is tested in QEMU with up to 16 cores, started by a BIOS, and with 4, started by UEFI. QEMU ran on a computer without hardware virtualisation, where its cores are threads of an emulator. On the one laptop where it was tried (Asus X1500E, 2026-12-27) the second core stayed off at first because of its clock. With what the kernel does about that now all 8 run there, for 18 minutes at the longest. That is short for finding mistakes that only real cores show, which share memory in ways that an emulator does not.

### 64-bit ARM

The same kernel runs on 64-bit ARM, in QEMU's machine `virt` and on one real computer, the handheld [Anbernic RG35XXSP](../rg35xxsp/README.md#omg-oss-own-kernel-on-this-processor). `kernel/arm` holds what differs there: the start, interrupts and exceptions, page tables, the numbers of system calls, signal frames, and the drivers of the handheld (screen, sound, buttons, card, power, the USB-C socket). The drivers for USB are the shared ones: their memory is mapped without the cache there (`kernel/arm/usb.omg`), because the controllers of the handheld do not look into it. `kernel/arm/build.sh OUT` joins it with the shared files and writes them as C, which `clang` compiles. A proc or a constant in `kernel/arm` that has the name of a shared one takes its place, and only those listed in `replaced.txt`, each behind the file that it comes from, may do that.

What it does not have there: starting from a disk or UEFI, the desktop, and network cards (programs can talk to each other over 127.0.0.1), and the sleep of a PC. The handheld's program can send its screen to sleep and make the processor slow (`/sys/class/graphics/fb0/blank` and `scaling_governor`, as in Linux). Its memory accesses are ordered as on x86-64, one by one, which costs time on ARM and was not measured by itself. It has run on the handheld for minutes at a time.

### Memory Protection

The bootloader maps the first 4 GiB twice, onto itself and from `0x0000_4000_0000_0000` (`DIRECT_BASE`) on, all of it writable and executable, and starts the kernel at its address in the second map. `vmm_init` replaces both early in the boot:

| Virtual Address | What | Access |
| --------------- | ---- | ------ |
| `0x0000_0000_0000_0000` – `0x0000_0000_0000_FFFF` | Nothing, so that address 0 and what is near it is an error | Absent |
| `0x0000_0000_0001_0000` – `0x0000_3FFF_FFFF_FFFF` | The running program, if there is one ([Programs](#programs)). Different for each | As the program's areas say |
| `0x0000_4000_0000_0000` – `0x0000_4000_003F_FFFF` | The direct map begins: the low 4 MiB of physical memory, with the kernel, only the pages in use | Kernel code: read, execute. Kernel data, TSS, DMA buffer, boot stack: read, write. GDT, IDT, E820 map, BootInfo, BIOS area: read. Everything else, page 0 included: absent |
| `0x0000_4000_0040_0000` – `0x0000_407F_FFFF_FFFF` | The rest of the direct map: physical 4 MiB – 4 GiB, and above that what the firmware calls free, up to 512 GiB. Pages from `pmm_alloc_page` and the heap are used through it (`phys_to_virt`, `virt_to_phys`) | Read, write |
| `0x0000_4080_0000_0000`+ | Kernel stacks, one per 64 KiB: 16 KiB of stack at the top, nothing below it | Read, write |
| `0x0000_4100_0000_0000`+ | The screen (writes are gathered), and registers of devices that lie above 4 GiB (not cached) | Read, write |

No page of the kernel is both writable and executable (on CPUs with NX; the kernel prints `no-execute=1`), and ring 0 obeys read-only pages (`CR0.WP`). Double faults, NMIs and machine checks run on stacks of their own, so a kernel stack that overflows is reported instead of resetting the machine.

When a task faults, the kernel ends that task, gives back the locks that it held, prints a `[FAULT]` report on COM1 and a line on the console, and goes on. It stops the machine (`[PANIC]`, and a red box on the screen) when the fault is in the task of the console or happened with interrupts off, because kernel data may then be half-changed. A report names the proc in which it happened and those that called it, on COM1 as well as in the box: `build_os.omg` puts the names of all procs behind the kernel.

A computer that has stopped with a panic stays like that, so that somebody can read it. With a number in `/proc/sys/kernel/panic` it starts again by itself after so many seconds, as on Linux. A core that waits 20 seconds for the kernel lock takes that for a mistake as well: it has the core that holds the lock report where it is, and the machine stops. `/proc/sys/kernel/watchdog_thresh` changes how long that is, and 0 there switches it off.

What the kernel has said is still there after a restart, unless the computer was without power in between: it also writes its log to a fixed place in memory (16 KiB below 32 MiB, on machines with 64 MiB or more), and the next kernel looks there. If the last one stopped with a panic, its log is in `/sys/fs/pstore/dmesg-ramoops-0`. If it came to no proper end, because it hung and somebody pressed the button or `/dev/watchdog` did, it is in `/sys/fs/pstore/console-ramoops-0`. These are the places and names that Linux has. Only root can read the file and remove it, and its time says when that was. It is kept in memory only: it is gone when it is removed or the computer starts once more. On a whole system the service [`omg-crash`](../crash/README.md) makes a report in `/var/log/crash` of it. Whether a computer's firmware leaves that memory alone while it starts, only a try can tell; so far it was seen in QEMU, with SeaBIOS and with OVMF.

The console, the filesystems, the network and the drivers all run in ring 0 and share the kernel's memory. Between them this protects against bugs, not against hostile code. Programs are kept apart from the kernel and from each other by the CPU.

### Processors That Give Memory Away

Many processors look at memory that a program may not read before they notice that it may not, or guess what comes next, and a program can find out afterwards what they saw. What the kernel does depends on the processor:

- **Meltdown** (Intel's before about 2019): a program runs with page tables in which nothing of the kernel is, except for the page that leads into it, the tables that the processor itself looks at, and the top page of a few stacks. The first instructions of each system call and interrupt change to the kernel's tables, the last ones change back. Where the processor can keep what it knows of both (PCID), it does. In the kernel's tables the memory of programs cannot be run. AMD's processors and newer ones of Intel do without.
- **Spectre 2**: enhanced or automatic IBRS where there is one, else IBRS on the way in and out if the processor has it; a barrier (IBPB) between programs of different users; the memory of return addresses is filled when the program changes. Processors with none of that, or with none that their firmware has told them about, are left as they are.
- **MDS and its relatives**: the processor's buffers are cleared on the way back to a program (`VERW`), if the firmware has taught it that. A second program on the same core (hyper-threading) can still look.
- **L1TF**: entries of page tables that say "absent" hold no address.
- **Spectre 1** in the kernel's own code: nothing yet.

The files in `/sys/devices/system/cpu/vulnerabilities` say which of these is done, in the words of Linux. The kernel cannot give the processor newer firmware ("microcode"): that comes from the computer's own firmware. Emulators show that everything still works with it, but not that nothing gets out, and it has not been tried on real processors yet.

### Programs

A program is a static x86-64 ELF file, such as `omg --build` writes on Linux. Build one, put it on the disk image, and type its name on the console:

```sh
bin/omg --build hello.omg hello
bin/omg tools/os/build_os.omg --add hello omgos
```

Each program has page tables of its own and runs in ring 3. Memory it asks for costs nothing until it is touched; its stack can grow to 64 MiB. Where that memory, the heap and the stack are is drawn by lot each time a program starts, among as many places as on Linux, and so is the place of the program itself if it can be anywhere (`cc -pie`; those of `omg --build` cannot). A program that touches anything outside its memory is stopped with exit code 139, one that `Ctrl+C` ended with 130, and one that `kill` or `Ctrl+Shift+C` ended with 137. When it ends, for whatever reason, its files are closed and all of its memory is given back.

Programs that compile code while they run, such as Node.js and Java, get memory that they can both write and run. A program that never does that can say so, with `prctl(PR_SET_MDWE, PR_MDWE_REFUSE_EXEC_GAIN)`: from then on neither it nor anything that it starts can run code that was not in a file, so somebody who finds a hole in it cannot bring their own. That cannot be taken back.

Nor can what a program gives up with `seccomp`, as browsers and servers do on Linux before they read what strangers send. It gives the kernel a filter, a small program for the machine of Berkeley Packet Filter that sees the number and the arguments of each system call and says what becomes of it: it is made, it fails, a signal (`SIGSYS`) or a debugger is told, or the thread or the whole program ends. Filters stay for whatever the program starts, and more can be added, of which the strictest counts. The rules, the limits and what `/proc/N/status` says are Linux's. The kernel tries out once for each call whether the filters let it through without looking at arguments; it does not run them again for those. A filter that asks another program (`SECCOMP_RET_USER_NOTIF`) cannot be put in yet.

And a program can say which files and ports it will still need (Landlock: `landlock_create_ruleset`, `landlock_add_rule`, `landlock_restrict_self`), without any rights. From then on, it and all that it starts can read, write, run, make, move or remove files only below the directories that it named, each as it said, and use only the ports of TCP that it named. What is open already stays open. More rules can follow and only take more away. This is version 4, that of Linux 6.8. Such a program cannot mount anything, nor look into programs that are not under the same rules. One set can have 16,384 rules, and a program can be under 16 sets.

The x87, SSE, AVX and AVX-512 registers belong to the program that uses them: no other program gets to see what is in them, and a handler for a signal starts with empty ones and gives back the old ones, as on Linux. AMX and protection keys are switched off, and so is everything after SSE on a processor without `XSAVE`.

While a program runs in the foreground, the terminal is its screen and keyboard. Input goes to it a line at a time; `Ctrl+D` is the end of input. With `&` at the end of the command it runs in the background, with its input at its end from the start.

A program can also have single keys and the whole screen, as an editor or a game needs. `stdin_set_raw(true)` works as on Linux (the terminal settings are read and set with `ioctl`), and special keys arrive as the sequences xterm sends. The terminal understands xterm's usual escape sequences (`TERM` is `xterm-256color`): moving the cursor, erasing, inserting and deleting, a scroll region, 16, 256 and 24-bit colours, inverse, hiding the cursor, the alternate screen, and asking where the cursor is. It has 80 columns and 28 lines unless its window is resized. Not supported: bold, italic and underlined letters (bold makes the 8 basic colours bright), mouse reports, and characters of double width. The font has ASCII; line drawing, block and circle characters are drawn, accented Latin letters are shown without the accent, and the rest as `?`. `tools/nano.omg` and the games in `examples/games/` run unchanged:

```sh
bin/omg --build tools/nano.omg nano
bin/omg --build examples/games/tetris.omg tetris
bin/omg tools/os/build_os.omg --add nano --add tetris omgos
```

`Ctrl+C` sends SIGINT to the program in the foreground and those it has started (its process group), which ends them unless they ignore it or, like a program that calls `interrupted()`, take it over. `Ctrl+Shift+C` ends them whatever they do. `Ctrl+Z` stops the job that a shell has started, until the shell lets it go on (`fg` and `bg`). It does nothing to a program that was started from the console itself, because nobody could continue that one.

Programs can start others: `subprocess`, `fork` and `pty_spawn` work as on Linux, with `PATH` set to `/bin`. After a `fork` the two share their memory until one of them writes to it. A pseudo-terminal (`/dev/ptmx` and `/dev/pts/N`) does what the terminal of a Unix system does: it shows what is typed, lets the line be corrected with Backspace, Ctrl+W and Ctrl+U, and turns Ctrl+C and Ctrl+Z into signals. Other devices are `/dev/null`, `/dev/zero`, `/dev/full`, `/dev/random`, `/dev/urandom` and `/dev/tty`. `stat` of `/dev/fd/N` says what is behind descriptor N of the program that asks; it cannot be opened by that name.

A program can take over the screen, which is how a window server can be an ordinary program:

- `/dev/fb0` holds the pixels, row by row, four bytes each: blue, green, red and one that means nothing. `/sys/class/graphics/fb0/virtual_size` has the width and the height (`1920,1080`), `stride` the bytes from one row to the next, `bits_per_pixel` is 32. `edid` is what the screen says about itself (128 bytes: its sizes in points and in centimetres), if the firmware hands that on, UEFI or a BIOS; otherwise the file is not there.
- `/dev/input/event0` is the keyboard and `/dev/input/event1` the mouse. Both give Linux's records of 24 bytes (`struct input_event`): keys by where they are on the keyboard, movements of the mouse, its buttons and its wheel. A tablet, or the mouse of a virtual machine, says where it is instead (`EV_ABS`, from 0 to 32767 across the screen and down). Every program that opens one gets all of them, and `poll` waits for them. Root can also write such records to `event1`: movements, the wheel, also to the sides (`REL_HWHEEL`), buttons, and `SYN_REPORT` after them. They count like those of a mouse, and buttons that a program holds are let go when it closes the file. The [driver for touchpads](../touchpad/README.md) works like that. With keys the same goes for `event0`: root writes `EV_KEY` records (1 down, 2 again, 0 up), and they count like those of a keyboard on USB. Whoever has `event0` open hears of the light of Caps Lock as well (`EV_LED`), because a keyboard that a program looks after has one too: [Bluetooth](../bluetooth/README.md).
- Who opens `/dev/fb0` for writing has the screen. The console then stops drawing and gets no more keys, until the last such file is closed; that also happens when the program ends or crashes. `Ctrl+Alt+Backspace` ends every program that has the screen.
- `ioctl` and `mmap` do not work on these files.

With HD Audio or a sound card on USB a program plays sound by writing samples to `/dev/dsp`, as with the Open Sound System on Linux:

- Without being asked for anything else the file takes 48,000 frames a second of 16-bit stereo, the card's own format. (On Linux it starts with 8,000 of 8 bits.) `ioctl` sets others: 4,000 to 192,000 a second, 8 or 16 bits, one or two channels. The kernel makes the card's format of them in the simplest way.
- One program has it at a time; a second one gets `EBUSY`. The [sound server](../desktop/sound/README.md), which `/bin/init` starts, has it on a whole system, and plays what all the others send.
- 170 milliseconds fit into it. Then a write waits, or fails with `EAGAIN` if the file was opened with `O_NONBLOCK`; `poll` says when there is room again. `SNDCTL_DSP_GETODELAY` tells how much has not been heard yet, and so does `delay` in `/proc/asound/card0/pcm0p/sub0/status`, for programs that cannot use `ioctl`.
- Closing it does not wait, and what is left is still played. There is no `/dev/mixer`. The Sound Blaster 16 plays only the kernel's own notes, so without one of the others the file does not exist.
- Each card has a file: the first is `/dev/dsp`, the next `/dev/dsp1`, up to four. `/proc/asound/cards` lists them. A card keeps its number while it is there; one that is plugged in gets the lowest that is free. When one is pulled out while a program plays on it, `write` fails with `ENODEV`, and the program has to open another. The sound server does that for all the others. More about [cards on USB](#headsets-and-loudspeakers-on-usb).
- Opened for reading only, the same file is the card's microphone: `read` waits for sound, `poll` says when there is some, and the same requests set the rate (4,000 to 48,000), the format and the channels; one channel is the left side. One program can listen, while another one plays. The kernel keeps the newest 680 milliseconds, and `lost` in `/proc/asound/card0/pcm0c/sub0/status` counts the frames that nobody came for in time. The microphone is off until a program opens it. Only root and the user `sound` (101) may, which is the sound server: everybody else is in the group `audio`, which may play, also somebody who has logged in from another computer. The server hands on what a microphone hears [to those who sit at this one](../desktop/sound/README.md#microphones).
- With HD Audio, something plugged into a socket for headphones makes the loudspeakers silent, and a microphone that is plugged in is taken in place of the built-in one, from the next recording on. Where the board says the wrong thing about its sockets, `sound=all` on the [kernel command line](#kernel-command-line) has everything play all the time. The lines after `Codec` in the kernel's messages have what the codec and the board say.

Programs can look after hardware, as root. `/dev/port` and `/dev/mem` have the registers of devices, as on Linux: a read or write of 1, 2, 4 or 8 bytes is one access of this size, and the memory of programs and the kernel is not in there. `/sys/bus/pci/devices` has the PCI devices, so that Debian's `lspci` works unmodified, and `/sys/firmware/acpi/tables` the tables of the firmware. The procs in these tables, which know how the lid, the battery and the keys of a notebook are wired, are not run by the kernel but by a program (`tools/power`). `/dev/acpi` is for this program: it says when somebody presses the power button and when an event comes that the program has asked for, and takes what `/sys/class/power_supply` is to say about batteries. The top of [`acpidev.omg`](kernel/acpidev.omg) has the details. When nobody has it open, the power button switches the machine off.

That program also decides when the computer rests, which is what Linux calls suspend to idle: with `rest` everything is written to the disks, all other programs stand still, the screen gets black, sound and the network card stop, and the processor waits for the next interrupt. With `go on` all of it continues where it was. A rest also ends when the program that began it closes the device, ends or is stopped by a signal or a debugger, so that no computer stays dark. Nothing is switched off that would have to be set up again, so a notebook uses more than when it sleeps in the way that its firmware offers (S3), which would leave the screen dark without a driver for the graphics card. Meanwhile `CLOCK_MONOTONIC` stands still, so no program finds that its time has run out, while `CLOCK_REALTIME`, `CLOCK_BOOTTIME` and `/proc/uptime` go on, as on Linux. `echo mem > /sys/power/state` asks the program for a rest, and comes back afterwards. The top of [`rest.omg`](kernel/rest.omg) has the details. No real notebook has been tried.

`/dev/watchdog` restarts the machine when nobody has written to it for a minute, as on Linux. It runs from the moment that a program opens it, only one can, and it stops when the last thing written before the file is closed is a `V`. For a system [on trial](update/README.md) it runs from the start.

What the machine and its programs are doing is in files below `/proc`, in the format that Linux has for them, so that a program that shows it works on both:

- `uptime`, `loadavg`, `stat` (processor time in hundredths of a second, switches between tasks, when the machine started), `meminfo`, `cpuinfo`, `version`, `mounts`, `net/status` ([Network](#network)), in `sys/kernel` the names `hostname`, `ostype` and `osrelease`, in `sys/fs/inotify` how many files can be watched (`max_user_watches` and its like), and in `sys/vm/max_map_count` how many separate areas of memory a program can have.
- `cpuinfo` has a block for each processor core that runs, and `/sys/devices/system/cpu` has the files `online`, `present` and `possible`.
- `net/tcp`, `net/udp`, `net/raw` and `net/icmp`, each with a `6` behind it for IPv6, have a line for each socket, and `net/unix` for those between programs. `net/route`, `net/ipv6_route`, `net/if_inet6`, `net/arp`, `net/dev` and `net/sockstat` are there too. `netstat`, `route` and `arp` from Linux read these. The number that stands for a socket is the one that `fstat` gives (`st_ino`).
- For the program with PID N, `N/stat`, `N/statm`, `N/status`, `N/cmdline`, `N/comm`, `N/limits`, `N/environ` (the variables that it was started with) and `N/auxv` (what the kernel has told it at its start), those two only for its user and for root, and the links `N/exe` and `N/cwd` to its file and its directory. `N/fd` has a link for each file that it has open, which leads to the file or says `pipe:[7]`, `socket:[12]`, `anon_inode:[eventpoll]` or `/tmp/a (deleted)`, and `N/maps` a line for each area of its memory; both are only for its user and for root. `N/mem` is that memory as a file, for debuggers. `N/coredump_filter` says which kinds of memory a core file gets ([Programs](#programs)). `N/task` has a directory for each of its threads. `N/mountinfo`, `N/fdinfo`, `N/smaps`, `N/smaps_rollup`, `N/io`, `N/root` and `N/net` have what Linux says there. `self` is a link to the directory of the program that asks. The tasks of the kernel are there too, without arguments and memory; the desktop is the exception, its PID is 0.
- For the whole computer also `diskstats`, `vmstat`, `interrupts`, `locks`, `filesystems`, `devices`, `modules` (none) and `swaps` (none), and in `sys/kernel`, `sys/fs` and `sys/vm` the limits that programs ask for. In `/sys/block`, `/sys/class/block`, `/sys/dev/block`, `/sys/devices/system/cpu` and `/sys/devices/system/node` are the disks with their partitions, and which processor cores belong together and share which caches. So `df`, `findmnt`, `lsblk`, `lscpu`, `vmstat`, `ps`, `top`, `free`, `pmap` and `lsof` of Ubuntu print here what they print on Linux. Control groups and namespaces do not exist, and no file claims that they do.
- Reading such a file from its start again gives the present state. What the kernel does not count, such as the pages that a program shares (`SHR`), is 0 where the format has a place for it, and otherwise the line is not there. Processor time is known to the nanosecond, but how much of it was in the kernel is an estimate from what the 100 ticks in a second find.

`/dev/kmsg` is the kernel's log: the lines that it writes to COM1, except what the terminal shows and what `/bin/init` prints. There is room for the newest 15 KiB. Each `read` gives one line in Linux's format, `6,17,1204000,-;the text`, and waits for the next one at the end. What a program writes there becomes a line of the log and appears on COM1.

What a program reads from a file stays in memory after the file is closed, so the next program that needs it does not wait for the disk, and running programs share the pages of their file with it. This takes at most a quarter of the memory, and is given back when programs or the kernel need it; it counts as free, and `mem` shows how much it is. What the kernel remembers of directories and the tree of the disk is kept the same way. `1` written to `/proc/sys/vm/drop_caches` gives back the contents of files at once, `2` the rest, and `3` both.

A file can have holes, which take no room and are read as zeros. Whoever writes behind the end of a file makes one, and `fallocate` makes one of what is there (`FALLOC_FL_PUNCH_HOLE`, `FALLOC_FL_ZERO_RANGE`); `lseek` finds the next contents and the next hole (`SEEK_DATA`, `SEEK_HOLE`). This also goes for files in memory. `fallocate` without a flag says `ENOSPC` when there is no room for that much and otherwise makes the file as long as was asked. It sets no blocks aside: OMGFS writes everything to new blocks, so they would be of no use.

A program gets memory when it first uses it, so all of them together can ask for more than there is. When memory is used up, files give theirs back first. If that is not enough, the kernel ends the program that has the most, and says so on its screen and in the log (`dmesg`): "all of it is used, so program 22 (name) has to end, which has 112156 KiB". The others wait until its memory is back and go on. `/proc/N/oom_score_adj` changes the choice, as on Linux: from 1000, one of the first to go, to -1000, never. Everybody can make their own programs go earlier, but only root later, and children start with the same number. `init` is never chosen. A program that asks for more in one piece than the machine has is refused at once. `/proc/sys/vm/overcommit_memory` switches that off with a 1.

A letter written to `/proc/sysrq-trigger` does something to the machine: `s` writes everything to the disk, `o` does that and switches the machine off, `b` does that and starts it again, and `c` makes the kernel panic, to try what happens then. The kernel's files show up in listings of their own directories, but `/dev`, `/proc` and `/sys` are not in the listing of `/`, so `find /` leaves them out.

`/dev/fd` is a link to `/proc/self/fd`, and `/dev/stdin`, `/dev/stdout` and `/dev/stderr` lead to the first three files in there. Opening such a link opens the file again, from its beginning, also a pipe (one of its ends, not both) and a file that is deleted, but not a socket.

If the disk has a program `/bin/init`, the kernel starts it as `/bin/init --boot` when the console is up. It is there to start everything else. It has process number 1, which no other program ever gets, no input, and what it prints appears on the console and on COM1. As long as it runs, the console takes no keys: every command there is root's, and nobody was asked for a password. As on Linux, no signal ends it, not even one from itself; it only gets those that it has a handler for or holds back to read them. The programs it starts are ordinary ones, and a program whose parent has ended has no parent (`getppid` gives 0): `/bin/init` does not get to see those. When it ends or crashes, all other programs are ended, and the console is what is left. The option `init=none` on the [kernel command line](#kernel-command-line) leaves it out.

Programs of other compilers run too, linked statically or dynamically. Tried by hand in QEMU, with the same results as on Linux: Node.js 22, OpenJDK 21, Python 3.12, Redis 7, nginx 1.24 and PostgreSQL 16 as Ubuntu builds them (Node.js from nodejs.org). How it works: the kernel starts the program that an ELF file names as its interpreter (`ld.so`), which then maps the libraries. The disk has no C library of its own; it has to be put there with the programs that need it. The system calls itself Linux 3.2, because glibc refuses to run on less. `subprocess` and its like in C (`posix_spawn`, `vfork`) let the child run in its parent's memory until it starts its program, as on Linux.

The kernel answers these Linux system calls:

- Files: `read`, `write`, `pread64`, `pwrite64`, `readv`, `writev`, `preadv`, `pwritev`, `preadv2`, `pwritev2`, `open` (also with `O_PATH` and `O_TMPFILE`), `creat`, `close`, `stat`, `lstat`, `fstat`, `lseek`, `truncate`, `ftruncate`, `fsync`, `fdatasync`, `sync_file_range`, `syncfs`, `flock`, `getdents64`, `getcwd`, `chdir`, `mkdir`, `mknod` (files, pipes with a name and sockets; there are no other devices than those in `/dev`), `rmdir` (also of a directory that somebody is in, who then finds nothing there; on FAT and exFAT that is refused), `rename`, `unlink`, `mount` and `umount2` (the kernel sees itself which filesystem it is, except for the types `tmpfs` and `fuse`, see [below](#disks-from-other-systems); the flags are those for reading only and for [the times of use](#users-and-permissions), and `MNT_FORCE` or `MNT_DETACH` to unmount what is in use: whoever has a file open there or is in one of its directories gets errors from then on, while on Linux they can go on after `MNT_DETACH`), `statfs`, `fstatfs`, `sync`, `chmod`, `fchmod`, `umask`, `access`, `utime`, `utimes`, `utimensat`, `name_to_handle_at`, `open_by_handle_at`, `fchdir`, `symlink`, `readlink`, `link`, `dup`, `dup2`, `dup3`, `close_range`, `sendfile`, `copy_file_range`, `fcntl` (flags, copies of descriptors, locks on parts of files, of programs and of open files, and with `O_ASYNC` a signal when a file has something to say), `poll`, `ppoll`, `select`, `pselect6`, `epoll_create1`, `epoll_ctl`, `epoll_wait`, `epoll_pwait`, `epoll_pwait2`, `eventfd2`, `inotify_init`, `inotify_init1`, `inotify_add_watch`, `inotify_rm_watch`, `timerfd_create` and its two others, `pipe`, `pipe2`, `ioctl` (terminals: settings, size, the group that has the keyboard)
- The same with a directory to start from: `openat`, `openat2` (with all it can forbid on the way), `mkdirat`, `mknodat`, `newfstatat`, `statx`, `linkat`, `unlinkat`, `renameat`, `renameat2` (with `RENAME_NOREPLACE` and `RENAME_EXCHANGE`), `symlinkat`, `readlinkat`, `fchmodat`, `fchmodat2`, `futimesat`, `faccessat`, `faccessat2`
- Extended attributes of files, 188 to 199: `setxattr`, `getxattr`, `listxattr`, `removexattr`, and each for a link itself (`lsetxattr`) or for an open file (`fsetxattr`). On disks with OMGFS and in memory; a value has up to 16 KiB, and all names of a file together 64 KiB. Names begin with `user.` (who may read or write the file; only files and directories have them), `trusted.` (root, and nobody else hears of them) or `security.` (for all to read, and for root to write). Nothing acts on them: a program gets no rights from `security.capability`. There are no access control lists
- Programs: `fork`, `vfork`, `clone` (for these two and for threads as `pthread_create` makes them, also with `CLONE_PIDFD`), `pidfd_open`, `pidfd_send_signal`, `futex` (also the kinds with which an owner is as urgent as those who wait for it, `LOCK_PI` and what belongs to it), `futex_waitv`, `futex_wake`, `futex_wait`, `futex_requeue`, `set_robust_list`, `get_robust_list`, `rseq`, `membarrier`, `execve`, `exit`, `exit_group`, `wait4`, `waitid`, `getpid`, `gettid`, `getppid`, `getpgid`, `getpgrp`, `setpgid`, `getsid`, `setsid`, `sched_yield`, `getpriority`, `setpriority`, `sched_getaffinity`, `sched_setaffinity`, `sched_getscheduler`, `sched_setscheduler` (all policies but `SCHED_DEADLINE`), `sched_getparam`, `sched_setparam`, `sched_getattr`, `sched_setattr`, `sched_rr_get_interval`, `getcpu`, `capget`, `capset`, `prctl` (the name, `PR_SET_MDWE`, `PR_SET_PDEATHSIG`, `PR_SET_DUMPABLE`, `PR_SET_PTRACER`, `PR_SET_TIMERSLACK`, `PR_SET_NO_NEW_PRIVS`, `PR_SET_SECCOMP`, and what goes with capabilities: see [Users and Permissions](#users-and-permissions)), `seccomp` (all but the filters that ask another program), `landlock_create_ruleset`, `landlock_add_rule`, `landlock_restrict_self`, `personality` (Linux only, with or without the same addresses at each start), `ptrace` (all that `gdb` and `strace` use: single steps, breakpoints, stops at system calls, forks, threads and ends, the registers with those of SSE and AVX, and the debug registers with which the processor watches an address), `process_vm_readv`, `process_vm_writev`, `arch_prctl` (the register `fs`), `set_tid_address`, `getrusage` and `times` (processor time only, to the nanosecond, divided into program and kernel by where the ticks of the clock find it)
- Users: `getuid`, `getgid`, `geteuid`, `getegid`, `getresuid`, `getresgid`, `getgroups`, `setuid`, `setgid`, `setreuid`, `setregid`, `setresuid`, `setresgid`, `setgroups`, `setfsuid`, `setfsgid`, `chown`, `fchown`, `lchown`, `fchownat`
- Signals: `kill`, `tkill`, `tgkill`, `rt_sigqueueinfo`, `rt_sigaction`, `rt_sigreturn`, `sigaltstack`, `rt_sigprocmask`, `rt_sigpending`, `rt_sigsuspend`, `pause`, `rt_sigtimedwait`, `signalfd4`, `alarm`, `setitimer` and `getitimer` (all three timers), `timer_create` and its four others
- Sockets, for TCP and UDP over IPv4 and IPv6 and between programs on the machine (`AF_UNIX`): `socket`, `socketpair` (the second kind), `bind`, `listen`, `accept`, `accept4`, `connect`, `sendto`, `recvfrom`, `sendmsg`, `recvmsg`, `sendmmsg`, `recvmmsg`, `shutdown`, `getsockname`, `getpeername`, `setsockopt` and `getsockopt`. Nearly all options that Linux 6.8 has can be set and asked for: see [Options of Sockets](#options-of-sockets). The buffers of TCP grow by themselves, unless the program chooses a size (`SO_SNDBUF`, `SO_RCVBUF`). Those of UDP have a fixed one: the program can ask for another, and `getsockopt` says what it has. Programs can send echo requests with `SOCK_DGRAM` and `IPPROTO_ICMP` or `IPPROTO_ICMPV6`, and root packets of every protocol with `SOCK_RAW`, with a header of its own if it wants to (`IP_HDRINCL`). A socket of the family `AF_PACKET` sees every frame at a card, or at all of them, and can send some, for root: with filters (`SO_ATTACH_FILTER`, which those for UDP and ICMP can have, too), with a ring in memory (`PACKET_RX_RING`), and a card that also listens to what is for others (`PACKET_MR_PROMISC`). With `IP_RECVERR` a program finds out why a datagram did not arrive and who said so, with `recvmsg` and `MSG_ERRQUEUE`. Through a local socket a program can hand open files to another one (`SCM_RIGHTS`), at most 253 with a message and 1024 on the way for a user other than root, and with `SO_PASSCRED` it learns who has sent something. Local sockets come as streams and in two kinds that keep messages apart, `SOCK_DGRAM` and `SOCK_SEQPACKET`, with at most 212,960 bytes in a message and 256 KiB waiting at one socket. The questions of `ifconfig` and `arp` about network cards (`SIOCGIFCONF`, `SIOCGIFFLAGS`, `SIOCGIFADDR` and the like) have answers, those of `ethtool` about its speed and driver (`SIOCETHTOOL`, also in `/sys/class/net`), and so have those that `ip` and `getifaddrs` ask on a netlink socket (`AF_NETLINK`), about cards, addresses, routes, rules and neighbours. All of that can be changed both ways and programs are told about it, see [Network](#network). On one with `NETLINK_SOCK_DIAG` it says what is known of each socket, and root can end a connection: `ss` with all its filters, `ss -i` and `ss -K` work.
- The rest: `brk`, `mmap`, `munmap`, `mprotect` (memory can be written and run at once, unless the program has given that up with `PR_SET_MDWE`), `mremap`, `msync`, `madvise` (`MADV_DONTNEED` and `MADV_FREE`, other advice is only accepted), `mincore`, `mlock` and its others (memory never leaves for a disk here), `memfd_create`, `shmget`, `shmat`, `shmdt`, `shmctl`, `semget`, `semop`, `semtimedop`, `semctl`, `msgget`, `msgsnd`, `msgrcv`, `msgctl` and the six calls behind `mq_open` (all as on Linux, except that `/dev/mqueue` does not show the queues with a name), `getrlimit`, `setrlimit`, `prlimit64`, `nanosleep`, `clock_nanosleep`, `clock_gettime`, `clock_getres`, `clock_settime`, `clock_adjtime`, `adjtimex`, `gettimeofday`, `settimeofday`, `time`, `uname`, `sysinfo`, `getrandom`

#### Headsets and Loudspeakers on USB

A headset, a loudspeaker or an adapter with a socket for headphones can be plugged in and pulled out while the system runs, on [any controller](#usb-controllers), directly or behind a hub. It has to follow USB Audio 1.0, as nearly all headsets do, or 2.0. `lsusb` says `sound` when it is used, and `not used` when it is not. On a whole system the sound [goes there by itself](../desktop/sound/README.md#several-sound-cards), and back when it is pulled out. The microphone of a headset belongs to the same card. One that stands alone, or that of a camera, is a card that can only record; `/proc/asound/cards` says so.

The driver takes the setting of a device that is nearest to 48,000 frames a second of 16-bit stereo. When a device has other rates only, or more bits or channels, it makes what the device wants. If the device's clock is not the computer's, the device says how much it wants and gets that.

Its keys for the volume work like those of a keyboard.

Not there: devices that know only version 3.0, those that say how fast they are only through what they record, and the volume of microphones, which stays as the maker has it.

**Nobody has tried a real one.** The tests use QEMU's loudspeaker (`-device qemu-xhci -device usb-audio,audiodev=snd0`) and a program that imitates others, whose descriptions have the shape that real devices have, which check every sample they get, and whose microphones count, so that a missing sample shows. Please tell us how it goes with yours.

#### USB Controllers

Computers since about 2012 have an xHCI controller, which takes devices of every speed. Older ones have controllers for some speeds each, and all of them work:

| Controller | Devices | Where |
| ---------- | ------- | ----- |
| xHCI | all | nearly every PC since about 2012, virtual machines |
| EHCI | fast ones: sticks, disks, network adapters, hubs | PCs from about 2002 to 2015. Those with an Intel chipset from 2009 on have a hub inside that translates for keyboards and mice |
| OHCI | slow ones: keyboards, mice | beside EHCI in PCs with a chipset from AMD, ATI or NVIDIA |
| UHCI | slow ones | beside EHCI in PCs with a chipset from VIA, or from Intel before 2009 |

Sound, microphones and webcams work on the older three as well. They have to have their data at a fixed time, and there is less of it to give away than on xHCI: a device that finds no room any more is refused, and a webcam goes on with a smaller setting. A slow device behind EHCI's translating hub can have packets of 860 bytes in each millisecond, all of them there together. That is enough for a headset, and for the small pictures of a webcam from that time. The line `Older USB controllers` in the kernel's messages says how many there are. They are asked a hundred times a second what is new, and whenever somebody waits, so they need no interrupt line.

**Nobody has tried them in a real computer.** QEMU has all three. OMG OS starts there from a stick on EHCI, and imitated sound cards and webcams on each of them say that nothing is missing. It has no hub that translates. That part was only tried with [a program](../../tests/os/usb_old.omg) that imitates such a hub and the three controllers, loses packets, refuses, stops transfers in the middle and pulls devices out, and says so when a byte is lost, comes twice or is waited for in vain.

#### Hubs of USB 3

A hub for USB 3 is two hubs in one case. Its half for USB 2 has the keyboards and mice, the other one the sticks, disks and network adapters that are fast. Both work, also with hubs behind hubs, and `lsusb` lists them as two. When a device and the fast half do not get along, not even after the strongest reset, the kernel switches that port off, and the device goes on at the speed of USB 2. The port comes back when the hub is plugged in again.

**Nobody has tried it with a real hub.** QEMU has only one of USB 1.1. [`hub3.c`](../../tests/fixtures/os/hub3.c) imitates the fast half, with links that are slow, need the strongest reset or never come up, and Linux 6.8 works with it as OMG OS does. It has to be built into QEMU, so no test runs with it by itself. In the source of QEMU 8.2:

```sh
cp tests/fixtures/os/hub3.c QEMU/hw/usb/
echo "system_ss.add(files('hub3.c'))" >> QEMU/hw/usb/meson.build
# after ./configure --target-list=x86_64-softmmu and ninja:
qemu-system-x86_64 -M q35 ... -device qemu-xhci,id=x,p2=4,p3=4 -device usb-hub3,bus=x.0,port=1 \
    -drive if=none,id=d,format=raw,file=stick.img -device usb-storage,bus=x.0,port=1.2,drive=d
```

What runs with every change is [`tests/os/usb_hub.omg`](../../tests/os/usb_hub.omg), where devices come and go between any two requests to a hub of either kind.

#### Fast USB Disks

SSDs in a case for USB 3 and newer adapters for disks usually know two ways to take their commands: one at a time, as every stick does (bulk only), and several at a time (UASP, "USB Attached SCSI"). OMG OS uses the second one when the disk and the controller can do it: it needs xHCI and a disk on USB 3. When a file is read or written, up to three commands of 64 KiB are on their way at once, so the disk does not wait for the next one.

Some of these adapters are known not to do that well. So as soon as one does not answer, or answers something else, it is reset and gets one command at a time until it is plugged in again. The log says `the disk goes on without UASP`, and whoever reads a file has waited for 15 seconds at most. A device that is more than a disk, one with keys for example, is used the older way from the start, because the reset would hit all of it. A disk that has nothing but UASP begins anew with it instead, three times at most when hardly anything works in between.

**Nobody has tried it with a real disk**, nor measured one. QEMU has a disk with nothing but UASP (`-device usb-uas,id=u -device scsi-hd,bus=u.0,drive=...`). There a large file is read in about 13 ms for each MiB, and in 14 ms from a stick; that says how much work it is for the processor, not how fast a disk is. [`tests/os/usb_uas.omg`](../../tests/os/usb_uas.omg) imitates disks with one way or both, which do their commands in any order, refuse, fall silent, stop, or are pulled out, and [`liar.omg`](../../tests/fixtures/os/liar.omg) is one with both ways for QEMU.

Not there: UASP on USB 2, where such a disk gets one command at a time, and more than 128 KiB on the way at once, which is what the file systems ask for.

#### USB Devices for Programs

For a USB device that the kernel has no driver for, a program can be the driver. That is how printers, cameras and phones are used on Linux too, and here it works the same way, so programs made for Linux with `libusb` or `libudev` find what they know:

- Each device is a file, `/dev/bus/usb/001/002` for the second one at the first controller, and what can be done with it are Linux's `ioctl` calls (`usbdevfs`): requests, transfers that the program waits for or not, and choosing interfaces, settings and configurations. One program has an interface for itself.
- `/sys/bus/usb/devices` says which devices there are and what each says about itself, with the names that Linux has for the files. Ubuntu's `lsusb`, also with `-t` and `-v`, shows it. Computers have several controllers, and hubs behind them, so a device is called `1-6.2` after the ports on the way to it.
- When a device is plugged in or pulled out, all who listen are told (`NETLINK_KOBJECT_UEVENT`, `add` and `remove`). A program that has it open gets back what was still under way, with `ESHUTDOWN`, and after that `ENODEV`.
- Printers, cameras, webcams, phones and Braille displays belong to root and the group `plugdev` (46), who can use them. All others are only for root: a program could read passwords from a keyboard, or change a key that one logs in with. Interfaces for sound are only for root too, also those of a webcam: the sound server knows [who may listen](../desktop/sound/README.md#microphones).

It differs from Linux in this:

- A driver of the kernel never gives a device away (`USBDEVFS_DISCONNECT` says `EBUSY`), so keyboards, sticks, network adapters and sound cards are only to be looked at. A device that the kernel uses cannot be reset by a program, and the controller itself, which looks like a hub, cannot be opened.
- Isochronous transfers, which webcams need, work with every kind of controller. A whole transfer has to fit in 254 records of the controller: 128 packets of 3 KiB do. There are no streams, no `mmap` of memory for transfers, and no device ever sleeps.
- The news are only about USB, and only `add` and `remove`.

This was compared with Linux 6.8 on the same machine in QEMU, with a program that imitates a device with USB 2 and with USB 3. **Nobody has tried a real device.**

#### Options of Sockets

An option that is not here gives `ENOPROTOOPT`, so that a program knows it and can do something else. What `setsockopt` accepts is also done, with the exceptions named below. `TCP_INFO` gives all numbers that Linux 6.8 gives.

- Time limits (`SO_RCVTIMEO`, `SO_SNDTIMEO`), when a program is woken (`SO_RCVLOWAT`, `TCP_NOTSENT_LOWAT`), how much may wait (`SO_RCVBUF`, `SO_SNDBUF`, for root beyond the limit with the two that end in `FORCE`), what the end does (`SO_LINGER`, `TCP_LINGER2`), who may share a port (`SO_REUSEADDR`, `SO_REUSEPORT`).
- One network card and no other: `SO_BINDTODEVICE`, `SO_BINDTOIFINDEX`, `IP_UNICAST_IF`, a number by which rules send packets another way (`SO_MARK`), and only machines without a router in between: `SO_DONTROUTE`, `IP_MINTTL`. Addresses that this machine does not have: `IP_FREEBIND`, `IP_TRANSPARENT`. Ports: `IP_LOCAL_PORT_RANGE`, `IP_BIND_ADDRESS_NO_PORT`.
- What comes with a datagram: when it came (`SO_TIMESTAMP` and its three relatives), to which address and card, through how many routers, with which type of service, how many were lost before it (`SO_RXQ_OVFL`), and why others were lost (`IP_RECVERR`).
- TCP: `TCP_NODELAY`, `TCP_CORK`, `TCP_QUICKACK`, the times of `SO_KEEPALIVE`, `TCP_USER_TIMEOUT`, `TCP_SYNCNT`, `TCP_MAXSEG`, `TCP_WINDOW_CLAMP`, `TCP_DEFER_ACCEPT`, `TCP_INQ`, `TCP_CONGESTION` (`cubic`, `reno` and `bbr`), `TCP_CC_INFO`, `SO_OOBINLINE` for urgent data (`MSG_OOB`, `SIOCATMARK`, `POLLPRI` and `SIGURG` are there too), and `SO_MAX_PACING_RATE`, which limits how many bytes go out in a second.
- UDP: `UDP_CORK` and `MSG_MORE`, `UDP_SEGMENT`, and no checksum for those who want that.
- Only kept: `SO_PRIORITY` (a card has no queue in which something could come first), `SO_BUSY_POLL`, `SO_DEBUG`, `SO_PASSSEC`, `UDP_GRO` (every datagram is given as it came, which a program that asks for more has to expect anyway), and the options of TCP Fast Open: data goes out right after the connection is made, one round trip later than it could.
- Not there: filters for TCP and between programs, larger programs in the kernel (eBPF), a ring for sending and several sockets that share the frames (`PACKET_TX_RING`, `PACKET_FANOUT`), times from the clock of a card (`SO_TIMESTAMPING`), `MSG_ZEROCOPY`, `SO_PEEK_OFF`, signatures of segments (`TCP_MD5SIG`, `TCP_AO`), moving a connection to another machine (`TCP_REPAIR`), options in the header of IPv4, IPsec, and groups only from certain senders.

A local socket has a path as its name, which appears on the disk and stays there until somebody removes it, or a name that starts with a NUL and is not on the disk. A program that looks up names on the network reads `/etc/resolv.conf`; when there is no such file, the kernel makes one up with the name servers that DHCP, a router or `/etc/network` named, or with 127.0.0.53 while [`namesd`](../names/) listens there. Any other call fails with "function not implemented", so in a program sound raises an error.

Debuggers work: `gdb` and `strace` as Ubuntu builds them show what they show on Linux, also for programs with threads and for ones that run already (tried by hand in QEMU). Root may look into every program. Others may look into programs of their own user that have not been another user before and do not hide (`PR_SET_DUMPABLE`), and of these only into those that they have started or that allow it (`PR_SET_PTRACER`), so that a program that has been taken over cannot read what is in the others. This is the setting `1` in `/proc/sys/kernel/yama/ptrace_scope`, which means the same as on Ubuntu; root can change it until it is `3`, which allows nobody anything until the next start. On 64-bit ARM the same is true of `gdb` and `strace` of Debian, with the registers and the hardware breakpoints of that processor. Differences from Linux: every thread of a debugger may ask, not only the one that began, and there are no `/proc/N/mem` and no `PTRACE_SECCOMP_GET_FILTER`.

On a whole system the service [`omg-crash`](../crash/README.md) makes a report of each program that a signal ends as a mistake (`SIGSEGV`, `SIGABRT`, `SIGQUIT` and the like): why, and where in the program that was.

What a signal ends that way can also leave its memory and the registers of all its threads behind, in a core file that `gdb PROGRAM CORE` opens. As on Linux there is none until a program's limit for it is raised (`ulimit -c unlimited`). `/proc/sys/kernel/core_pattern` says where it goes: a name such as `/var/crash/%e.%p`, or `|/bin/program %P %s`, a program that root's rights are given to and that reads it from its standard input. `core_uses_pid` and `core_pipe_limit` beside it and `/proc/sys/fs/suid_dumpable` mean what they mean on Linux. The file belongs to the user of the program, and nobody else can read it. Memory that was never written to is a hole in it, so it takes little room on the disk. It is not written to disks that programs look after ([Disks From Other Systems](#disks-from-other-systems)).

A program can have a handler for a signal, which runs as on Linux: with the registers, the signal mask and the reason where a C library looks for them, on a stack of its own if the program wants that, and a call that waits is cut short (`EINTR`) or made again (`SA_RESTART`). A fault in a program is a signal too: `SIGSEGV`, `SIGBUS`, `SIGFPE`, `SIGILL` or `SIGTRAP`. Without a handler for it the program ends, and the terminal shows what went wrong and where. Of each of the first 31 signals one can wait at a time. Those from 32 on form a queue, and each brings the value that its sender gave it, up to 1,024 of one signal and 16,384 in the whole system.

Limits to know about:

- What a program writes to a file is safe on the disk after `fsync`, `sync` or a write with `O_SYNC`, at `reboot` and `shutdown`, and otherwise within two seconds after it closed the file (see [Filesystem](#filesystem)). What the apps of the desktop save is there at once.
- A program can have 1,024 open files, the three of the console among them, and up to 4,096 if it raises that limit (`setrlimit`). How many files of the disk are open is only a question of memory. Sockets of the network are too.
- A pipe holds 64 KiB, and up to 1 MiB if a program asks for that (`F_SETPIPE_SZ`).
- PIDs go up to what `/proc/sys/kernel/pid_max` says, usually 4,194,304, and then start again at 300. None is given out while a program, a group or a session has it.
- About 1,000 programs and threads can run at once if there is memory for them. More than 64 are only started while a sixteenth of the memory is free. The terminal itself starts at most 8.
- Programs may not use the last 1 MiB of free memory, so that the kernel can still end them.
- The time of day comes from the clock chip (RTC), which is taken to be in UTC. Root can set it, and the chip is then set too. It can also be steered (`adjtimex`), so that it becomes right without a jump. On a disk with [all of the system](#all-of-the-system) the service [`timed`](../timed/) does that: it asks time servers from the start on, without further settings `time.cloudflare.com` and those that DHCP names. No sleep or timeout moves when the time is set, only waits until a time of day, as on Linux. Clocks count nanoseconds. A program that waits for a time (`nanosleep`, `poll`, `select`, `epoll_wait`, a futex, a signal, timers and alarms) is never woken too early, and a few microseconds late where the processor's own timer is free for that. On a computer without the old 8254 timer the first core needs it for the ticks, of which there are 100 in a second, and with only that core a wait ends with the next tick. Time limits of sockets always do. A timer that comes again and again interrupts the machine at most 10,000 times a second, and counts what it left out.

Programs look at the clock without a system call, as on Linux. Each has two pages of the kernel's in its memory: `[vvar]` says what time it is and how fast the time stamp counter goes, and `[vdso]` is a small library with `clock_gettime`, `gettimeofday`, `time`, `clock_getres` and `getcpu` that reads it. C libraries, Go and Java find it by themselves (`AT_SYSINFO_EHDR`). In QEMU without KVM a look takes 134 ns instead of 1,800. Where the counters of the processor cores do not agree, or do not always count equally fast, the page says so and the library makes the system call. Programs that OMG builds do not use it yet.

A program can have a file in its memory (`mmap`), for itself or shared with everybody who has the file, as on Linux: what one writes the others see at once, also with `read`, and it gets to the disk with `msync`, with `fsync`, or on its own like anything else that is written. Only the pages that a program touches are read, so a file can be larger than the memory of the machine. Behind the end of the file is `SIGBUS`. Programs also share memory without a file, with `MAP_SHARED` and `MAP_ANONYMOUS` or with `memfd_create`; a child inherits it. From a FAT disk a program gets a copy of each page, so a mapping that is shared and written to is refused there (`ENODEV`). The files in `/dev` cannot be mapped, except `/dev/zero`.

When the CPU offers them, SMEP, SMAP and UMIP are on: the kernel cannot run or touch a program's pages by mistake, and a program cannot read where the kernel's tables are. There is no protection against side channels such as Meltdown and Spectre: the kernel stays mapped while programs run.

### Filesystem

The format is called OMGFS 3 and described in [OMGFS.md](OMGFS.md), with the reasons in [decision 24](../../docs/adr/0024-filesystem.md). Names have up to 255 bytes, as on Linux, in UTF-8. There can be as many files as there is room for, and each may take up all of the disk that is free. A disk can have up to 55 TiB, and a file without any contents of its own, or with up to 1 KiB of them, takes no block for itself.

Everything about files is in one tree of blocks. Nothing that is in use is ever written over: a change goes to free blocks, those of the tree that lead there are written anew too, and last comes one block that says where the tree now begins. There are two places for that one, which take turns, and it has a number and a checksum. When the machine starts, the newest that is whole is the one that counts. So a power cut leaves the files as they were before the change or after it, never in between. Starting takes the same time however many files there are.

Changes are collected for one to two seconds and then become permanent together, all or none. Making, renaming and removing files therefore does not wait for the disk. After a power cut the disk has all files as they were at one moment of the last two seconds, or later if something called `fsync` or `sync`: a change is never there without the ones before it. If the disk refuses to take the changes, all since the last ones that it took are gone, `fsync` and `close` say so, and the system goes on from there. Only when it refuses four times in a row is nothing more written until a restart. What a program writes to a file counts as a change when it closes the file, and for one that stays open for long after half a minute.

What is to be written to a disk waits in a queue, and a task for each disk (`sys/writer`) writes it out. So a slow stick does not keep anybody from the files on other disks, nor a program that only reads. Writes get to the disk in the order in which they were made, as far as it matters: nothing that relies on another write goes out before that one is safe. Whoever writes more than the disk does in a second waits until there is room again, and a queue never takes more than a sixteenth of the memory. `fsync` and `sync` wait until the disk has everything. `Writeback` in `/proc/meminfo` says how much is still to be written. When a stick is pulled out before everything was on it, OMG OS says so; `umount` and the button for taking it out wait.

Every block has a checksum, also those with the contents of files, and it is kept in the block that leads there. So what a disk has damaged, or has said to have written and has not, is noticed when it is read: a program gets an error (`EIO`) and never the wrong bytes. There is no second copy to repair it from. If the beginning of the tree is damaged, the state before that is used, but only for reading, because blocks that it leads to may have been used again since. `image.omg older` makes it the one that counts. The first block of the disk has a copy at the end, and which blocks are free can be known from the files. `image.omg mend` makes both again, and so does the installer when it repairs a system.

A program sees the disk as Linux would show it: paths with `/`, `.` and `..`, a current directory, `rename` that replaces what was there, and files that can still be read after they were removed. Every file has an owner and permissions: see [Users and Permissions](#users-and-permissions).

There are symbolic links, which can lead anywhere, also to another disk, to `/dev` or `/proc`, or to nothing. A path can go through 40 of them, as on Linux, and has at most 4,095 bytes with what they say put in, as there. `ls` on the console shows where a link leads, and OMG Files goes there.

A file can have several names (hard links), all of them equal, also in several directories. It is gone when the last name is removed and nobody has it open any more. The two kinds of links are what `ln` and `ln -s` make.

Without a disk, the volume is 1 MiB of memory and is gone at the end.

### Users and Permissions

Every program runs as a user and in some groups, which are numbers from 0 to 65534, and every file has a user, a group and permissions. The rules are Linux's: the owner, the group and all others can each be allowed to read, to write and to run a file or go through a directory; making and removing files is up to the directory; in one with the sticky bit, such as `/tmp` should be, only the owner of a file removes it; in one with the setgid bit new files get the directory's group. A program can only signal programs of its own user, and only see where those are (`/proc/PID/cwd` and `exe`).

User 0 is root, who may do everything. The kernel starts `/bin/init` and all programs of the console as root, so without a program that logs people in, everything runs as root. Such a program changes to the user with `setgroups`, `setgid` and `setuid`, and there is no way back from that: the setuid bit, which gives a program the rights of its file's owner on Linux, does not exist here, and `chmod` refuses it. A program of an ordinary user that needs something done that only root may do has to ask one that runs as root, through a local socket. `SO_PEERCRED` says there who is asking.

What makes up root's power are 41 single rights, the capabilities of Linux, and a program can give up those that it does not need. A server that listens on port 80 and does nothing else as root keeps `CAP_NET_BIND_SERVICE`; whoever breaks into it then has no more than that. Each thread has the five sets of Linux (effective, permitted, inheritable, bounding, ambient), with its rules for `capset`, `setuid`, `PR_SET_KEEPCAPS`, the "securebits" and starting other programs, and `/proc/PID/status` shows them. `setpriv` and `capsh` work. A program that an ordinary user starts has only the ambient ones, because files have no capabilities here. Not every right has something to do here: there are no kernel modules to load, for one.

Only root can mount disks, write to `/proc/sysrq-trigger`, `/proc/sys/vm/drop_caches`, `/proc/sys/vm/overcommit_memory`, `/proc/sys/kernel/panic`, `/proc/sys/kernel/watchdog_thresh`, `/proc/sys/kernel/yama/ptrace_scope`, the settings in `/proc/sys/net` and `/dev/kmsg`, and listen on ports below 1024. The screen, the keyboard and the mouse are for root and group 44, a new pseudo terminal for the user who made it. The kernel does not know the names of users and groups; programs look them up in `/etc/passwd` and `/etc/group`. There are no limits on how much memory, disk or processor time a user may take, and no access control lists.

The time of the last change of a file is kept with nanoseconds, from the year 1697 to 2242. When a file was read last is kept as on Linux with `relatime`: again when it was changed since, or after a day, so that reading alone hardly makes a disk write. The new time waits in memory until something else is written to that disk, for `sync`, unmounting or the end. `mount` knows `noatime`, `nodiratime`, `strictatime` and `relatime`, also with `remount`, and a program can open a file of its user with `O_NOATIME`. On FAT and exFAT it is not kept.

### Disks From Other Systems

A USB stick or a memory card that Linux, Windows, a Mac or a camera has formatted with FAT32, FAT16, FAT12 or exFAT can be used as well. exFAT is what sticks and cards above 32 GB are sold with. When it is plugged in, or was when the system started, each of its partitions gets a directory below `/media`, with the label of the partition as its name, and the terminal says so:

```
sdb1, 14 GiB, FAT32, HOLIDAY is at /media/HOLIDAY
```

Partitions of other disks are listed by `lsdisk` and mounted only when somebody asks: `mount sda2` puts one below `/media`, `mount sda2 /data` at `/data`. An OMGFS partition can be mounted too, so one system can look into another one's disk. Disks are called `sda`, `sdb` and so on in the order in which they were found, NVMe disks `nvme0n1`, virtio disks `vda` and `vdb`, and their partitions as on Linux: `sda1`, `nvme0n1p1`. All programs find the files on such a disk by their paths, and those that make Linux's system calls can use `mount`, `umount2`, `statfs` and `sync`.

`mount -o remount,ro /data` has nobody write to a volume any more, and `mount -o remount,rw /data` gives it back. As on Linux the first one is refused (`EBUSY`) while a file is open for writing. With `remount,ro,force`, which Linux does not know, it is taken all the same, and programs with such files get `EROFS`. While a volume with OMGFS is read-only in this way, root may write to its partition; afterwards the kernel goes on from what is there.

`mount -t tmpfs -o size=64m tmpfs /work` puts an empty directory over `/work` that is only in memory, as on Linux: its files are gone after `umount`. The options are `size=` (also in percent of the memory), `nr_blocks=`, `nr_inodes=`, `mode=`, `uid=` and `gid=`; `huge=`, `noswap` and `inode64` are taken and change nothing. Without `size=` it can have half of the memory. Only what is in files counts, not their names. With `remount` the limits can be changed, but not below what is there. Left out: `mpol=` and quotas.

What was changed is on the disk after `fsync`, when a program closes the file, after `sync`, and otherwise after a second or two without changes. From then on the disk is marked as in order and can be pulled out without `umount`. A program that is in one of its directories then is nowhere: whatever it looks for or makes there is an error, until it goes to another directory. If it is pulled out earlier, or the power fails, what was finished before stays, and no file gets a part of another one, but space can be left that belongs to no file. The system says when that may have happened, the next time it sees the disk, and `fsck.fat` or `fsck.exfat` on Linux or "Error checking" on Windows gives the space back; OMG OS cannot do that itself.

What FAT cannot do, or does differently: a file has less than 4 GiB, but with exFAT it can fill the disk. `HOLIDAY` and `holiday` are the same name. A name cannot have any of `\ : * ? " < > |` in it or a dot or space at its end, and has up to 255 characters. The only permission is whether a file can be written to, and files have no owners: all of the disk belongs to who owns the directory where it is mounted. That is root, until root gives it to somebody with `chown`. A program's local socket cannot have its name there, and there are no links. Times are taken to be in UTC, because the clock of the PC is. exFAT says how far a time is off from UTC, and that is heeded.

**Disks of Windows (NTFS), Linux (ext4, ext3, ext2, btrfs, XFS) and Macs (APFS, HFS+)** can be read, also when BitLocker, LUKS or a Mac has encrypted them. Those with NTFS, also inside of BitLocker, and with ext4, ext3 and ext2 can be changed as well, when somebody asks for that: with "Allow changes..." in the file manager, or `omg-mount --write`. In the desktop sticks with them show their files by themselves, and the file manager has the disks of the computer. Both ask for the recovery key or the password of an encrypted one, each time. For others `omg-mount /dev/sda3 /mnt` shows what is on one, and `umount /mnt` ends that. The kernel does not know these filesystems. It asks a program, [`omg-mount`](foreign/README.md), which has no rights but to this disk.

**Any program can have the files of a directory.** It opens `/dev/fuse`, root mounts that with the type `fuse` and the options that Linux has for it (`fd=`, `rootmode=`, `user_id=`, `group_id=`, and if wanted `default_permissions` and `allow_other`), and then the program reads there what others want of these files, and writes answers, in version 7 of the protocol of Linux (`linux/fuse.h`). Its files can be changed as well, unless they are mounted with `-r`. As on Linux, only programs of the user in `user_id` can use them without `allow_other`, not even root can, and without `default_permissions` the program itself decides who may do what. What is different from Linux:

- Everything that is changed goes to the program at once, and whoever changes it waits for the answer. So nothing gets lost that a program believes to be written, and an error comes from the call that caused it. `FUSE_FLUSH` is only sent when something was written through that descriptor. There is no `FUSE_WRITEBACK_CACHE`, no opening that empties a file (`FUSE_ATOMIC_O_TRUNC`), and memory that programs share cannot be written to a file of this kind (`MAP_SHARED` with `PROT_WRITE` is `ENODEV`).
- An answer is one `write`. There are no requests for extended attributes, for locks, which are the kernel's own, or for `ioctl` and `poll`, no `FUSE_INTERRUPT`, and the only way to look into a directory is `FUSE_READDIR`, with places that grow and are above 0 and less than 2^59.
- A directory is opened by the program when its names are read, not before, so an error comes from `getdents64` and not from `open`.
- When the program ends, its volume is gone at once, as if a stick had been pulled out. Linux keeps the directory, and every use of it fails, until somebody unmounts it.
- Whoever waits for an answer can be ended at any time. Only a change that the program has read already is waited for when a signal comes, so that nobody makes it twice, but `SIGKILL` ends that as well. `umount` of what can be changed asks the program to write everything (`FUSE_SYNCFS`) and waits for its answer, if it knows that request. `umount -f` and `umount -l` end all waiting.
- A change that the program does not know (`ENOSYS`) is `EPERM`, everything else is `EIO`.
- `mmap` reads at once what it was asked for, unless that is more than 64 MiB, and a program is read completely before it starts. The windows of the kernel itself, which are there without the desktop, do not show such directories.
- User and group numbers above 65534 are shown as 65534.
- If what is mounted is a disk or partition in `/dev`, the volume belongs to it: it cannot be mounted a second time, `umount /dev/sda3` finds it, and it goes away when the disk is pulled out.
- One more option, `label=NAME`: the volume does not cover the directory but gets one of this name in it, or `NAME-2` if there is one. The directory goes away with it, as with sticks in `/media`.

Left out: writing to disks of Linux, other filesystems, and making partitions of one's own. [`omg-sticks`](sticks/README.md) formats a stick. At most 15 volumes can be mounted besides the one with the root directory. On an exFAT disk, characters of its name that are not ASCII become `_` in the path. All of this was tested with disks made by `mkfs.fat`, `mkfs.exfat`, `mcopy` and `sfdisk` and checked by `fsck.fat`, `fsck.exfat` and The Sleuth Kit, after thousands of random changes and power cuts, and in QEMU. An exFAT disk was also changed by Linux 6.8 and by this code in turns, and each found every file of the other as it should be. But none of it was tried with a real stick, nor with one that Windows, a Mac or a camera has formatted.

### Disks with Sectors of 4096 Bytes

Such a disk can only read and write 4096 bytes at a time. Some NVMe disks are like that, and many USB cases for disks above 2 TB. Everything in the kernel, in `/proc` and in the tools goes on counting in units of 512 bytes; only the driver of the disk counts in its sectors, and `/sys/block/X/queue/logical_block_size` says how large they are, as on Linux. What is not whole sectors, `disk_io` in `disk.omg` reads, changes and writes back. That costs a reading for each such write, so FAT and exFAT have sectors of 4096 bytes themselves there, and OMGFS writes blocks of that size everywhere.

No BIOS starts from such a disk, UEFI does. SATA disks of this kind are refused, because QEMU has none and nobody here could try the driver. All of this has run in QEMU only.

### Disks Behind Intel's VMD

In many notebooks and PCs with an Intel processor of the 11th generation or later the disks are not where a system looks for them. The firmware has switched on the Volume Management Device, called "VMD" or "RST" in its settings, and the ports of the disks are on a PCI bus that only this device leads to. Windows' own setup shows no disk on such a computer until somebody gives it a driver from Intel.

[`vmd.omg`](kernel/vmd.omg) goes there before the drivers start: it numbers the buses, gives each device its memory, and passes its interrupts on through VMD's table. After that the drivers for NVMe and SATA find those disks like any others. `lspci` and `/sys/bus/pci/devices` show what is behind the first VMD as `0001:e1:00.0`. The kernel's log says how many devices there are:

```text
[OMG-OS] Intel VMD at 0000:00:0e.0: 2 devices behind it
```

A disk that belongs to a volume of Intel's RAID is left alone and does not appear, because writing to one of its disks would break the volume. The log says that as well. Volumes themselves cannot be used. With `disks=off` on the kernel's command line nobody touches the VMD.

**No real one has been tried.** What it does was compared with Linux 6.8 on [an imitation](../../tests/fixtures/os/vmd.c) for QEMU, which both systems take for a VMD of the 11th generation (8086:9a0b): one disk and six, NVMe and SATA, behind ports and a switch, with its memory below and above 4 GiB, and with the files of a system on it that writes, restarts and reads them. It has to be built into QEMU, so no test runs with it by itself. In the source of QEMU 8.2:

```sh
cp tests/fixtures/os/vmd.c QEMU/hw/misc/
echo "system_ss.add(files('vmd.c'))" >> QEMU/hw/misc/meson.build
# after ./configure --target-list=x86_64-softmmu and ninja:
qemu-system-x86_64 -M q35 ... -device vmd,id=v,addr=0e.0 \
    -device pcie-root-port,id=p,bus=v,chassis=9,addr=6.0 \
    -drive if=none,id=d,format=raw,file=disk.img -device nvme,bus=p,drive=d,serial=1
```

No firmware for QEMU starts from there, so the system needs another disk or a stick to start from. What runs with every change is [`tests/os/vmd.omg`](../../tests/os/vmd.omg): thousands of made-up computers with bridges, switches and devices as a firmware may have left them. Every device has to be found once, and every address has to lead to the right one.

### Disks as Files

A whole disk is a file in `/dev`, and so is each of its partitions, with the same names as above: `/dev/sda`, `/dev/sda1`. Their bytes can be read and written at any place, and a write returns when they are on the disk. `/proc/partitions` lists them, and `/sys/block/sda` has the files `size` (in units of 512 bytes), `removable`, `ro` and `device/model`.

They belong to root and group 6. Writing to a disk with something on it that is mounted is refused (`EBUSY`), and so is writing to a partition that is mounted. That is asked for every write, also when the disk was opened before. Only the program that looks after a volume (`/dev/fuse`) may write to the partition that it is on. Its bytes are on the disk after `fsync`. Linux lets root do this; here even root cannot damage the running system that way. When a disk is pulled out, a program that has it open gets an error from then on, also when another disk gets the same name.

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

`check` is for scripts: it says what is wrong. To see what that means for the files, and to repair it, there is [`fsck`](check/README.md), on OMG OS and here: `bin/omg tools/os/check/fsck.omg omgos.img`.

Disks and images with OMGFS 2, from before December 2026, cannot be read any more. They are refused with a message and not changed. Build a new one, and take files out of the old one with an `image.omg` of that time.

To compile OMG programs on OMG-OS, put `omg` and its runtime on the disk (tested in a machine with 128 MiB of memory):

```sh
bin/omg tools/os/build_os.omg --add bin/omg=bin/omg --add bin/x64=bin/x64 omgos
```

Then `omg --build hello.omg hello` on the console makes a program, and `./hello` runs it. `omg hello.omg` and the other commands that need only files and the console work too.

### Physical Memory Map

This is the layout the bootloader leaves. The kernel sees all of it at `DIRECT_BASE` more than that.

| Physical Address | Size | Purpose |
| ---------------- | ---- | ------- |
| `0x0000_0500` | 1 B | BIOS boot drive number saved by Stage 1 |
| `0x0000_0600` – `0x0000_09FF` | 1 KiB | VESA VBE controller info (`0x0600`) & selected `ModeInfoBlock` (`0x0800`) |
| `0x0000_5000` – `0x0000_5C03` | ~3 KiB | BIOS INT 15h E820 memory map (`0x5000` count + up to 128 × 24 B entries at `0x5004`) |
| `0x0000_6000` – `0x0000_60FF` | 256 B | `BOOT_INFO` handoff block (`!OMGOS64` magic, VBE LFB address/geometry/RGB masks, E820 count, kernel/BSS sizes, OMGFS bounds, from UEFI the address of the ACPI RSDP at `+0x50`, 0 when unknown, and which disk this came from: a GUID at `+0x58`, what kind of GUID at `+0x68`, the kernel's sector at `+0x70`, and on an installed disk which system this is at `+0x69` and its seconds on trial at `+0x6A`, from UEFI at `+0x78` where the firmware's call for reading variables is, with the other two and the memory that they need at `0x6400`, and at `+0x80` the 128 bytes of what the screen says about itself, EDID, or zeros) |
| `0x0000_6400` – `0x0000_6BFF` | 2 KiB | From UEFI: those pieces of memory, where each is, how large and of what kind |
| `0x0000_7C00` – `0x0000_7DFF` | 512 B | Stage 1 MBR bootloader |
| `0x0000_7E00` – `0x0000_8DFF` | 4 KiB | Stage 2 bootloader (Real Mode → VBE → Unreal → PM32 → LM64) |
| `0x0001_0000` – `0x0001_3FFF` | 16 KiB | Stage 2 INT 13h disk bounce buffer (32 sectors per read) |
| `0x0001_E000` – `0x0001_EFFF` | 4 KiB | Where the other processor cores start, in 16-bit mode (`cores.omg`) |
| `0x0001_F000` – `0x0001_FFFF` | 4 KiB | **Sound Blaster 16 ISA DMA** Channel 1 auto-init ring buffer (two 2,048-byte half-buffers in low DMA-addressable RAM, page `0x01`, offset `0xF000`) |
| `0x0002_0000` – `0x0002_5FFF` | 24 KiB | 64-bit page tables: PML4 (`0x20000`), PDPT (`0x21000`), 4× PD (`0x22000`–`0x25FFF` → 2,048 × 2 MiB pages = 4 GiB). Entries 0 and 128 of the PML4 are the same |
| `0x0002_8000` – `0x0002_8219` | 538 B | 64-bit GDT (`0x28000`), with a TSS descriptor for each processor core, its GDTR (`0x28200`) and the IDTR (`0x28210`); the bootloader's own GDTR is at `0x28030` |
| `0x0002_9000` – `0x0002_9FFF` | 4 KiB | 256-entry 64-bit IDT |
| `0x0002_A000` – `0x0002_AFFF` | 4 KiB | Hand-assembled privileged instructions (`cpu.omg`) |
| `0x0002_B000` – `0x0002_BFFF` | 4 KiB | A TSS for each processor core, the kernel lock (`0x2BA00`), and from `0x2BC00` on what the way in needs to know when programs have their own page tables (`apart.omg`) |
| `0x0002_C000` – `0x0002_FFFF` | 16 KiB | The kernel's log (`klog.omg`) |
| `0x0006_0000` – `0x0009_EFFF` | 252 KiB | Stack of the console's task, which `kernel_main` becomes (starts at `0x9F000`, or at `0x9D000` when started by UEFI, since many firmwares keep the pages above that, and grows down; the page below it is absent) |
| `0x0010_0000` – `0x003F_FFFF` | ≤ 3 MiB | Flat 64-bit OMG kernel binary (`_start` → `kernel_main`), `.data`, and zeroed `.bss` (total image + `.bss` bounded below `0x0040_0000`) |
| `0x0040_0000`+ | 32 KiB per GiB | The bitmap of free pages. It goes into the first free piece of memory above 4 MiB that is large enough, which is nearly always here |
| behind it | dynamic | PMM-allocated physical pages: kernel heap (1–8 MiB at the start, more when it is needed), the picture of the console, task stacks |
| MMIO (VBE LFB) | ~3 MiB | VESA VBE 32-bit Linear Framebuffer |

Started by UEFI, the kernel finds the same things in the same places, except those that belong to the BIOS boot loader (below `0x5000`, and Stage 1, Stage 2 and the bounce buffer). `0x0002_6000` holds one more page table then, if the firmware put the loader above 4 GiB. Nothing of it is between `0x0003_0000` and `0x0005_FFFF`, because some firmwares keep that for themselves (QEMU's with Secure Boot does).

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

## The Console

Until a program takes the screen, it is a terminal of the kernel's own. On a disk with [all of the system](#all-of-the-system) it shows what `/bin/init` and the services say in the seconds before the login screen, and again after the last program with the screen has ended; nobody can type there, because its commands are root's and nobody was asked who they are. On the small disk of `build_os.omg`, and with `init=none` on the kernel's [command line](#kernel-command-line), it is where one works: `omg@bare:/$ `.

`Up` and `Down` bring back the last 16 commands, `PageUp`, `PageDown` and the wheel of the mouse show what has left the screen (512 lines are kept), `Ctrl+C` clears the line that is typed or stops the program that runs, and `Ctrl+L` clears the screen. What a program prints is understood as xterm would (`vt.omg`), so full-screen programs such as `nano` work.

| Command | Description |
| ------- | ----------- |
| `help` | List these commands |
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
| `run <file.omg> [arguments]` | Run a program in OMG with `/bin/omg`, if that is on the disk (`build_os.omg --add bin/omg`) |
| `<program> [arguments] [&]` | Run a compiled program from the current directory or `/bin` ([Programs](#programs)), such as `about`; `run <program>` does the same. `Ctrl+C` stops it, and `Ctrl+Shift+C` one that takes over the keyboard |
| `echo <text>` | Print the text |
| `ps` | Show all preemptive kernel tasks (`PID`, state, ticks, name). With several processor cores `RUN/2` is a task that runs on core 2 |
| `kill <pid>` | Terminate a program or a background task (not PID 0, the console) |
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
| `clear` | Clear the screen |
| `reboot` | Restart the machine, through the reset register of the ACPI tables or else the keyboard controller |
| `shutdown` / `halt` | Switch the machine off. The power button does the same. A machine that cannot switch itself off says when it is safe to do so |

### Files on a New Disk

`build_os.omg` puts these on it:

- `readme.txt`, what one can do there
- `hello.omg` and `fib.omg`, two programs in OMG, for `run`
- `bin/about`, a compiled program ([`programs/about.omg`](programs/about.omg)) that says where and when it runs. The boot self-test starts it.
- `bin/fetch`, which gets a file from the web ([`programs/fetch.omg`](programs/fetch.omg))
- `bin/omg-install`, [the installer](install/README.md), and in `usr/lib/boot` what it writes to a disk: `bios.bin` and `bootx64.efi`, the boot loaders with the kernel, and `choose.bin` and `choose.efi`, which choose one of [two systems](update/README.md). On the disk with all of the system `unlock.img` is there too

---

## Running the Test Suite

Run the fast OMG-OS 2.0 build and binary disk-image verification suite (~40 seconds, zero Python/Node dependencies — verifies `--check`, default & custom `--kernel` builds, exact image sizes, MBR signature & partition table, Stage 2 bootloader, kernel entry stub & `< 2,040 KiB` size budget, OMGFS 3 and all 10 files, read by a second program that knows only the description of the format, `image.omg` and `omgfs.omg`, the kernel's code for files as a Linux program (compared with a model, with thousands of power cuts, failing and hostile disks), Fixed VHD footer & checksum, and `run-qemu.sh` syntax + `-device sb16`):

```sh
tests/run.sh os
```

Boot it for real in QEMU with no window (~80 seconds; needs `qemu-system-x86_64` and OVMF, and skips itself without them). CI runs this on every pull request:

```sh
tests/run.sh os-boot
```

It drives one machine like a person would (boot, self-test, commands typed on the emulated keyboard, a file that is still there after `reboot`, `shutdown`), checks that tasks which misbehave are stopped and nothing else, that the console is on the screen, runs compiled OMG programs on a second machine (input, memory, three at once, and ones that reach for the kernel's memory) and on a third (files and directories, a full disk, and `omg` compiling a program that then runs), cuts machines off in the middle of writing and looks at their disks from outside, boots five differently built machines (32 MiB, 5 GiB, every CPU feature, a Q35 board with no sound card and a disk the kernel has no driver for, a PC without the 8254 timer), does the same with SATA and NVMe disks (the self-test, a file that survives a reboot, the right disk among several, a disk that reports errors), types on a USB keyboard and moves a USB mouse, unplugs one, starts from a USB stick and pulls it out and plugs it in again, starts the same image from UEFI on a board with nothing old on it, makes the kernel panic, and checks that a deliberately broken kernel is reported as a failure.

Processors of other kinds than QEMU's, imitated by Bochs (~75 seconds; without Bochs, only one more machine in QEMU):

```sh
tests/run.sh os-processors
```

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
| `console=serial` | Every line on the console also goes to COM1, as `[TERM] ...` |
| `selftest=full` | The boot self-test may write to the disk (it creates, copies, renames and deletes files, and uses the space of the last two if nothing is there), cuts the power to a small filesystem in memory at every one of its writes, sets the clock chip to other years for a moment, and starts seven tasks that break the rules to see that each is stopped |
| `net=echo` | For tests: send back what arrives on UDP and TCP port 7, call whoever asks for it on UDP port 8 (and send the way BBR does if they want that), look up the names that arrive on UDP port 9, and let the network sleep for as long as somebody says on UDP port 10 |
| `net=deaf` | For tests: a network card that never interrupts |
| `init=none` | `/bin/init` is not started, if there is one |
| `terminal=root` | For tests: the console takes commands also while `/bin/init` runs. All of them are root's |
| `cpus=2` | Use no more than two processor cores |
| `idle=hlt`, `idle=6` | A core with nothing to do only stops, or sleeps no deeper than C6, whatever the tables of the firmware offer ([above](#power)) |
| `idle=any` | For tests: the depths are also used on a processor that does not say that its clocks go on meanwhile |
| `pti=on`, `pti=off` | Programs have page tables without the kernel, or not, whatever the processor is ([above](#processors-that-give-memory-away)) |
| `panic=30` | What `/proc/sys/kernel/panic` says at the start: after a panic the machine starts again, here after 30 seconds. A system from a stick does it after 60 without this |
| `watchdog_thresh=20` | The same for `/proc/sys/kernel/watchdog_thresh` |
| `fault=panic` | Once the console is up, the kernel faults on purpose and panics |
| `fault=lock` | And here one core takes the kernel lock and never gives it back |
| `fault=handover` | For tests: the kernel first switches on what a firmware could have left on ([`handover.omg`](kernel/handover.omg)) |
| `sound=all` | The loudspeakers of HD Audio play on while something is plugged into a socket for headphones, for a computer that says it is when it is not |
| `lines=screen`, `lines=none` | What the kernel says while it starts is on the screen until a program takes it, or a key is pressed. That is so by itself for a system [from a stick](stick/README.md) |
| `trial=100` | It also does that when there is no desktop after 100 seconds (240 without this) |
| `selftest=none` | No self-test at the start |

On real hardware a system [from a stick](stick/README.md) takes them from the file `OMGOS\OPTIONS.TXT` on the stick. There is no way to set them for an installed system or in VirtualBox yet.

### VirtualBox

On Windows with Oracle VirtualBox installed, enable the optional live headless hypervisor boot check (boots `omgos.vhd` via `run-vbox.ps1 -Headless`, verifies COM1 self-test output for real CPUID/MHz, PCI enumeration, PIT preemption, `SB16: present=1`, `Console ready`, and valid framebuffer PNG capture):

```sh
OMG_OS_LIVE_BOOT=1 tests/run.sh os
```
