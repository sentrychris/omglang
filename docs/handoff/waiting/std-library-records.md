# The standard library: notes for the records

Notes for CHANGELOG, BACKLOG and STATUS from the first and the second delivery, and the table of parameter names. The commits are in branch claude/project-thread-5ng7ki.

## The standard library, first delivery (L63, ADR 77, 78, 101, 102): what belongs into the records

Branch claude/project-thread-5ng7ki, on language-11 (eb260fa0a), without bin/. One commit for each thing. 2026-12-29.

### CHANGELOG

#### Added
- `std/log`: lines with a time, a level and fields, as text or JSON; files that change when they are full.
- `std/config`: the settings of a program from what is usual, TOML, JSON or INI files, `.env`, the environment and the command line; all mistakes at once; tables whose names nobody knows before.
- `std/ini`: reads and writes INI files.
- `std/text`: what changed between two texts (`changes`, `unified`), words of a command line, natural order, the word that was meant, sizes and times for people.
- `std/io`: `Reader` and `Writer`, reading and writing files, pipes and connections of any size piece by piece.
- `std/sqlite`: databases, through the SQLite of the system. Not in JavaScript, not on OMG OS. On the VM since C libraries work there.
- `std/xml`: trees with paths (`find("channel/item")`), a reader for files of any size, a writer; namespaces with the program's own prefixes; nothing is ever loaded.
- `std/unicode`: upper and lower case, normal forms, characters, words, order (Unicode 17.0, CLDR 48).
- `std/html`: a parser that follows the standard for browsers, a cleaner for HTML from strangers.
- `std/template`: templates as in Jinja, with escaping by the place in the HTML.
- `std/crypto`: SHA-1, SHA-224, SHA-384, SHA-512, MD5, digests of input in pieces (`Digest`), `hmac` for all of them, `hkdf_extract`, `hkdf_expand`, `pbkdf2`, `crc32` in pieces.
- `std/csv`: `Reader`, `each`, `each_dict` for tables larger than the memory, `stringify_dicts`, options (`delim`, `columns`, `line_end`), errors that name the line.
- `std/process`: `text(argv)`, the options `group` and `most` (so much output and no more, then ProcessError.Limit). Options may be left out.
- `std/errors`: `again(err, doing)`. `std/dict`: `options(given, usual, who)`.
- Builtins `add_wrap`, `sub_wrap`, `mul_wrap`, `mul_high` (numbers that wrap round at 64 bits) and `bytes_find(b, what[, from])`.
- The suite `library` runs tests/library/NAME_test.omg as machine code, on the VM, built, through C and as JavaScript.

#### Changed
- JavaScript: standard input is read as it comes, not all at once before the first line; `sleep_ms` lets the processor rest; `tcp_read` and `tcp_write` take the handle of a file, as on the other back ends.
- Classes of a module that nobody uses are not in a built program: with one digest of `std/crypto` it has 95 kB in place of 309.
- `csv.parse_with_delim`, `parse_dicts_with_delim` and `stringify_with_delim` are outdated. They keep working.
- `csv.parse` leaves out the byte order mark at the front.

#### Fixed
- Built through C on Windows, `tcp_write` to a file that was opened to append wrote over its beginning, and so did a program that got the handle as its output.
- A program that is compiled behind one whose classes have fields with types came out different (omg-lsp, the REPL and tests compile several; a single `omg --build` was right).

### BACKLOG
L63 stays open. Next: `std/postgres`, zip, tar, watch; decimal, yaml, uuid, mail and image are with "Add logging, settings and exact decimals"; std/sqlite with tasks when std/tasks is there.
Found on the way, not mine, open: two examples in `manual` differ on macOS (`od` pads otherwise; docs/guide/07-command-line-tool.md:124 says "1  buy milk", it is "3  buy milk").

### STATUS
Speed on the container (x86-64, 4 processors shared with other work), Python 3.12 in brackets:
- csv.parse of 13 MB: 410 to 600 ms (518). csv.stringify: 551 ms (676).
- io: 2 million lines read in 0.72 s (0.52), written in 0.49 s (0.39).
- log: a line with four fields 3.4 microseconds as text, 6.3 as JSON (21).
- text.changes: 200,000 lines with 3,000 changes in 0.22 s (difflib 1.6 s).
- SHA-256 63 MB/s (407), SHA-512 62 to 78 (588), SHA-1 150 (836), MD5 80 (610), CRC-32 about 600 (2,988). Python's are C and special instructions of the processor.
- JavaScript: SHA-512 0.3 MB/s, because its numbers of 64 bits are BigInt.

