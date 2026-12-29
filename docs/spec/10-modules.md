# 10. Modules

A program is a file and the files that it imports.

**[modules.import]** `import "p" as m` declares `m` as the module that the file `p` is: a frozen Dict of what the file declares at its top level with `alloc`, `proc`, `class` and `import`, in the order in which it stands there. It can be read like every Dict. A store into it is a FrozenWriteError.

<!-- file: shapes.omg -->
```omg
;;;omg
alloc sides := {square: 4}
proc area(a) { return a * a }
class Square { proc init(a) { self.a := a } }
```

```omg
;;;omg
import "shapes.omg" as shapes
emit [shapes.area(3), shapes.Square(2).a]       # [9, 2]
emit dict_keys(shapes)          # ["sides", "area", "Square"]
shapes.area := none             # FrozenWriteError
```

**[modules.names]** `m.name` for a name that the file does not declare is an UndefinedIdentError before the program runs, but not on the left of [`??`](04-expressions.md), where it counts as `none`. A name for a type is reached as `m.Name` in types only.

```omg
;;;omg
import "shapes.omg" as shapes
emit shapes.volume ?? "none"    # none
emit shapes.volume(3)           # UndefinedIdentError, before it runs
```

**[modules.values]** The module holds the values that its variables have at the end of its top level. A variable that gets another value later on is not another one in the module; a List or Dict that changes is the same one.

<!-- file: counter.omg -->
```omg
;;;omg
alloc n := 0
alloc seen := []
proc count() {
    n += 1
    append(seen, n)
    return n
}
```

```omg
;;;omg
import "counter.omg" as counter
counter.count()
emit [counter.n, counter.seen, counter.count()]         # [0, [1, 2], 2]
```

**[modules.once]** The top level of a file runs once, however many files import it and under however many names: where an import of it is first reached. An import in a proc or a loop is reached before the statement that the proc or loop is a part of, the innermost one that is in none; several in one statement run in the order of the text. All of them get the same module.

<!-- file: loud.omg -->
```omg
;;;omg
emit "loud runs"
alloc box := []
```

```omg
;;;omg
emit "begin"
import "loud.omg" as a
import "loud.omg" as b
append(a.box, 1)
emit b.box
```

```output
begin
loud runs
[1]
```

**[modules.passed]** An import in an `if`, `match` or `try` of the top level that is not reached runs nothing, and the next one that is reached runs the file. A file whose top level ended with an error has not run, and the next import runs it from its beginning.

```omg
;;;omg
if length(args) > 100 { import "loud.omg" as passed }
emit "begin"
if length(args) > 0 { import "loud.omg" as loud }
import "loud.omg" as again
emit again.box
```

```output
begin
loud runs
[]
```

<!-- file: fails.omg -->
```omg
;;;omg
emit "fails runs"
raise("ValueError", "no luck")
```

```omg
;;;omg
try { import "fails.omg" as one } except _ { emit "once" }
try { import "fails.omg" as two } except _ { emit "twice" }
```

```output
fails runs
once
fails runs
twice
```

**[modules.path]** The path is a String that is written out. It counts from the folder of the importing file, and `/` divides it on every system. It names a file with its ending, except behind `std/` and `packages/`. A file that is not there, and one that imports itself, also by way of others, are a ModuleImportError before the program runs, wherever the import stands.

```omg
;;;omg
emit "never shown"
if false { import "not/there.omg" as nothing }  # ModuleImportError, before it runs
```

**[modules.std]** `"std/name"` is a module of [the standard library](../std/README.md). It is looked for from the importing file first, then beside the running `omg`, then from the folder where it was started.

```omg
;;;omg
import "std/str" as str
emit str.upper("omg")           # OMG
```

**[modules.packages]** `"packages/name"` is the file `packages/name/name.omg`, and `"packages/name/part"` is `packages/name/part.omg`, in the project that the importing file belongs to: the nearest folder above it with an `omg.toml`. A package finds its neighbours in the same way.

Tested with tests/pkg.sh.

**[modules.main]** Each file has three names that nothing in it declares: `args`, a List of Strings with the program's file and the arguments of the command line, `module_file`, the path of this file, or in a program that was built the path of the program, and `current_dir`, the folder where the program was started. A file can declare them itself, and in the file that is run this holds for all.

```omg
;;;omg
emit length(args)               # 1
```
