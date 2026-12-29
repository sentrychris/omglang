# Planned tasks

Reminds you of something, or does something, at a time that you choose: once, or again and
again.

- "Add…" asks what, and when. A reminder appears on the desktop, and stays until you close
  it. A command is what you would type in a [terminal](../guides/terminal.md)
- "Change…", or two clicks: another text or another time
- "Turn off": it stays in the list and is not done, until you turn it on again
- "Do it now" tries it. It is still done at its time
- `F5`: looks again. It does so by itself every few seconds

The computer has to be on. What was to be done while it was off is made up for within three
hours. What is done "Once", or "Once a day, no matter when", is made up for however late it
is. When you are not logged in, a reminder waits until you are.

## Done lately

What became of the tasks. Choose one to see what it wrote. A command that works in the
terminal and fails here often needs its whole path, such as `~/bin/report.sh`. It cannot
open a window.

## The same in a terminal

What is done again and again is a line in the table of [crontab](../commands/crontab.md), and
what is done once is a job of [at](../commands/at.md). The window shows them all, whoever
wrote them. In the table a comment above a line is its name, and a line that begins with `#`
is turned off. [Doing things at set times](../guides/times.md) says more.
