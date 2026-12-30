# 13. A project

A program that grows gets files: one that calculates, one that talks to people, and one with tests.
This page builds one from the first idea to the program that you give away. It answers what every
trip with friends ends with. One has paid for petrol, another one for dinner: who owes whom?

<!-- omg: not tested -->
```console
$ trip pay Ada 96.40 petrol Ada Bo Cy
$ trip pay Bo 45 dinner Ada Bo Cy
$ trip pay Cy 12 ferry Bo Cy
$ trip
Cy gives Ada 41.13
Bo gives Ada 8.13
```

Begin like this, with what you want to see at the end. It tells you which commands there are, what
has to be kept, and what has to be calculated.

## A folder

```text
trip/
  costs.omg         what is calculated
  costs_test.omg    its tests
  trip.omg          the command
  omg.toml          what the project is called
```

`costs.omg` prints nothing, reads no files and asks nobody. So it can be tested, and a window or a
web page could use it as well some day.

## What is calculated

<!-- file: costs.omg -->
<!-- omg: not on a page -->
```omg
;;;omg

# Shared costs: who has paid what, and who owes whom. Amounts are in cents.

import "std/list" as list
import "std/math" as math

class Trip {
    alloc people := []
    alloc costs := []

    # Somebody has paid for something. `sharers` are those who had a part of it.
    proc pay(who: String, amount: Int, what: String, sharers: [String]) {
        if amount <= 0 { raise("ValueError", "an amount is more than 0") }
        if length(sharers) == 0 { raise("ValueError", "somebody has to share it") }
        for name in [who] + sharers {
            if name not in self.people { append(self.people, name) }
        }
        append(self.costs, {who: who, amount: amount, what: what, sharers: sharers})
    }

    # What each one gets back, or owes if it is less than 0.
    proc balances(): Dict {
        alloc result := {name: 0 for name in self.people}
        for cost in self.costs {
            result[cost.who] += cost.amount
            alloc shares := split(cost.amount, length(cost.sharers))
            for i, name in cost.sharers { result[name] -= shares[i] }
        }
        return result
    }

    # The payments that make everybody even: [{from, to, amount}].
    proc payments(): [Dict] {
        alloc open := self.balances()
        alloc result := []
        if length(self.people) == 0 { return result }
        loop true {
            alloc from := list.min_on(self.people, proc(name) { return open[name] })
            alloc to := list.max_on(self.people, proc(name) { return open[name] })
            if open[from] == 0 { return result }
            alloc amount := math.min(-open[from], open[to])
            append(result, {from: from, to: to, amount: amount})
            open[from] += amount
            open[to] -= amount
        }
    }
}

# An amount in `many` parts that differ by one cent at most, and are the amount together.
proc split(amount: Int, many: Int): [Int] {
    return [amount // many + (i < amount % many ? 1 : 0) for i in 0..many]
}
```

- Amounts are in cents, and so all of them are whole numbers. With `96.4 / 3` cents would get
  lost, or come out of nothing.
- `split` gives away the cent that is left over, too: 100 for three is 34, 33 and 33.
- `payments` lets the one who owes most give to the one who gets most, until all are even. Each
  payment settles one of the two, so there are never more payments than people.
- The types, `amount: Int`, are not needed. They say what is meant, and `omg --check` tells you
  when a call does not fit.

## Its tests

Write them now, while you know what should come out. Work the amounts out by hand:

<!-- file: costs_test.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/test" as test
import "costs.omg" as costs

proc test_split() {
    test.eq(costs.split(100, 4), [25, 25, 25, 25])
    test.eq(costs.split(100, 3), [34, 33, 33])
}

proc test_nobody_owes_anything() {
    test.eq(costs.Trip().payments(), [])
}

proc test_one_pays_for_two() {
    alloc trip := costs.Trip()
    trip.pay("Ada", 1000, "petrol", ["Ada", "Bo"])
    test.eq(trip.balances(), {Ada: 500, Bo: -500})
    test.eq(trip.payments(), [{from: "Bo", to: "Ada", amount: 500}])
}

proc test_nothing_to_pay() {
    test.raises(proc() { costs.Trip().pay("Ada", 0, "air", ["Bo"]) }, "ValueError")
}
```

```console
$ omg --test .
  PASS  costs_test.omg (4 tests, ... ms)
---
4 test(s): 4 passed, 0 failed (... ms)
```

Think of what is unusual: nobody at all, a cent that cannot be shared, an amount of 0. Mistakes
live there. And when you find one later, write the test that shows it before you repair it. Then
it does not come back.

Was anything forgotten? With `--cover`, `omg` also says what no test ever ran:

```console
$ omg --test --cover .
  PASS  costs_test.omg (4 tests, ... ms)
---
4 test(s): 4 passed, 0 failed (... ms)

  ran  statements  file
  96%       31/32  costs.omg
                   never ran: 15:35
