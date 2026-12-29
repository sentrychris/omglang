# Tests of TLS

[`tests/tls.sh`](../tls.sh) runs these. They test
[`std/tls.omg`](../../std/tls.omg) and the engine under it: `engine.omg`,
`client.omg`, `server.omg` and what is beside them in `std/tls/`. The
certificates have files and tests of their own, and so have the curves
([`tests/curves`](../curves)).

- **`engines_test.omg PKI [few|one]`** has two engines talk in memory, with
  every version, cipher and kind of key, and says who ends a handshake how
  when something is wrong. It runs on machine code, the interpreter and
  JavaScript.
- **`noise.omg SEED COUNT PKI [all]`** damages what two engines say: on the
  way, or before it is sealed and signed, so that the other side opens it and
  has to notice. The suite does 1,500 cases. `noise.omg 21 50000
  tests/tls/pki all` does more, and says how they ended; `641-` in place of
  the count repeats case 641. `noise.omg each 1 tests/tls/pki` changes every
  byte of a handshake in turn, and none of those may succeed.
- **`lines_test.omg PKI`** is about connections: much data, `waiting()`, time
  limits, a line that is cut, strangers who say nothing.
- **`serve.omg`** and **`ask.omg`** are a server and a client for the programs
  of others: `openssl`, and those in `others.go`, `others.js` and `others.py`.
- **`speed.omg PKI [MS]`** says how many handshakes and MB a second there are.
  It is not part of the suite.
- **`want/`** has what the tests with `openssl` print.
- **`pki/`** has certificates for `site.test` with each kind of key, for a
  second name, and for visitors, made by `pki/make.sh` for a hundred years.
  Everybody has their keys.
