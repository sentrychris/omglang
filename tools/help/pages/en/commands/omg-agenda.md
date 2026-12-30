# omg-agenda

Shows what is in your calendars, and writes something down in them.

    omg-agenda [DATE [DAYS]]
    omg-agenda find WORD...
    omg-agenda add TITLE DATE [TIME [TIME]]
    omg-agenda tasks
    omg-agenda task TITLE [DATE [TIME]]
    omg-agenda done WORD...
    omg-agenda calendars
    omg-agenda import FILE...
    omg-agenda export NAME
    omg-agenda sync

Without anything it shows the next seven days. The calendars are the same as in the window
[Calendar](../programs/calendar.md), and those that are hidden there are not shown here.

    omg-agenda today
    omg-agenda 2027-03-05 14
    omg-agenda find dentist
    omg-agenda add "Tea with Ada" 2027-03-05 16:00 17:30
    omg-agenda add Holiday 2027-03-05
    omg-agenda task "Water the plants" 2027-03-05
    omg-agenda done plants

- `find WORD...`: the times, from today on, with all these words in the title, the place or
  the notes
- `add TITLE DATE`: for the whole day. With one time it takes an hour, with two it goes from
  one to the other. You are reminded a quarter of an hour before
- `tasks`: what there is to do, and until when
- `task TITLE`: writes down one more thing to do, until a day or an hour of it if there is one
- `done WORD...`: ticks off the task with all these words in it. One that repeats is there
  again the next time
- `calendars`: the calendars and address books, and where they are from
- `import FILE...`: takes over the events, tasks and people of `.ics` and `.vcf` files
- `export NAME`: prints a calendar or an address book as such a file
- `sync`: fetches what is new on the servers, sends what is new here, and says how it went

## In the background

`omg-agenda --serve` starts when you log in. It shows the reminders, also those of birthdays
and when no window is open, and asks the servers of your accounts every 15 minutes, and soon
after a change here. Reminders that came while the computer was off are shown after the next
login, if they are not older than a day.

## Files

- `~/.local/share/omg/calendars`: a folder for each calendar, and in it a file for each
  event and task
- `~/.local/share/omg/contacts`: the same for address books and people
- `~/.config/omg/calendars.toml`: the accounts on servers, without their passwords. These are
  in the keyring, which your login opens
