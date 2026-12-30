# The specification of OMG

These pages say what an OMG program means: every rule once, in one place, with a name. Whoever wants to learn OMG
starts with [the guide](../guide/README.md), and whoever wants to look something up with
[the tour](../03-language-tour.md). Here is what decides when two people, two pages, or two parts of the toolchain
do not agree.

| | |
| --- | --- |
| [The grammar](grammar.md) | which texts are programs |
| [1. Source text](01-source.md) | files, comments, numbers, texts |
| [2. Values](02-values.md) | the kinds of values, when two are equal, what is true, how they are shown |
| [3. Names](03-names.md) | variables, where they are known, what a nested proc sees |
| [4. Expressions](04-expressions.md) | operators, the order in which things are worked out, lists and dicts |
| [5. Statements](05-statements.md) | giving values, decisions, loops, `match`, `defer` |
| [6. Procs](06-procs.md) | calls, parameters, results, `yield` |
| [7. Classes](07-classes.md) | objects, methods, inheritance |
| [8. Types](08-types.md) | what a type says and when it is tested |
| [9. Errors](09-errors.md) | raising and catching, `finally`, the kinds |
| [10. Modules](10-modules.md) | `import`, and what one file sees of another |
| [11. Memory and limits](11-memory.md) | when something is given back, how much there may be of it |
| [12. Built-in functions](12-builtins.md) | what holds for all of them |
| [13. What differs](13-differences.md) | between machine code, the interpreter, C, JavaScript, and the systems |
| [14. Tasks](14-tasks.md) | several things at once: when another goes on, how one is ended, where errors go |

## How it is written

A rule begins with its name in brackets, such as **[values.true]**. Other pages, error reports and tests name it by that. A
name stays when the text gets better; a rule that goes away takes its name with it.

- **Is an error** means that the program raises an error of the kind that is named. The kind is part of the rule, the
  words behind it are not.
- **Is a SyntaxError** means that the program does not begin: the compiler refuses it.
- **Is left open** means that the rules do not say it, and a program must not rely on what it sees. It can be another
  thing in the next version, and is no mistake then.
- What [chapter 13](13-differences.md) lists differs from one way to run a program to another. Everything else is the
  same in all of them: on the interpreter, in machine code, through C and as JavaScript, on every
  system.

Behind each rule stands an example. It is a whole program, and the tests run each of them in all four ways and compare
what it prints with what the page says. In an example

```text
emit 7 // 2                     # 3                              the line prints 3
emit 1 // 0                     # ZeroDivisionError              the program ends here with an error of this kind
emit x                          # UndefinedIdentError, before it runs     it does not even begin
```

A rule that no example can show says what else tests it, or why nothing does.

## What decides

The compiler and these pages are held against each other: the grammar by programs that are made from it by chance, the rules by
their examples. When they do not agree, one of them is wrong, and it is not always the page. Which one is
repaired is decided as for any change ([ADR 83](../adr/0083-what-stays.md)): what programs rely on stays.

A change to the language changes these pages with it, in the same pull request.
