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

## When no scanner is found

It works with scanners that have "AirPrint" or "Mopria" on their box, as many printers with a
scanner do. Those that need a driver of their own do not work.

- Is it switched on, and on the same network as this computer?
- "Add a scanner…" takes its address. The scanner shows it in its menu, mostly under
  "Network"
- On a USB cable it can take a few seconds until it is there

In the terminal there are the commands [scan](../commands/scan.md) and
[scanners](../commands/scanners.md).
