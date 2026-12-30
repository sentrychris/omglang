# Calendar

Shows what happens when: appointments, birthdays, holidays and invitations, by month, week,
day or as a list, and what there is to do.

- Two clicks on a day, or on an hour, write something down there. Drag over several days or
  hours for something that takes longer
- Drag an event to another day or hour, or drag its edge to make it longer or shorter
- Two clicks on an event open it. "Repeats" is for what happens again and again, "Reminder" for
  a message before it begins, also when this window is closed
- When something repeats, you are asked whether you mean "Only this one", "This one and all
  later ones" or "The whole series"
- `Ctrl+Z` takes back what you did last, also deleting

At the left are your calendars. A click on the box in front of one hides it. The right button
of the mouse has its name, its colour and "Save as a file…". The birthdays are those of your
[contacts](contacts.md). The right button has "Reminders of birthdays…" there, for a message on
the day or some days before.

Times are those of your clock. For an event in another country choose its time zone: it is
shown at the time that it is here then, also when the clocks are changed in only one of the two.

## Tasks

A task is something to do, with or without a day until which it has to be done. "Tasks", beside
the month and the week, shows them all. Write into the field at the top and press `Enter` for
another one. A click on its box ticks a task off. One that repeats comes back for the next time.

- Two clicks on a task open it, for its day, its priority, a reminder and notes
- Those with a day also stand in the month, the week and the day. Drag them to another day
- "Also what is done" shows those that are ticked off

## Keys

- `Ctrl+N`: a new event
- `Ctrl+Shift+N`: a new task
- `Space`: ticks a task off, in the list of tasks
- `Up`, `Down`, `Left`, `Right`: to another day or hour. With `Shift` several are chosen
- `Enter`: opens the event, or writes something down where you are
- `Alt+Up`, `Alt+Down`: to the event before or after
- `Page Up`, `Page Down`: the month, week or day before or after
- `Alt+1` to `Alt+5`: day, week, month, list and tasks
- `Ctrl+T`: today
- `Ctrl+G`: any other day
- `Ctrl+F`: search
- `Ctrl+P`: print

## The same on your telephone

"Accounts…" adds the server on which your telephone keeps its calendars, by your mail address
or the name of the server. From then on what you change here goes there at once, and what is
changed there comes within a quarter of an hour. Without a connection you can go on, and your
changes are sent later. It works with servers for CalDAV, such as Nextcloud, Radicale and those
of many mail providers. Some of them want a password that you make on their pages for one
program only.

Google lets programs like this one only read, with the secret address that the settings of its
calendar show, and so does Microsoft with a calendar that is published there: "Subscribe to a
calendar…" takes such an address. It is also for holidays, matches and timetables.

## Invitations

"Guests" is for those who should come. When you save, you are asked whether they get a mail.
What they answer comes back as a mail, and [Mail](mail.md) puts it into the calendar. It does
the same with invitations that others send you. You can answer them there or here.

"Find a time…", below the guests, shows a day with a row for each of them and when they are busy,
and "Next free time" finds the next time that suits all. `Left` and `Right` go half an hour, `Up`
and `Down` a day. It works when your account is on a server that has the calendars of your guests
too, as in a company or a family. The server says when they are busy, and not with what. Of all
others nothing is known.

## Printing

`Ctrl+P` prints a month, weeks, days with their hours, a list or your tasks, from one day to
another. "Save as PDF…" makes a file instead.

## Files

"Take over from a file…" reads `.ics` files, which nearly every calendar can write. You can
drop them on the window, too. In a terminal [omg-agenda](../commands/omg-agenda.md) works with
the same calendars.
