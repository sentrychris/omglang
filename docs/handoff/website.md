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
- OMG OS was seen in QEMU only. The one real machine is the handheld RG35XXSP.
  Nobody has started it on a real PC, and nobody outside has reviewed its security.
- No games that are sold, no pictures of them and no names. STAR BOY and HYPER
  STAR ADVANCE are the project's own.
- Short sentences that somebody understands who has never written a compiler.

## What is left

- Never tried in Safari or on a real phone. Chromium and Firefox were.
- The film and the pictures of OMG OS were made before its newest changes.
- If the page still says that OMG OS has no Wi-Fi and no sleep, or that its
  kernel for the handheld is not on `main`: all three are there now, with the
  limits that [STATUS.md](../../STATUS.md) names.
