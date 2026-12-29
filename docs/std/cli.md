<!-- Made from std/cli.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/cli

What a program is told on the command line.

```omg
import "std/cli" as cli
```

A program says what it takes, and `read()` does the rest: it turns the words of the
command line into values, shows the help for `--help`, and ends with a message when
something is wrong.

```omg
alloc program := cli.Program("greet", "Say hello to people")
program.argument("name", "who it is for", {many: true})
program.option("times", "how often", {short: "t", default: 1})
program.flag("loud", "in capital letters", {short: "l"})
alloc given := program.read()
for name in given.name {
    for _ in 0..given.times { emit given.loud ? f"HELLO, {name}!" : f"Hello, {name}." }
}
```

It understands `--times 3`, `--times=3`, `-t 3`, `-t3`, `-lt 3` and `--no-loud`, options
before and behind the arguments, and `--` before arguments that begin with `-`. A
program with several commands, as `git` has them, declares each with `command`.

| | |
| --- | --- |
| [`warn`](#warn) | A line for the person who started the program: a warning, a mistake, how far it is. |
| [`Program`](#program) | A program, or one of its commands: `cli.Program("tasks", "Keep a list of things to do", "1.0")`. |
| [`Program.flag`](#programflag) | Something that is switched on by its name: `--loud`. |
| [`Program.option`](#programoption) | Something with a value: `--port 8080`. |
| [`Program.argument`](#programargument) | Something without a name in front, told by its place: `greet Ada`. |
| [`Program.command`](#programcommand) | A command, as `add` in `tasks add milk`. |
| [`Program.read`](#programread) | The values for the words with which this program was started. |
| [`Program.parse`](#programparse) | The same for any list of words, without ending the program: a mistake is a ValueError with the text of the message, and for `--help` and `--version` it gives none. |
| [`Program.help`](#programhelp) | The text that `--help` shows. |
| [`make_parser`](#make_parser) | The way from before `Program`; it keeps working. |

## warn

```omg
cli.warn(text: String)
```

A line for the person who started the program: a warning, a mistake, how far it is. It goes
to the error output, so it is seen when what the program gives goes into a file or to
another program, and is not in there. A text alone; the name of the program in front is
usual.

```omg
cli.warn(f"backup: cannot read {name}, left out")
```

Nothing happens when nobody can see it, because the error output is closed.

## Program

```omg
cli.Program(name: String, about: String := "", version: String? := none)
```

A program, or one of its commands: `cli.Program("tasks", "Keep a list of things to
do", "1.0")`. With a `version`, `--version` shows it.

## Program.flag

```omg
flag(name: String, help: String := "", options: Dict := {})
```

Something that is switched on by its name: `--loud`. Its value is true or false.
`--no-loud` switches it off. In `options` there may be `short`, one letter, and
`default`.

```omg
alloc program := cli.Program("greet")
program.flag("loud", "in capital letters", {short: "l"})
program.parse(["-l"]).loud             # true
program.parse([]).loud                 # false
```

## Program.option

```omg
option(name: String, help: String := "", options: Dict := {})
```

Something with a value: `--port 8080`. In `options` there may be

- `short`: one letter, for `-p 8080`
- `default`: the value when it is not given. Without it that is none.
- `kind`: "text", "int" or "float". Left out it is that of the default value and of the
  choices, or text. "file" is the path of a file that is there, or `-` for what comes in, which `read`
  gives as "/dev/stdin"; "folder" is that of a folder that is there
- `choices`: a list of the values that are allowed
- `many`: true if it may be given several times. The value is a list then.
- `required`: true if it has to be given

A name such as `dry-run` becomes `dry_run` in what `read` gives.

```omg
alloc program := cli.Program("serve")
program.option("port", "where to listen", {short: "p", default: 8080})
program.option("log", "how much to say", {choices: ["little", "all"]})
program.parse(["-p", "80"])            # {port: 80, log: none}
program.parse(["--port=many"])         # ValueError
program.parse(["--log", "some"])       # ValueError
```

## Program.argument

```omg
argument(name: String, help: String := "", options: Dict := {})
```

Something without a name in front, told by its place: `greet Ada`. It has to be
there unless it has a `default`. In `options` there may be `default`, `kind` and
`choices` as in `option`, and `many`: the last one can take all that is left, as a
list.

```omg
alloc program := cli.Program("copy")
program.argument("from", "what to copy", {many: true})
program.argument("to", "where to")
program.parse(["a", "b", "c"])         # {from: ["a", "b"], to: "c"}
program.parse(["a"])                   # ValueError
```

## Program.command

```omg
command(name: String, help: String := "", options: Dict := {}): Program
```

A command, as `add` in `tasks add milk`. It is a `Program` with arguments and
options of its own; those of the whole program are understood behind it as well.
What `read` gives has the name of the command in `command`. With `{default: true}`
it is the one that is meant when none is named. A command can have commands as well:
`command` is "remote add" then.

```omg
alloc program := cli.Program("tasks")
alloc add := program.command("add", "put something on the list")
add.argument("text", "what to do")
program.command("list", "show the list", {default: true})
program.parse(["add", "buy milk"])     # {command: "add", text: "buy milk"}
program.parse([])                      # {command: "list"}
program.parse(["ad"])                  # ValueError
```

Nothing in a command may have the name of an option of the whole program, and nothing
in a program with commands the name `command`.

## Program.read

```omg
read(words: [String] := args[1:]): Dict
```

The values for the words with which this program was started. `--help` and
`--version` are answered here and end the program; so does a mistake, with a message
and the exit code 2.

## Program.parse

```omg
parse(words: [String]): Dict?
```

The same for any list of words, without ending the program: a mistake is a
ValueError with the text of the message, and for `--help` and `--version` it gives
none. For tests, and for programs that read commands themselves.

```omg
cli.Program("greet").parse(["--loud"])         # ValueError
cli.Program("greet").parse(["--help"])         # none
```

## Program.help

```omg
help(): String
```

The text that `--help` shows.

## make_parser

```omg
cli.make_parser(name: String?, description: String?): Dict
```

The way from before `Program`; it keeps working. Gives a dict of procs:

- `flag(long, short, help)` declares a flag
- `option(long, short, kind, default, help)` declares an option of the kind "str",
  "int" or "float"
- `parse(words)` gives `{ok, values, args, help, error}`: `values` by their long names,
  `args` the words that are left, `help` true when `--help` was among them, and `ok`
  false with an `error` when something is wrong. It never ends the program.
- `help_text()` is the text for `--help`

An example:

```omg
alloc parser := cli.make_parser("greet", "Say hello")
parser.option("times", "t", "int", 1, "how often")
parser.parse(["-t", "3", "Ada"]).values      # {times: 3}
parser.parse(["-t", "3", "Ada"]).args        # ["Ada"]
parser.parse(["-x"]).ok                      # false
```
