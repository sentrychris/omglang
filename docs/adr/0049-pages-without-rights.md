# 49. A page runs in a process without rights

Accepted, December 2026.

## Context

A page is a program that a stranger wrote, and it comes with pictures and fonts of strangers. Our
JavaScript engine, HTML parser and readers of pictures ran it in the process that held the
user's cookies and could read the user's files. One mistake in any of them was enough to
lose both. Rules between sites ([ADR 17](0017-pages-kept-apart.md)) do not help against somebody
who no longer has to go through them.

`process_confine()` ([ADR 45](0045-a-program-gives-up-its-rights.md)) takes all rights from a program that
has opened what it needs.

## Decision

**A window is two programs.** The browser ([browser.omg](../../tools/browser/browser.omg)) has the
window, the network, cookies, history, files, the clipboard and dialogs. It never reads HTML, CSS,
scripts, pictures or fonts of a page. The page ([page.omg](../../tools/browser/page.omg)) has the document and
draws it, and nothing else: it gives up its rights before it has seen one byte from the web. Both
are the same file, started with `--page`.

**Each document has a process of its own**, also the next one of the same site. Its end is
the end of everything the page did. One more process is always ready, so nobody waits for it.

**They talk in messages** ([link.omg](../../tools/browser/link.omg)), and the browser believes none:

- [guard.omg](../../tools/browser/guard.omg) lists what a page may say. Anything else ends the page, and the window
  shows a page that says so.
- Who asks for something is what the browser knows of the page it started, never what the page
  says of itself. That decides about cookies, storage, `Referer`, `Origin` and CORS.
- What another site has not opened to this page stays outside when it is no picture, script or style sheet
  by its type and by how it begins, whatever the page says it wants it for. `HttpOnly` cookies never go in.
- Whether the user has clicked is what the browser saw. The page can only say that a click was *not* the
  reason.
- A page that is a file gets pictures, styles, scripts and fonts beside it, and no other file.

**Pictures go through memory that both see**, made before the page gives up its rights. The page
writes there, says which rows are new, and leaves it alone until the browser has taken them. Colours
are all the browser reads from it, so nothing that changes meanwhile can do harm.

**Where a system cannot take rights away the division stays and the promise does not.** On Windows a page has all
rights of the user, as before, and `--verbose` says "the page is not locked in". There
the two talk through a connection within the machine, because pipes cannot be waited for; whoever connects has to
know a secret first ([door.omg](../../tools/browser/door.omg)).

## Why not something else

- **A process for each site**, as others have it. Pages of one site could then share memory and
  scripts between windows. We have neither, and a process for each document is simpler and shuts in more.
- **A third process for the network.** Certificates and HTTP are read, and packed answers unpacked, beside the
  cookies. That would be the next wall. It is a lower one: those readers have about 10,000 lines, those of
  a page about 100,000.
- **The page draws lists of commands, the browser the pixels.** Then readers of fonts and
  pictures would run with all rights, where the mistakes are.
- **The page has the window.** A program that may speak to an X server can read all keys and all
  windows.

## Consequences

- What a page needs from outside it has to ask for, and `guard.omg` has to know the question. A new one
  needs an answer to: what does somebody get who asks for the worst?
- **Nothing that a page wrote may be parsed in the browser's process.** Not to find a title, not to look at the
  size of a picture.
- Fonts of the system: the usual ones are open before, the others come as bytes when a page asks.
  The browser gives out only files that are fonts or belong to OMG.
- A first page takes 14 ms longer (51 instead of 37 ms for `about:home`), and a window 12 MB more. Later pages find a
  process that waits. Scrolling keeps 60 pictures a second.
- [liar.omg](../../tests/browser/liar.omg) is the browser with a page process that says whatever a test tells it
  to. Each new message needs its lies there.
- This does not help against mistakes of the processor (Spectre) beyond what separate processes do, nor
  against a page that only deceives its reader.
