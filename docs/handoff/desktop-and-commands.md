# Handoff: desktop, commands, users, documents, git

State on 2026-12-27. The guides beside the programs say how things work:
[desktop](../../tools/desktop/README.md), [toolkit](../../tools/ui/README.md),
[drawing](../../tools/draw/README.md), [login](../../tools/login/README.md),
[commands](../../tools/unix/README.md), [shell](../../tools/shell/README.md),
[help](../../tools/help/README.md). Here is what they do not say.

## VirtualBox on Windows

On 2026-12-27 a full desktop disk from `d4981ac7` went into an OVA
before its first boot. VirtualBox 7.2.8 imported it on Windows. On the
imported copy, create a user, shut down with the ACPI power button and
start it again. Open Terminal from the launcher and check `whoami` and
`pwd`. Both gave the saved user and home directory after the restart.
This used BIOS, one CPU, 2 GiB of RAM, VBoxVGA and a 2 GiB SATA disk.

For a VHD, [the Windows launcher](../../tools/os/README.md#2-boot-in-oracle-virtualbox-windows)
keeps interactive machines. Use a fresh name for each new one. The
optional live check in `tests/os.sh` uses a temporary VM and a small
console disk. It does not exercise account creation.

## What nobody has tried

- The desktop on a physical x86-64 computer, except for a few minutes on
  [one laptop](disks-and-devices.md#the-first-laptop).
- A real keyboard, and any keyboard layout by somebody who writes with it.
- The battery and disk warnings, sleep and the locked screen on waking on a real laptop.
- Real printers for PDF pages; they were sent to made-up printers only.
- Daily work with `git`, `vi` or the text editor over weeks.
- [Mail](../../tools/mail/README.md) with an account of a real provider, and by somebody who gets many mails every day.
  Dovecot, Postfix and a server of our own were on the same machine.
- Signed and encrypted mails with somebody who uses Thunderbird or Outlook. GnuPG and openssl
  have read them and written some.
- [The calendar and the contacts](../../tools/calendar/README.md) with an account of a real provider, with invitations from and to Outlook
  and Google, and in step with a telephone. Radicale, Xandikos and SabreDAV were on the same machine. Its pages on real paper.
- `git daemon` in a network that strangers reach. Broken, slow and very many requests
  were tried on one computer.
- The login, `admin` and the locked screen by an attacker from outside. Two
  threads of the project did it, with 184,000 random system calls as an
  ordinary user, and found one way to root from the keyboard, which is closed.

## Rules to keep

**Desktop and toolkit**
- An application is a class that takes the window; `main()` only opens it. So
  tests run the whole program without a screen: events in, `Window.outline()` and
  pictures out. Keep it that way for new programs.
- `set_text()`, `set_on()`, `set_at()` never call the program back; `choose()`
  does. Compare widgets by id, never with `==`.
- An attribute of a class with the name of a method of `Widget` (`enter`, `leave`,
  `spot`, `here`, `parts`, `focus`) or `Rolling` (`left`, `top`) hides it. It fails
  only in the real program.
- A widget that keeps a proc which keeps the widget is not given back before
  the next search for garbage. The shell lost 10 KB with every window that
  way: set such fields to `none` when it is taken away.
- A picture of `tools/draw/canvas.omg` is a byte list, blue, green, red and a 0
  for each pixel. Move rows with `bytes_copy`; a loop over pixels is ten times
  as slow. Layers (`layer.omg`), pages of PDF documents (`tools/pdf/sheet.omg`)
  and the browser's glass are lists of numbers 0xAARRGGBB still, because they
  can be seen through. `canvas.of_numbers` makes a picture out of one.
- The picture of a large window lies in memory that the window server reads
  (`tools/ui/xwindow.omg`, [ADR 47](../adr/0047-pictures-in-shared-memory.md)). Call
  `host.ready()` before you draw into it in a new place, or the server may take
  a half drawn one. Do not keep `pic.px` in a variable over a `host.draw`.
- A window that covers all of the screen goes there from its own picture
  (`newest()` in `tools/desktop/server/windows.omg`), and that can be the memory
  of its program (`lend()`). So `screen.pixels()` may be behind: call
  `windows.catch_up()` before you read it, and `windows.own(win)` before you write
  into `win.px`.
- `benchmarks/desktop/run.sh` counts the whole pictures that reach the screen
  in a second, and with `FILM=...` those of a film. Run it before and after a
  change to that way.
- `tools/ui/gallery` shows every widget. `ui_test FOLDER --random SEED STEPS`
  hunts for those that forget to draw themselves anew.
- Slow work in a window runs in a second copy of the program (`--work`, or a
  helper) that writes lines into a pipe. The window never waits for a file on
  a far disk. `win.hear(handle, fn)` calls `fn` when there is something to read,
  so that nothing has to look again and again.
- What the kernel says about changes in folders (inotify) comes to ordinary OMG
  through [`omg-watch`](../../tools/apps/files/README.md), a small raw-mode program
  that the file manager starts. Without it the file manager looks by itself.
- Times: `time_ms()` can jump back. Every timeout has to cope with it.
- [Crash notices](../../tools/desktop/shell/crashes.omg) start with the
  reports already in `/var/log/crash` marked as seen. The shell checks
  the directory once a second, without `omg-watch`, so it
  reads the names when the directory changes and every ten seconds in
  case two changes had the same time. The [service](../../tools/crash/README.md)
  renames a finished report to `.txt`. Check both the user in the name
  and the owner of the file. Some belong to root alone. Leave the text
  for Logs to read. In `tests/run.sh desktop-shell`, `reports` uses the
  service and opens the report with Logo + M, Tab and Enter. `parts`
  tries both orders of a child's exit and the report becoming ready.
  In QEMU, `os-system` follows an ordinary user's crash through the
  [kernel and service](kernel.md#what-a-crash-leaves-behind-k49) to Logs.
- Start a shell with `process_start(argv, {pty: [rows, columns]})`.
  Starting it first and resizing later can give the first `stty size`
  in the shell `0 0`. The [terminal tests](../../tests/term/README.md)
  take that first reading. The window collects its own children's exit
  codes and restores the default handling of `CHLD` at startup. When
  the login service gives `Program` a terminal it has already opened,
  the service owns the process and needs the exit code for `admin`.

**Services that run as root**
- They never open a file of a user, not even after looking what it is:
  the owner can put a pipe or a link there in between, and the service
  stands still for everybody. `tools/lib/theirs.omg` reads it with a process of
  theirs and a limit of a second.
- That holds for what a file of theirs says, too: a time zone in their settings is a name, never
  a path (`has_zone` in `tools/lib/clock.omg`).
- A folder of ours in one where everybody may write, as `/tmp/.X11-unix`, is made
  with `tools/lib/ours.omg`, which looks whose it is.
- A socket that everybody may open has places for each user, `tools/lib/places.omg`, so
  that no program can keep all others out, and root last of all.
- Who asks is told by the system (`tcp_peer_user` on a local socket), never by
  the request. There is no setuid bit, on purpose.
- The shell ends a program by the property `_OMG_PROCESS`, which only the
  window server can write. Whoever could write it could have others ended.
- What the settings change for the whole computer (clock, name, firewall, SSH) goes
  through `omg-settings` as lines of JSON. A new page of that kind adds a request to
  [`talk.omg`](../../tools/apps/settings/talk.omg), which checks it again, and asks
  through the window's one `Asker`, so that the password is asked for once. Its test
  is `tests/settings/computer_test.omg`: the same requests, done in a directory. Never
  start `omg-settings --talk` as root on the computer that you develop on.
- Two programs that change the same crontab: the service takes a table only if the one
  that it replaces is still the one that was read (`was`), and says `changed` if not.
  The window [Planned tasks](../../tools/apps/planned/README.md) then reads it again
  and does its change there; `crontab -e` does not ask for that yet.
- The kernel's own console belongs to root and asks nobody, so it takes no keys
  while `/bin/init` runs.

**Sleep**
- During a session the login service sends `{"wait": true}` to `/run/power`.
  At `{"sleep": "soon"}` it asks the window server directly to lock. The shell
  may be starting again, so do not wait for it or the greeter. Only the
  server that the service started may confirm the lock, after drawing it.
  The login service then sends `{"ready": true}`. A user without a password
  needs no lock. The [power service](../../tools/power/README.md) waits at
  most two seconds, even if a listener is stuck.
- The server asks the login service about a pending lock before opening
  the display. Keep that lock through a wake or cancellation during
  startup. In `tests/run.sh login` the power service sends both messages
  and waits for login to reconnect before the window server starts.
- The server holds the lock itself until wake or cancellation. It drops
  any old greeter so its password and any late answer go away with it.
  On wake the shell starts a fresh greeter as it does after a crash.
- The shell asks the login service to sleep. It listens separately for the
  battery and cable through `OMG_POWER`. Without the service there is no
  Sleep item and the files in `/sys/class/power_supply` still work.
  `tests/run.sh login` uses a stand-in that starts late and restarts.
  On its second boot, `os-system` waits for the kernel's `At rest` before
  pressing Shift on a USB keyboard. Check the exit of `omg-power sleep`
  too. The service also tells its listeners to wake after a cancellation.
  The test enters the password and opens the launcher.

**Mail and the keyring**
- The rules are in [big programs](../agents/big-programs.md), the reasons in
  [ADR 61](../adr/0061-passwords-that-programs-keep.md) and
  [62](../adr/0062-mails-are-read-from-the-disk.md), for keys
  [67](../adr/0067-signed-and-encrypted-mails.md). Test with servers of your own,
  never with an account of a person.
- [`tests/mail/server.py`](../../tests/mail/server.py) can do less than real servers or
  behave badly, on request. Real ones find other faults: with Dovecot and Postfix the
  program asked about one certificate twice. Their packages can be unpacked and started
  without installing them (`apt-get download`, `dpkg -x`).
- In `os-system` Ada gets and sends mails, and her password for them opens after the
  restart with the one that she logs in with.

**Calendar and contacts**
- The rules are in [big programs](../agents/big-programs.md), the reasons in
  [ADR 56](../adr/0056-calendars-are-files-that-programs-share.md).
- Try a change in `dav.omg` or `sync.omg` with real servers too, each on this machine and with several seeds of
  `sync_test.omg --random`. Servers need not give a mark (ETag) for what they were just sent, and may keep another
  text than that (`tests/calendar/server.py --without etag`).
- `--check` does not see that a widget has no attribute of a name, or that an attribute hides a method.
  Both fail only when the line runs, so every dialog has a test that opens it.
- SabreDAV answers when others have time only if one user may see that another one is there. By default it hides them:
  the principals need a `getACL` with `{DAV:}read` for `{DAV:}authenticated`.
- What comes up while `omg-agenda` talks to a server is noted (`again` in `service.omg`): the end of that talk
  sets the time for the next one, and forgot it once.
- What is left is G69 in the [backlog](../../BACKLOG.md). Next would be a published calendar that wants a password: it is
  refused with the advice to add an account, and an account finds no calendar that is only a file.

**Commands**
- Compare after every change: `tests/unix/compare.py` makes up calls and asks
  GNU's commands of the machine too. For the shell, `tests/shell/compare.omg
  random` against dash; for vi, `tests/vi/compare.py` against vim; for git,
  `tests/git.sh --system`.
- In the zip test, create the time marker by redirection. `touch` writes
  the clock time, which can be ahead of the timestamp Linux assigns a
  directory created a moment later. Keep checking all six times.
- `file_close` raises an error when the last bytes did not arrive (a full disk, a
  quota, a folder of another computer). The commands say so and end with 1, and `mv`
  keeps the original then. A new command has to do the same. What goes through
  `put()` of `tools/unix/lib/cmd.omg` does already; `emit` cannot, as a program has no
  way to close its standard output. `tests/folders/mounted.sh` has a disk that is full
  only at the end.
- Never start a suite with `&` from a script: what it starts then ignores
  Ctrl-C, and the tests of signals fail.
- A new command, option or program needs its line in `tools/help/pages`; the
  suite `help` compares both ways.
- Run `unix` once as somebody who is not root:
  `setpriv --reuid=65534 --regid=65534 --clear-groups env HOME=/tmp/nb TMPDIR=/tmp/nb tests/run.sh unix`.

**PDF documents** (`tools/pdf`, `tools/apps/documents`)
- Nothing in a file is to be believed: every loop needs an end and every size
  a limit. `pdf_test --damage SEED COUNT` hunts.
- The window never reads the file; `read.omg` does, in a second process.
- The test collections of other readers come from Debian's and PyPI's source
  packages. Do not put them into the repository.
- Signatures: `sign_test --damage SEED COUNT` hunts for a changed document that is
  taken for right. To compare: pyHanko and `pdfsig` (Poppler). The real ones that were
  tried came from govinfo.gov and ris.bka.gv.at (`.pdfsig`).
- What a field works out is recognised by the text of its script (`rules.omg`). Scripts
  that another program writes in another way are not known; then the window says that the
  fields have to be filled in by hand.
- Pages: `bind.omg` writes a document anew ([decision 60](../adr/0060-pages-of-documents.md)), and
  `bind_test --random` and `--damage` hunt. An object that is left behind by mistake makes the
  file larger and can give away what was removed, so the test looks for objects that nothing leads to.
- The dialog for signing says what a service for the time gets to know. No address is set by
  default, and none should be.
- Left: keys on cards and sticks, lists of authorities for people, changing what is on a page.

**Word processor** (`tools/apps/writer`, [decision 55](../adr/0055-a-word-processor.md))
- Nothing in a document is ever changed in place, not even while it is read into the window: what was
  laid out, undo and drafts are found by the numbers of blocks. A value that is changed gets
  a new `model.number()`; forgetting that shows the old text on the page.
- `lost` is a promise to the user. A reader that skips something counts it, and `texts.lost()` has a
  sentence for it in all languages. Whatever element or part it has never heard of counts by itself.
- A window can go without a question, when the desktop crashes. `end()` in `window.omg` keeps what is
  not saved then, and so do mail and the spreadsheet: `on_close` never means that somebody agreed.
- `tools/lib/saving.omg` writes every document. The old one stays whole until the new one is on the disk, also
  where it has to be written in place (a second name, somebody else's file).
- Before a rule of the layout is changed, compare: `tests/writer/compare.py` over a few hundred
  documents, before and after, file by file. A rule that repairs one document often breaks ten. How LibreOffice
  lays something out is found quickest with a document of ten lines and the places of its words.
- Rules that depend on the document are settings of it (`model.omg`, `settings`): the two formats and
  documents of different ages want different things. LibreOffice writes them into `settings.xml`.
- A `.docx` without `settings.xml` is laid out by other rules than one with it. Files made for a
  test need one.
- LibreOffice writes an `.odt` that says less than the format asks for, and reads one in ways of its own:
  `to_odt.omg` says why where it writes more than seems needed.
- Suggested changes are marks on letters, ends of paragraphs and rows (`review.omg`), never a list of
  steps. Whatever deletes something in `desk.omg` goes through `without`, or it is gone without a trace while
  changes are suggested. `review_test --random` finds such places: it refuses all and wants the old text.
- In `.odt` what is to go stands in a list of its own, and rows of tables are an addition of
  LibreOffice to the format. How that is said was found by saving with LibreOffice and by giving it our files.
- No file of it was opened in Word. Whoever has Word should do that first.
- Left: checking of spelling (begun: dictionaries of Hunspell are read and words suggested, not in
  the repository yet, see the backlog), drawings and charts, cropping in the window. All
  pictures of a long document stay in memory as pixels once they were seen (`paint.pixels`).

**Spreadsheet** (`tools/sheet`, `tools/apps/sheets`, [decision 54](../adr/0054-a-spreadsheet.md))
- A wrong number in a table is the worst fault, because nobody notices it. A function that is new or changed needs lines
  in `tests/sheet/formulas.txt` with the answers of LibreOffice, or of mathematics in `chances.py`. Where Excel says
  something else than LibreOffice, Excel counts, and `ours.txt` says why.
- Whatever changes a cell goes through `Work.step` of `book.omg`. `book_test --random` finds what does not: after each
  step everything is undone and has to be as it was.
- `lost` is a promise to the user, as in the word processor. `strange.omg` has the sentences.
- A cell is empty (`none`), or has a Float, a String, a Bool or an error, never an Int: `1 == 1.0`, but two trees
  of formulas with them are not the same.
- Rows and columns of a dict are texts once they are keys (`{3: x}` gives `"3"` back): `grid.numbers_in`.
- Looks for whole rows and columns are looks of those, not of a million cells (`change_look`). Anything that goes over all
  cells of an area has to end where the sheet has something in it (`extent`).
- After a change to a reader or writer, run `files_test --random` and `--damage` with many more books, and a few hundred
  books of LibreOffice's tests through both ([how](../../tests/sheet/README.md#other-peoples-files)).
- Tests never open a dialog for files: a random user in Arabic once wrote beside its folder, because the test knew
  that dialog by its English name. `Desk.pick` stands in for it.
- No file of it was opened in Excel. Whoever has Excel should do that first.
- Looks that depend on values are worked out in `rules.omg` and nowhere else; the window, paper and both kinds of files ask
  it. After a change there let `rules_compare.py` compare the colours with LibreOffice's.
- One cell in the last row of the last column has made finding, sorting, moving, printing and `.csv` hang before
  (`test_far` in the tests of the window). Go through a sheet by `grid.parts` or `grid.last_in`, never by row and column.
- Left, most frequent in other people's files first (G71): pictures, charts, rules for what can be typed, pivot tables,
  `LET` and `LAMBDA`, looks when copying between windows. None of it is begun. The readers count what
  they skip, so `strange.omg` is where each of them starts.

## What comes next

Most useful first. None of it is begun unless it says so.

1. `lex`, `yacc` and `m4`; more than one window and colours in `vi`; keys on cards
   for PDF documents (G61).
2. What git still lacks ([the list](../../tools/git/README.md#what-is-not-there)):
   first the commit graph, which makes `log` fast in large repositories.
