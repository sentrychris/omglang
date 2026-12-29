# Rules and stability

What the language is, what of it stays, and how anybody can see that it is ready for real work (L68).

## What is there

- [`docs/spec/`](../spec/README.md): the rules, each with a name and a program that shows it. [The grammar](../spec/grammar.md) is complete. `src/compiler.omg` is right where the two disagree, until somebody decides otherwise.
- `tests/run.sh spec` runs all of it in four ways, and holds the grammar against the parser ([how](../../tests/spec/README.md)).
- [Decision 83](../adr/0083-what-stays.md): what may change before 1.0 and what not after it. `tests/run.sh kept` runs the conformance programs of released versions ([how](../../tests/kept/README.md)).
- [`docs/production.md`](../production.md): what "production grade" means, line by line, with what is so today, and the list of what should change before 1.0.

## Rules for whoever changes the language

- The rule and its example change in the same commit as `src/`. A new rule gets a name that says what it is about; names stay, because pages and tests refer to them.
- New syntax goes into the grammar first. `grammar.omg made` and `changed` then say whether the parser does the same. Before a release run them with some 100,000 programs and another seed; that found a statement that could not begin with `xs[1:3]`, and a dict whose colon could not stand in the next line.
- A program of 0.2.0 that does something else now needs a line in `tests/kept/0.2.0.txt` and one in the changelog.

## Traps

- In a page of rules a comment behind an `emit` is what the line prints. A comment that explains something stands in a line of its own.
- Through C, calls at the end of a proc take no room only when the C compiler makes it so: with `-O0` it does not, so the suite uses `-O1`.
- Raw mode has the same grammar and other rules. No page says them exactly yet.

## What comes next

- The list in `docs/production.md` of what should change before 1.0, one after the other, each with its rule.
- 1.0 itself is a decision for the owner of the project, and so is how long older versions get repairs.