- xml: 16 MB with 1.5 million steps read in 0.45 s of the processor (expat, C: 0.54), as a tree 0.85 s (ElementTree, C: 0.72), written in 1.2 s (1.4). 1,857 of the W3C's 2,585 test files are taken or refused as they should be; the other 728 are wrong only inside of a DTD (626), have entities with elements in them (66), or are about XML 1.1, names that namespaces do not allow and DTDs in other files (36).

## The standard library, second delivery (L63, ADR 124): what belongs into the records

In the same branch. 2026-12-30.

### CHANGELOG
#### Added
- `std/tar`: reads and writes tar archives of any size, those of GNU tar, Go, Python and libarchive. `unpack` writes below its folder and nowhere else (decision 124).
- `bytes.base64_encode(b, true)`: Base64 for addresses and tokens.
- `tasks.with_value` and `tasks.value_of`: a value for a part of the work, and the tasks that belong to it.
- `std/xml` takes the usual values of attributes from the DTD in a file.
#### Changed
- `std/sqlite` in programs with tasks: a transaction belongs to the task that began it, and others wait. In WAL mode reading waits for nobody. `BEGIN` by hand is a ValueError in a task.
- `std/csv`: a table that is not UTF-8 is a ValueError that names the line.
- `std/io`: `skip` in a large file no longer reads what it passes over.
#### Fixed
- `std/template`: a value in an attribute without quotation marks could bring attributes of its own when its place was hidden behind a text in the template.
- `std/log` stopped a program when a text was no UTF-8. `std/config` could tell a secret in an error. `std/ini` wrote values that it read otherwise.
- `std/sqlite`: a transaction stayed open when its task was cancelled.

### BACKLOG
L63 stays open. Next: `std/postgres` (in work: a pool, cancelling, TLS), zip, objects as values, watching files.

### STATUS
On the container (x86-64, 4 processors shared with other work), Python 3.12 / GNU tar in brackets:
- tar: 20,000 small files packed in 305 ms (3164 / 181), listed in 78 (1446 / 38), unpacked in 605 (3854 / 416). One of 400 MB: packed in 384 ms, unpacked in 304.
- sqlite: a SELECT of one row 4.1 microseconds, beside a transaction of another task 5.7; an empty transaction 4.8 in memory; each() of 100,000 rows 126 ms.

## Names of parameters in std/, before they have to stay

From the thread "Define OMG language rules and stability", 2026-12-29. As soon as a call can say
`str.split(text, ",", most: 1)` (ADR 86), another name of a parameter breaks programs (ADR 83). No released version can do that
yet, so changing names is free now and costs nobody anything.

Looked at: the 749 public names of std/ in std-2, std-net-1 and the state of std/crypto of 23:31 UTC. They are more alike than
expected: `options` is the last dict everywhere, `s` a text, `xs` a list, `text` what is parsed, `most` a limit, `fn` a proc. What differs:

| One name | Now also called | Where |
| --- | --- | --- |
| `other` (ADR 77) | `default_val`, `otherwise` | dict.get, list.get, str.to_int, str.to_float |
| `value` | `val`, `tbl`, `settings` | json, toml, ini stringify, json.pretty, list.contains, count, index_of |
| `most` | `max_count` | str.replace |
| `new` | `new_s` | str.replace, str.replace_all |
| `low`, `high` | `lo`, `hi` | math.clamp |
| `text` | `raw_url`, `qs` | url.parse, url.parse_query, url.parse_query_pairs |
| `from` | `start` | bytes.find (regex.find has `from`) |
| `what` | `needle` | bytes.find |
| `b` | `haystack` | bytes.find |
| `key` | `key_fn` | dict.sort, list.sort_on, group_by, max_on, min_on |
| `compare` | `cmp_fn` | list.sort_by, heap.make_heap |
| `keys` | `keys_list` | dict.pick, dict.omit |
| `ext` | `new_ext` | path.with_ext |
| `indent` | `indent_spaces` | json.pretty |
| `command` | `argv` | process.run, process.text |
| `n` | `k` | heap.nlargest, heap.nsmallest (list.take has `n`) |

