# Tests of archives

`tests/archives.sh` builds and runs `archives_test.omg`, which tests
`tools/lib/archives.omg` and what is under it: `tar.omg`, `zip.omg`,
`gz.omg`, and `place.omg`, which puts on the disk what comes out. It runs
natively, through C, and a part of it on the VM. So does `packed_test.omg`,
for what unpacks xz, bzip2 and Zstandard.

- **Archives of other programs**, in `given/`: GNU tar in four formats,
  Info-ZIP, and Python's `zipfile` for what is rare, such as names in the
  letters of DOS, or sizes that come after the files. [`make.sh`](make.sh)
  made them.
- **There and back**: 40 trees at random, with names, sizes, rights, times
  and links of all sorts, packed in four ways.
- **Archives that were made to do harm**, put together byte by byte: names
  that lead out of the directory, files through links, links in the place
  of folders, other names of files outside, rights to run as somebody else,
  sizes near 2^63, two entries on top of one another. A file beside the
  directory belongs to "somebody else" and must never change.
- **Damage**: a small archive of each kind is cut off at every byte, and
  1,500 times one bit is wrong. Then there is a complaint or the right
  result, nothing outside is touched, and no error comes that the libraries
  do not raise themselves.
- **Packed files of other programs**, in `packed/`: what `xz`, `bzip2` and
  `zstd` make in many ways, with every filter, check and level that changes
  how it is unpacked. [`make-packed.sh`](make-packed.sh) made them; what is
  in them is made again by the test. They are damaged like the archives.
- **Memory**: 64 MB there and back take less than 24 MB.

For a longer hunt, with a seed and a number of trees, and 20,000 wrong bits:

```sh
bin/omg --build tests/archives/archives_test.omg archives_test    # or packed_test
mkdir -p /tmp/archives && ./archives_test /tmp/archives --random 5 200
```

That the commands print what GNU's and Info-ZIP's print is tested in
[`tests/unix`](../unix/), and the menus of the file manager in
[`tests/files`](../files/README.md).
