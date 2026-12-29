# An attack on OMG OS

2026-12-29, for K65. Agents of this project tried to break into copies of OMG OS in QEMU, and
into its programs on Linux, as strangers on the network, as somebody who gives you a file, and as
a user without rights. **This is no review by somebody else (K29):** it was made by the same kind
of hands as the system. That somebody looked and found much says that there is more.

About 60 faults were repaired, each with a test. The 20 that matter most go into 0.3.0. What was
wrong is said in the commits in few words, because older versions are still in use: update them.

## What was attacked, and how

| Part | How |
| ---- | --- |
| The network inside the kernel | Read against the RFCs and known faults of other systems. The kernel's own code runs as a Linux program in which every piece of memory ends where nothing is, and gets packets made at random (`tests/os/net.omg`) |
| System calls | Random calls as a user without rights, from several programs and on several processors; memory that a call must not show (`udents.omg`) |
| TLS, SSH, packages, updates, passwords, encrypted disks | Servers and clients that lie, send too early, too much or nothing; times of answers |
| Wi-Fi, names, printers, scanners, folders and phones | An access point, a printer, a server or a device made for harm |
| Browser | A page's process that was taken over asks the browser for what it must not have; answers without an end |
| Files | Archives, pictures, films, subtitles, PDF, Office documents and fonts, damaged at random and made on purpose |
| Services of root, `admin`, the login, planned tasks | Read, all of them, for files of users, links, names and places that a user can take |

## What held

Nobody became root in what was tried, and no write outside of its memory was found, neither in the
kernel nor in a program. One way that might have led to root, in a short moment while the computer
starts, was found by reading and is closed. OMG's lists have an end that is checked, so a
damaged file ends a program at worst. Most faults were of three kinds: work or memory without a limit, two parts that read the same thing
in different ways, and what was said by a stranger and believed too early.

## What was not reached

- Real hardware, and drivers other than those that QEMU has or that are imitated here.
- Whether two processors that copy the same memory at the same moment can fool a system call, and
  descriptors that are sent to another program while they are closed.
- How long the sums of elliptic curves take: measurements on these machines say nothing.
- The compiler, and the runtime of programs in C and JavaScript.
- What somebody can do who has the computer in their hands and an unencrypted disk: everything.

## What is left

- What an acknowledgement of TCP costs when very much is on its way and it has many gaps.
- `udp_open` cannot say from whom alone it wants to hear, as `connect` does. `namesd` looks at the
  sender itself.
- A page of the browser has no limit for its memory of its own; the system ends the largest
  program when there is none left.
- Links on a folder of another computer can point to files of this one, as with `sshfs`. A program
  that follows them reads what its user may read.
