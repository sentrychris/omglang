# The website

<https://versyx.digital/omglang/>: eight pages, a playground, four programs that
run in the page, and a film of OMG OS. State: it describes main at the commit
that its page "What's new" names at the top.

## Where it is

The pages are not in this repository. They are the folder `public/omglang` of
the repository behind versyx.digital, which Chris has. They are plain HTML, one
stylesheet and scripts without a framework, and they are the source: nothing
generates them. The header and the footer stand in all eight pages.

What the pages are made with is here, in [`web/`](../../web/README.md) and
[`scripts/update-site.sh`](../../scripts/update-site.sh).

## How it goes live

A push to `main` of that repository runs its type check, lint, tests and build,
and publishes in about two minutes. Other things live there too: fetch first,
and change nothing outside `public/omglang`. `web/tests/live.sh` then compares
every file with what is live. To go back, revert the commit there.

## When main changes

1. "What's new": add what a visitor would notice, with its pull request, and
   change the commit at the top.
2. After a change of `src/`: `scripts/update-site.sh SITE`. It builds and tests
   the playground, the explorer and the small desktop and copies them. Then open
   the small desktop on the page of OMG OS: `assets/omg-os-host.js` calls into
   the generated JavaScript, and changes of that back end have stopped it twice.
3. When DOOM, the Game Boy emulator or OMG-GPT got better: `web/demos/build.sh`,
   the results into `assets/apps/`, and a new `BUILD` in `assets/omg-app-worker.js`.
4. A new builtin: `BUILTINS` in `assets/site.js`, and the table on the page Learn.
5. Figures: the four on the first page come from `benchmarks/run.sh`; change the
   commit and the machine beside them. "The big picture" has lines of code, sizes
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
