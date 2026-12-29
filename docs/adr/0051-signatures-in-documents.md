# 51. Signatures in documents: the key stays in the window, and a name is believed only when the user says so

2026-12-29. Accepted.

## Context

People sign PDF documents, and get signed ones. The format (ISO 32000,
12.8) is settled: a signature of the CMS family (RFC 5652) stands in a hole
of the file and holds for every byte around it. Two things are not. Who may
hold the key while a document is read that anybody may have written? And
when is the name in a signature true? Other programs ask lists of
authorities that somebody else keeps, and authorities over the network.

## Decision

**The process that reads never sees the key.** The viewer reads documents in
a process of its own. That one writes the place for the signature into the
document and gives the bytes back. The window works out the signature and
puts it into the hole (`tools/pdf/signing.omg`: `prepare`, then `finish`).

**A signature is a file with a password.** One's own are `.p12` files, the
format in which authorities hand them out and every other program takes them.
One can also be made here, with a certificate that nobody else vouches for.
They lie in `~/.local/share/omg/signatures`, for the user alone.

**Whether a signature is right is one question, whose it is another.** The
first is worked out: it holds for the document, or it does not, and what was
changed after it is found by comparing the document as it was signed with the
one that is there. The second only the user can answer. A signature is known
once they have said so, after comparing its number with the person, or when
an authority vouches for it whose certificate they have put into `known/`.
Until then the window says that nobody here knows whether the name is right.

**What was changed is judged by the signed document.** What an object is, a
page, a field, a note, is taken from the part that was signed, never from what
came after it. Whatever is not clearly a field that was filled in, a note or
another signature counts as something else, and that is said as a warning.

## Why not something else

- *The list of authorities of the browser*: those vouch for names of web sites.
  Hardly any of them vouches for people, and to say "right" because of it would
  promise more than is known.
- *The lists of Adobe and of the European Union*: they would have to be fetched,
  checked and renewed. That can be added; it changes nothing of the rest.
- *Asking whether a certificate was taken back*: it tells the authority who reads
  which document. The window says that this is not checked.
- *A key in the desktop's own store*: other programs could not use it, and there
  would be a second format to look after.

## Consequences

- A document signed here is accepted by other programs as unchanged; the name is
  shown there as unknown, unless an authority has given it out.
- The arithmetic with keys does not take the same time for every key. Somebody who
  can measure very exactly while a person signs could learn something of it.
  Signing needs a click for each document, which leaves little to measure.
- A signature that has a time stamp is read, and it is said who has confirmed the
  time. That name is believed by the same rule. None were fetched at first; [decision
  60](0060-pages-of-documents.md) says how it is done now.
- Nobody has tried it with a card or a stick that holds a key; those are not read.
