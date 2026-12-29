# Mail

A mail program with a window, a command for the terminal, and everything below them: IMAP, SMTP, MIME.
All of it is OMG. How somebody uses it is in the help: [Mail](../help/pages/en/programs/mail.md),
[mail](../help/pages/en/commands/mail.md).

```sh
bin/omg --build tools/mail/mail.omg omg-mail        # the window
bin/omg --build tools/browser/browser.omg omg-browser   # beside it, for mails that are designed as pages
bin/omg --build tools/keys/keys.omg omg-keys        # beside it, to keep passwords
ln -s omg-mail mail                                 # the command

./omg-mail
./omg-mail "mailto:ada@example.org?subject=Tea"
./omg-mail letter.eml
./mail -s "The backup is done" ada@example.org < report.txt
```

Linux and OMG OS. On Windows and macOS it was never tried.

## Is it safe?

- **Nobody outside of this project has checked its encryption.** TLS comes from
  [the browser](../../docs/11-browser.md), and is as young as that. The program says so where an account is set up.
- Every connection is encrypted before a password goes over it: TLS from the start, or `STARTTLS`, which has to
  succeed. A server that offers no encryption is refused. What it says before the encryption begins is
  thrown away, and it ends the connection when more of it comes than belongs there.
- A server with a certificate that nobody knows is shown with its SHA-256. Whoever says yes says it for this
  certificate only: another one is asked about again, with a stronger warning.
- A password is in memory, or in the [keyring](../keys/README.md) when the user wants that. It is in no file of this
  program, in no log and in no argument. Setting up an account shows the names of the servers before it sends the password there.
- HTML is drawn by a page process of the browser, which has no rights ([ADR 49](../../docs/adr/0049-pages-without-rights.md)). It gets pictures that are in the
  mail, and nothing else: what it wants from elsewhere is refused and counted. No script runs, and a link is only heard after a
  click of the user. Where no browser is, a designed mail is not shown.
- Files that can be programs are not opened from here. What is opened lies in a folder that only its owner can
  look into, until the window closes.

- **Nobody outside of this project has checked signed and encrypted mails either**, nor [`tools/pgp`](../pgp/README.md). GnuPG and OpenSSL
  understand what is written here, and the other way round. Calculations take a different time for different
  secrets, which another program on this computer could measure.
- Secrets of keys are only in the memory of `omg-mail --vault`, which ends with the window. On the disk they are locked with a
  password.

## The parts

| | |
| --- | --- |
| [`mail.omg`](mail.omg) | the program: a window, a command, a postman or a helper, by its name and arguments |
| [`window.omg`](window.omg), [`desk.omg`](desk.omg) | one window program for each user; the main window |
| [`list.omg`](list.omg), [`reading.omg`](reading.omg), [`writing.omg`](writing.omg) | the list, a mail on show, a window to write in |
| [`invited.omg`](invited.omg) | the box with an invitation. What is in it, and the calendar, are the business of [`tools/calendar/invite.omg`](../calendar/invite.omg); names come from [`tools/calendar/book.omg`](../calendar/book.omg) |
| [`setup.omg`](setup.omg), [`asking.omg`](asking.omg) | setting up an account; passwords and certificates |
| [`sorting.omg`](sorting.omg), [`lib/rules.omg`](lib/rules.omg) | the dialog with the rules for new mails; which mail a rule fits, and what is done with it |
| [`stamp.omg`](stamp.omg), [`verdict.omg`](verdict.omg), [`keybox.omg`](keybox.omg) | what a mail on show says about its signature, the words for it, and the dialogs about keys |
| [`command.omg`](command.omg) | `mail` |
| [`lib/message.omg`](lib/message.omg), [`lib/write.omg`](lib/write.omg) | reads and writes mails (RFC 5322, MIME) |
| [`lib/line.omg`](lib/line.omg), [`lib/imap.omg`](lib/imap.omg), [`lib/smtp.omg`](lib/smtp.omg) | the connection, and what is said over it |
| [`lib/guess.omg`](lib/guess.omg), [`lib/attempt.omg`](lib/attempt.omg) | which servers an address has; trying them in a process beside the window |
| [`lib/store.omg`](lib/store.omg), [`lib/accounts.omg`](lib/accounts.omg) | mails and accounts on the disk |
| [`lib/post.omg`](lib/post.omg) | the postman |
| [`lib/sight.omg`](lib/sight.omg) | a mail in HTML, by a process without rights |
| [`lib/vault.omg`](lib/vault.omg) | the process that has the secrets of keys, and how a window asks it |
| [`lib/sealed.omg`](lib/sealed.omg) | opens and checks a whole mail, signs and encrypts one |
| [`lib/seals.omg`](lib/seals.omg), [`lib/known.omg`](lib/known.omg) | the user's own keys; those of others |
| [`lib/hand.omg`](lib/hand.omg), [`lib/outbox.omg`](lib/outbox.omg) | for other programs that have a mail to send |

