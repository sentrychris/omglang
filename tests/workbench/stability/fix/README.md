# Shell per-window memory leak — fix, verified on OMG OS

Commit 72f47b72 "desktop: free a window's bar button when its window closes",
on top of PR 156's head c8b354ba. One file, 8 lines (tools/desktop/shell/bar.omg).
Identical to the audit thread's bar.patch (we found it independently); this
carries their patch and adds OMG-OS verification.

## Root cause
`class Task` (the bar button for a window) stores `fn` and `menu`, both closures
that capture the task itself. The ring keeps the task's refcount above zero after
`detach()`, so the shell never reclaims it when a window closes. PR 158's cycle
collector only searches after ≥2 MiB of nodes, so it doesn't reclaim these
promptly — the shell grows ~10 kB per window open/close, unbounded. Fix: a
`Task.detach()` that clears `fn` and `menu` before `super.detach()` (a detached
button is never used again), so refcounting frees it at once.

## Verified inside OMG OS (QEMU, 1 core), omg-shell VmRSS over 80 open/close cycles
See before-edit80-pr158.csv / after-edit80-fixed.csv (cols: tag, srv_rss, shl_rss,
memfree, proc — kB):
- before (PR 158 toolchain): 14088 → 14928 kB, ~10 kB/cycle, dead linear.
- after:  flat at ~14584 kB from the 10th cycle on.
Also measured before the fix: edit 14020→14852, calculator 14024→14816 (same rate,
app-independent). Server RSS, kernel MemFree and process count stay flat throughout,
zero leftover processes. tests/os-system.sh passes (its only failures here are the
container's missing host tools dosfstools/OVMF, not the desktop).

## Fold in
`git fetch /mnt/project-files/os-desktop-stability/fix/shell-leak-fix-on-156.bundle tmp/shell-leak-fix`
(requires c8b354ba) or `git am shell-leak-fix.patch`.

## Not yet checked (the audit thread flagged these may have the same ring)
menus, the launcher, messages, the calendar — other widgets whose fn/menu may
capture self. My harness (/mnt/project-files/os-desktop-stability/) can drive and
measure these next. Also still to run on this task: login/logout cycles.
