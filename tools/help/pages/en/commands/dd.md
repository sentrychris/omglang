# dd

Copies bytes in blocks of a size that you say: from a disk into a file, a
part of a file, or a file onto a stick.

    dd if=FROM of=TO [bs=SIZE] [count=N] [MORE]...

**It writes wherever you say, also over a disk that is in use.** Look twice at
`of=`.

- `if=FILE`: what is read, instead of standard input
- `of=FILE`: what is written
- `bs=SIZE`: how many bytes at a time, such as `4M`; 512 without it
- `ibs=SIZE`, `obs=SIZE`: the same for reading and for writing alone
- `count=N`: only so many blocks
- `skip=N`: passes over so many blocks of what is read
- `seek=N`: leaves out so many blocks of what is written
- `status=progress`: says how far it is; `none` says nothing at the end
- `conv=WAY`: changes something on the way, several with a comma between
  them. `notrunc` leaves what is behind the written part, `noerror` goes on
  after a mistake, `sync` fills short blocks with zeros, `sparse` leaves holes
  for zeros, `excl` wants a new file and `nocreat` one that is there; `lcase`
  and `ucase` make small and capital letters, `swab` swaps each two bytes,
  `ascii`, `ebcdic` and `ibm` change the signs, `block` and `unblock` make
  lines as long as `cbs` says, and back; `fsync` and `fdatasync` wait at the
  end until all of it is on the disk
- `iflag=WAY`: `fullblock` waits for whole blocks from a pipe, `count_bytes` and
  `skip_bytes` make `count` and `skip` bytes
- `oflag=WAY`: `append` writes at the end, `seek_bytes` makes `seek` bytes

## Examples

    dd if=/dev/urandom of=noise bs=1M count=10
    dd if=omgos.img of=/dev/sdb bs=4M status=progress conv=fsync

See also [cp](cp.md), [split](split.md), [sync](sync.md).
