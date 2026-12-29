# Calendars and address books

Everything about events, tasks and people that needs no window: the formats iCalendar and vCard, repeating events, time zones,
what is on the disk, servers for CalDAV and CardDAV, invitations, reminders, and the command `omg-agenda`. The windows are
[`tools/apps/calendar`](../apps/calendar/README.md) and [`tools/apps/contacts`](../apps/contacts/README.md); the
[mail program](../mail/README.md) uses the address books and the invitations. Why it is cut like this:
[ADR 56](../../docs/adr/0056-calendars-are-files-that-programs-share.md).

```sh
bin/omg --build tools/calendar/agenda.omg omg-agenda

./omg-agenda                                    # the next seven days
./omg-agenda add "Tea" 2027-03-05 16:00 17:30
./omg-agenda task "Water the plants" 2027-03-05
./omg-agenda import holidays.ics
./omg-agenda --serve                            # reminders and servers; OMG OS starts it with the session
```

The command is in the help: [omg-agenda](../help/pages/en/commands/omg-agenda.md). Linux and OMG OS.

## The parts

| | |
| --- | --- |
| [`lines.omg`](lines.omg) | the lines that both formats are written in |
| [`ical.omg`](ical.omg), [`event.omg`](event.omg) | files with events (RFC 5545); one event with all its repetitions, and changing one, the later ones or all |
| [`task.omg`](task.omg) | something to do (`VTODO`): when it is due, ticking it off, and the next time of one that repeats |
| [`busy.omg`](busy.omg) | when somebody has no time: asking for it, reading the answer, and the next time that suits all |
| [`repeat.omg`](repeat.omg) | rules such as "the second Tuesday" (RRULE) |
| [`zone.omg`](zone.omg), [`windows.omg`](windows.omg) | clocks in other places, from [`tools/lib/zones.omg`](../lib/zones.omg) and from descriptions in files; the names that Windows uses |
| [`when.omg`](when.omg) | times and rules in words, in the language of the user |
| [`card.omg`](card.omg) | cards of people (vCard 2.1, 3.0, 4.0) |
| [`store.omg`](store.omg) | calendars and address books on the disk |
| [`merge.omg`](merge.omg) | one text out of two that somebody changed in two places |
| [`dav.omg`](dav.omg), [`sync.omg`](sync.omg) | talking to a server; making here and there the same |
| [`accounts.omg`](accounts.omg) | on which servers somebody has something |
| [`service.omg`](service.omg), [`agenda.omg`](agenda.omg) | the program in the background; the command |
| [`almanac.omg`](almanac.omg), [`people.omg`](people.omg) | everything on some days, everybody by name: for windows |
| [`invite.omg`](invite.omg), [`book.omg`](book.omg) | for the mail program: invitations, and addresses to write to |

## Rules to keep

- **What we do not understand stays.** Files come from other programs. Properties, parameters and components that
  mean nothing to us are written again as they were, also on the way to a server and back. Of a second note, title or firm of
  a person only the one changes that somebody has typed something else for.
- **Files can come from anybody.** A rule is looked through for a limited number of steps, however it is written, the end of one
  with a `COUNT` is only looked for once, and one that finds nothing in all of its steps is not looked through again. One that names more than 1,440 times of a day is none.
  For all events of one look together 20,000 times by rules are looked at (`event.LOOK`, `almanac.each_event`): each calendar has its part
  of them, what comes once a day or less is before the rest, and the window says when something is missing. An event lasts at most 4 million days, a time zone is read up to its 200th
  part. A broken event costs only itself; nothing in a file is ever run or fetched.
- **Nothing is overwritten that somebody else has changed.** Whoever writes looks at the file first, and a server is told
  which version is meant (`If-Match`). Two changes to one event are put together; where both changed the same thing, the
  later one counts. A file that is there and that nobody can read goes to `.gone/` first.
- **One file, one of them.** A file with several events or people, copied into a folder, becomes one for each (`Shelf.part`).
- **An older version replaces no newer one**, neither from a file nor from a mail: the higher `SEQUENCE` counts, then the later
  `LAST-MODIFIED`, `REV` or `DTSTAMP`. Which answer of a guest is in the calendar is in `X-OMG-SAID` beside it.
- **What a server, a published calendar or a file has removed or replaced is kept here for 30 days**, in `.gone/`, also what
  was changed in a calendar that may only be read. A calendar that is not there any more stays here, and the
  window says so. When a calendar is taken away here while a server is asked, its events stay on the server.
