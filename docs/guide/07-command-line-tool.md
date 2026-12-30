# 7. A tool for the command line

Now something to keep: `tasks`, a list of things to do. This is how it will feel:

<!-- omg: not tested -->
```console
$ tasks add buy milk --due 2027-01-04
1  buy milk
$ tasks add call Bo
$ tasks
#  what      due
1  buy milk  2027-01-04
2  call Bo
$ tasks done 1
```

## What it is told

The words behind the name of a program are in the list `args`, with the program itself at
place 0. For a small thing that is enough:

<!-- file: shout.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/str" as str
emit str.upper(list_join(args[1:], " ")) + "!"
```

```console
$ omg shout.omg good morning
GOOD MORNING!
```

As soon as there are options, let [`std/cli`](../std/cli.md) read them. It knows `--due
2027-01-04`, `--due=2027-01-04` and `-d 2027-01-04`, answers `--help`, and says what is wrong
with a command that makes no sense.

## Where it is kept

The tasks are a list of dicts, `{id, text, due, done}`, and [`std/json`](../std/json.md) makes
a text of it that goes into a file. `files.data_dir("tasks")` is the folder where a program of
this name keeps its things on this computer, on Linux `~/.local/share/tasks`. `files.save`
writes the file in one go: if the power fails in the middle, the old one is still there.

## The program

<!-- file: tasks.omg -->
<!-- omg: not on a page -->
```omg
;;;omg

# tasks: keep a list of things to do.

import "std/cli" as cli
import "std/files" as files
import "std/json" as json
import "std/list" as list
import "std/path" as path
import "std/term" as term

alloc STORE := path.join(files.data_dir("tasks"), "tasks.json")

proc load() {
    return file_exists(STORE) ? json.parse(read_file(STORE)) : []
}

proc store(tasks) {
    files.save(STORE, json.pretty(tasks) + "\n")
}

proc add(text, due) {
    alloc tasks := load()
    alloc id := list.max([0] + [t.id for t in tasks]) + 1
    append(tasks, {id: id, text: text, due: due, done: false})
    store(tasks)
    emit f"{id}  {text}"
}

proc show(all) {
    alloc rows := [t for t in load() if all or not t.done]
    if length(rows) == 0 {
        emit "Nothing to do."
        return
    }
    # Those without a day come last.
    rows := list.sort_on(rows, proc(t) { return t.due ?? "9999" })
    emit term.table([["#", "what", "due"]] + [[t.id, t.text, t.done ? "done" : t.due] for t in rows])
}

proc finish(id) {
    alloc tasks := load()
    alloc task := list.find(tasks, proc(t) { return t.id == id })
    if task == none { exit_with_error(f"tasks: there is no task {id}") }
    task.done := true
    store(tasks)
}

alloc program := cli.Program("tasks", "Keep a list of things to do.")

alloc adding := program.command("add", "write down something to do")
adding.argument("text", "what it is", {many: true})
adding.option("due", "the day when it has to be done, as 2027-01-31", {short: "d"})

alloc showing := program.command("list", "show what there is to do", {default: true})
showing.flag("all", "also what is done", {short: "a"})

program.command("done", "say that something is done").argument("id", "its number", {kind: "int"})

alloc given := program.read()
match given.command {
    case "add" { add(list_join(given.text, " "), given.due) }
    case "done" { finish(given.id) }
    else { show(given.all) }
}
```

Each command is a `cli.Program` of its own, with arguments and options. `{default: true}`
makes `list` the one that is meant when none is named.

Try it. With `XDG_DATA_HOME` it has a folder of its own on Linux, so that it does not get into
the way of your real tasks:

```console
$ export XDG_DATA_HOME="$PWD/data"; omg tasks.omg add buy milk --due 2027-01-04
1  buy milk
$ export XDG_DATA_HOME="$PWD/data"; omg tasks.omg add call Bo
2  call Bo
$ export XDG_DATA_HOME="$PWD/data"; omg tasks.omg
#  what      due
1  buy milk  2027-01-04
2  call Bo
$ export XDG_DATA_HOME="$PWD/data"; omg tasks.omg done 1 && omg tasks.omg --all
#  what      due
1  buy milk  done
2  call Bo
$ export XDG_DATA_HOME="$PWD/data"; omg tasks.omg done 7
tasks: there is no task 7
```

And without one more line of yours:

```console
$ omg tasks.omg --help
Usage: tasks COMMAND

Keep a list of things to do.

Commands:
  add         write down something to do
  list        show what there is to do (when none is named)
  done        say that something is done

Options:
  -h, --help  show this help
$ omg tasks.omg ad milk
tasks: there is no command 'ad' (did you mean 'add'?)
Try 'tasks --help'.
```

## Warnings and mistakes

What a tool has to say about itself goes to the *error output*. It is on the screen like everything
else, but not in the file of `omg tasks.omg > list.txt`. `exit_with_error(text)` writes there and ends the program with
exit code 1, as for task 7 above. `cli.warn(text)` writes there and goes on:

```omg
import "std/cli" as cli

for name in ["notes.txt", "no-such-file.txt"] {
    if file_exists(name) { emit f"{name}: {file_info(name).size} bytes" }
    else { cli.warn(f"sizes: there is no {name}, left out") }
}
```

## Make a command of it

```console
$ omg --build tasks.omg tasks
built: tasks
```

Copy `tasks` to a folder that is in your `PATH`, such as `~/.local/bin`, and it is a command
like all others. It needs nothing else, not even OMG.

## Try it yourself

Add a command `remove`, which takes a task off the list whether it is done or not. It asks
first, and `--yes` keeps it from asking.

<details>
<summary>An answer</summary>

<!-- omg: part -->
```omg
proc remove(id, sure) {
    alloc tasks := load()
    alloc task := list.find(tasks, proc(t) { return t.id == id })
    if task == none { exit_with_error(f"tasks: there is no task {id}") }
    if not sure and not term.confirm(f"Remove '{task.text}'?") { return }
    list.remove(tasks, task)
    store(tasks)
}

alloc removing := program.command("remove", "take something off the list")
removing.argument("id", "its number", {kind: "int"})
removing.flag("yes", "do not ask", {short: "y"})
```

and in the `match`: `case "remove" { remove(given.id, given.yes) }`

</details>

Next: [files and data](08-files-and-data.md)
