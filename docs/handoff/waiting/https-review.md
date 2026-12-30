# Safety review of std/tls, std/http, std/websocket, std/fetch and std/crypto

State: 30 December 2026. None of this code is in 0.3.1. The reviewer did not write it. **This does not replace a review of the
cryptography by people outside the project.** Nobody has done that, and the manual has to go on saying so.

Branch: `claude/project-thread-bc7jgm`, on main at 83f72780. It adds only `tests/crypto-review/` (README there). No source is changed, and
`tests/run.sh` does not run these tests.

## What was reviewed

| Part | At | Result |
| --- | --- | --- |
| std/tls, http, websocket, fetch | 2e36465e8 | findings 1 to 9 |
| repairs of 1 to 3 | c8e2b506 | 1 and 3 hold on Linux, 2 under Wine only; findings 10 and 11 |
| handlers of std/http in tasks (ADR 122) | 95d199b41 | findings 12 to 15 |
| std/crypto, ciphers and digests | b20f48c1 | five findings, repaired at 0a9e2753d; four tried again, the wiping of memory only read |
| curves and RSA in the runtime's arithmetic | d8b129f4 | nothing wrong found, review not finished |

No finding let a stranger read or fake a connection. What was compared: broken requests and answers, certificates of NIST and 32,000 changed ones
beside Go, the 2,098 of BoringSSL's 5,331 tests that fit std/tls, 49,500 results of the ciphers and 28,557 of curves and RSA beside OpenSSL
or Python (all right), the steps of the ciphers for five secrets (the same), 8,320 random visitors.

## What is open

- **Findings 4 to 15 are repaired by their author, but the reviewer has not checked these repairs.** The first set of repairs is on
  `claude/project-thread-j5kgmy`; see the page about HTTP and TLS for the state of the second set (ADR 122).
- **Do not release ADR 122 before the repair of finding 12 is checked**, nor the rest before 4 to 11 are.
- The list of findings with its tests is not in the repository, as it says how to use what may still be open. The owner has it
  as `https-review-private.zip`.

## What nobody has looked at

- The mathematics of the cryptography, by people outside the project.
- Real Windows, macOS and ARM (only Wine and QEMU), the timing of real processors, IPv6, servers on the internet.
- The new curves and RSA: same steps for every secret through C and on ARM, what a server does with a damaged RSA key,
  and BoringSSL's tests on top of them. JavaScript promises no equal steps at all.
- BoringSSL's tests through the C and JavaScript back ends; the tests of tasks on anything but Linux x86-64 machine code.
- HTTP/2, DTLS, QUIC, the unpackers, sockets from systemd, a new version of a server that fails to start.

## Next step

1. Take the newest heads of the network and cryptography branches together and build them.
2. Run the tests of findings 4 to 15 from the zip, `tests/crypto-review/tls/run.sh`, and `server/monkey.py`.
3. Finish the list for curves and RSA above, then release.

## Traps

- Programs import `bin/std` of the toolchain that runs them, not `std/`: rebuild before each test.
- Valgrind's lists through C differ in the system's loader: count from the program's own first instruction, as `steps_x64.sh` does. On ARM
  use `setarch -R`, or addresses differ by chance.
- Name no open fault in a commit, a pull request or a test on GitHub before its repair is out.
