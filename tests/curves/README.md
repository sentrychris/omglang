# Tests of the curves and RSA

[`tests/curves.sh`](../curves.sh) runs these. They test
[`std/tls/p256.omg`](../../std/tls/p256.omg), `p384.omg`, `p521.omg` and
`rsa.omg`, and what is under them: `curve.omg`, `numbers.omg` and the files in
`fields/`, which [`tools/dev/mkfields.omg`](../../tools/dev/mkfields.omg)
writes.

- **`numbers_test.omg [COUNT]`** asks each proc that works on numbers, and
  compares with `tools/browser/pk.omg`, which has them in another and simpler
  way. Many of the questions have limbs at the ends of what a limb can be, and
  numbers as large as a proc says it takes.
- **`points_test.omg [COUNT]`** has secrets at the ends of what they can be, the
  few for which adding meets the same point twice, signatures that make
  `verify` do that, points and signatures that are none, and those of
  RFC 6979.
- **`openssl_test.omg FOLDER [COUNT]`** makes keys, secrets and signatures with
  `openssl` and checks them here, and the other way round.
- **`answers.omg`** prints a few results, which have to be the same on every
  back end.
- **`steps.omg`** does one thing with a secret from a file. `valgrind` counts the
  instructions that takes, which must be the same for every secret. It
  can also write down every address that is read, written or run; that is
  too long for the suite, and the head of the file says how.

The vectors of Project Wycheproof for the same code are in
[`tests/browser/wycheproof`](../browser/wycheproof), and
[`tests/browser/timing.omg`](../browser/timing.omg) measures times.
