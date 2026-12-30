# 1. First steps

## Get OMG

OMG is one program, `omg`. It runs your programs, makes finished applications out of them,
and needs nothing else on your computer. One line gets it. On Linux and macOS, in a terminal:

<!-- omg: not tested -->
```sh
curl -fsSL https://raw.githubusercontent.com/sentrychris/omglang/main/scripts/install.sh | sh
```

On Windows, in PowerShell:

<!-- omg: not tested -->
```powershell
irm https://raw.githubusercontent.com/sentrychris/omglang/main/scripts/install.ps1 | iex
```

Then open a new terminal, so that it knows where `omg` is:

```console
$ omg --version
...
```

The same line again gets a newer version. [The quickstart](../01-quickstart.md) says where it
goes, how to take it away, and what else there is: packages for Linux, other versions, and
the repository itself, which has `omg` in it, ready to run.

## Try something

Type `omg`, and it waits for you. What you type is run at once, and you see what it gives:

```console
$ printf '2 + 3 * 4\n"Hello, " + "world"\nround(9.99 * 3)\n' | omg
OMG ...
Type a line of a program to run it, `help` for more, or `exit` to leave.
>>> 14
>>> "Hello, world"
>>> 30
>>> 
```

This is the place to find out what something does. The arrow keys bring back what you typed
before, Tab completes a name, and `exit` leaves. `help round` tells you about `round`, and outside,
`omg --doc` does:

```console
$ omg --doc round
round(x)
  (built in: Numbers)

  Rounds to the nearest whole number; a half goes to the even one.

  This is banker's rounding: `round(2.5)` is 2 and `round(3.5)` is 4.

  x  A number.

  Gives:  An int.

      emit round(2.4)               # → 2
      emit round(2.5)               # → 2
      emit round(3.5)               # → 4

  See also: floor, ceil
```

## A program

A program is a text file whose name ends in `.omg`. Any editor will do. Save this as
`hello.omg`:

<!-- file: hello.omg -->
```omg
;;;omg
emit "Hello, world!"
```

The first line says what kind of file it is. `emit` shows a value and ends the line. Run it:

```console
$ omg hello.omg
Hello, world!
```

## A conversation

<!-- file: greet.omg -->
<!-- input: Ada -->
<!-- input: 1995 -->
```omg
;;;omg
import "std/term" as term

# Ask for two things, and answer.
alloc name := term.ask("What is your name?")
alloc born := int(term.ask("In which year were you born?"))

emit f"Hello, {name}!"
emit f"In 2050 you will be {2050 - born}."
```

Four new things are in it:

- `import "std/term" as term` makes a part of OMG's library available. `std/term` is for
  terminals, and `term.ask` asks a question there.
- `alloc name := ...` makes a variable: a name for a value. `:=` puts the value into it.
- What stands behind a `#` is for people, and OMG passes over it.
- In a text with an `f` in front, `{...}` is replaced by what is in it. `{2050 - born}`
  calculates. An answer is a text, so `int(...)` makes a number of it first.

```console
$ printf 'Ada\n1995\n' | omg greet.omg
What is your name? In which year were you born? Hello, Ada!
In 2050 you will be 55.
```

(Here the answers came from a file, so they are not to be seen between the questions. In
your terminal they are.)

## Mistakes

Everybody makes them, all day. OMG says where one is, and often what was probably meant:

<!-- file: typo.omg -->
<!-- omg: wrong -->
```omg
;;;omg
alloc name = "Ada"
emit name
```

```console
$ omg typo.omg
SyntaxError: Unexpected character '=' on line 2 in ...typo.omg
  2:12 | alloc name = "Ada"
       |            ^
  hint: ':=' gives a variable a value, '==' compares
```

`2:12` is line 2, character 12, and the `^` stands below it. A name that is misspelt is
found as well:

<!-- file: name.omg -->
<!-- omg: wrong -->
```omg
;;;omg
alloc apples := 12
emit "Counting ..."
emit aples / 4
```

```console
$ omg name.omg
UndefinedIdentError: aples (did you mean 'apples'?) on line 4 in ...name.omg
  4:6 | emit aples / 4
      |      ^^^^^
```

These are mistakes in how the program is written, so nothing of it ran, not even the line
above. Others only show when the program gets there:

<!-- file: later.omg -->
<!-- omg: wrong -->
```omg
;;;omg
alloc apples := 12
alloc children := 0
emit "Counting ..."
emit apples / children
```

```console
$ omg later.omg
Counting ...
Traceback (most recent call last):
  File "...later.omg", line 5, column 13, in <top-level>
    emit apples / children
                ^
ZeroDivisionError: ...
```

Read such a message from below: the last line says what is wrong, and the ones above it show
where. `omg --check FILE` finds some of these without running the program, such as
`length(5)`: a number has no length.

## Give it away

`omg --build` makes a program that runs by itself, on computers that have never heard of
OMG:

```console
$ omg --build hello.omg hello
built: hello
$ ./hello
Hello, world!
```

On Windows it is `hello.exe`, and you can make that one on Linux too:
`omg --build hello.omg hello.exe --target windows-x64`.

## An editor

Colours, completion, and mistakes that show while you type make a language much easier to
learn. For **VS Code** there is an extension: take `omg-language-support-….vsix` from the
[releases](https://github.com/sentrychris/omglang/releases), and then

<!-- omg: not tested -->
```sh
code --install-extension omg-language-support-0.3.0.vsix
```

with the number that yours has, or in VS Code: Extensions, `…`, Install from VSIX.
[Its page](../../vscode/README.md) shows what it can do; Ctrl+F5 runs the file that is open.

For **Neovim**, **Emacs**, **Vim**, **Helix** and others that know language servers there is
`omg-lsp`, [with the few lines that each of them needs](../../tools/lsp/README.md#editors).
In any other editor, choose the colours of Python for `.omg` files to begin with.

`omg --fmt FILE` writes a file in the one style that OMG has: indentation, spaces and empty
lines. Where a line ends is up to you, and the program does the same as before.

## Try it yourself

Write `tip.omg`. It asks for the amount of a bill and for how many people share it, and says
what each pays with ten percent on top. `float(...)` makes a number with a fraction out of
a text, and `{x:.2}` shows `x` with two digits behind the point.

<details>
<summary>An answer</summary>

<!-- input: 48.50 -->
<!-- input: 4 -->
```omg
;;;omg
import "std/term" as term

alloc bill := float(term.ask("How much is the bill?"))
alloc people := int(term.ask("How many are you?"))
emit f"{bill * 1.1 / people:.2} each"
```

</details>

Next: [values and names](02-values.md)
