# The website

<https://versyx.digital/omglang/> is not in this repository: its pages are the
folder `public/omglang` of the repository behind versyx.digital. What is here
is what those pages are made with. How to keep the site up to date is in
[docs/handoff/website.md](../docs/handoff/website.md).

| Here | What it is |
| ---- | ---------- |
| `index.html`, `explorer.html` | forward to the playground on the site |
| `demos/build.sh` | makes OMG-DOOM, the Game Boy emulator and the GPT that learns in a page as WebAssembly: `omg --emit-c`, then Emscripten |
| `demos/omg_web_hal.h`, `demos/omg_web_shim.h` | a window, keys and sound in a page for `omg_rt.h`. The site's `assets/omg-app-worker.js` and `assets/omg-app.js` are the other side |
| `demos/gpt.omg` | `tools/omggpt`, one line of JSON for each thing that happens |
| `tests/` | what is run before the site is published |

The playground, the explorer and the small desktop come from
[`scripts/update-site.sh`](../scripts/update-site.sh).

## The tests

They need Node and Playwright with its Chromium. `SITE` is the folder with the
pages, `OUT` one for pictures, `BASE` the address of a server that has `SITE`
at `/omglang/`.

```sh
python3 web/tests/links.py SITE .           # links and anchors, here and there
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
  The workflow "Website in other browsers" on GitHub runs it with the playground
  of a branch, also on Windows, and publishes nothing.
