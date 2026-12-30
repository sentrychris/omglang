# 87. `case` can test and take apart, and a file can declare enums

2026-12-30. Accepted. Built: tests and conditions, and patterns, the first two of the three steps at the end.

## Context

`match` compares: `case 1, 2 { }` runs when the value is equal to 1 or 2. Programs that people wrote for work ask other
things of a value: is it below zero, is it a `Circle`, is it a list that begins with `"move"`, does this dict have an `error`. There `match` does not
help, so they are chains of `elif type_of(m) == 6 and has_key(m, "kind") and m.kind == "circle"`. Whoever comes from Rust, Swift, Kotlin or
Python 3.10 looks for patterns, and whoever comes from JavaScript looks for `{name, age} := person` and `[first, *rest] := xs`.

For a value that is one of a few, programs take texts or numbers: `status == "actvie"` is no error anywhere.

## Decision

### 1. `case` takes tests, and a condition

```omg
match x {
    case 0 { ... }                      # as before: equal to it
    case < 0 { ... }                    # x < 0
    case in 1..9, in known { ... }      # one of them is enough
    case is Circle { ... }              # what may stand behind `is`
    case not in allowed if strict { ... }
    else { ... }
}
```

A comparison without its left side asks the value of the `match`: `==`, `!=`, `<`, `<=`, `>`, `>=`, `in`, `not in`, `is` and `is not`, and
means what `x < 0` means, errors too (`"a" < 0` is a TypeError). Behind all of them can stand `if` and a condition, which counts for the
whole case and is worked out last. Cases are tried from top to bottom, tests from left to right, up to the first that fits.

### 2. Patterns take dicts apart, and lists with a rest

```omg
alloc {name, age} := person                 # person.name and person.age
alloc {name as who, address as {city}} := person
alloc [first, *rest] := words
for {name, score: Int} in players { ... }
emit [name for {name} in players]
```

- **`{name}`** takes what `x.name` gives. The dict, object or module may have more than that. A name that is missing is the KeyError of `x.name`, and what
  is no dict is a TypeError.
- **`as`** gives it another name, or takes it apart further. A key that is no name is written as a text: `{"content-type" as kind}`.
- **`: T`** is the type of the variable, as it is in `[x: Int, y]` today.
- **`*rest`** takes the items that the others leave, as a new list, which may be empty. One in each `[ ]`, at any place. `*_` takes them and keeps nothing.
- These work wherever a pattern does: `alloc`, `:=` for variables that are there (`[a, *b] := xs`), `for` and comprehensions. A statement cannot begin
  with `{`, so `{a, b} := x` for variables that are there stays an error.
- As ever, the value is worked out once, before the first name gets one. The parts are gone through from left to right, so what is in front of a part that does not fit has got its value,
  as it is with `[a, [b]] := [1, 2]` today.

### 3. `case alloc` tests with a pattern

```omg
match message {
    case alloc ["move", dx: Int, dy: Int] { x += dx y += dy }
    case alloc {kind: "circle", radius} if radius > 0 { draw(radius) }
    case alloc {error as {code, text}} { emit f"{code}: {text}" }
    case alloc n: Int { wait(n) }
}
```

- `alloc` stands there because names are declared, and only then. A `case` that compares looks as it always did, and nobody has to know whether `case x` compares with `x`
  or declares it, the trap of Python and Rust.
- A pattern fits when each part does: a list with that many items, a dict that has those keys, a value of that type.
  What does not fit is no error here, the next case is tried.
- `n: Int` asks here whether the value fits the type. The variable has none then, so that two cases can give one name to an Int and to a String.
- **A number, a text, `true`, `false`, `none` or a name with a dot (`Color.RED`)** in the place of a name has to be equal to what stands there:
  `["move", x]`, `{kind: "circle"}`, `{state: Color.RED}`. `{at: zoo.Pet}` is a type if the file behind `zoo` has a class or a type of this name, which the
  compiler knows, and else a value. Only in `case`:
  an `alloc` alone tests nothing, so it is a SyntaxError there.
- A case has one pattern. Two would have to declare the same names, and what is common to both is better said with `if`.
- The names are declared as if an `alloc` stood in the block of the case, so two cases may have the same ones ([ADR 116](0116-a-name-again-in-another-block.md)). All of them get their values when the whole pattern fits, before the condition is asked.

### 4. `enum`

```omg
enum Color { RED, GREEN, BLUE }

enum Status {
    OK := 200,
    MISSING := 404

    proc is_error(): Bool { return self.value >= 400 }
}

emit Color.RED                  # Color.RED
emit Status.of(404).name        # MISSING
for c in Color.all() { ... }
proc paint(c: Color) { ... }    # Color is a type
```

- It is declared at the top level of a file, as `type` and `interface` are. `enum` is a word only in front of a name and a `{`.
- A member is an object of the class `Color` with a `name` and a `value`. The value is what stands behind `:=`, a number or a text, and without one it
  is the name. Two members with one name or one value are a SyntaxError.
- Nothing can be changed: members, the enum, and `Color()` makes none. A name that it does not have is an error before the program runs (`Color.REDD`, "did you mean 'RED'?").
- `Color.all()` is a list of the members as they were written, `Color.of(value)` the member with that value, or a ValueError. `to_data()` gives the value,
  so that json and the databases (ADR 114) write `404` and not a dict.
- It may have procs, `static` too, and those of [ADR 80](0080-operators-for-classes.md). Without them two members are equal when they are the same, and have no order.
- **`omg --check` says which members a `match` leaves out** when the value is known to be of an enum and there is no `else`. Whoever wants to leave some out writes `else { }`.
  No program can have such a `match` today, so this rule breaks none.

## How

- All of it becomes what the compiler has: comparisons, `type_of`, `length`, `has_key`, an index, a slice, and what `is` asks for a type. No new instruction, nothing new in
  a back end. `case` with numbers and texts only stays the row that machine code turns into one jump (`rows.omg`). An enum is a class whose objects are made
  where it stands, and then frozen.
- A pattern in `case` first tests everything, then gives the names their values.
- `--check` goes by `case is T` in the block as by `if x is T`, and by the types in patterns.
- Each piece was a SyntaxError before (ADR 83): `case <`, `case in`, `case is`, `case alloc`, `if` behind a case, `alloc {`, `for {`, `*` in a pattern, `enum Name {`.

## Why not something else

- **`case [x, y]` that declares.** It compares with a list today. And `case limit { }` has to go on asking for the value of `limit`.
- **`{name: n}` for another name**, as in JavaScript. `:` stands in front of a type in OMG, in `[x: Int]`, in parameters and in classes. `{size: Int}` would declare a variable `Int`.
- **`match` as an expression.** A block gives no value in OMG. `? :`, a dict, or a proc with `return` in its cases do it.
- **Members that hold something (`Some(x)` in Rust).** A class for each and a `type Shape := Circle | Square` say the same, `case is Circle` tells them apart, and
  each may have its own methods. An enum is for a value that is one of a few.
- **Default values in a pattern, `{port := 80}`, and what is left of a dict, `{a, **rest}`.** Both can come later without breaking anything; nobody has asked yet.
- **An enum of numbers that count up.** The value goes into files and over the network, and there a number means something else as soon as somebody puts a member in between.

## Consequences

- Three steps, handed over one by one: tests and conditions; patterns in `alloc`, `for` and `case`; `enum`. The first needs `is` with types (ADR 75, step 3).
- Members of `enum`, like names of parameters, are what a library promises: taking one away breaks its users, and one more can make `--check` complain about theirs.
- Compiler, `--check`, language server, `omg --fmt`, colours and the fuzzer learn the new syntax with each step.
