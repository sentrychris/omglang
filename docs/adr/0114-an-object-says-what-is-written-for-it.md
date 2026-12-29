# 114. An object says itself what is written for it

2026-12-29. Accepted.

## Context

`json.stringify({price: d})` with a Decimal was a TypeError that spoke of procs, because an object of a class is a dict with procs. The same held for YAML and TOML, and a
database or a CSV file has the same question. The first program that counted money with `std/decimal` ran into it at once. Programs then turn their objects into dicts by hand in front of every
call, and forget one that is three lists deep.

The other direction has a gap too: `json.parse` makes a Float of `19.90`, and an amount with more than 15 digits is no longer the same.

## Decision

**A class may have a proc `to_data()`.** It gives what is written in place of the object: a text, a number, a list, a dict, `none`. In what it gives there may be objects again.

```omg
import "std/json" as json

class Point {
    proc init(x, y) {
        self.x := x
        self.y := y
    }
    proc to_data() { return [self.x, self.y] }
}
json.stringify({at: Point(1.5, 2.0)})       # {"at":[1.5,2.0]}
```

- `std/json`, `std/yaml` and `std/toml` ask for it, and each module that writes values for programs does (databases, the fields of a log line in JSON). There an object was a TypeError before, so no program changes.
- What people read keeps `__str__`: templates, tables in a terminal, `emit`. An object was always shown there, and a class that happens to have a proc `to_data` must not look different after an update.
- It is called without values. A `to_data` that needs one is a TypeError that names it, `Point.to_data`.
- An object whose class has none is a TypeError that names the class: `json.stringify: Point has no proc to_data(), which says what is written for an object`.
- It counts only for objects of a class, and only when it is a proc. A plain dict with a key `to_data` is a dict like others.
- What it gives counts as one level more, so an object that gives itself ends at the limit of 128 levels with a ValueError.
- Where only a single value fits, as in a parameter of a database, a text, a number, a Bool, `none` or bytes is taken as it is. For a list or a dict each module says what it does.

**A Decimal gives its text**, `"19.9"`: most programs that read JSON make Floats of its numbers, and a text arrives as it was. Who wants a number, or always two places, writes `price.to_float()` or
`price.fixed(2)`.

**`json.parse(text, {numbers: decimal.of})`**: the option `numbers` is a proc that gets the text of each number with a point or an exponent, and of each that does not fit into an Int. What it gives
stands in the result. All other numbers are Ints as before and it is never called for them, so a program can rely on that. `yaml.parse` has the same option. Without it nothing changes.

## Why not something else

- **Write all fields of an object.** Then a password or a cache of the class gets out as soon as somebody adds a field, and a Decimal would be `{"_n": 199, "_places": 1}`.
- **`to_json()`, `to_yaml()` ...**, one for each form. They would say the same thing in nearly every class. Where one form needs something else, the program builds a dict.
- **`__data__`**, as the operators are called. Those names are for what the language itself calls. This one is called by modules, and programs may call it too.
- **An option of `stringify` with a proc for each kind**, as `default` in Python. Each call has to know all classes that can be somewhere in the value. That is what goes wrong today.
- **Take `__str__`.** Every object can be shown, for people. That a text for people went into a file for programs would be seen late.
- **Make objects again from what is read.** A text from outside must not choose classes. The program does it: `Point(d[0], d[1])`.

## Consequences

- `std/json/objects.omg` has the two procs that all modules use for it.
- A class that is meant to be saved has one place that says how, and it can be tested alone.
