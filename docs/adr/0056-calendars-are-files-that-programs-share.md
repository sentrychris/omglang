# 56. Calendars and address books are files that several programs share, and one of them talks to servers

Accepted, December 2026.

## Context

Events and addresses are wanted in more than one place: the calendar, the contacts, the mail program, the month in the bar of
the desktop, a command, and something that reminds when no window is open. Many people have them on a server as well, for
their telephone. There they can be changed at any moment, and here too while there is no connection.

## Decision

**Each event and each person is a file** in the standard formats, iCalendar and vCard, as servers have them
([`store.omg`](../../tools/calendar/store.omg)). A calendar is a folder. Every program reads and writes these files, sees when others have changed
them, and works when none of the others runs.

**What we do not understand is written again as it was.** The file is what counts, not our picture of it: a change is made in
its lines.

**One program in the background, `omg-agenda --serve`, reminds and talks to the servers**
([`service.omg`](../../tools/calendar/service.omg)). It starts with the session, because reminders have to come without a window. Windows tell it that
something was changed; the events never go through it.

**A copy of what the server had is kept.** So there are three texts to compare, and changes on both sides are put together field
by field ([`merge.omg`](../../tools/calendar/merge.omg)). Nobody is asked: the later change of the same field counts.

**Names of time zones are ours.** A description that a file brings counts only for names we do not know.

**Invitations go by mail, through the mail program**, and nothing goes into a calendar before the user has said so
([`invite.omg`](../../tools/calendar/invite.omg)).

## Why not something else

- **A database**, which would be faster to search. 5,000 events are read in 0.6 s once, and after that only what is
  different. For files there are no versions of a format to convert, `cp` is a backup, and whoever leaves
  takes them along.
- **A service that all programs ask.** The calendar would not work without it, and it would have to hold everything in memory for a
  bar that shows some dots.
- **Asking the user when both sides have changed something.** The question comes hours later and nobody remembers. What was lost can be
  undone in the window, and what a server removes stays for 30 days.
- **Leaving invitations to the server** (RFC 6638). Many cannot do it, and whether they have sent something cannot be seen.

## Consequences

- Two programs change one folder at the same time, and the tests do so at random.
- `omg-agenda` runs in every session, also of people without a calendar: 6 MB on the disk, and it sleeps until the next reminder.
- The files can be read by whoever has the disk, like mails ([ADR 62](0062-mails-are-read-from-the-disk.md)).
- Google lets no program in without being registered there (OAuth 2). Its calendars can be read by their secret address, and not changed.
