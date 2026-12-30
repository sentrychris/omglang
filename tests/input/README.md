# Comparing std/ with other libraries, with random input

Each is three files: one makes random input (`python3 *gen.py SEED COUNT > FILE.in`, one JSON or hex line for each case), an OMG program reads it and prints a line
for each case (`bin/omg PROG.omg FILE.in`), and a third compares that with another library (`python3 *cmp.py FILE.in OUTPUT`). `ways.sh PROG.omg FILE.in` runs the OMG program
as machine code, on the interpreter (`VMARGS=SMALLER.in`), through C and as JavaScript, and compares the four. The paths at the top of the .sh files are of the container
in which they were written.

| Module | Files | Against |
| --- | --- | --- |
| json | jgen, jh.omg, jcmp | Python's json |
| toml | tgen, tf.omg, tfcmp; tcmp for toml-test (its list of files is made with find, from github.com/toml-lang/toml-test) | Python's tomllib |
| regex | rgen, rf.omg, go-regexp.go, rcmp | Go. Two known differences: `x(?s)*`, and with `(?i)` Go takes U+017F for an s and U+212A for a k |
| str | sgen, su.omg, scmp | Python |
| url | ugen, uf.omg, ucmp | RFC 3986 appendix B, urllib |
| time | zgen, tz.omg, zcmp; pz.py, pz.omg for POSIX rules | zoneinfo, glibc |
| path | pagen, pa.omg, pacmp | posixpath, pathlib, fnmatch |
| new-modules/ csv | cgen, cs.omg, ccmp | Python's csv, and Reader with a few bytes at a time |
| bytes | bgen, by.omg, bcmp | Python |
| text | tgen, tx.omg, tcmp2 | textwrap, shlex, plain edit distance |
| html | hg.js, hh.omg, hcmp; hk.omg, hk.js for clean | Chromium |
| process, ini, csv, text with hostile input | pr.omg, in.omg, ch.omg, th.omg | what is printed is read by hand |
| list | li.omg SEED COUNT 0 0; needs an older std/list.omg beside it as list_old.omg | std/list before a change |
| set, heap, random | se.omg SEED COUNT SIZE | plain lists; what it prints first is `{}` |
| cli | clgen.py FILE SEED COUNT, cl.omg FILE.in, clcmp.py | Python's getopt, one word at a time |
| term | te.omg SIZE; the long line is the width of each character | Python's unicodedata, when it is of the same Unicode |
| zones | zo.omg COUNT | the files of this system in /usr/share/zoneinfo; needs the same release |
| new-modules/newest/ | see its README: xml, unicode, template, text, ini, config, log, yaml, decimal, uuid, sqlite, crypto, charset, mail, smtp | expat, shlex, sh, configparser, sqlite3, hashlib |

No suite runs these: they are for a person or an agent who has changed one of the modules. What they found and was repaired has its cases in tests/conformance/stdlib_input.omg. `findings/` has what was found in std/mail and std/smtp; its author repaired it afterwards.
