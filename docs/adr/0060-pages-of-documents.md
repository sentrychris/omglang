# 60. Pages of PDF documents: written anew when they change, never when somebody has signed

2026-12-29. Accepted.

## Context

People turn scanned pages, put the appendix behind the letter, and take out the page that
the other side should not see. A PDF file can be changed by writing behind its end
([decision 51](0051-signatures-in-documents.md) does so for forms, notes and signatures).
Done that way, a page that was taken out is still in the file, and anybody can get it back.
And a signature holds for the pages that were there.

Two things that signatures lacked belong to the same work: what an author wants to have
locked once somebody has signed, and who says when that was.

## Decision

**When the pages change, the whole file is written anew** (`tools/pdf/bind.omg`), with only
what the pages that are left need. What was on a page that was taken out is not in the
file any more: neither its text nor a picture that only it used, nor its fields, notes, entries in
the table of contents or what a screen reader would have read there. As long as the pages stay
as they are, changes are written behind the end, as before.

**The pages of a signed document stay as they are.** The window says why. Pages of it can be
written into a new document, which has no signature: that is a copy, and looks like one.

**The first document gives what is not of a page**: title, password, how it wants to be
shown. A form that comes in twice is two forms: fields with the same name get
new ones, so that nobody fills in both at once, and their sums go along.

**What a signature locks is what the document says**, wherever it says it: in the
signature (FieldMDP) or in the field that it stands in (SigFieldLock). Locked fields cannot be
filled in here, the window says before signing what will be locked, and a signature
after which a locked field was changed anyway is not right any more.

**The time comes from a service that the user names.** There is none by default. It gets a
checksum of the signature and nothing else, asked by a process of its own, so that a slow or
hostile service cannot stop the window. If it does not answer, the user decides whether to
sign without it.

## Why not something else

- *A new list of pages behind the end of the file*: quick, and small. But "removed"
  would not be true, and that is what people take pages out for.
- *Changing the pages of a signed document after a question*: every program would say that
  the signature is broken, and rightly. A copy without it is honest.
- *A time service that is set from the start*: each signature would tell a company
  that somebody signs something now, and nobody has asked for it.
- *Marking locked fields as read-only in the file as well*: then two places would have to
  say the same. Whoever checks a signature reads the lock.

## Consequences

- Saving takes longer once pages have changed: with 1,096 pages in 30 MB it is two seconds
  and 310 MB of memory, both in the process that reads.
- Left out are signatures and what belongs to them, and chains of articles that lead from
  page to page, which hardly any document has.
- A time stamp is believed by the rule of decision 51: the window says who confirmed
  the time, and whether anybody here knows them.
- Keys on cards and sticks still cannot be used.
