# Programs of earlier versions

What [ADR 83](../../docs/adr/0083-what-stays.md) promises, tried: `X.Y.Z.tar.gz` holds the
conformance programs of a released version as they were, with what they had to print. `tests/run.sh kept` runs
them with the toolchain of today.

`X.Y.Z.txt` names those that do something else now, each with the reason. Whoever breaks one has two ways:
repair the change, or add the line here and the same to the changelog, under *Can break a program*. A line for a
program that still does the same is a mistake too, so the list stays true. `NAME (not on Windows): ...` is for one that still does it there.

The line that begins with `*:` is for all programs of the version: texts inside lists and dicts are shown in quotes since
[ADR 103](../../docs/adr/0103-texts-in-lists-are-in-quotes.md), and nearly every program shows one. A
program that differs is compared once more without quotes, backslashes and `none`, and needs a line of its own only when
it differs then too. The list of a version after that decision has no such line.

`names.txt` has what programs could use of the last version: the options of `omg`, the builtins with how many
values they take, the kinds of errors, and what is public in `std/` with its parameters, defaults and types. The suite
fails when one is gone, takes less than it did, or gives something else. One more parameter with a default value is
no trouble. `names-changed.txt` has a line for each that is so on purpose, such as `std zones.RULES: why`.

After each release, this keeps its programs (those that the version before did not have, or not like this) and
makes `names.txt` anew. It takes the tags of both:

```sh
tests/kept/keep.sh v0.4.0 v0.3.0
```

Before a release, all programs of the last one can be checked with the new `omg`, not only those of the conformance suite. They are not run.
What is refused, and was not before, needs its line in the changelog:

```sh
tests/kept/after-upgrade.sh v0.3.0 bin/omg 3
```

The programs stay in their archives, so that nothing else in the repository looks at old programs, and
nobody repairs one.
