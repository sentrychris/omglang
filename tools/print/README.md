# Printing

Prints texts, pictures and PDF files on printers in the network and on USB, with no driver to
install. Printers made since about 2012 say by themselves that they are there and what
they can do, and take pages in one of a few formats that they all know: Apple calls it
AirPrint, others IPP Everywhere. This speaks the same language, IPP over HTTP.

```sh
bin/omg --build tools/print/print.omg omg-print     # the window
for name in lp lpstat cancel printers; do ln -s omg-print $name; done

./lp notes.txt cat.jpg              # on the usual printer
ls -l | ./lp -d Office -n 2         # two copies, on another one
./lpstat                            # what waits; -p how the printers are
./cancel 12                         # takes it back
./printers                          # which ones there are
./printers add 192.168.1.20 Office  # one that is not found by itself
./omg-print notes.txt               # a window, with the pages as they will be
./omg-print                         # a window with all printers and what waits for them
```

`lp`, `lpstat` and `cancel` have the options of those of CUPS, as far as they have them;
one that they do not know is an error. In the [editor](../apps/edit/README.md), the
[picture viewer](../apps/pictures/README.md) and the
[document viewer](../apps/documents/README.md) "Print..." (Ctrl+P) opens the window. Another
program needs two lines for that, with [`ask.omg`](ask.omg):

```omg
;;;omg
import "tools/print/ask.omg" as ask

if ask.is_here() { ask.text("Letter", "Dear Ada,\n\nall is well.\n") }
```

## What becomes of a file

A **text** is set in the fixed letters of [`tools/draw`](../draw/README.md), 10 points high,
in all scripts that they have, with lines broken where the paper ends. A form feed begins a
new page. A **picture** is turned as it fits best and made as large as the paper allows, or
fills it, or keeps its size (`-o print-scaling`). Pages are kept as letters and pictures
([`paper.omg`](lib/paper.omg)), and drawn once it is known what the printer takes:

| Format | |
| ------ | - |
| PWG Raster (`image/pwg-raster`) | Dots, 300 to an inch, 600 for the best quality, in colour or gray, packed. What IPP Everywhere demands |
| Apple's raster (`image/urf`) | The same dots in another wrapping, for printers that know nothing but AirPrint |
| PDF 1.7 | For printers that take nothing else, and for "Save as PDF". Letters stay letters: the fonts are in it, and one can search in it and copy from it |

The backs of sheets are turned or mirrored in the four ways that printers ask for. Copies
that a printer does not make by itself are sent several times.

A **PDF file** goes to the printer as it is, if it takes PDF: then letters are as sharp as
the printer can make them. For all other printers, and for what the printer cannot do with
one (so many copies, some of the pages, another size), [`tools/pdf`](../pdf/README.md) draws
its pages. A page keeps its size, and only becomes smaller when the paper is
(`-o print-scaling=fit` makes it as large as the printer can, `none` leaves it alone).
The window shows the pages in both cases and asks for the password of a locked file; `lp`
refuses one. A second process reads the file for the window, as in the
[document viewer](../apps/documents/README.md).

## The queue

There is no service with more rights than yours. Everybody has a queue of their own, in
`~/.local/state/omg/print`: a folder for each job, with what the printer gets and how far
it is. The program that prints ends at once. A second process, the sender, brings the jobs
to the printer, one after the other, for each printer one:

- A printer without paper is told about, as a message on the desktop too, and the job goes
  on when there is some.
- One that is switched off gets its jobs when it is there again, also after a restart of
  the computer: the desktop starts the sender when you log in, and so does the next `lp`
  or `lpstat`.
- When sending breaks off, it is sent again. Once the printer has all of it, it is not:
  two copies are worse than none.
- What the printer finds wrong with a document ends the job, and is said.
- Of what is done only the name and the end are kept, for a day.

## Which printers

`printers` lists those that are written down in `~/.config/omg/printers.toml`, or for
everybody in `/etc/printers.toml`, and those that are found in the network. For that it
asks the service of [`tools/names`](../names/README.md) (DNS-SD). Without the service, as on
another Linux, a printer is added by its address.

```toml
default = "Office"

[printer.Office]
uri = "ipp://192.168.1.20/ipp/print"
size = "iso_a4_210x297mm"
sides = "two-sided-long-edge"
```

`LPDEST` and `PRINTER` name another usual printer, as in POSIX.

## On USB

Printers that can do this on a network can do it on a cable too (IPP over USB, class 7,
subclass 1, protocol 4, from the USB Implementers Forum in 2012). Each has two or more
interfaces, and each of these is like a connection for HTTP that nobody can hang up.

The service `omg-usb-printers` ([`usb/`](usb/)) looks after them. It makes a socket in
`/run/print` for each printer that is plugged in, named after what the printer says about
itself, and beside it a file with what one wants to see in a list. The address
`ipp+usb://hp-laserjet-m110-vnb3k01234/ipp/print` leads to such a socket. It stays the same
when the printer is plugged in somewhere else, so jobs wait for it as for one that is
switched off.

