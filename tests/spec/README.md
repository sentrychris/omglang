# The rules, tried

`tests/run.sh spec` holds [the specification](../../docs/spec/README.md) against the toolchain. When it fails, either the change broke a rule, or the rule is to be another one. The second is a decision that needs a line in the changelog and most often [a decision record](../../docs/adr/0083-what-stays.md).

## Examples: `examples.omg`

Every block between ` ```omg ` and ` ``` ` in the pages is a program, which is run as machine code, on the interpreter, through C and as JavaScript. What it has to print stands in it:

- Behind an `emit`, or behind the line in which it ends: `emit 1 + 2    # 3`. Several blanks may stand in front of the `#`.
- For more than one line in a block ` ```output ` right below the program, and then in no comment.
- A comment that is the kind of an error says that the program ends in this line with such an error: `# KeyError`. With `, before it runs` behind the kind, or for `SyntaxError`, it prints nothing before that.
- Other comments are only read by people.

Marks for a block stand in the line above it: `<!-- file: shapes.omg -->` keeps it under this name for the programs below it on the same page and does not run it, and `<!-- omg: not in JavaScript -->` leaves out a way (`JavaScript`, `C`, `the interpreter`), which [the page about differences](../../docs/spec/13-differences.md) has to explain.

A rule is a paragraph that begins with its name, `**[names.once]**`. It needs an example below it, or a line `Tested with` and a file in `tests/`, or `Not tested:` and why. A name in brackets anywhere in the pages has to be that of a rule.

```sh
bin/omg tests/spec/examples.omg rules docs/spec/*.md
bin/omg tests/spec/examples.omg run vm /tmp/examples docs/spec/05-statements.md
```

## Grammar: `grammar.omg`

It reads the grammar out of [the page](../../docs/spec/grammar.md) and compares it with the parser of the compiler:

```sh
bin/omg tests/spec/grammar.omg files src/*.omg            # does each program fit?
bin/omg tests/spec/grammar.omg made 100000 7              # programs made from the grammar; 7 is the seed
bin/omg tests/spec/grammar.omg changed 100000 7 std/*.omg # statements of these files with a mistake put in
```

Where the two do not agree it shows the program and what each of them says. New syntax is in the grammar first, and this says whether the parser does the same. What the compiler refuses for a reason that no grammar has, such as two parameters with one name, is in the list `BEYOND` at the top of the program and in the last table of the page.

The suite makes the same programs each time. `OMG_SPEC_SEED=2 tests/run.sh spec` makes others.

## Large programs: `limits.omg`

What [the page about memory](../../docs/spec/11-memory.md) promises of the size of a program.
