# 97. Patterns mean what they mean everywhere else, and take a text apart

2026-12-29. Accepted.

## Context

`std/regex` could say where a pattern fits. It had no groups: a program that wanted the address and the
status out of a line of a web server's log had to find each by itself, or to split and count. `{2,4}`, `\b`,
`*?` and ignoring case were missing too. A pattern copied from elsewhere failed, or, which is worse,
meant something else without a word: `a{2}` was an `a` with three signs behind it, and `\1` a one.

Of several matches at one place it took the longest. That is the rule of `grep`. Perl, Python, JavaScript,
Java, Rust and Go take the first way that works. With the longest, `*?` can have no meaning.

What was right is that a pattern goes through a text once. In languages that go back and try again,
`(a+)+b` takes for ever on thirty letters `a`, and whoever may type a pattern, or a text for a careless
one, can stop a server.

## Decision

**The rules are those of Go's `regexp`**, which are Perl's as far as they can be had without going back.
Looking ahead (`(?=...)`) and the same text once more (`\1`) cannot, and are a ValueError that says so. So is
everything that means nothing (`\q`), in place of being taken for the letter.

**A match is `{start, end, text, groups, named}`.** `groups` has a text for each pair of parentheses, from
0 on, or `none`; `named` has those with a name. Both are always there, and empty where the pattern has none.

**`find`, `find_all`, `is_match`, `replace`, `replace_all`, `split` stay as they were**; new are `whole`
(the whole text has to fit), `escape`, a place to begin for `find`, a limit for `split`, options for
`compile`, and a proc in place of a text for what is put in. A text is put in as it is: `$1` means
nothing in it, because it never did, and a proc says it better.

**Of several matches at one place it is the first way that works now, and not the longest.** `a|ab` finds
`a` in "ab", where it found `ab`. This is the one change that a program can notice whose pattern was
right before. No program of the repository did. It comes before version 1.0 or never.

**How it goes through a text.** All ways that are still open at a place are a state, and where a state leads to
with a kind of character is worked out once and kept in a table, which is emptied when it has 200,000
entries. One pass finds the end of the match and one backwards its beginning. Only then, and only when
there are groups, a third one over the match finds these. It takes time for the text times the pattern at worst;
a pattern can have 50,000 parts, and repetitions inside each other come to 1,000 at most.

## Consequences

- On 2.1 MB of a log, `omg` against Python 3's `re`, which is written in C, on the same machine:
  finding all numbers 0.31 s and 0.20 s, all texts in quotation marks 71 ms and 35 ms, something that is not there 20 ms
  and 2 ms. Taking 20,000 lines apart into six groups: 128 ms and 16 ms. Before this, asking 2,000 lines
  whether a pattern fits took 29 ms, and now 1 ms.
- Compared with Go on 240,000 random patterns and 960,000 texts, places of groups included, without a difference.
  After a match that is empty, the search goes on one character further, as in JavaScript; Python looks there once
  more for one that is not empty.
- A program with patterns is 175 KB larger than before.
- `\w`, `\d` and `\b` know ASCII only, as in Go and JavaScript. Classes such as `\p{L}` are not there yet.
- The browser's JavaScript engine and `tools/unix` keep engines of their own: the first has to go back by its
  rules, the second has to find the longest.
