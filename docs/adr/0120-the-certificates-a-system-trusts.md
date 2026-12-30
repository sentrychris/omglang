# 120. The certificates that the system trusts

2026-12-29. Accepted; built. Part of L67; asked for by std/tls (L64, ADR 79).

## Context

`std/tls` believes a server when an authority that it knows has signed its certificate. On Linux the
list of authorities is a file, and who runs the computer adds one of their own to that file. On Windows
and macOS there is no such file: the list is in the system, and `std/tls` takes the list of Mozilla that
it was built with, on macOS a file of Apple's that nobody can add to. Two groups of people then have
a connection refused that every other program on their computer makes:

- companies whose proxy or whose own servers have an authority of their own, which the administrator has
  given to all computers;
- somebody with a program that was built years ago, when an authority did not exist yet.

The other way round it is worse: what the person or the administrator has forbidden is believed.

## Decision

A builtin `system_authorities()` gives what the system says:

    {trusted: [Bytes], refused: [Bytes]}

Each certificate is its DER, as in the system. `std/tls` believes what it believes today and `trusted`,
without `refused`. A program need not know of the builtin.

- **`trusted` holds only what counts for servers of TLS**, and only authorities that the system would begin
  a chain with. A certificate that merely lies in the system is not in it.
- **`refused` goes before `trusted`.** It can hold certificates of authorities and of servers.
- Nobody is asked anything, no window comes up and nothing is fetched from the network.
- The order means nothing. The same certificate can be in a list twice, and one can have run out: who checks a chain looks at its
  dates anyway.
- **On Linux and in JavaScript it is a `SystemError.Unsupported`**: on Linux the list is a file, where every
  distribution has its own, and `std/tls` reads it; JavaScript has no way to ask. Not two empty lists,
  which would look as if the system trusted nobody.

### Windows

`trusted` is the store ROOT of the user, which shows what the computer, its group policy and the company
have in theirs as well. Left out is

- what may not be used for servers: `CertGetEnhancedKeyUsage`, which counts the certificate and what the
  administrator has set for it, names neither server authentication nor every use;
- what Microsoft trusts only for certificates from before some day (properties 104 and 126). The lists have
  no place for such a condition, and it is on its way out. Mozilla's list then decides alone.

The store CA is not read: it holds certificates between an authority and a server, and programs put
them there without a question.

`refused` is the store Disallowed. Windows fetches many authorities of its own list only when they are first
needed, so `trusted` is never the whole list. That is why it is added to Mozilla's and does not replace it.

### macOS

What the person and the administrator have set, in this order: the first that says something about the
certificate counts. A setting counts when it is for TLS or for everything, and not for one program or
one name of a server only. `Deny` goes to `refused`; "trust as root" to `trusted`; "trust root", or no
result, to `trusted` when the certificate is signed by itself. This is how Chromium reads them. Apple's
own list is not in it, because `std/tls` has it from the file.

## Why not something else

- *`std/ffi` in `std/tls`.* Every program on Linux that makes a connection would need the C library then, and
  OMG's programs there need none. It would also be the only module of `std/` that calls Windows.
- *Asking the system whether a chain is right* (`CertGetCertificateChain`, `SecTrustEvaluate`). It is what the
  systems want, but the answer would differ on every system, may go to the network and take seconds,
  and `std/tls` could not be tested the same way everywhere.
- *Only the certificates that somebody added.* Windows does not say which these are.
- *A path to a file, made by the runtime.* It would have to be written somewhere, and be old the next day.

## Consequences

- An administrator who can add an authority can read what OMG's programs send, as with every other
  program of the system. Who does not want that gives `std/tls` its own list (`ca`), which goes before.
- The tests put a certificate into a store only on GitHub's machines. Elsewhere they look at the form.
