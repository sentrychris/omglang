# The website: handoff of 2026-12-30, 02:30 UTC

<https://versyx.digital/omglang/>. It is complete and consistent as it stands: all 211 files that are
live are the ones in its repository at commit `9fac4dd`, compared at 02:25 UTC. It describes omglang's
main at `96a466c9a` and links to the release 0.3.0. No work is half done, and nothing runs on a timer any more.

## Where the source is

- **The pages:** the folder `public/omglang` of the public repository
  [versyxdigital/versyxdigital.github.io](https://github.com/versyxdigital/versyxdigital.github.io),
  branch `main`. Other sites live there too and other people push there: fetch first, and change nothing
  outside that folder. The pages are plain HTML, one stylesheet and scripts without a framework.
- **What makes some of them, and the tests:** `web/` and `scripts/update-site.sh` in omglang.
  Main has only the older part of it. The rest is in pull request 218 (branch
  `claude/project-thread-abcpic`, commits `e51a2f3a5`, `302f51929`, `6c082f00f`), and complete on
  the branch `claude/project-thread-s1obz4`, which has one more line (`dbc3a6214`: the lines about the
  guide's pages end with a full stop). **Until 218 is merged, use `web/` of one of these branches with the
  sources of main**: `git cherry-pick e51a2f3a5` on main is enough. If `tests/README.md` conflicts, keep main's
  line about `tests/scripts.sh` and the new one about `tests/web.sh`.

| Pages | Where to change them |
| ----- | -------------------- |
| `manual/`, `assets/search.json` | in omglang's `docs/`; `web/pages.omg` makes them. Never edit them there |
| `assets/std/`, `assets/omg-web.js`, `omg-explorer.js`, `omg-rt.js`, `omg-os.js` | `scripts/update-site.sh SITE` builds, tests and copies them |
| figures between `<!-- speed: NAME -->` and `<!-- /speed -->`, in `speed/` and `index.html` | `web/speed.omg`, from a measurement |
| head and foot of all pages | only in `index.html`; `web/pages.omg` copies them to the others |
| everything else | by hand, there |

`assets/omg-worker.js` runs programs in a page. It has a file system in memory that stands in for Node's, and
it lets a program ask the reader for a line: the run stops, the page asks, and the program is run again from
the start with what was typed and with the same clock and random numbers.

## How it goes live

1. `scripts/update-site.sh SITE` in omglang (`SITE` is the folder `public/omglang`). It says what changed.
2. By hand: `whats-new/` (what a visitor would notice, its pull request, and the commit at the top); for a new builtin
   `BUILTINS` in `assets/site.js`.
3. Test: `python3 web/tests/links.py SITE .`, then with Node and Playwright `pages.js`, `examples.js`, `asks.js`,
   `play.js` and `demos.js` in `web/tests/`, each with `SITE`. `web/README.md` explains them. `play.js` names one
   example, the donut that never ends.
   In the site's repository: `npm ci`, `npm run typecheck`, `npm run lint`, `npm test`, `npm run build`.
4. Push to `main` there. The workflow "Deploy to GitHub Pages" publishes in about two minutes.
5. `web/tests/live.sh SITE` compares every file with the live one. To go back, revert the commit.

Before a new playground is published, run the workflow "Website in other browsers" of omglang by hand. It tries
Chrome and Edge on Windows, Firefox and WebKit, and publishes nothing. The run of 00:39 UTC on main is
red for one known reason: main's `browsers.js` does not know yet that the example "Guess the number" waits for its
reader. All else in it passed in all four, and pull request 218 has the newer test.

With each release: the version, the links and the size of the OMG OS archive in `index.html` (`#install`, and the file
for VS Code), `os/` and `whats-new/`. `grep -rn "0\.3\.0"` finds them.

## What must not be said there

- Nothing that is not on main, and nothing that nobody tested. No "coming soon".
- No figure that was not measured, and each with its date and commit. Measure all bars of a chart on one machine.
- What was seen only in an emulator or with imitated devices is said to be so. About the real laptop only what
  `docs/handoff/disks-and-devices.md` says was tried.
- Not that all known faults are repaired, or that anybody outside the project has reviewed its security. Say what a
  security repair repaired, never how the fault could be used.
- No commercial games: no files, pictures or names. STAR BOY and HYPER STAR ADVANCE are the project's own.
- Nothing personal about the owner, and no names of networks.
- No file called `gpt.js`, `ads.js` or the like: ad blockers stop scripts by their names.

The language comes first on the site, by the owner's wish of 2026-12-29. OMG OS and the other programs are
examples of what is written in OMG.

## Prepared, and not up

- **A beginner's guide (`guide/`) and a page for each of the 25 modules of the library (`library/`).** Both were built from
  the guide's branch as it was on 29 December, and all 332 programs on the site ran then. What they speak of is on main
  since pull request 215. Publish them when pull request 218, which has what makes the pages, is merged too:
  1. `python3 -I web/handoff/publish-guide.py SITE 25`, once; the number is how many modules there
     are. It puts Library into the menu, leads "Learn" to the guide and keeps the tour at `learn/`. It was
     tried on a copy of the live site.
  2. `scripts/update-site.sh SITE`, a line in `whats-new/`, then test and push as above.
- **Version 0.3.1** was published on 30 December at 02:42 UTC, after the site was last changed, so the site still
  names 0.3.0. Change the places named above and pass on the advice of its release text: take it,
  and build programs again that were built with an older version.
- **New bundles of the playground** are on main since pull request 214, and not on the site yet. The live `omg-worker.js` is ready for that newer JavaScript
  runtime: it was tried with it in Chrome, Edge, Firefox and WebKit.
- **The comparison with seven languages** (`speed/`) was measured at `e068ab35a`; the raw result is `web/handoff/speed-2026-12-29.json`.
  When faster code is on main, measure again with `benchmarks/languages.omg` (in 215) and fill in the pages:
  `bin/omg web/speed.omg SITE RESULT.json "DATE" COMMIT`.

## Not done

- Never tried in Safari or on a real phone.
- The modules bytes, crypto, csv, json, process, toml and workers had no examples in their comments on 29 December, so their pages have none to run.
- The film and pictures of OMG OS are older than its newest changes. The scripts that recorded them are not in
  a repository.
- The two Game Boy games run on a build of 26 December, on purpose: the newer one is half as large again and shows nothing more.
