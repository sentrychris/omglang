# 8. Files and data

## Reading and writing

```omg
;;;omg
import "std/files" as files
import "std/path" as path

alloc folder := files.temp_dir()        # a new, empty one
alloc notes := path.join(folder, "notes.txt")

files.save(notes, "milk\nbread\n")
files.add_to(notes, "tea\n")

emit read_file(notes)
emit files.lines(notes)                 # ["milk", "bread", "tea"]
emit file_exists(notes)                 # true
files.remove_tree(folder)
```

While you try things out, let your programs work in a folder of their own, as this one does.
`files.save` replaces a file that is there, and `files.remove_tree` removes a folder with
everything in it. Neither asks, and there is no way back.

`read_file` gives all of a file as one text, and `files.lines` a list of its lines. A file
that is not there is an error, so ask with `file_exists` when that can happen. For a file that
is too large to be read at once, `files.each_line(path, fn)` gives one line after the other to
a proc.

A path without a `/` in front is seen from the folder in which the program was started.
`path.join` puts paths together, on Windows too, and `std/path` takes them apart:

```omg
;;;omg
import "std/files" as files
import "std/path" as path

alloc photos := files.temp_dir()
make_dir(path.join(photos, "summer"))
files.save(path.join(photos, "list.txt"), "none yet")
files.save(path.join(photos, "summer/cat.jpg"), "")

for file in files.matching(photos, "*.jpg") {   # in all folders below
    emit path.basename(file)                    # cat.jpg
    emit path.stem(file)                        # cat
    emit path.ext(file)                         # .jpg
}
files.remove_tree(photos)
```

## Data

Data comes in a handful of forms, and there is a module for each that turns text into lists
and dicts, and back:

| | |
| --- | --- |
| [`std/json`](../std/json.md) | What programs and web services send each other |
| [`std/csv`](../std/csv.md) | Tables, as spreadsheets and banks export them |
| [`std/toml`](../std/toml.md) | Settings that people write by hand |
| [`std/yaml`](../std/yaml.md) | Settings of many other programs, such as Kubernetes and Docker Compose |

```omg
;;;omg
import "std/json" as json

alloc album := json.parse("{\"title\": \"Blue Train\", \"year\": 1958, \"sold\": null}")
emit album.title                                # Blue Train
emit album.sold == none                         # true
emit json.stringify({title: "Time Out", tags: ["jazz", "1959"]})    # {"title":"Time Out","tags":["jazz","1959"]}
```

## Where does the money go?

A bank gives you a file for each month. The first line has the names of the columns. In the
folder `bank` there are two of them, `2026-11.csv`:

<!-- file: bank/2026-11.csv -->
```csv
Date,Payee,Amount
2026-11-02,"Corner Shop, Main St",-23.40
2026-11-03,Rent November,-750.00
2026-11-05,City Trains,-49.00
2026-11-15,Salary,2100.00
2026-11-20,Corner Shop,-41.15
```

and `2026-12.csv`:

<!-- file: bank/2026-12.csv -->
```csv
Date,Payee,Amount
2026-12-01,Rent December,-750.00
2026-12-04,Café Zoë,-12.80
2026-12-09,City Trains,-49.00
2026-12-11,Corner Shop,-37.05
2026-12-12,Bookshop,n/a
2026-12-15,Salary,2100.00
```

What belongs together is for you to say, in `rules.toml`:

<!-- file: rules.toml -->
```toml
title = "Where the money went"

[groups]
food = ["corner shop", "café"]
home = ["rent"]
travel = ["trains", "taxi"]
income = ["salary"]
```

The program reads all of it, puts each line into a group and adds up:

