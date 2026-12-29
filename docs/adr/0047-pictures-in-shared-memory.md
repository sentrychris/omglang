# 47. Large pictures lie in memory that the program and the window server share

Accepted, December 2026.

## Context

A window of 3840x2160 has 33 MB of pixels. A program sent them to the window server through a
socket: into the kernel, out again in pieces, together again on the other side. After pictures had
become byte lists, both sides still spent more time on moving a picture than on anything
else ([measured](../engineering/2026-12-29-pictures-to-the-screen.md)), and a film did not
reach such a screen at its own speed.

Programs speak X11 to the server ([ADR 4](0004-the-desktop-is-programs.md)), and work with other
X servers too. X11 has had an extension for this for decades: MIT-SHM.

## Decision

**The server has MIT-SHM 1.1**, with what a program needs to show a picture: attach, detach, put,
and the event that says that a picture was taken. It is its only extension
([shared.omg](../../tools/desktop/server/shared.omg)).

**The toolkit uses it by itself** ([xwindow.omg](../../tools/ui/xwindow.omg)). Programs draw as before. The
picture of a window moves into shared memory when a part of it of 256 KB or more is shown for the
second time. Before the next drawing the toolkit waits until the server has taken the last
picture. Smaller parts go through the socket, as nobody has to wait for those.

**A picture that fills its window can be lent.** Since G59 a program can say, in a byte of the
request that the protocol leaves unused, that the server may show the picture from where it is.
Then the server makes no copy, and says that it has taken the picture only when the next one
comes, or when something else is drawn into the window. The toolkit says so when it has memory for
two pictures. Other programs and other servers do not know of that byte, and for them nothing
changes: a program with one picture would wait for ever.

**Without it everything looks the same.** A server without the extension, on another computer or of
another user, or a system that gives no memory (Windows has none of this kind, macOS 4 MB at
most): then pictures are sent as before.

**The number of the memory is taken away as soon as both have it** (`shared_remove`). Nothing is left when a
program or the server is killed later. Only a program that is killed between making it and
attaching it leaves something behind.

**The server only takes memory from programs of its own user.** It opens the memory with its own rights, and a
program of somebody else could otherwise name memory that it may not see, and have it shown.

## Why not something else

- **Files without a name, handed over the socket** (`memfd`, as Wayland does, and MIT-SHM 1.2). Nobody
  could guess a number. But the other side can cut such a file short, and the server would crash
  when it reads what is gone, unless it is sealed or the signal is caught. Segments of System V cannot
  be cut. And older X servers do not have it.
- **Only the server's memory, into which programs draw.** Saves one copy more, but a window that is half
  drawn would be on the screen, and a program that hangs would hold what the server needs.
- **A protocol of our own.** Then our programs would be slow on other X servers, or need both.

## Consequences

- **Nothing may draw into the picture of a window without `host.ready()` first.** `Window` does it. A
  program that draws into `win.pic` by itself has to do it too; none does.
- The picture's bytes can change to others (`canvas.move_to`). Whoever keeps `pic.px` in a
  variable over a drawing has the old ones.
- A program of the same user can name the memory of another one and have it shown in its own window, as with
  every X server. It could look into that program anyway. A program that gave up its rights
  ([ADR 45](0045-a-program-gives-up-its-rights.md)) must not have a connection to the server.
- What a program lends can change under the server's eyes. That shows a picture that is half drawn, in
  the window of that program and nowhere else.
- Films keep two more pictures of the window's size, so that one can be filled while the server takes the
  other.
- Programs that open their window with `window_open` still send pictures through the socket: that is in
  the runtimes, not in the toolkit.