The service passes on whole questions and answers and knows where each one ends:

- The questions of several programs take turns, and one interface is kept free of
  documents. So others hear that there is no paper while the document waits for some.
- When a program hangs up in the middle of a document, the printer goes on waiting for the
  rest, and would take the next question for it. So it is told to forget that
  (`SOFT_RESET`), and then has to answer a question of our own, before somebody else gets
  the interface. When it does not, the whole device is reset, once.
- Nothing depends on how a printer marks the end of an answer. They differ in that.
- A printer may take as long as it likes with a document, because it can be out of paper. A
  program that says nothing in the middle of one for ten minutes loses its turn.
- One that does not say what it is when it was just switched on is asked again later. Until
  then it is listed under the name that it has on the cable.

It runs as the user `printers`, who may use printers, cameras and phones on USB (the
group `plugdev`) and nothing else, and those in the same group may use the sockets.

```sh
bin/omg --build tools/print/usb/usb_printers.omg omg-usb-printers
bin/omg --build --raw tools/usb/raw/talk.omg omg-usb-talk      # both have to be beside it
bin/omg --build --raw tools/usb/raw/news.omg omg-usb-news
sudo ./omg-usb-printers             # on another Linux, when no ipp-usb runs there
```

## Files

| File | |
| ---- | - |
| [`print.omg`](print.omg) | The program: all of this is one, which looks at the name that it was started by |
| `lp.omg`, `lpstat.omg`, `cancel.omg`, `printers.omg` | The commands |
| [`window.omg`](window.omg) | Both windows; what is in them: [`lib/dialog.omg`](lib/dialog.omg), [`lib/sheet.omg`](lib/sheet.omg) (a page), [`lib/overview.omg`](lib/overview.omg) |
| [`ask.omg`](ask.omg) | "Print..." for other programs |
| [`lib/ipp.omg`](lib/ipp.omg) | Questions to printers and their answers (RFC 8010, 8011) |
| [`lib/printer.omg`](lib/printer.omg) | What a printer can do, what is wrong with it, how a job is asked for |
| [`lib/find.omg`](lib/find.omg), [`lib/known.omg`](lib/known.omg), [`lib/choose.omg`](lib/choose.omg) | Printers in the network and on USB, those written down, and which one is meant |
| [`lib/queue.omg`](lib/queue.omg) | The queue and the sender |
| [`lib/trust.omg`](lib/trust.omg), [`lib/doubt.omg`](lib/doubt.omg) | Certificates that printers and scanners have signed themselves, and what a window asks when one has changed |
| [`lib/files.omg`](lib/files.omg), [`lib/pages.omg`](lib/pages.omg), [`lib/book.omg`](lib/book.omg), [`lib/testpage.omg`](lib/testpage.omg) | Files become pages; `book.omg` those of a PDF file |
| [`lib/paper.omg`](lib/paper.omg), [`lib/raster.omg`](lib/raster.omg), [`lib/pdf.omg`](lib/pdf.omg), [`lib/make.omg`](lib/make.omg) | Pages become what printers take |
| [`lib/task.omg`](lib/task.omg) | Work in a second process, while the window goes on |
| [`usb/usb_printers.omg`](usb/usb_printers.omg) | The service for printers on USB: [`usb/service.omg`](usb/service.omg) (which there are, their sockets, who gets which interface), [`usb/client.omg`](usb/client.omg) (a program that asks), [`usb/lane.omg`](usb/lane.omg) (an interface), [`usb/http.omg`](usb/http.omg) (where messages end) |

## Limits

- **Nobody has tried it with a real printer yet.** It was tried with `ippeveprinter`, the
  printer that CUPS brings for tests, whose picture of each page was looked at; the dots
  were compared with what the library of CUPS and a reader of our own make of them, and
  the PDF files with poppler.
- Printers that need a driver do not work, and `printers` says so of one that it finds.
- Printers on USB were only tried with some that do not exist: `tests/print/printer.omg` and
  `ippeveprinter` behind an imitated cable that is odd in seventeen ways. One that needs a
  driver is not even listed there.
- Printers that want a password do not work: a job may wait until nobody is there to ask.
- One that is found with and without TLS is used without it, because the TLS of many printers is
  too old for us. Then a document goes through the network unencrypted, as with most printers
  at home. An address with `ipps://` changes that. No authority signs certificates for printers, so
  the first one is believed and written down, and no other one after that
  ([`lib/trust.omg`](lib/trust.omg)); `printers trust NAME` or a dialog takes a new one.
- What a PDF file says about who may print it is not looked at.
- Printers of others, such as one behind this computer, are not shared.
- Windows has no `omg-print`: "Print..." is grey there.

Tests: `tests/run.sh print` with printers that are made up, and `reader`, where a letter
is printed with keys alone while the screen reader says what happens.
