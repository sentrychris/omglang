# Tests of packing

`tests/pack.sh` compares `std/deflate`, `std/zlib`, `std/gzip` and
`std/zstd` with other programs. `pack.omg` is what it builds: a program
that does what a file of jobs says and writes down the answers. Its first
lines say how that file looks.

- [`compare.py`](compare.py) asks Python's `zlib`, `libzstd` (when the
  library is there) and the commands `gzip` and `zstd` (when they are
  installed). Text, noise, few letters, copies from far back and bytes of
  `bin/omg` are packed here and unpacked there, and the other way round: in
  one go, in pieces of random sizes with a flush now and then, and byte by
  byte. Every size from 0 to 300 goes through every level, and 7 MB through
  some. Four of ten streams are cut short or have wrong bits, and the
  answer has to be the same: the same bytes, or an error on both sides.
  Messages of WebSockets go both ways with windows of 512 bytes and more.
- [`compare.js`](compare.js) does the first part of that with node.

`libzstd` takes some damaged files that RFC 8878 wants to be refused:
streams of Huffman codes that do not end where they should and, before
1.5.6, bits that must be zero. Those are counted, and may be one in twenty.

    TEST_PACK_JOBS=40000 tests/run.sh pack      # a longer run
