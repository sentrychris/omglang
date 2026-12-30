# 119. A mail is a dict, and a text in it is one person

2026-12-30. Accepted.

## Context

Shops, services and scripts send mails, and some read them. Until now a program in OMG had to write the format itself: characters in headers, files, HTML beside text, lines that
may not be too long. `tools/mail` can do it, for its own window. What goes wrong there is known from other languages: a form on a page asks for a name, somebody types a line end and
`Bcc:`, and the server sends their mails to thousands.

## Decision

`std/mail` writes and reads mails and knows no network; `std/smtp` sends them.

- **A mail is a dict** with the fields that people know: `from`, `to`, `subject`, `text`, `html`, `files`. `mail.stringify(m)` writes it and `mail.parse(bytes)` gives the same fields back,
  so that a mail that was read can be changed and written again. A field with a wrong name is a ValueError.
- **A text is exactly one person,** `"Ada <ada@example.org>"`, never a list with commas. More than one is a list. Line ends in names, subjects and headers become blanks. So nothing
  that somebody typed becomes a header or a second address, and no program has to think of it.
- **What cannot arrive is an error when it is written**: an address without a computer, a type of file that is none, a header that the module writes itself.
- **Reading never fails** and costs no more than the size of the mail. There are limits for what a small mail could have many of: 30 levels, 2,000 parts, 2,000 headers, 10,000 people.
  The name of a file is never a path. `mail.tree` gives the parts for who needs more.
- **The structure is made from what is there.** Text and HTML become alternatives, a picture that the HTML names (`cid:`) goes with it, an invitation stands beside the text, everything
  else is a file. Nobody has to know what `multipart/related` is.
- The hidden people of `bcc` are left out of what is written, and `mail.recipients` has them.

## Why not something else

- **Classes for messages and parts,** as in Python and Java. They mirror the format, and a program that sends a bill has to learn it. Of a dict one can see what is in it, and it goes into
  a queue as JSON (the bytes of files aside).
- **An error for a line end in a subject.** It would be as safe, and somebody's form would answer with an error of the server.
- **Addresses with other letters before the `@`** (SMTPUTF8). Few servers take them, and the mail comes back days later. The error comes at once. Names of computers in other alphabets work.
- **Signing and encrypting.** The server that sends the mails of a domain signs them (DKIM). OpenPGP and S/MIME are left to a module of their own.

## Consequences

- Importing `std/mail` brings `std/charset` and the tables for names of computers: a program is about 1 MB larger and takes 0.2 s longer to compile.
- The date is written in UTC, unless a text with another zone is given.
- `tools/mail` still has its own reader and writer, with what its window needs besides.