```

That is line 15, from column 35 on: the error for a cost that nobody shares. So this one belongs
into `costs_test.omg` as well:

<!-- omg: part -->
```omg
proc test_nobody_shares() {
    test.raises(proc() { costs.Trip().pay("Ada", 500, "tea", []) }, "ValueError")
}
```

The number alone does not say that the tests are good. A line that ran was not checked for that
reason.

## The command

<!-- file: trip.omg -->
<!-- omg: not on a page -->
```omg
;;;omg

# trip: who owes whom after a trip.

import "std/cli" as cli
import "std/files" as files
import "std/json" as json
import "std/str" as str
import "costs.omg" as costs

proc load(file: String) {
    alloc trip := costs.Trip()
    if file_exists(file) {
        for c in json.parse(read_file(file)) { trip.pay(c.who, c.amount, c.what, c.sharers) }
    }
    return trip
}

proc add(file, given) {
    alloc trip := load(file)
    trip.pay(given.who, round(given.amount * 100), given.what, given.sharers)
    files.save(file, json.pretty(trip.costs) + "\n")
}

proc show(file) {
    alloc payments := load(file).payments()
    if length(payments) == 0 { emit "Nobody owes anything." }
    for p in payments { emit f"{p.from} gives {p.to} {p.amount / 100:.2}" }
}

alloc program := cli.Program("trip", "Who owes whom after a trip.", "0.1.0")
program.option("file", "where the costs are kept", {default: "trip.json"})

alloc paying := program.command("pay", "somebody has paid for something")
paying.argument("who", "the name")
paying.argument("amount", "how much, as 12.50", {kind: "float"})
paying.argument("what", "what it was for")
paying.argument("sharers", "the names of those who share it", {many: true})

program.command("show", "who has to give how much to whom", {default: true})

alloc given := program.read()
try {
    match given.command {
        case "pay" { add(given.file, given) }
        else { show(given.file) }
    }
} except err: ValueError {
    exit_with_error("trip: " + str.split(err, ": ", 1)[1])
}
```

- It only reads, calls `costs`, and prints. `load` goes through `pay` again for each cost of the
  file, so a file that somebody has changed by hand is looked at as well.
- The `except` is for the mistakes of the person who types. They get one line and no traceback.
  Other errors are mistakes of the program, and keep theirs.

```console
$ omg trip.omg pay Ada 96.40 petrol Ada Bo Cy
$ omg trip.omg pay Bo 45 dinner Ada Bo Cy
$ omg trip.omg pay Cy 12 ferry Bo Cy
$ omg trip.omg
Cy gives Ada 41.13
Bo gives Ada 8.13
$ omg trip.omg pay Cy 0 air Bo
trip: an amount is more than 0
$ omg trip.omg pay Cy twelve ferry Bo
trip: AMOUNT takes a number, not 'twelve'
Try 'trip pay --help'.
```

## Before you call it done

```console
$ omg --check .
$ omg --fmt --check .
$ omg --test --cover .
...
---
... passed, 0 failed (... ms)
...
```

`--check` finds mistakes without running anything, in all files of the folder; `omg --check trip.omg` looks at
`trip.omg` and what it imports. It says nothing if it finds none, and so does `--fmt --check` if all files are tidy. If you keep the project
on GitHub, its Actions can run these three after every push.

## Give it away

`omg --build trip.omg trip` makes one file that needs nothing else, as on [page 1](01-first-steps.md).
Copy it to a friend, or into a folder of your `PATH`.

For people who have OMG, the project can be a package. A few lines in `omg.toml` say what it is and
which program it has:

<!-- file: omg.toml -->
```toml
[package]
name = "trip"
version = "0.1.0"
description = "Who owes whom after a trip"

[programs]
trip = "trip.omg"
```

Then `omg-pkg install .` builds it and puts `trip` where your other commands are, and others can
install it from a source of packages. [Packages](../13-packages.md) has the rest, also how your
project uses those of others.

## Try it yourself

- `trip list`, which shows the costs one by one: who, what, and how much.
- A test for the example at the top of this page: three people, three costs, two payments.
- What should happen to somebody who types `ada` one day and `Ada` the next?

<details>
<summary>The test</summary>

<!-- omg: part -->
```omg
proc test_a_trip() {
    alloc trip := costs.Trip()
    trip.pay("Ada", 9640, "petrol", ["Ada", "Bo", "Cy"])
    trip.pay("Bo", 4500, "dinner", ["Ada", "Bo", "Cy"])
    trip.pay("Cy", 1200, "ferry", ["Bo", "Cy"])
    test.eq(trip.payments(), [
        {from: "Cy", to: "Ada", amount: 4113},
        {from: "Bo", to: "Ada", amount: 813}
    ])
}
```

</details>

Next: [where next](14-where-next.md)
