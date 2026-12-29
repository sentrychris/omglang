# 62. A mail program reads from the disk, and one process for each account talks to the server

Accepted, December 2026.

## Context

Mail servers are slow, far away and sometimes gone. A window that waits for them stands still. A mail
that somebody has written must not be lost when the window closes, the network goes or the computer is
switched off. And there is more than one program that has mails to do with: the window, a command, the calendar that sends an
invitation.

## Decision

**What is shown comes from the disk**, always ([`store.omg`](../../tools/mail/lib/store.omg)). What the user does is changed there at once, and what the server has to be
told about it is written down beside it.

**Only the postman talks to the servers**, a process for each account ([`post.omg`](../../tools/mail/lib/post.omg)). He is started by whoever needs him, holds the
password, and leaves when nobody listens and nothing waits. Others tell him that there is something to do, and he tells them that something is new;
the mails themselves never go through him.

**A mail is sent at most once.** When the connection breaks after all of it was handed over, nobody can know whether the server has
it. It is not sent again by itself; the user is told.

**A mail in HTML is a page of a stranger** and is drawn as such: by a page process of the browser ([ADR 49](0049-pages-without-rights.md)), which here gets
nothing from the network at all. Pictures from outside are not fetched, not even when the user would like to see them: there is no button for it, because
each such picture tells the sender that and when a mail was read.

**The servers of an address are asked for at its own domain**, and not in a list that somebody else keeps. The address
itself is never sent before the user has seen the names of the servers.

## Why not something else

- **A service that is started with the system.** It would run for people who have no mail account, and would need the
  passwords before anybody has logged in.
- **IMAP in the window**, with threads or without waiting. A mistake in it or a server that does not mean well would take the window
  with it, and the command would need all of it once more.
- **Leaving mails at the server.** Then nothing can be read in a train.
- **Sending again after a break**, as many programs do. Two of the same mail are a nuisance, or two orders.

## Consequences

- Two programs change the same files at the same time. [`keep.omg`](../../tools/lib/keep.omg) was made for that, and tests do it.
- New mails are only noticed while a window is open. A sign in the bar without the window would need the postman to stay.
- The disk has a copy of the mails of 30 days, and of all that were opened, readable for whoever has the disk. Encrypting the disk is
  how to prevent that ([ADR 15](0015-encrypted-disks.md)).
- Mails are read (MIME, character sets) in the window's process, which has all rights of the user. It is a language in which reading past the end of something
  is an error, and only HTML, pictures and fonts are left to the process without rights.
