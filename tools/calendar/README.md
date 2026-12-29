# Calendars and address books

Everything about events and people that needs no window: the formats iCalendar and vCard, repeating events, time zones,
what is on the disk, servers for CalDAV and CardDAV, invitations, reminders, and the command `omg-agenda`. The windows are
[`tools/apps/calendar`](../apps/calendar/README.md) and [`tools/apps/contacts`](../apps/contacts/README.md); the
[mail program](../mail/README.md) uses the address books and the invitations. Why it is cut like this:
[ADR 56](../../docs/adr/0056-calendars-are-files-that-programs-share.md).

```sh
bin/omg --build tools/calendar/agenda.omg omg-agenda

./omg-agenda                                    # the next seven days
./omg-agenda add "Tea" 2027-03-05 16:00 17:30
./omg-agenda import holidays.ics
./omg-agenda --serve                            # reminders and servers; OMG OS starts it with the session
```

The command is in the help: [omg-agenda](../help/pages/en/commands/omg-agenda.md). Linux and OMG OS.

## The parts

| | |
| --- | --- |
| [`lines.omg`](lines.omg) | the lines that both formats are written in |
| [`ical.omg`](ical.omg), [`event.omg`](event.omg) | files with events (RFC 5545); one event with all its repetitions, and changing one, the later ones or all |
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
  mean nothing to us are written again as they were, also on the way to a server and back.
- **Files can come from anybody.** A rule is looked through for a limited number of steps, however it is written; a
  broken event costs only itself; nothing in a file is ever run or fetched.
- **Nothing is overwritten that somebody else has changed.** Whoever writes looks at the file first, and a server is told
  which version is meant (`If-Match`). Two changes to one event are put together; where both changed the same thing, the
  later one counts.
- **What a server has removed is kept here for 30 days**, in `.gone/`. A calendar that is not there any more stays here, and the
  window says so.
- No password is in a file or in an argument. They are in the [keyring](../keys/README.md), or only in the memory of
  `omg-agenda` until the session ends.
- Without encryption it talks to this computer only (`localhost`), and to other servers with `https`. A certificate that
  nobody knows is shown with its SHA-256, and a yes counts for this one only.

## On the disk

    ~/.local/share/omg/calendars/NAME/     about.toml, a file for each event, .server/, .gone/
    ~/.local/share/omg/contacts/NAME/      the same with NAME.vcf for each person
    ~/.config/omg/calendars.toml           the accounts, without passwords

`.server/` holds what the server had when both sides were the same, so that it is clear who changed what since. Any program
may write such files while others run: they notice.

## With a server

It finds the calendars from a mail address or the name of a server: the address itself, `.well-known`, and SRV and TXT records
(RFC 6764), nobody else is asked. It asks for changes with a mark (`sync-collection`, RFC 6578), or by looking at the marks of all files where the server knows no better.
Every 15 minutes, a few seconds after a change here, and at once with "Fetch and send now".

| | |
| --- | --- |
| tried | Radicale 3.9, Xandikos 0.4, SabreDAV 4.7 (on which Nextcloud and Baïkal are built), run on this machine |
| not tried | every provider, and Nextcloud itself. What the help says about them is from their own pages |
| cannot work | Google (OAuth 2 only) and Microsoft (no CalDAV): their published addresses can be subscribed to, which is reading only |

## What is not there

- Tasks (`VTODO`) and journals: they are kept and not shown
- The free times of others, and rooms
- Invitations that the server delivers itself (RFC 6638): ours always go by mail, and the server is told so
  (`SCHEDULE-AGENT=CLIENT`), or guests would get two
- Rules that count in another calendar than the Gregorian (`RSCALE`): such an event is there at its first time only

## Tests

`tests/run.sh calendar` (70 s): the formats, a server that is made up
([`tests/calendar/server.py`](../../tests/calendar/server.py): it can leave out what servers need not know, break off, lie,
and send far too much), two computers that change things at random, the program in the background, both
windows, and somebody who does anything in them.

By hand, not in the suite:

- [`tests/calendar/sync_test.omg`](../../tests/calendar/sync_test.omg) with an address runs against any server of your own.
- [`tests/calendar/compare.py`](../../tests/calendar/compare.py) compares rules with `dateutil` and whole calendars with
  `recurring_ical_events`. A few always differ. The rule does not give its own start and `BYSETPOS` chooses among what comes
  after it: we count from the beginning of the week or month, as the RFC says, `dateutil` from the start. And an event with
  `DTEND` that lasts through the night when clocks change: we keep its exact length (3.8.5.3).

Nobody has tried it with an account of a real provider, and no invitation went to or came from a real Outlook or Google.
