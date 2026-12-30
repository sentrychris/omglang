# Cryptography: std/crypto, std/keys, std/jwt

State of 2026-12-30, 02:30 UTC. Work stopped here on purpose; nothing is half written.

## Branch and base

- Branch `claude/project-thread-gqqul5`, head `cd19cf53`, on GitHub. **Not on main, no pull request.**
- The last 20 commits are this work. They stand on `17b4ca39`, the end of the work on HTTP and TLS (`claude/project-thread-j5kgmy`), which is not on main either. So join that first.
- **No commit has a rebuilt `bin/`.** Run `scripts/build.sh` before you try or test anything, and commit `bin/` in a commit of its own when joining.

## What is done

| Commits | What |
| --- | --- |
| `51fa5f37` to `49af1b06` | Private builtins `_omg_digest` and `_omg_cipher` on all back ends. `std/crypto`: hashes, HMAC, PBKDF2, AES, ChaCha20-Poly1305, `encrypt`, `Cipher`, `password_hash` |
| `ed8f6cb8`, `7d8a3a9a` | Repairs after a review by another agent: keys are never shown, a text is no key |
| `a17dce7d`, `d8b129f4` | Private builtin `_omg_numbers`. X25519, Ed25519, P-256, P-384, P-521 and RSA on it, in `std/crypto/` and no longer in `std/tls/` |
| `8a03a779`, `11b53c3a`, `9781afb6` | `std/tls`, the browser and `std/websocket` use `std/crypto` |
| `3aa8357c` to `8bad9dd7` | Base64 for addresses, `std/keys` (keys from PEM, certificates and JWK, signing, agreeing), `std/jwt` (login tokens) |
| `cd19cf53` | The compiler's hint about a missing import knows `keys` and `jwt` |

Decisions: `docs/adr/0123-secrets-in-constant-steps.md` and `0131-keys-and-tokens.md`.

Measured on one core of a Linux x86-64 container: SHA-256 1,369 MB a second (88 before), as JavaScript 74 (0.7). A server's first answer over HTTPS 0.25 ms with a P-256 key (1.0) and 1.1 ms with RSA 2,048 (6.6).
RSA 2,048 signs in 0.87 ms; OpenSSL needs 0.28.

## What passed

- Up to `d8b129f4`, Linux x86-64, 15 suites (`conformance curves trust tls fetch server websocket browser ssh wifi mail keys os pkg pdf`): 3,349 of 3,350 checks. The one that fails is in `pkg`, see below.
- Wycheproof's 5,652 questions about curves and RSA: right on x86-64, ARM in QEMU, through C with sanitizers, and as JavaScript.
- valgrind saw the same instructions and the same places in memory for six secrets for X25519, Ed25519, P-256, P-384 and P-521, and for three RSA keys. That is machine code for x86-64 only.
- `std/keys`, `std/jwt` and Base64: 1,741 checks. Those of keys and tokens in machine code, on the interpreter, through C, as JavaScript, and on ARM in QEMU; those of Base64 in machine code only.
  6,000 random keys with signatures and tokens in both directions against Node.js: none wrong.
- After the move of the PEM and DER files (`ba16a385`): `trust tls curves fetch server`, 89 of 89.
- Real machines of GitHub, run 52648614738 on `d8b129f4`, suites `conformance curves trust tls library`:
  - ARM: 1,906 of 1,908. The two are `tls` against Go: the Go there answers that it knows no X25519MLKEM768. Probably too old a Go; not looked into.
  - Windows: 1,856 of 1,872. None is about cryptography: kinds of file errors (`new_file`, `system_errors`, `files_save`, `folder`, `no_name`) and `stdlib_regex` through C.
- Real Macs, Intel and ARM, run 52639211633, first part only, suite `library`: all of `crypto` passed. Two checks of `std/log` failed ("whoever reads the log has ended").

## Not tested, or open

- `std/keys` and `std/jwt` on real Windows, ARM and Macs. The curves and RSA on Macs.
- After the last commits: `manual`, `docs`, `syntax`, `types`, and the full `conformance`. Never: `standalone`, `sanitize`, `check-bin`, `os-boot`.
- `pkg` fails until the standard library branch `claude/project-thread-5ng7ki` is joined too: `tools/pkg/reach.omg` lacks its line for `add_wrap`, `sub_wrap`, `mul_wrap`, `mul_high` and `bytes_find`. Keep the lines of both.
- Through a C compiler and as JavaScript nobody can promise constant steps. The table is in `docs/11-browser.md`.
- **Nobody outside of the project has reviewed any of it.** That sentence stays on every page that offers it.

## Traps

- Copy `std/` to `bin/std/` to try a change without a build, but without `ui.omg`: `cp -r std/. bin/std/; rm bin/std/ui.omg`.
- Pages in `docs/std/` are made: `bin/omg tools/doc/omg-doc.omg --out docs/std --contents tools/doc/std.toml std/*.omg`. Make them anew when they collide.
- `CC_STD` in `src/compiler.omg` and the list in `docs/adr/README.md` are changed by many branches.
- `tests/library/keys/make.py` and `jwt/make.py` make new keys each time. Make both files together, `keys` first.
- More cases: `KEYS_CASES=6000 LIBRARY=keys tests/run.sh library`, `CRYPTO_CASES=6000 LIBRARY=crypto tests/run.sh library`.

## Next step

1. Join `claude/project-thread-j5kgmy`, then these 20 commits, run `scripts/build.sh`, make the pages, and run `tests/run.sh language`.
2. For the changelog: the table and the figures above.
3. Later: SHA-3 and ML-KEM into `std/crypto`, making RSA keys, Argon2id, AES-GCM first in TLS where the processor has AES, `crypto.subtle` of the browser on `std/crypto`.
