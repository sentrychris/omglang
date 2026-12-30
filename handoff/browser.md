# The web browser: more real sites work

State of 2026-12-30, 02:45 UTC. Work stopped in the middle: **five pieces are written and committed, none is joined with
the others, with the newest joined branch, or with `main`.** All of it is about `tools/browser` and its tests.
`src/`, `std/`, `rust/` and `bin/` are untouched.

## Where it is

Branch `claude/project-thread-fzynyf` on GitHub. Its trunk is five commits on 7b7e5419 (an old copy of a joined
branch); on the trunk stand five lines of work, side by side. The newest commit of the branch only holds them together, so
that one name reaches all of them: it joins **nothing**, its files are those of the trunk and this page.

| Line | Last commit | Commits | What it is |
| ---- | ----------- | ------- | ---------- |
| trunk | `4b174211` | 5 | `BigInt`; `Intl` without dates; transitions, `@keyframes`, Web Animations |
| dates | `9602e2a5` | 8 | time zones with their past, `Intl.DateTimeFormat`, `toLocaleString()` of dates |
| store | `93cf611b` | 6 | IndexedDB |
| workers | `e43fe2f3` | 12 | `Worker` |
| requests | `8b1b6d02` | 13 | many requests at once, HTTP/2, `EventSource`, `fetch()` beside the script |
| faults | `9fa93ae8` | 58 | what single real sites lacked: container queries, a faster `:has()`, columns, subgrid, popovers, text in SVG, arrays with holes and about 40 more |

```sh
git fetch origin claude/project-thread-fzynyf
git branch dates 9602e2a5          # and so on; then
git rebase --onto NEWBASE 4b174211 dates
```

**Never merge the newest commit of the branch, and do not `git merge` a line after it:** git would take all five for merged already and drop
them without a word. Rebase or cherry-pick from the table.

## What was tested

Everything ran on Linux only, each line by itself. "Suite" is `tests/browser.sh`.

| Line | Suite, last whole run | Beside Chromium |
| ---- | --------------------- | --------------- |
| trunk | passed in pieces but for "canvases look as in Chromium" (below); painting was not run again after joining | BigInt: 23,000 expressions, none differ. Orders of 88 languages: none. Animations: 97% of values, 94% of transitions, 87% of sheets the same |
| dates | 432 of 434 | 140,000 lines at random, 182 differ, about half of them through that Chromium's older data |
| store | 454 pass, 3 fail | 3,900 programs at random, 16 differ on purpose; 295 rounds of `kill -9` lost nothing that was said to be complete |
| workers | 450 pass, 2 fail (one small commit later) | 594 lines, none differ |
| requests | 436 pass, 3 fail, **several commits before the last one** | a page of 50 pictures and 20 scripts: 0.75 s instead of 3.83, Chromium 0.69 |
| faults | **no whole run is known.** It was cut off by the usage limit. It builds, `omg --check` is clean, the 32 engine tests pass | its commits have tests of their own; no summary was written |

Failures that are known:

- "canvases look as in Chromium" fails on the trunk and so on dates, store, workers and requests. In `paint.omg` the order number 28 is used twice, for `<canvas>` and for
  what moves. With 29 for the second (its two `order: [28, ...]` and both checks `t == 28`) it passed in a trial.
  The line faults has a commit for it (`1665ae97`); not checked whether it is enough.
- "the mouse and the keys go to the page in the frame" (dates, requests): fails now and then, cause unknown.
- TLS tests that "could not connect" (store, workers) or found no polite refusal (requests): most likely two suites on one port.

## Not tried by anybody

Windows, macOS, OMG OS with any of this; sites with a login; a second reader for any line. IndexedDB from a worker does not exist
yet. Real sites were opened with single lines, never with all together.

## Next step

1. Put the lines on the newest state of the browser, one after the other, in this order: trunk, dates, store, workers, requests, faults.
   When this was written the newest state was `claude/joined-step-2-17985920981467` (scripts in frames of their own site, limits for memory,
   writing on pages, repairs of the engine), which `main` did not have. Run the browser suites after each line, not at the end.
2. Expect work in `browser.omg`, `guard.omg`, `dom.omg`, `net.omg`, `page.omg`, `paint.omg`, `js/core.omg`. In particular:
   - `Date` was changed twice: here it moved out of `lib_coll.omg` into `lib_date.omg`, in the joined branch repairs went into a new `dates.omg`.
     Numbers, `toFixed()`, proxies and property rules were repaired twice too (trunk, faults, joined branch).
   - `serve()` in `browser.omg` was rewritten here (requests) and changed there (limits for memory: `serve(which)`, `next_wish()`).
   - IndexedDB and workers: its messages must also go into `OF_WORKERS` and `ASKED_BY_WORKERS` in `guard.omg`.
   - Requests and workers: a request under way has to count in `dom.wait_ms()`, or a forgotten worker is ended while it waits. A page that waits must still
     answer other pages of its site (`pane.ask_open()` in the joined branch).
   - What a page or script keeps on an element has to be named in `moved.omg` of the joined branch, or it is lost when the element moves to a frame; animations are.
3. Decision records need numbers: store has `docs/adr/00xx-databases-of-pages.md` ("xx" stands in five files), workers and requests both took 63, which the joined branch uses for something else.
4. Do not bring `Intl` to `main` without the line dates: a page that finds `Intl` asks for `DateTimeFormat` next.
5. Then open the 62 sites again (`tests/workbench/sites/` on this branch: `one.sh` for our browser, `chr.js` for Chromium; the paths in them are those of one machine).

For the changelog: scripts have `BigInt`, all of `Intl` with time zones, workers and IndexedDB; transitions and animations run; a page asks for many things at once, also over HTTP/2.
In `BACKLOG.md` T29, T30 and T31 are written but not joined. Left after them: `Temporal`, WebAssembly (svelte.dev's tutorial stops without it), WebSocket, `SharedWorker`, service workers, Cache Storage,
animations that go by scrolling, a default language for scripts other than en-US.

## Which sites needed what

Of 62 sites opened on 2026-12-29, before this work, all but one ended with a picture. At least 16 stopped with "Intl is not defined" (among them nodejs.org, bing.com, duckduckgo.com, reddit.com). With the line dates
none of the 11 that were tried again says so, and nodejs.org, bing.com, typescriptlang.org, duckduckgo.com and cnn.com have a clean console; cnn.com took 83 seconds.

## Traps

- `tests/browser.sh` counts its TLS port up from `BR_TLS_PORT`, and `saving.sh` always uses 19990. Two suites at once disturb each other: run each under `unshare -n` with `lo` switched on.
- `liar.omg` holds the whole browser: build it anew after a change, or the lies test an old one.
- The collector does not see what closures of OMG hold. What waits to be told to a script belongs into a `gc_roots()`. "0 is not indexable" means that somebody still names a freed object.
- A `BigInt` is the only value of the engine that is a dict of OMG (`type_of(v) == 6`).
- Ask Chromium, not node, what is right: their language data and error texts differ.
