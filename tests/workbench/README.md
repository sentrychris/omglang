# The workbench

Scripts that OMG and OMG OS were built and compared with until December 2026.
They are **not for `main`**: written for one use, on one machine, by many
hands, with paths such as `/tmp/w` in them, most without a word of explanation.
They are here so that whoever goes on with a part need not think of the way to
test it once more. Take what helps, and write it anew where it has to last.
What did have to last is in `tests/` on `main`.

What they compare with is not here, because it is not ours: Ubuntu's kernel and
programs, Chromium, SameBoy, mGBA, libvpx, dav1d, libde265, the games and
films. Never check those in: many are under the GPL.

| Folder | What for |
| ------ | -------- |
| `browser/` | Pages in our browser and in Chromium (through Playwright), and what differs: layout, forms, streams, the DOM, `Content-Security-Policy`. `page.sh`, `go.sh` and `*/gen.py` (pages at random) are good places to begin. How the tests on `main` work: `docs/handoff/browser.md` |
| `revocation/` | Lists of revoked certificates and Certificate Transparency beside OpenSSL |
| `films/vp8`, `films/av1`, `films/h265` | Which small films to check in (put mistakes into the decoder and keep the films that notice: `mutate*.py`, `choose/`), films made at random, and finding the first block that differs from another decoder (`where.*`, `trace.*`) |
| `kernel/ci` | Making GitHub's slow machines here: `qemu-stops.sh` stops a machine for moments, `slow-flush.c` makes its disk slow, `as-user/` runs a suite as an ordinary user |
| `kernel/servers` | Redis, nginx and PostgreSQL on OMG OS and on Linux, and counting instructions with a plugin for QEMU |
| `kernel/bochs`, `kernel/clock-check`, `kernel/recheck` | Another emulator, for page tables with numbers (PCID); clocks; what waiting costs |
| `commands/` | Calls made at random for `awk`, `sed`, `find`, `diff` and others, beside GNU's. The lasting one is `tests/unix/compare.py` |
| `emulators/` | Random programs, screens and notes for the Game Boy cores beside SameBoy and mGBA. Has a list of its own: `README.txt` |
| `stability/` | A desktop that runs for hours, and its memory |
| `for-main/` | Three small repairs of tests that came too late for `main` ([below](#for-main)) |

The network has a workbench of its own, on the branch
`claude/net-workbench-17982891247877` in `tests/workbench/network/`.

## For `main`

Three tests can fail on a slow computer because they go on a moment too early.
What they test is in order. The repairs were ready after `main` had been handed
over. All apply to `main` at `8d1ba893e`; there do:

```sh
git fetch origin claude/project-thread-mxjy9a
git show FETCH_HEAD:tests/workbench/for-main/browser-escape-after-the-page.patch | git am
git show FETCH_HEAD:tests/workbench/for-main/power-knock-again.patch | git am
git show FETCH_HEAD:tests/workbench/for-main/browser-second-click.patch | git am
```

- The browser's "what can go wrong while files come" ends with "wait Leads: this
  did not happen": Escape came before the page.
- "OMG-OS boots (QEMU)" ends with "os-boot was ended after 1500 seconds", and
  `notebook.log` says "cannot connect to 'unix:/run/power': Connection refused":
  the test knocked before `omg-power` listened. Seen once on GitHub.
- The browser's "the mouse over a page" ends with "wait 7. p-down button ...: this
  did not happen": the page did not wait for the second click. Seen once on GitHub,
  in `main`'s own run.

## Also on this branch

The two commits before this one, `c6cac624f` and `284ca500f`: pictures of
windows as byte lists and fewer copies on the way to the screen, the first step
of G31 in the backlog. A window of 3840x2160 showed about 50 whole pictures in
a second with them instead of 10. They touch every program that draws and no
longer apply to `main`: six files conflict. Read them, then do it anew.
