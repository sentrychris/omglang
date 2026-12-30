# Tests of the safety review of std/crypto, std/tls and std/http

Written by the reviewer, not by the authors. `tests/run.sh` does not run them: they need Python with the package
`cryptography`, and some need valgrind, QEMU or BoringSSL's sources. They need the `std/crypto`, `std/tls` and
`std/http` of the network and cryptography branches, which 0.3.1 does not have yet (`docs/handoff/library-network.md`
there). Build with the toolchain whose library is to be tested, as programs import the `std/` beside it.

Python writes questions with the right answers, a program in OMG says how many it gets right:

| Questions | Answers | About |
| --- | --- | --- |
| `numbers.py SEED COUNT > f` | `numbers.omg f` | the builtin `_omg_numbers`, with hostile moduli and numbers |
| `nist_curves.py SEED COUNT > f` | `answers.omg f` | P-256, P-384, P-521: edges, false points, false signatures |
| `curve25519.py SEED COUNT > f` | `answers.omg f` | X25519, Ed25519, points of small order |
| `rsa.py SEED COUNT > f` | `answers.omg f` | RSA: odd sizes, damaged keys, false signatures |
| `ciphers.py SEED COUNT > f` | `ciphers.omg` | ciphers and digests |

- `odd_calls.omg SEED COUNT`, `odd_calls_ciphers.omg SEED COUNT`: the private builtins with odd arguments. Never a crash,
  and the same sum on every back end (JavaScript keeps its numbers elsewhere, there it is another one). Build the C with
  `-fsanitize=address,undefined`.
- `steps.omg` with `steps_x64.sh` (valgrind) and `steps_arm.sh` (QEMU): are all steps the same for five secrets? The
  secrets are files `k0` to `k4` beside it.
- `ciphers.omg` and `steps.omg` import `pl/crypto.omg` (with `bytes.omg` and `str.omg` beside it): a copy of
  `std/crypto.omg` in which each kind given to `_omg_digest` and `_omg_cipher` has 256 added, so that it goes without
  the processor's own instructions.
- `tls/run.sh` with `tls/shim.omg`: BoringSSL's own tests against std/tls (`go mod download
  boringssl.googlesource.com/boringssl.git@v0.0.0-20260918032234-e8c862cf1421`). `tls/pkits.py FOLDER`: NIST's certificates, from the
  package `cryptography_vectors`.
- `server/tapp.omg PORT [CERT KEY]` with `server/monkey.py PORT SECONDS [CA]`: random visitors, each of whom has to get
  his own answers.

What these gave, and what nobody has looked at: the page `https-review.md` of the handover.
