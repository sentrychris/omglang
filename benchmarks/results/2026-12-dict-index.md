# A hash index that survives deletions, December 2026

Base: `46786e8`. Intel Xeon at 2.30 GHz (4 cores, a cloud machine),
Linux, gcc 13.3 with the flags `omg --build --target c` uses.

The first run of these benchmarks showed two things:

- Programs built through C looked every dict key up by comparing it with
  the hash of each entry in turn. Filling a dict was quadratic.
- In machine-code programs (and so in the VM), `dict_delete` rebuilt the
  whole hash index on every call: 0.7 ms per key with 50,000 keys in the
  dict, 3.9 ms with 200,000.

Best of three or more runs, milliseconds:

| What | Before | After |
| ---- | -----: | ----: |
| x64: `dicts`, 2,000,000 turns and 2,000 deletions | 1573 | 455 |
| x64: 2,000 `dict_delete` from 200,000 keys, oldest first | 7728 | under 1 |
| C: `dicts`, 400,000 turns and 2,000 deletions | 7986 | 77 |
| C: insert 200,000 new keys | 5390 | 26 |
| C: read 200,000 keys back | 5261 | 16 |

Of the other programs, `objects` went from 210 to 172 ms, and the rest
stayed within 5% either way. Dicts of eight keys or fewer are scanned as
before.
