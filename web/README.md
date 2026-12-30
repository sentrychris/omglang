# The website

<https://versyx.digital/omglang/> is not in this repository: its pages are the
folder `public/omglang` of the repository behind versyx.digital. What is here
is what those pages are made with. How to keep the site up to date is in
[docs/handoff/website.md](../docs/handoff/website.md).

| Here | What it is |
| ---- | ---------- |
| `index.html`, `explorer.html` | forward to the playground on the site |
| `pages.omg` | makes the site's pages from `docs/`, and gives all pages the head and foot of the front page |
| `markdown.omg` | reads Markdown for it |
| `speed.omg` | puts what `omg benchmarks/languages.omg --save` has measured into the front page and the page about speed |
| `demos/build.sh` | makes OMG-DOOM, the Game Boy emulator and the GPT that learns in a page as WebAssembly: `omg --emit-c`, then Emscripten |
| `demos/omg_web_hal.h`, `demos/omg_web_shim.h` | a window, keys and sound in a page for `omg_rt.h`. The site's `assets/omg-app-worker.js` and `assets/omg-app.js` are the other side |
| `demos/gpt.omg` | `tools/omggpt`, one line of JSON for each thing that happens |
| `tests/` | what is run before the site is published |

The playground, the explorer and the small desktop come from
[`scripts/update-site.sh`](../scripts/update-site.sh), which also runs
`pages.omg` and copies `std/` for the playground.

## Pages made from docs/

`omg web/pages.omg SITE` writes a page for each text in `BOOKS`, at the top of
that file. A new page is one more line there. Of the guide and the library
`docs/guide/README.md` and `docs/std/README.md` say which pages there are: each
row of their tables that begins with a link is one. In the texts:

- A block of code that begins with `;;;omg` becomes an editor with a Run
  button. `<!-- omg: not on a page -->` above it says that a page cannot run it.
  Those that open windows or want the network need no such line. The other
  comments are in [tools/doc/README.md](../tools/doc/README.md#programs-in-pages);
  the site knows `file`, `input`, `part`, `wrong`, `window` and `goes on`.
- A program that reads a line asks the reader of the page for it.
- A block with a name (`<!-- file: money.omg -->`) can be imported or read by the
  other programs of its page.
- In the pages of the library, what stands first below a heading is how a thing is
  called. The examples get a small button, which makes a whole program of each.
- A block ` ```output ` right behind a program is shown as what it prints, and
  `examples.js` below checks that it does.
- A link to another file leads to its page, or to GitHub if it has none. One
  that leads nowhere stops `pages.omg`, and with it `tests/web.sh`.
- `[names.once]` at the start of a paragraph is the name of a rule, and can be
  linked to as `#names.once`.

## The tests

`tests/web.sh` runs `web/tests/markdown.omg` and makes the pages for a site of
its own. The others need Node and Playwright with its Chromium, and are run by hand. `SITE` is the folder with the
pages, `OUT` one for pictures, `BASE` the address of a server that has `SITE`
at `/omglang/`.

```sh
python3 web/tests/links.py SITE .           # links and anchors, here and there
node web/tests/pages.js SITE [OUT] [manual/] # every page: too wide, files missing, errors
node web/tests/examples.js SITE             # every program on every page, with std/
node web/tests/asks.js SITE [chrome]        # programs that want a line from the reader
node web/tests/play.js SITE                 # every example of the playground, both engines
node web/tests/demos.js SITE OUT doom,web   # then consoles,phone and language and gpt
node web/tests/same.js BASE bin/omg         # does the tour print what omg prints here?
node web/tests/slow.js BASE                 # the games on a computer that is too slow
node web/tests/browsers.js SITE chrome      # playground, games and GPT in another browser
W=1280,390 node web/tests/shot.js SITE OUT index.html os/index.html
web/tests/live.sh SITE                      # after publishing: is it what is live?
```

- `play.js` names one example, the donut that never ends.
- `same.js` names three that are meant to differ: they read files that only the
  page has.
- `shot.js` prints the width of the window and of the page. They have to be the
  same, or something sticks out on a phone. `SCHEME=light` takes the light theme.
- `demos.js ... gpt` trains the model to the end, which takes a minute or more.
- `browsers.js` takes chrome, msedge, firefox, webkit or chromium. Chromium on
  Linux is not enough: Chrome on Windows gives a page less room for deep programs.
  The workflow "Website in other browsers" on GitHub runs it and `asks.js` with the playground
  of a branch, also on Windows, and publishes nothing.
