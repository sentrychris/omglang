# What a fine screen costs the desktop

Measured on 2026-12-25, when OMG OS had learnt to start with the size that
the screen has instead of 1024x768 (backlog K30). A screen of 3840x2160 has
four times as many points as one of 1920x1080 and ten times as many as
before. The question was whether the window server can still keep up.

## How

A virtual machine in the cloud with four processors, Linux on x86-64, no
graphics card. `omg-desktop` ran alone, without showing its picture anywhere
(`--output none`), so this is the drawing only, not the way to a screen.
Everything was built with `omg --build`.

- *Pictures*: a program with a window as large as the screen changes it and
  hands all of it over, as fast as it can, for three seconds.
- *Dragging*: a window of a quarter of the screen is moved 50 times; counted
  is the processor time of the server.

## What came out

| | 1920x1080 | 3840x2160 |
| --- | --- | --- |
| Whole pictures in a second | 66 | 14 |
| Processor time for 50 movements | 0.06 s | 0.40 s |

- **Ordinary work is fine.** Programs made with the toolkit hand over only
  what has changed, and moving a window takes 8 ms at the larger size.
- **Films and games in a window of the full size are not**, at 3840x2160: 14
  pictures in a second, with one processor busy all the time. Each picture is
  32 MB that go through a socket and are copied into the window and again
  onto the screen.

## What follows

A program and the server that share memory need the socket only to say what
has changed. X11 has that (MIT-SHM), and the kernel's `mmap` for files that
several programs share is the first half of it. That is G31 in the backlog.

Not measured: real hardware, where the memory of the graphics card can be
slower than that of a virtual machine, and OMG OS itself.