Rules for new ones: the word of this table; no shortened words but `s`, `xs`, `b`, `d`, `n`, `fn` for what the proc is about; no name
that says the type (`_list`, `_fn`, `_s`); a length of time ends in `_ms`, unless it is `ms` alone.

`rename_parameters.py FOLDER [--write]`, printed at the end of this page, does it, in the procs and in the comments above them. It says what it
left alone because the new name is used in the proc already (list.max_on, list.min_on, toml.stringify, ini.stringify, heap): those by hand.
Afterwards make docs/std anew and run `library manual types docs conformance`.

When: in one commit once std-1 to std-3 are joined, so that nobody has to rebase over it.

## rename_parameters.py

````python
#!/usr/bin/env python3
# Gives parameters of public procs of std/ other names, in the proc and in the comment above it.
#   python3 rename_parameters.py FOLDER-OF-STD [--write]
# Without --write it only says what it would do. A name that is gone, or a new name that the proc
# uses already, is told and left alone. The list: parameter-names.md beside this file.
import re, sys

RENAMES = '''
dict.get default_val other
list.get otherwise other
str.to_int otherwise other
str.to_float otherwise other
dict.omit keys_list keys
dict.pick keys_list keys
dict.sort key_fn key
list.sort_on key_fn key
list.group_by key_fn key
list.max_on key_fn key
list.min_on key_fn key
list.sort_by cmp_fn compare
heap.make_heap cmp_fn compare
heap.nlargest k n
heap.nsmallest k n
list.contains val value
list.count val value
list.index_of val value
json.pretty val value
json.pretty indent_spaces indent
json.stringify val value
toml.stringify tbl value
ini.stringify settings value
str.replace new_s new
str.replace max_count most
str.replace_all new_s new
math.clamp lo low
math.clamp hi high
bytes.find haystack b
bytes.find needle what
bytes.find start from
path.with_ext new_ext ext
url.parse raw_url text
url.parse_query qs text
url.parse_query_pairs qs text
process.run argv command
process.text argv command
'''

def main():
    folder, write = sys.argv[1], '--write' in sys.argv
    by = {}
    for line in RENAMES.split('\n'):
        if line.strip():
            name, old, new = line.split()
            module, proc = name.split('.')
            by.setdefault(module, []).append((proc, old, new))
    for module, all_ in by.items():
        file = f'{folder}/{module}.omg'
        try: lines = open(file, encoding='utf-8', newline='').read().split('\n')
        except FileNotFoundError: print(f'{module}: no such module'); continue
        for proc, old, new in all_:
            at = [i for i, l in enumerate(lines) if re.match(rf'proc {proc}\(', l)]
            if len(at) != 1: print(f'{module}.{proc}: {len(at)} times there'); continue
            first = last = at[0]
            # A proc in one line ends there, any other with a "}" at the left.
            if not re.search(r'\{.*\}\s*$', lines[first]) or lines[first].rstrip().endswith('{'):
                while lines[last] != '}': last += 1
            body = '\n'.join(lines[first:last + 1])
            head = body[:body.index('{') if ')' in body[:body.index('{')] else len(body)]
            word = lambda w: rf'(?<![\w.]){w}(?!\w)'
            if not re.search(word(old), body): print(f'{module}.{proc}: `{old}` is not there'); continue
            if re.search(word(new) + r'(?!\s*\()', body): print(f'{module}.{proc}: `{new}` is used already'); continue
            # Not the key of a dict, `{old: 1}`, and not a name inside a text.
            pieces = re.split(r'("(?:\\.|[^"\\])*")', body)
            for i in range(0, len(pieces)):
                if i % 2 == 0: pieces[i] = re.sub(word(old), new, pieces[i])
                elif i and pieces[i - 1].endswith('f'): pieces[i] = re.sub(r'(\{[^{}"]*?)' + word(old), rf'\1{new}', pieces[i])
            lines[first:last + 1] = '\n'.join(pieces).split('\n') if False else ''.join(pieces).split('\n')
            top = first
            while top > 0 and lines[top - 1].startswith('#'):
                top -= 1
                lines[top] = lines[top].replace(f'`{old}`', f'`{new}`')
            print(f'{module}.{proc}: {old} -> {new}')
        if write: open(file, 'w', encoding='utf-8', newline='').write('\n'.join(lines))

main()
````
