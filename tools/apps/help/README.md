# OMG Help

Shows the pages of [`tools/help/`](../../help/README.md): guides, a page
for each program, and one for each command.

```sh
bin/omg --build tools/apps/help/help.omg omg-help
export OMG_HELP=$PWD/tools/help/pages
./omg-help                    # the first page
./omg-help programs/files     # the page about the file manager
./omg-help ls                 # and that of a command
```

- `F1` in a program of the desktop opens the page about it.
- **Search** lists the pages that have all of the words, the best first,
  and underlines them in the page.
- **Back and forward** lead to the place in the page where one was.
- An example is copied as a whole with the right button of the mouse.
- It speaks the language of the desktop, and shows English pages where there are no
  others. Arabic and Hebrew pages run from right to left.
- In a terminal without a desktop it writes the page there.

Its keys are in [its own page](../../help/pages/en/programs/help.md).

| | |
| --- | --- |
| [`help.omg`](help.omg) | the program |
| [`pages.omg`](pages.omg) | what the window shows and does, for the tests as well |

## Limits

- A link to the internet is shown, not opened.
- The web browser, the video player and the games draw their windows
  themselves, so `F1` does not open the help there. In the terminal the
  key belongs to the program that runs in it, and the calculator lists
  what can be typed.
- Each `F1` opens a window of its own.
