# std/mail at 85d015025: what bad input found (2026-12-30, 00:35 UTC)

**Repaired since, says its author** (commits 03b3dcc88 and 360c610f7 on claude/project-thread-afch99). Run again there: the random mails, the hostile fields and the servers, with nothing left but what is meant so. The hostile sizes (mail_sizes.omg) were not run again.

Tried: 15,000 mails against Python with your two scripts (other seeds): no difference. 90 hostile shapes of 2 MB and 4 MB. About 1.3 million
random damaged mails (parse, tree, then stringify and parse again), 600,000 mails written from hostile fields. 4,000 of the
damaged ones also through C and JavaScript: the same answers. Nobody was added and no header came from outside in any of them.
The programs: tools/new-modules/newest/mail_*.omg beside this folder.

## 1. A mail that stops the program

    mail.parse("Content-Type: message/rfc822\nContent-Transfer-Encoding: base64\n\nWC1BOiB4\n")     # IndexError

`name_of` in read.omg gives `head_of` the length of the part as it travelled, and the unpacked bytes are fewer. The same with
quoted-printable. Repair that I ran everything else with: `alloc inner := bytes_of(p)`, then `head_of(inner, 0, length(inner))`.

## 2. What is written and should not be

- **Lines of more than 998 letters**: a name of a person in one word of 2,000 letters, or one that gets quotes ("a, " 700 times): `written_person`
  does not cut as `pieces` does. The name of a parameter in `kind`, a `charset` in `kind`, and `date` as a text ("29 Dec 2026 11:00 GMT" and
  2,000 letters more is taken, because `read.date` looks at the beginning only; "29 Dec 2026 11:00:00 GMT <script> anything" is written too).
- **`"a@[IPv6:::1]"` alone in `to`** is written without `<>`, and `mail.parse` reads the ":" as the name of a group: address "", name "1]".
  `addresses` could leave a ":" inside "[...]" alone.
- `mail.is_address` says true to "a@[]", "a@[x]", "a@[-]", "a@[999.1.1.1]".
- A text that is no UTF-8 is written as it is under "charset=utf-8" (subject, text, names). json, yaml and toml write U+FFFD then.
- The time for `references` grows with the square (`id in before` for each): 12,500 take 0.9 s, 25,000 5.5 s.

## 3. What was read and cannot be written (ValueError)

An answer to such a mail, `{answers: m.id, references: m.references}`, fails for the sake of a header that a stranger wrote:

- `id`: "<a b@c>", "<é@c>", "<<a@c>>", "<a@c" without an end, or longer than 900. `references` and `answers`: "<é@c>", "<<a@c>". `id` of a file: "a b".
  Either parse gives only what `id_of` takes and leaves the rest out, or stringify leaves them out where they came from parse.
- A header whose name is longer than 76.
- Dates: "1 Jan 1900 00:00:00 +0100" and "31 Dec 9999 23:59:00 -0100" lie outside of what is written.
- A box as a file: in multipart/signed (not the first part) and multipart/encrypted a part that is itself multipart/... lands in `files` with that
  kind, and stringify says that it is no kind of file.

## 4. Written and read again it is another one

- `text` and `html` without "\n" at the end get one.
- message/rfc822: LF becomes CR LF, and one with a byte over 127 comes back as application/octet-stream.
- A name in two pairs of single quotes loses one pair each time.
- "\x1b$B..." in a text that says utf-8 is read as Japanese (`charset.text` looks for escapes before it believes "utf-8", also when it is
  valid; its rule 3 says otherwise). U+FEFF at the beginning of a raw header or text goes only the second time.

## 5. What a stranger can still do

- **Time**: "=?x?q?=E9?= " again and again in a header costs 100 microseconds each, because each piece is guessed by itself: 2 MB take 6 s, 4 MB 11 s. It grows
  with the size, so a mail of 25 MB would hold a server for more than a minute (not tried). All else needs at most 0.5 s for each MB. (A guess for all pieces of one header
  together, or windows-1252 after the first hundred.)
- **Name of a file**: "invoice.pdf", 120 blanks, ".exe" stays as it is, and a window shows the PDF. Several blanks could become one. U+00A0, U+2000 to U+200A,
  U+2800, U+3000, U+3164, U+115F and U+061C (a sign that turns directions) are not seen either.
- `address` keeps hidden signs: "<info@bank.com\u202E\u200B>" gives them on, only `name` is cleaned.
- `subject` can hold a single "\r", "\0" or "\x0B" when it was not coded ("Subject: a\rBcc: x"); coded ones become blanks. Whoever puts it into another
  header or a log has a line end there. The same for `headers`.

## 6. Test collections and dates (added 00:50 UTC)

The 48 mails of Python's own tests: the same as Python for 36; in the other 12 std/mail is right or as good (boxes without parts, parts without anything in them, blanks at
the end of a line), but for one:

- **A zone that touches the clock**: "01 Jan 2001 00:01+0000" (from that collection) and "...+0200" give `none`. With a minus the zone is lost without a word, and the date is wrong
  by it: "11 Aug 2024 20:13-0500" is read as 20:13 UTC. In `date` the "-" becomes a blank there, and "0500" is no zone. 20,000 random dates beside Python's `parsedate_tz`: the rest
  that differs is a matter of taste: "12.37" as a clock is `none`, "+100" with three digits counts as 0, and "11-May-09" and "CET" are read, which Python does not do.
