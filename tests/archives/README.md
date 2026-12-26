# Tests of archives

`tests/archives.sh` builds and runs `archives_test.omg`, which tests
`tools/lib/archives.omg` and what is under it: `tar.omg`, `zip.omg`,
`gz.omg`, and `place.omg`, which puts on the disk what comes out. It runs
natively, through C, and a part of it on the VM. So does `packed_test.omg`,
for what unpacks xz, bzip2, Zstandard and Brotli.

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
- **Brotli**, in `brotli/`: usual encoders use a part of the format, so
  [`make-brotli.py`](make-brotli.py) writes streams that use the rest too, at
  random. Those that are kept go through all of `brotli.omg` together. One
  has a word of the dictionary in each of its 121 forms. `list.txt` says what
  is in them, and `damaged.txt` what the reference program makes of them
  with one wrong bit, or cut off: mostly it refuses them, and so has OMG to.
  `lzo/` has the same for LZO, which only btrfs uses here.
- **Memory**: 64 MB there and back take less than 24 MB.

For a longer hunt, with a seed and a number of trees, and 20,000 wrong bits:

```sh
bin/omg --build tests/archives/archives_test.omg archives_test    # or packed_test
mkdir -p /tmp/archives && ./archives_test /tmp/archives --random 5 200
```

For Brotli, make a few thousand streams (this needs the package `brotli`
from PyPI) and read them:

```sh
python3 tests/archives/make-brotli.py FOLDER 5 2000    # another number, other streams
./packed_test FOLDER --brotli                          # how many are right, and which are not
```

That the commands print what GNU's and Info-ZIP's print is tested in
[`tests/unix`](../unix/), and the menus of the file manager in
[`tests/files`](../files/README.md).
