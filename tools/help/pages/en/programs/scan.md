# Scanning

Scans pages with a scanner on your network or on USB, and saves them as a PDF or as pictures.

1. Put a page on the glass, or a stack into the feeder
2. Push "Scan", or press `Enter`
3. Do that again for more pages
4. Push "Save…", or press `Ctrl+S`

- "Scanner": a scanner that is found joins the list by itself
- "From": the glass or the feeder. As soon as there is paper in the feeder, it is chosen,
  unless you have chosen something else
- "Resolution": how fine it is. 300 dpi is good for letters, 600 for photographs. More
  makes the files much larger
- "Paper": how large the page is. "All of it" is all that the scanner can do

## The pages

The buttons below a page turn it, move it to another place among the others, or remove it.

- `Page Up`, `Page Down`: the pages, when the page has the keyboard
- `Ctrl+L`, `Ctrl+R`: turns the page to the left or to the right
- `Delete`: removes the page

In a PDF all pages are in one file. As JPEG or PNG each page becomes a picture, and
several get numbers. You choose that where you write the name.

`Escape` stops the scanner. When it does not scan, it closes the window, and asks first if
there are pages that you have not saved.

## The words

"The words can be searched" is ticked. The words on each page are read when it has been scanned,
and saved in the PDF where nobody sees them. So you can find the letter later by what it
says, copy from it, and have it read aloud. A page that lay in the scanner the wrong way
round is turned.

This happens on your computer. Nothing is sent anywhere. Handwriting is not read, and in
JPEG and PNG pictures there is no place for words.

## Copies

"Print…" or `Ctrl+P` hands the pages to the window that [prints](print.md). There you choose the
printer and how many copies. Pages that were scanned on both sides are printed on both sides,
if the printer can. The pages need not be saved for that.

## A scanner that wants a password

Then a dialog asks for it. Many scanners want only a password and no name. The window
forgets it when you close it, and it is written down nowhere. If the dialog says that others
could read the password, the scanner does not encrypt what is sent to it. Use one then that
opens nothing else.

If the window asks whether a scanner is still the same one, it shows another certificate than
before. That is right after it was set up anew. If nobody has done that, ask who looks after
the network.

## When no scanner is found

It works with scanners that have "AirPrint" or "Mopria" on their box, as many printers with a
scanner do. Those that need a driver of their own do not work.

- Is it switched on, and on the same network as this computer?
- "Add a scanner…" takes its address. The scanner shows it in its menu, mostly under
  "Network"
- On a USB cable it can take a few seconds until it is there

In the terminal there are the commands [scan](../commands/scan.md) and
[scanners](../commands/scanners.md). [ocr](../commands/ocr.md) reads pictures that you have already.
