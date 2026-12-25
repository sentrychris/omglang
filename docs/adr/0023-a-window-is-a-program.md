# 23. Each window of the browser is a program, and saves its own files

2026-12-25. Accepted; built.

## Context

The browser had one window. A link that wanted another one opened nowhere,
what a server sent as a file was shown as a page of odd letters, and a page
that was open could not be left open while one looked at something else.

The browser has one thread. A script that counts to a billion, or the
layout of a large page, holds up everything else in the program. The
language now has workers, but they are copies that share no objects, and the
page, the engine and the window are a hundred thousand objects that point at
each other.

A page can ask for a window, and send a file, as often as it likes. That is
how advertising worked, and how harmful programs still arrive.

## Decision

**Windows.** Each window is a browser of its own, started by the one in which
the user asked for it (`tools/browser/windows.omg`). The windows share
what is on the disk (record 20) and nothing else.

- What the new window is to show goes to it over a pipe. A command line
  can be read by everybody on the machine, and addresses hold secrets.
- It also hears which page asked, so servers get the same referrer, and
  cookies follow the same rules (`SameSite`), as for a link in the same
  window.
- Logins that end with the browser are now on the disk too, while a window
  is open. Each window leaves a mark that it renews; whoever finds no
  other mark at the start or at the end removes those logins.
- A private window hands its cookies to the ones it opens, over the same
  pipe, since there is nothing on the disk. They have separate jars then.
- `window.open()` gives `null`: the page that asked and the new one cannot
  reach each other.

**Files.** The window that asked writes the file, piece by piece between the
other things it does (`tools/browser/saving.omg`).

- The name comes from the server, and may say anything. It becomes one name
  in the user's folder for such files, which shows how it ends and which no
  system takes for a device, a hidden file or a shortcut.
  Chromium was the judge for how names are read.
- It is written under a name that ends in `.part`, and gets its own name
  when all of it is there. Nothing is ever written over.
- A window with files under way asks before it closes.

**Who may.** Only what the user has done on the page just now, a click or a
key, lets a page open a window or save a second file. One click is good for
one of each. A page may save one file without it, since many links lead to
a page that begins the download by itself.

## Why not something else

- **Tabs in one program.** What people know. One busy page would stop all of
  them, and a mistake in one could read the others. The desktop has a bar
  for windows. Tabs can come as a program that shows others inside of it.
- **One program for all files.** They would go on when the window is
  closed. It would need a way to be found, started and asked by the others,
  for something that takes a second or two most of the time.
- **Cookies that end with the browser in memory only.** That was the first
  attempt: a second window was then not logged in. Large browsers have one
  process for all of them.

## Consequences

- A window costs some 40 MB, more for a large page, and a tenth of a second.
- A login that ends with the browser survives a crash of the last window
  until the next start, or 15 minutes more when the crash was a moment ago.
- Sites that log in through a small window which reports back to the page
  that opened it (`window.opener`, `postMessage`) do not work.
- A file that did not arrive as a whole begins anew. Nothing is resumed.
