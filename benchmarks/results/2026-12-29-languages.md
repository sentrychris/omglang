# OMG beside other languages, 2026-12-29

`bin/omg benchmarks/languages.omg --runs 7`, with the toolchain of
language-2 and "no counts for values that are only looked at"
(`b245f122`), on a virtual machine with four processors that did nothing
else. [README.md](../README.md#beside-other-languages) says what the
programs are and what to know before quoting a number.

What it shows: OMG's programs start faster than those of any other
language here, and hold little memory unless they have many small things.
They take about as long as Java's and Node's, 8 times less than Python's
and Ruby's, twice as long as Go's and 2.6 times as long as C's. Furthest
behind are calls of methods and Floats in fields (9 to 12 times C and
Rust), then calls, matrices and `sha256` (2.6 to 4.3 times C). Small
lists take twice the memory of C's structures.

On Intel(R) Xeon(R) Processor @ 2.10GHz:

- OMG: omg-native-build: v0.3.0
- C: gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0
- Rust: rustc 1.100.1 (20ddd0171 2026-11-25)
- Go: go version go1.27.5 linux/amd64
- Java: openjdk 21.0.13.1 2026-11-17
- Node: v22.24.0
- Python: Python 3.13.18
- Ruby: ruby 3.3.6 (2024-11-05 revision 75015d4c1f) [x86_64-linux]

| milliseconds  |  OMG |    C | Rust |   Go | Java | Node | Python | Ruby |
| ------------- | ---: | ---: | ---: | ---: | ---: | ---: | -----: | ---: |
| calls         |  214 |   50 |   73 |  127 |  167 |  246 |   2563 | 2078 |
| ints          |  295 |  219 |  180 |  242 |  328 | 1541 |   8115 | 5968 |
| sieve         |  290 |  165 |  158 |  161 |  213 |  251 |   4760 | 4191 |
| matmul        |   73 |   28 |   84 |   34 |  104 |  108 |   1243 | 1639 |
| nbody         |  167 |   18 |   15 |   30 |   76 |   57 |   1090 | 2000 |
| dicts         |  234 |  198 |  225 |  248 |  256 |  364 |    670 |  833 |
| strings       |  213 |   82 |   73 |  151 |  342 |  258 |    541 | 3346 |
| sort          |  198 |  122 |   28 |  166 |  381 |  303 |   1490 |  906 |
| objects       |  267 |   29 |   22 |   25 |   78 |   77 |   1337 | 1263 |
| trees         |  209 |  138 |  158 |  133 |  133 |  204 |   3409 |  733 |
| json_text     |  190 |      |      |  180 |      |   79 |    124 |  244 |
| sha256        |   58 |   21 |   23 |   26 |  136 |  113 |   8819 | 3312 |
| errors        |  112 |   56 |   62 |   66 |  370 | 1270 |    368 |  653 |
| mean, OMG = 1 | 1.00 | 0.39 | 0.37 | 0.52 | 1.06 | 1.26 |   8.29 | 8.59 |

| most memory, MB |  OMG |    C | Rust |   Go |  Java |  Node | Python |  Ruby |
| --------------- | ---: | ---: | ---: | ---: | ----: | ----: | -----: | ----: |
| calls           |  0.1 |  1.7 |  2.2 |  2.3 |    44 |    41 |     13 |    78 |
| ints            |  0.2 |  1.7 |  2.2 |  2.4 |    45 |    41 |     13 |    78 |
| sieve           |   30 |   32 |   32 |   33 |    74 |    72 |     43 |   108 |
| matmul          |  9.4 |  4.2 |  4.7 |  5.1 |    48 |    49 |     25 |    81 |
| nbody           |  0.2 |  2.0 |  2.2 |  2.3 |    44 |    44 |     13 |    78 |
| dicts           |  5.6 |  5.8 |  6.3 |  8.5 |   108 |    63 |     18 |    86 |
| strings         |   50 |   39 |   35 |   33 |   218 |   125 |     63 |   126 |
| sort            |   41 |   14 |   15 |   22 |    88 |    77 |    105 |    95 |
| objects         |  0.2 |  1.7 |  2.2 |  2.3 |    44 |    43 |     13 |    78 |
| trees           |   45 |   23 |   23 |   26 |   136 |   101 |     65 |   112 |
| json_text       |   61 |      |      |   31 |       |    78 |     51 |   108 |
| sha256          |   12 |  5.7 |   10 |  6.7 |    55 |    49 |     17 |    84 |
| errors          |  0.2 |  1.7 |  2.2 |  7.7 |   181 |    79 |     13 |    79 |
| mean, OMG = 1   | 1.00 | 1.98 | 2.29 | 2.37 | 26.86 | 17.26 |   7.22 | 25.18 |

| a program that says hello |   OMG |     C |   Rust |     Go |   Java | Node | Python | Ruby |
| ------------------------- | ----: | ----: | -----: | -----: | -----: | ---: | -----: | ---: |
| start to end, ms          |   0.3 |   1.1 |    1.3 |    1.4 |     39 |   27 |     15 |   92 |
| building it, ms           |   156 |    37 |     76 |     41 |    498 |      |        |      |
| its size                  | 39 kB | 16 kB | 4.5 MB | 2.3 MB | 2.1 kB | 29 B |   22 B | 20 B |