- No password is in a file, an argument or an address that is kept. They are in the [keyring](../keys/README.md), or only in the memory of
  `omg-agenda` until the session ends.
- Without encryption it talks to this computer only (`localhost`), and to other servers with `https`, also when a server sends
  it on, and for published calendars too (`http://` in what is typed becomes `https://`). A certificate that
  nobody knows is shown with its SHA-256, and a yes counts for this one only.
- **The password goes to the server that was typed**, and to others of the same owner (the part of a name that somebody
  registers). SRV records can be forged by whoever sits on the line. When they name a stranger, nothing is sent there and
  the message says who it is: whoever has their calendars with a provider under a domain of their own types the name of the provider's server.
- **Who is asked about is told to one server only**, that of the account with the event, and only when somebody opens "Find a
  time…". The question holds no title. When the server wants to send it on to a stranger, it does not go.
- A task that repeats is one task with the day when it is due next. Ticking it off moves that day on, as other programs do it, so
  there is no list of those that are done. The rule counts from the start (`DTSTART`), and the day when it is due stays as long after it.
- An invitation is only changed by who has sent it, never by an older mail than the last one, and nobody can call off with a
  mail what is the user's own. `X-OMG-SENT` in an event says which version of it was answered, because a guest's own changes give
  it new numbers. Reminders, "hidden" and "free" are the guest's own business and no new version.

## On the disk

    ~/.local/share/omg/calendars/NAME/     about.toml, a file for each event, .server/, .gone/
    ~/.local/share/omg/contacts/NAME/      the same with NAME.vcf for each person
    ~/.config/omg/calendars.toml           the accounts, without passwords

`.server/` holds what the server had when both sides were the same, so that it is clear who changed what since. Any program
may write such files while others run: they notice.

## With a server

It finds the calendars from a mail address or the name of a server: the address itself, `.well-known`, and SRV and TXT records
(RFC 6764), nobody else is asked. It asks for changes with a mark (`sync-collection`, RFC 6578), or by looking at the marks of all files where the server knows no better.
Every 15 minutes, a few seconds after a change here, and at once with "Fetch and send now". Events come 40 at a time, and what
has come is kept when the line breaks. One that the server does not give (an error for this one only) holds up no other: it
is reported, and asked for again the next time.

| | |
| --- | --- |
| tried | Radicale 3.9, Xandikos 0.4, SabreDAV 4.7 (on which Nextcloud and Baïkal are built), run on this machine |
| the times of others | SabreDAV says them, when it lets one user see that another one is there. Radicale does not have that, and Xandikos knew of nobody |
| not tried | every provider, and Nextcloud itself. What the help says about them is from their own pages |
| cannot work | Google (OAuth 2 only) and Microsoft (no CalDAV): their published addresses can be subscribed to, which is reading only |

## What is not there

- Journals (`VJOURNAL`): they are kept and not shown
- Making one task a part of another in the window: those that are come from other programs, and are shown below it
- Rooms, and the free times of people on other servers: addresses for that in cards (`FBURL`) are kept and not used
- Invitations that the server delivers itself (RFC 6638): ours always go by mail, and the server is told so
  (`SCHEDULE-AGENT=CLIENT` with the host and with each guest), or guests would get two
- An invitation that also has single times that were moved: they come into the calendar, and are not shown before the answer
- Rules that count in another calendar than the Gregorian (`RSCALE`): such an event is there at its first time only

## Tests

`tests/run.sh calendar` (about a minute): the formats, a server that is made up
([`tests/calendar/server.py`](../../tests/calendar/server.py): it can leave out what servers need not know, break off, lie,
send far too much, and fail for one thing only), two computers that change things at random, what somebody does at the
same moment, the program in the background, both windows, and somebody who does anything in them. `tests/run.sh os-system`
has all of it on OMG OS: a reminder, an account, an event, a contact, and a restart.

By hand, not in the suite:

- [`tests/calendar/sync_test.omg`](../../tests/calendar/sync_test.omg) with an address runs against any server of your own.
- [`tests/calendar/compare.py`](../../tests/calendar/compare.py) compares rules with `dateutil` and whole calendars with
  `recurring_ical_events`. A few always differ. The rule does not give its own start and `BYSETPOS` chooses among what comes
  after it: we count from the beginning of the week or month, as the RFC says, `dateutil` from the start. And an event with
  `DTEND` that lasts through the night when clocks change: we keep its exact length (3.8.5.3).

Nobody has tried it with an account of a real provider, and no invitation went to or came from a real Outlook or Google.
