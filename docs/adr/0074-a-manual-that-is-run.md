# 74. A guide from the first line on, and a manual whose examples are run

2026-12-29. Accepted.

## Context

There were twelve numbered pages, written for somebody who knows how languages are put together, and a
README that held everything else. Nobody had written for a person who wants to *use* OMG: get it, learn it, and
make something with it.

To find out what stops such a person, four programs were written with nothing but the pages and `std/`. What
stopped them, again and again, was the same. The library was there and nobody could find it: its comments said
*what* in the words of whoever wrote the module, and never showed a call. And pages were wrong: they had
been right once. A list of built-in functions stood in five places, and each lacked other ones.

## Decision

**The guide** ([`docs/guide/`](../guide/README.md)) is read from front to back, by somebody who has written a
program before or has not. Each page ends with something to try, and an answer. The numbered pages stay what
they are, the manual to look things up in.

**The reference** ([`docs/std/`](../std/README.md)) is made from the comments in `std/` and is never written by
hand. A comment says first what a call *gives*, and then shows it: `str.trim("  Ada ")    # "Ada"`.

**Every example is run.** `tests/run.sh manual` runs those in comments on machine code, on the interpreter and as
JavaScript, and the programs in the guide, the README and the manual. What a page says a program prints is
compared with what it prints. What cannot be run says so in the page's source.
[`tools/doc`](../../tools/doc/README.md) does both, in OMG, and works for other people's modules too.

**One place for each fact.** The built-in functions are in [one page](../built-in-functions.md), and the test
compares it with the compiler's list. The README has no list that has to follow the compiler.

**[Examples](../../examples/README.md) that do something**, of about a hundred lines, with what they print kept
beside the tests. A small program for one feature shows the feature; it does not show how a program is
built.

**A release brings what the guide uses.** `std/ui` needs the toolkit and the drawing library in `tools/`, which a
release did not have: the page about windows only worked in the repository. The archive has them now, with three
fonts, and the check of a release writes, runs and builds a program with a window from the archive alone.

## Why not something else

*A generator from another language* would need that language to build the manual, and could not run OMG on each
back end. *Examples in files of their own, included in the pages*, are far from the sentence that explains them; the
website and GitHub show the page as it is now. *Types instead of comments* say which kind of value comes
back and not which value.

## Consequences

Whoever adds a proc to `std/` writes a comment with an example, and makes the pages again; the test says so when it
is forgotten. Whoever adds a built-in function writes its line. A change to the language that breaks a sentence in the
guide fails a test, and the page is repaired in the same change.

The pages about web services and about fetching data are written and wait until `std/http` and `std/fetch` are there.
An archive is larger by 2.2 MB.
