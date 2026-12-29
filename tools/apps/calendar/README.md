# Calendar

A month, a week, a day or a list of what is in all calendars together, dialogs for events, invitations to answer, accounts on servers, and
taking over or giving out `.ics` files. How somebody uses it is in the help: [Calendar](../../help/pages/en/programs/calendar.md).
All that is not a window is in [`tools/calendar`](../../calendar/README.md).

```sh
bin/omg --build tools/apps/calendar/calendar.omg omg-calendar
bin/omg --build tools/calendar/agenda.omg omg-agenda      # beside it: reminders, and accounts on servers

./omg-calendar
./omg-calendar --day=2027-03-05
./omg-calendar invitation.ics                             # asks first
./omg-calendar webcal://example.org/holidays.ics
```

There is one window for each user: starting it again tells the first one what is wanted. Without `omg-agenda` it works, but
nobody reminds and no server is asked. Invitations are sent when the [mail program](../../mail/README.md) is there.

## The parts

| | |
| --- | --- |
| [`calendar.omg`](calendar.omg), [`single.omg`](single.omg), [`starts.omg`](starts.omg) | the program; one window for each user; starting other programs |
| [`window.omg`](window.omg) | the window: menus, what is chosen, and what happens when something is changed |
| [`grid.omg`](grid.omg) with [`month.omg`](month.omg) and [`hours.omg`](hours.omg), [`listing.omg`](listing.omg) | the views; keys, mouse and dragging are in the first |
| [`lay.omg`](lay.omg), [`paint.omg`](paint.omg), [`signs.omg`](signs.omg) | where things stand; colours; icons |
| [`about.omg`](about.omg) | about the event that is chosen, and the buttons to answer an invitation |
| [`asking.omg`](asking.omg), [`pick.omg`](pick.omg) | the dialog for an event; choosing a day and an hour |
| [`changes.omg`](changes.omg) | undo and redo. The contacts use it as well |
| [`shelves.omg`](shelves.omg), [`servers.omg`](servers.omg) | the dialogs about calendars and address books, and about accounts. The contacts use them as well |

- Nothing in the window waits for a server: it reads what is on the disk, and `omg-agenda` tells it when that is
  different.
- Everything can be undone, also after a server has changed the same event in the meantime: its change stays. Answers to
  invitations can be undone too, but a mail that has gone is not called back.
- What others change while a dialog is open is put together with what was typed. When something cannot be saved, the dialog
  stays with all that is in it, and offers another calendar if its own is gone.
- "This one and all later ones" invites new guests only to the new series.
- Every view tells a screen reader what is on the day that is chosen, and everything works with the keys alone.
- The month in [the desktop's bar](../../desktop/README.md) asks `omg-agenda --glance`, not this program.

Tests: `tests/run.sh calendar`. `tests/calendar/window_test.omg` drives the window as a user does; with `--random SEED STEPS` one
who does anything, and the picture is compared with one that is drawn anew each time.
