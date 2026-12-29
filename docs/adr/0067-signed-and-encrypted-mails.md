# 67. Signed and encrypted mails: the first key from an address counts, and one process has the secrets

Accepted, December 2026.

## Context

Anybody can write a mail with the name and the address of somebody else, and every server on the way can read it. There are two answers to that, which do
not understand each other: certificates (S/MIME, usual in companies and authorities) and OpenPGP (usual among people who care for
it). Both have failed for most people, because somebody has to find, check and keep keys. And programs that could do it have been
fooled: by a signature that belongs to another part of the mail, or by a mail around an old encrypted one that sends its text away
when it is opened (EFAIL, 2018).

## Decision

**Both, and the program chooses.** Who writes sees "Sign" and "Encrypt", and not two worlds. It takes the way for which there are
keys of all who get the mail. Reading does not need a choice.

**Keys come with mails.** A signed mail has the key that it was signed with; a key of OpenPGP also goes along in the header of every
mail (Autocrypt). **The first one from an address counts** ([`known.omg`](../../tools/mail/lib/known.omg)). When another one comes from there
later, the program says so, and the first one stays until the user takes the new one. Whoever wants to be sure compares its number
with its owner. An authority can vouch for a certificate, but it is only believed when the user knows it, as in documents ([ADR 51](0051-signatures-in-documents.md)).

**Only one process has the secrets** ([`vault.omg`](../../tools/mail/lib/vault.omg)): `omg-mail --vault`. The windows give it a mail and get back what is to be shown and what is known
about it. It ends with the program. Keys lie locked with a password, beside those of the document viewer, and the
[keyring](0061-passwords-that-programs-keep.md) can keep that password.

**A mail is signed and encrypted as a whole, or it does not count.** What was opened is never shown together with anything
that stood around it. A signature around something encrypted says nothing about who wrote it. What nobody can tell to be unchanged is
not shown, when it is OpenPGP; with S/MIME, where most programs still encrypt like that, it is said.

**The subject is encrypted, too** (RFC 9788), and what is written in secret is in secret on this computer as well: a mail that is to be encrypted
lies among the drafts, in the outbox and among the mails that were sent only encrypted.

**Who gets a copy in secret gets a mail of their own.** Otherwise the others could count the keys that it was encrypted for.

## Why not something else

- **Only one of the two.** Who is written to decides which one it has to be.
- **Asking servers for keys** (key servers, WKD, directories of companies). It tells them who writes to whom, and what they say has to be
  believed, too.
- **Saying nothing about keys until somebody has compared them.** Nobody does it, and then the warnings are all the same.
- **The programs `gpg` and `openssl`.** They would have to be there, and their answers are texts for people, which is how others were fooled.
- **Keys without a password.** Whoever gets at the disk could read everything that was ever sent.

## Consequences

- Somebody who writes with a false address before the real owner has ever written is believed to be them, until the owner writes. The words
  say that: "This key came here for the first time."
- Encrypted mails cannot be searched, and lists show "Encrypted mail" and not their subject. An index would have to lie encrypted beside them.
- A lost password or a lost key is a lost mail. The program says so where a key is made, and saves a copy of it.
- Nobody outside of this project has checked this encryption. GnuPG and OpenSSL read what it writes and the other way round
  ([`vault.py`](../../tests/mail/vault.py), [`ciphers.py`](../../tests/mail/ciphers.py)), which says nothing about how well it keeps its secrets from a program on
  the same computer that measures its time.