<!-- file: money.omg -->
<!-- omg: not on a page -->
```omg
;;;omg

# money FOLDER: sort the lines of bank statements into groups, and add them up.

import "std/csv" as csv
import "std/dict" as dict
import "std/files" as files
import "std/list" as list
import "std/str" as str
import "std/term" as term
import "std/toml" as toml

proc group_of(payee, groups) {
    for name, words in groups {
        if list.any(words, proc(w) { return w in str.lower(payee) }) { return name }
    }
    return "other"
}

# All lines of all files in the folder: [{group, month, cents}].
proc read(folder, groups) {
    alloc out := []
    for file in files.matching(folder, "*.csv") {
        for row in csv.parse_dicts(read_file(file)) {
            alloc amount := str.to_float(row.Amount)
            if amount == none {
                emit f"{file}: no amount for {row.Payee}"
                continue
            }
            append(out, {
                group: group_of(row.Payee, groups),
                month: row.Date[:7],
                cents: round(amount * 100)
            })
        }
    }
    return out
}

proc show(lines, title) {
    alloc months := list.sort(list.unique([l.month for l in lines]))
    alloc table := [["", *[f"{m:>10}" for m in months]]]
    for group, in_group in list.group_by(lines, proc(l) { return l.group }) {
        alloc by_month := list.group_by(in_group, proc(l) { return l.month })
        append(table, [group] + [cents(by_month[m] ?? []) for m in months])
    }
    emit f"{title}\n\n{term.table(table)}"
}

proc cents(lines) { return f"{list.sum([l.cents for l in lines]) / 100:10,.2}" }

if length(args) != 2 { exit_with_error("money: which folder? As in: omg money.omg bank") }
alloc rules := toml.parse(read_file("rules.toml"))
show(read(args[1], rules.groups), rules.title)
```

```console
$ omg money.omg bank
bank/2026-12.csv: no amount for Bookshop
Where the money went

           2026-11     2026-12
food        -64.55      -49.85
home       -750.00     -750.00
travel      -49.00      -49.00
income    2,100.00    2,100.00
```

Worth a second look:

- `csv.parse_dicts` takes the names from the first line, so a value is `row.Amount` and not
  `row[2]`, and the program still works when the bank adds a column.
- The amount of the bookshop is missing. A real file always has a line like that. The program
  says so and goes on.
- It counts in cents. Sums of numbers with a fraction would be a tiny bit off.
- `[["", *names]]` would be a list with one list in it: `*` puts the items of `names` into
  that one, behind the `""`. The names here are the months, made ten letters wide.

## Lines that are no table

Logs, and what other programs print, have a form of their own. A pattern says what a line looks
like, with parentheses around what you want of it, and [`std/regex`](../std/regex.md) takes the
line apart:

```omg
;;;omg
import "std/regex" as regex

alloc log := ["09:14 GET /start 12 ms", "restarted", "09:17 POST /login 895 ms"]

alloc line := regex.compile("(\\S+) (GET|POST) (\\S+) (\\d+) ms")
for text in log {
    alloc m := regex.whole(line, text)
    if m == none { continue }                   # some other line
    alloc [at, _, page, ms] := m.groups
    if int(ms) > 500 { emit f"{page} took {ms} ms at {at}" }
}
```

```output
/login took 895 ms at 09:17
```

`\S+` is one or more signs without a blank, `\d+` a number, `GET|POST` one or the other.
Each `\` is written twice in a program. [`examples/access_log.omg`](../../examples/access_log.omg)
makes a report of the log of a web server that way.

## Dates

A moment is a number, the milliseconds since the beginning of 1970. That is good for
calculating, and [`std/time`](../std/time.md) turns it into what people read:

```omg
;;;omg
import "std/time" as time

alloc party := time.parse_as("26.12.2026 20:00", "%d.%m.%Y %H:%M", "UTC")
emit time.format(party, "%A, %-d %B, %H:%M", "UTC")                 # Saturday, 26 December, 20:00
emit time.format(time.add(party, {months: 1}, "UTC"), "%F", "UTC")  # 2027-01-26
emit time.format(party, "%H:%M", "Asia/Tokyo")                      # 05:00
emit time_ms() > party - 10 * time.WEEK                             # true
```

`time_ms()` is now. Without a zone at the end, times are those of the place where the computer
is.

## Try it yourself

Let `money` write its result into a file as well: `omg money.omg bank --out result.csv`.
`csv.stringify(rows)` makes the text out of a list of lists.

<details>
<summary>How to go about it</summary>

`std/cli` from the page before reads `--out`. In `show`, `table` is the list of lists already;
only the amounts should go into the file as plain numbers, without blanks and commas:
`f"{x / 100:.2}"`.

</details>

Next: [a program with a window](11-window.md)
