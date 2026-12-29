# The website

<https://versyx.digital/omglang/>: the language first, with a tour, the manual, a
playground and a comparison with seven other languages; then what is written in
OMG, with four programs that run in the page and a film of OMG OS. State: it
describes main at the commit that its page "What's new" names at the top.

## Where it is

The pages are not in this repository. They are the folder `public/omglang` of
the repository behind versyx.digital, which Chris has: plain HTML, one
stylesheet and scripts without a framework.

| Pages | Where to change them |
| ----- | -------------------- |
| `manual/`, `assets/search.json` | here in `docs/`. [`web/pages.omg`](../../web/pages.omg) makes them |
| `speed/`, and the bars on the front page | the text there by hand, all figures and `speed/source` by [`web/speed.omg`](../../web/speed.omg) |
| the others | by hand, there |
| head and foot of all pages | in the front page `index.html`. `web/pages.omg` copies them |
| `assets/std/`, `assets/omg-web.js`, `omg-explorer.js` | [`scripts/update-site.sh`](../../scripts/update-site.sh) |

What the pages are made with, and the tests, are in [`web/`](../../web/README.md).

## How it goes live

A push to `main` of that repository runs its type check, lint, tests and build,
and publishes in about two minutes. Other things live there too: fetch first,
and change nothing outside `public/omglang`. `web/tests/live.sh` then compares
every file with what is live. To go back, revert the commit there.

## When main changes

1. "What's new": add what a visitor would notice, with its pull request, and
   change the commit at the top.
2. After a change of `src/`, `std/` or `docs/`: `scripts/update-site.sh SITE`. It
   builds and tests the playground, the explorer and the small desktop, copies
   them and the library, and makes the pages of the manual. Then open
   the small desktop on the page of OMG OS: `assets/omg-os-host.js` calls into
   the generated JavaScript, and changes of that back end have stopped it twice.
3. When DOOM, the Game Boy emulator or OMG-GPT got better: `web/demos/build.sh`,
   the results into `assets/apps/`, and a new `BUILD` in `assets/omg-app-worker.js`.
4. A new builtin: `BUILTINS` in `assets/site.js`, and the table on the page Learn.
5. Figures: the four on the first page come from `benchmarks/run.sh`; change the
   commit and the machine beside them. After the compiler got faster, measure
   all languages again, on a machine that does nothing else, and give the result
   to `web/speed.omg`. "The big picture" has lines of code, sizes
   and fib(35) in seven languages. Measure all bars of a chart on one machine.
6. The tests in `web/tests`, and look at the pages in both themes and on a phone's
   width.

## What may be said there

- Only what is on main, and only what was tested. No figure that nobody measured.
- OMG OS runs on one real PC, [a laptop](disks-and-devices.md#the-first-laptop), and on the
  handheld RG35XXSP. All else was seen in QEMU. Nobody outside has reviewed its security.
- No games that are sold, no pictures of them and no names. STAR BOY and HYPER
  STAR ADVANCE are the project's own.
- Short sentences that somebody understands who has never written a compiler.
- No file called `gpt.js`, `ads.js` or the like: ad blockers stop scripts by their
  names, whatever is in them. That stopped the GPT trainer for its first visitors.

## What is left

- Never tried in Safari or on a real phone. Chromium and Firefox were, and
  Chrome and Edge on Windows and WebKit on Linux by the workflow "Website in
  other browsers". Run it after every new playground: Chrome on Windows gives a
  page less room than Chromium on Linux, and once stopped every program on JS.
- The film and the pictures of OMG OS were made before its newest changes.
- The two Game Boy games run on a build from before the emulators got their
  menus, cheats and cable: the new one is half as large again, for nothing that
  the page shows.
- The front page, "What's new" and the page of OMG OS name the release 0.2.0 and
  link to its files. The next release needs its number there.
