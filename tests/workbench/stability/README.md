# Desktop stability run — a confirmed memory leak in omg-shell

Run by the "Measure OMG OS performance and stability" thread, 2026-12-25,
on PR 156's branch (claude/project-thread-mxjy9a @ a0208437, the joined
desktop), inside OMG OS in QEMU.

## Finding (high confidence)
**The desktop shell (omg-shell, tools/desktop/shell) leaks ~10 kB of RSS
per window open/close, linearly, with no plateau.** Everything else is
clean over the same cycles:
- **omg-desktop (window server): flat** RSS (12072 kB for edit, 11768 kB
  for calculator — app-specific resting size, but constant across 80 cycles).
- **Kernel MemFree: flat** after the one-time binary page-cache load on an
  app's first launch (repeated launches of the same app consume no more).
- **Processes: flat at 12, zero leftovers/zombies** — clean reaping.

The leak is **app-independent** (measured with two unrelated apps), so it is
per-window, not app-specific:

| app (×80 cycles, fixed target) | omg-shell RSS start → end | per cycle |
| --- | --- | --- |
| edit (same file each time) | 14020 → 14852 kB | ~10.4 kB |
| calculator (no file) | 14024 → 14816 kB | ~9.9 kB |

Dead-linear, monotonic, no GC sawtooth. See `edit80.csv`, `calc80.csv`
(columns: tag, srv_rss, shl_rss, memfree, proc — all in kB except proc).

Projection: a long-lived session that opens/closes thousands of windows grows
the shell by tens of MB; on a 256 MB machine, over long uptime this matters.

## Where it is (narrowed, not yet pinpointed)
The leak is in the **omg-shell process only**. I reviewed the shell's own
logic and it looks correct:
- `bar.omg update()` rebuilds `st.widgets` each refresh and calls
  `t2.detach()` for every closed window's Task.
- `desk.omg look_again()` rebuilds `st.windows` fresh from `x11.windows()`,
  so closed windows drop out; `st.used` is pruned too.
- `desk.omg ended()` prunes `st.children`, `st.stopped`, `st.waiting`.
- `x11.omg`: the event queue `x.events` is drained (filter + `list_pop`), the
  `atoms` cache is bounded (fixed atom names), and `watch()` keeps no
  client-side per-window state.

So the suspect is the **ui toolkit (tools/ui) widget lifecycle**: a `Task`
(→ `ui.Button` + widget subtree + closures) is created per window and
`detach()`'d on close, but ~10 kB per widget is retained — likely a global
registry / focus or hover chain / timer or animation list / event-callback
table that `detach()` does not fully unregister. One lead to rule out first:
`desk.omg:147` calls `x11.watch(id)` on each new window with **no unwatch when
it closes** (server RSS is flat, so not server-side, but worth confirming the
client keeps nothing per watched id).

## Reproduce / verify a fix
1. Build the full desktop image (from the repo root, on the PR-156 branch):
   ```
   ./bin/omg --build tools/os/build_os.omg tools/os/build_os   # build_os must sit in tools/os
   ./bin/omg --build tests/os-system/as.omg /tmp/as
   ./bin/omg tools/os/build_system.omg --omg ./bin/omg \
     --add /tmp/as=check/as \
     --add stability.sh=check/probe.sh \
     --add check.toml=etc/services/check.toml \
     --add tests/os-system/desktop.toml=etc/services/desktop.toml \
     /tmp/sys
   ```
   `stability.sh` + `check.toml` are in this folder. Edit `APPS=` / `CYCLES=`
   at the top of `stability.sh` to choose the sweep.
2. Boot + log in + run to clean poweroff with `boot2.sh`:
   `./boot2.sh /tmp/sys.img stability-done 540`
   (it logs in the first user ada/engine via sendkey, waits for the inside
   script's `test: stability-done`, waits for poweroff).
3. Read the result off the disk:
   `./bin/omg --build tools/os/image.omg /tmp/image && /tmp/image get /tmp/sys.img check/stability.csv out.csv`
   A fixed fix shows `shl_rss` flat across the cycles instead of climbing ~10 kB each.

## How it works
`stability.sh` runs as a root service at boot (`check.toml`), waits for the
login screen then the desktop (screen-reader outline in /tmp/said-*), then for
each app × N cycles: launches it as ada via `/check/as`, waits for its window,
kills it, reaps, and samples omg-desktop RSS, omg-shell RSS, /proc/meminfo
MemFree, and the process count into /check/stability.csv. The outside
(`boot2.sh`) only handles the first login and waits for poweroff.

Note: `/proc/<pid>/fd` lists 0 entries on OMG OS, so fd counts aren't
available this way; "the app still opens on later cycles" stands in as the
resource-exhaustion check (it always did, through 80 cycles).