### The postman

For each account there is one process that talks to the servers, `omg-mail --post ID`. Windows and commands
start it when it is not there, and talk to it through a socket in the folder of the account. It holds the password, and
goes three seconds after the last one who listened, when nothing is left to send.

Everybody else reads what is on the disk, and never waits for a server. What the user does with a mail is changed
there at once and written down in `todo`; the postman tells the server when he can, also days later. Two
programs can change the same files at the same time ([`tools/lib/keep.omg`](../lib/keep.omg)).

He asks servers for what is new in the way they know: `IDLE` for the inbox, `CONDSTORE` for marks,
or by looking through the last 5,000 when they know neither. Folders are found by `SPECIAL-USE`, or by their usual names.

A mail that was handed over when the connection broke is not sent again: nobody can know whether the server has it. It
says so, and the user decides.

### Rules for new mails

The postman compares each mail that is new in the inbox with the rules of the account, and the first one that fits counts.
What a rule wants is written down in `todo` like something that the user has done. He says nothing about mails that go
elsewhere or are marked as read. A mail that a rule has moved gets the mark `$Sorted`, where the server keeps such marks,
and its id is remembered in `settled`: whoever takes it back into the inbox, also with another program, finds it there the
next time, too. Other programs that sort mails on the server (Sieve) know nothing of these rules.

### Signed and encrypted mails

Why it is as it is stands in [ADR 67](../../docs/adr/0067-signed-and-encrypted-mails.md). OpenPGP is in [`tools/pgp`](../pgp/README.md), certificates (S/MIME) are in
[`tools/lib/cms.omg`](../lib/cms.omg) and [`tools/lib/envelope.omg`](../lib/envelope.omg).

`sealed.looks(m)` says whether there is anything to do. Then the window asks the vault to `open` the mail, and shows what comes back: a mail like
every other, with the header that was protected inside it, and beside it what is known: `locked`, `signs`, `why` it does not open. What stands
around the encrypted or signed part is not in it. `verdict.omg` has the words, the same ones as for signatures in documents where the same is meant.

`outbox.put_sealed()` writes them. Who gets a copy in secret gets a mail of their own (`others` in the outbox), and the copy among the
sent ones is encrypted for the user alone. A mail that is to be encrypted is on the disk only as `writing/NAME/text.sealed`, a mail to
oneself.

Keys are taken from a mail when it is opened, but not in the folders for spam and what was deleted. Everything that the
vault can be asked for is at the top of [`lib/vault.omg`](lib/vault.omg).

### Looking for words

[`lib/seek.omg`](lib/seek.omg) looks through the mails on this computer, in a process beside the window, 2,000 mails (137 MB) in 0.8 s. The
server is asked for the others at the same time. The window says when it cannot be asked.

### Where it all is

- `~/.config/omg/mail.toml`: the accounts with their other addresses and rules, without passwords
- `~/.config/omg/certificates.toml`: certificates that somebody has said yes to, as for printers
- `~/.local/share/omg/mail/ID/`: the mails, as [`lib/store.omg`](lib/store.omg) describes it. The server has all of it, except `todo`, `out`,
  `settled` and `writing`: what is not told or sent yet, what no rule moves again, and what is being written
- `~/.local/share/omg/signatures/`: keys, those of the document viewer among them. `.p12` and `.asc` are the user's own, locked with a
  password; `people` has those of others

### Which servers an address has

[`lib/guess.omg`](lib/guess.omg) knows a few large providers. For others it asks the domain of the address, and nobody else: the
file that Thunderbird uses (`autoconfig`, only over HTTPS, and without the address in the question), then
SRV records (RFC 6186), then `imap.` and `smtp.` in front of it. There is no list of all providers at a third place that
would learn who has a mailbox where.

## What is not there

- OAuth 2. Outlook.com lets nobody in without it, Google only with an app password. A program has to be registered
  with the provider for it, which a person has to do
- For signed and encrypted mails: looking for keys at servers, asking an authority whether a certificate was taken back, words in encrypted mails
  when searching, and what [`tools/pgp`](../pgp/README.md) does not know. Mails that the calendar sends are not signed
- POP3, writing in HTML
- Rules on the server (Sieve). The ones here work while the program is running
- An invitation cannot be written here: that is done in the calendar, which sends it through `lib/hand.omg`

## Tests

`tests/run.sh mail` (60 s), with a server that is made up ([`tests/mail/server.py`](../../tests/mail/server.py)). It can leave out what servers
need not know, and it can misbehave in nine ways. Python's `email` package reads what is
written here and the other way round. GnuPG and openssl do the same for signed and encrypted mails
([`vault.py`](../../tests/mail/vault.py), [`ciphers.py`](../../tests/mail/ciphers.py)), with keys that are made for it.

By hand it was also tried with Dovecot 2.3 and Postfix 3.8 on this machine. **It has never been near an account with a
real provider**, so what is said about them above comes from their help pages.
