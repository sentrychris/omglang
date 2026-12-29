# Scanning

Scans pages with scanners on the network and on USB, with no driver to install, and saves them
as PDF or as pictures. Devices that have "AirPrint" or "Mopria" on their box know the language
that this speaks, eSCL. These are above all printers with a scanner in them.

```sh
bin/omg --build tools/scan/scan.omg omg-scan        # the window
for name in scan scanners; do ln -s omg-scan $name; done

./scan letter.pdf               # what is in the feeder, or else what lies on the glass
./scan -s both -g contract.pdf  # both sides of each sheet, in gray
./scan -m -r 200 book.pdf       # from the glass, with a question before each page
./scan -r 600 -p photo cat.jpg
./scan -c -n 2                  # copies: prints what it has scanned (with omg-print beside it)
./scan -w letter.pdf            # the words in the PDF can be searched and copied
./scanners                      # which ones there are
./scanners show Office          # what one can do
./scanners add 192.168.1.20     # one that is not found by itself
```

What was good is kept: when paper is stuck behind the third page, there is a file with three
pages, and the command ends with an error. The options are in the
[help](../help/pages/en/commands/scan.md).

## What becomes of a page

A scanner sends a JPEG picture for each page. In a PDF it is that picture, to the last byte,
and turning a page only writes down that it is to be turned. The same goes for a JPEG file. So
nothing gets worse. Only a PNG file is unpacked and packed again. There are two repairs:

- A feeder that does not know how long the sheet is writes its height behind the picture,
  where few programs look. It is copied to where it belongs.
- How fine the picture is, is written into it.

Until they are saved, pages are in a folder in `/tmp` that nobody else can look into. When
`scan` cannot save them, it leaves them there and says so. A window shows a large page at an
eighth of its size (`jpeg.eighth` in [`tools/draw`](../draw/README.md)). A PNG picture has at
most 40 million dots, which is A4 at 600 dots to an inch.

## The words

[`tools/ocr`](../ocr/README.md) reads what stands on a page, in 20 languages and without a network.
`save.omg` writes it behind the picture, with letters that are not drawn. So the words can be
searched and copied, and the page looks as before. The window begins to read as soon as a page
is there, in a process of its own (this program once more, `omg-scan --words`), and the box "The
words can be searched" turns it off. `scan` does it with `-w`. A sheet that lay upside down or on
its side is turned, unless somebody has turned it already.

In the window the text of a page is part of the page for those who do not see it: a screen reader
reads a letter aloud a few seconds after it was scanned.

## Which scanners

Those on the network say by themselves that they are there (DNS-SD, `_uscan._tcp`), and the
service of [`tools/names`](../names/README.md) knows them. One on USB is behind the same cable
as its printer, which speaks HTTP for both. The service `omg-usb-printers`
([`tools/print/usb`](../print/README.md#on-usb)) looks after it, and its address is
`escl+usb://NAME/eSCL`.

Those that somebody has added are in `~/.config/omg/scanners.toml`, or for everybody in
`/etc/scanners.toml`:

```toml
default = "Office"

[scanner.Office]
uri = "escl://192.168.1.20/eSCL"
```

`SCANNER` names another usual one, or its address.

## Passwords and TLS

A scanner that wants to know who asks gets a name and a password with "Digest" (a sum, SHA-256
or MD5) or "Basic" (the password itself; the window and the command say so when there is no
TLS): [`login.omg`](../unix/lib/login.omg). The commands ask for it on the terminal each time,
or a program that `SSH_ASKPASS` names answers. The window keeps it in its memory. It is in no
file, no log and no argument of a program, and an address with a password in it is turned down.

Some send everybody to `https:`. They are followed, on the computer that was asked and not to
the name that they give. No authority signs certificates for devices in a house, so the first
one is believed and written down in `~/.config/omg/certificates.toml`, and after that no other
one ([`trust.omg`](../print/lib/trust.omg), the same for printers with `ipps://`). `scanners trust
NAME` or a dialog takes a new one. Whoever is in between at the very first time is not
noticed; `scanners show` says the sum of the certificate, to be compared with what the
scanner says about itself. A password never goes without TLS to a computer that once had it,
unless as a sum. And one that was given to a scanner that only wanted a sum is asked for again,
with the warning, when the scanner wants to see the password itself.

## Copies

`scan -c` and "Print…" make one PDF and hand it to [`tools/print`](../print/README.md). Its name is
gone as soon as that has it. The printer is asked before paper moves.

## What it is ready for

A scanner may be busy, or asleep: it is asked again for a minute. It may send a page late, say
that there is none and mean "not yet", or never answer when it is asked for a second page from
the glass. When a scan is stopped, with Ctrl+C or in the window, the scanner is told, or it
would go on.

What comes from the network is not trusted: answers and pictures have limits, XML has no words
of its own and loads nothing, and a file is only written when all of it is there.

## Files

| File | |
| ---- | - |
| [`scan.omg`](scan.omg) | The program: all of this is one, which looks at the name that it was started by |
| [`command.omg`](command.omg), [`scanners.omg`](scanners.omg) | The commands `scan` and `scanners`; [`lib/asking.omg`](lib/asking.omg) asks for passwords |
| [`window.omg`](window.omg) | The window; what is in it: [`lib/dialog.omg`](lib/dialog.omg), [`lib/sheet.omg`](lib/sheet.omg) (a page) |
| [`lib/escl.omg`](lib/escl.omg) | What a scanner can do, how it is, and scanning; [`lib/xml.omg`](lib/xml.omg) reads what it says |
| [`lib/find.omg`](lib/find.omg), [`lib/known.omg`](lib/known.omg) | Scanners on the network and on USB, and those written down |
| [`lib/stack.omg`](lib/stack.omg) | All that lies in a scanner, as files |
| [`lib/save.omg`](lib/save.omg), [`lib/jpeg.omg`](lib/jpeg.omg) | Files become a PDF or pictures |
| [`lib/paper.omg`](lib/paper.omg) | How large a sheet is |

## Limits

- **Nobody has tried it with a real scanner yet.** `tests/scan/scanner.omg` is one that does not
  exist and is odd in 18 ways. The driver of SANE for eSCL gets along with it too.
- Scanners that need a driver do not work. Most that only scan, and have only USB, are
  of that kind.
- TLS older than 1.2, and 1.2 without the newer ciphers, are not known here. Many old devices
  have nothing else; without TLS they work.
- What is not read, such as handwriting: [`tools/ocr`](../ocr/README.md#limits).
