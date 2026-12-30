# How the toolchain works

A map of the compiler, the bytecode, the VM, the three back ends and
their runtimes, for agents who will change them. The rules for
changing them are in [changing-omg.md](changing-omg.md). Longer
explanations for people: [`docs/02-architecture.md`](../02-architecture.md),
[`docs/04-pipeline.md`](../04-pipeline.md),
[`docs/06-runtime.md`](../06-runtime.md),
[`docs/07-debugging.md`](../07-debugging.md),
[`docs/toolchain.md`](../toolchain.md).

## The pipeline

```
foo.omg ──compiler.omg──► bytecode (.omgb) ──┬─► vm.omg              run now (omg --vm foo.omg, REPL)
                                             ├─► native-x64.omg      run now (omg foo.omg): machine code in memory
                                             ├─► native-x64.omg      ELF or PE, x64 runtime linked in
                                             ├─► native-c.omg + cc   C with omg_rt.h pasted in
                                             └─► native-js.omg       JS with omg_rt.js pasted in
```

All of it is one program, `src/omg.omg`, which imports the modules
below and runs every stage in its own process. Only `--target c`
starts another program (`cc`).

## `src/omg.omg`: the driver

| Mode | Procs |
| ---- | ----- |
| `omg f.omg` | `run_omg_source`: `cc.compile_parts`, then `run_as_machine_code`; the VM if that returns |
| `omg --vm f.omg` | the same on the VM (`use_vm`); also `--vm f.omgb` and `--vm -e` |
| `omg f.omgb` | `run_omgb` |
| `omg -e` / `--eval` | `run_source_text(code, "<eval>", args)` |
| `omg --fmt [--check]` | `fmt_files` → `src/format.omg` (all of the one style, from tokens, [ADR 104](../adr/0104-one-way-to-write-a-program.md); `--check` exits 1 if any file differs) |
| `omg --doc [NAME]` | `doc.about` in `src/doc.omg`: builtins, keywords and operators from `src/words.omg`, modules from the comments in their files; `help NAME` in the REPL too |
| `omg --test [--only TEXT] [--all] [--timeout SECONDS] [path...]` | `run_tests` → `test_collect_files` finds the `*_test.omg` files, `test_names` their procs `test_*`. A file that has some runs in a process of its own through `omg -e` and `test_program`, a few lines that call `run` of `std/test` and note in a file which test runs, so that `test_wait` can name one that ends the program or takes longer than SECONDS (600); any other file runs as it is and counts as one test. `--cover`: [below](#srccoveromg-which-statements-ran) |
| REPL | `run_repl`, `repl_compile_and_run` (globals persist: `compile_source_with_globals`) |
| `--compile` | `compile_only` |
| `--check` | `check_only` → `cc.check_file` (static undefined-name and static-module export/arity checks), then `flow.check_all` |
| `--build` | `build_aot` → `build_native` (runtime from `machine_runtime(target)`, then `nx.generate`) or the C route through `run_c_compiler` |
| `--emit-c`, `--emit-js` | `c_source` or, with `--raw`, `raw_c_source`; `emit_js` (accept `.omg` or `.omgb`: `bytecode_for`) |
| `--disasm` | `disasm`, `disasm_op_name` |

`default_target()` asks `call_builtin("platform", [])`, which only a
program of machine code answers (`linux-x64`, `linux-arm64`, `windows-x64`, `windows-arm64`); elsewhere the
default is `c`. `read_runtime(name)` looks for runtime files beside
the executable (`bin/x64/`, `bin/omg_rt.h`, `bin/raw_rt.h`, `bin/omg_rt.js`), then in
`<dir>/runtime/` (when `omg.omg` itself runs from source). The version
string is `VERSION` near the top of the file.

## `src/diagnostics.omg`: showing syntax errors

`explain(message, file, text)` turns the compiler's one line into what
`omg` prints: every error with its source line, a marker and a hint. It
only runs after a compile has failed. It tokenizes again with
`keep_places(true)`, calls `parse_stmt` from one statement to the next,
and catches what they raise; the compiler itself has no `try`. The first
line of each error is the compiler's message word for word: the editor's
problem matchers (`vscode/test/problems.test.ts`) and the `lsp` suite
read it. If explaining fails, the plain message is printed; `OMG_DEBUG_DIAGNOSTICS=1` shows why.

An error of the lexer goes through `lex_error(msg, at, line, file)` and
one of the parser through `syntax_error(msg, i)`, which keep the place.

## `src/profile.omg`: where the time goes

`omg --profile` starts itself again as `omg --profiled SOCKET file...`.
That process compiles the program, sends `nx.hosted_map` (a text with the
address of every proc and line), asks `call_builtin("native_profile",
[socket])` to begin, and becomes the program (`run_as_machine_code`).
From then on `os_profile_tick` sends samples: on Linux it is the handler
of a timer's signal, on Windows a second thread that stops the first for
a moment. It runs between any two instructions, so it may not touch the
runtime's globals or allocate. `watch` in the first process adds up what
arrives and prints `report`. Every proc has a frame, and so do the slow
halves of the stubs in `gen_stubs`: a new stub that calls something needs
one too, or the proc it was called from is missing from the stack.

## `src/cover.omg`: which statements ran

`omg --cover` starts itself again as `omg --covered BASE file...`, and `omg --test --cover` does with each test. That
process calls `cc.cover_into(BASE.ran, std)` before it compiles. The parser notes the place of each statement it reads
(`noted`), and `cc_cover`, called by `compile_stmt`, puts `if __omg_ran_left[N] { __omg_ran(N) }` in front of each of
them, in bytecode; `cc_make_cover` makes the proc, which writes N to the file, and the list. The table of places goes to `BASE.points`. The first
process adds both up (`add`) and prints `report`. See [decision 100](../adr/0100-which-statements-ran.md).

## `src/compiler.omg`: source to bytecode

One file, no imports, no `try`, no closures, no negative slice bounds,
on purpose: it must build with every older `omg` and stay embeddable.
State lives in `cc_*` globals; `compile_reset` clears them.

- **Lexer** `tokenize(src, file)`: tokens are `[KIND, value, line]`,
  and after `keep_places(true)` also the bytes where they start and end.
  `strip_header` drops the optional `;;;omg`. `CC_KEYWORDS` /
  `keyword_kind` classify keywords; `decode_string_escape` /
  `decode_escape` handle string escapes (`\x`, `\u`, `\u{...}`,
  standard escapes). Handles `0x`/`0o`/`0b` literals, `_` digit
  separators, and `f"..."` (`FSTR`) tokens.
- **Parser** `parse_program` → `parse_stmt` / `parse_class`, and
  expressions by precedence: `parse_expr` (ternary `?:`) →
  `parse_coalesce` (`??`) → `parse_pipe` (`|>`) → `parse_or` →
  `parse_and` → `parse_not` → `parse_cmp` (`== != < <= > >= in not in
  is is not`) → `parse_range` (`..` / `..=`) → `parse_bor` →
  `parse_bxor` → `parse_band` → `parse_shift` → `parse_add` →
  `parse_mul` → `parse_unary` → `parse_power` (`**`) → `parse_postfix` →
  `parse_primary`. Each returns `[node, next_index]`.
- **AST**: lists tagged by their first element, place last. A place is a
  line and a column in one Int ([ADR 90](../adr/0090-a-place-is-a-line-and-a-column.md)):
  `tok_place(i)` gives it, `line_in(place)` and `column_in(place)` take it
  apart. It is that of the token an error would be about. Expressions
  `num fnum str fstr bool none anon_func id list list_comp dict dict_comp
  ternary coalesce range in not_in is is_not bin unary call index slice
  slice_step dot super_call`; statements `decl destr_decl assign
  destr_assign aug_assign index_assign aug_index_assign attr_assign
  aug_attr_assign emit if loop for break continue func class return
  match try facts import expr_stmt block` (plus `pattern` for
  destructuring targets and `spread` entries inside `list` / `dict`).
- **Code generation** `compile_stmt`, `compile_expr`,
  `compile_function_body`, `compile_import`. Instructions are
  `[OPNAME, payload]`. Name resolution: `cc_resolve_load`,
  `cc_resolve_store`; builtins: `cc_builtins`, `cc_is_builtin`;
  `panic`/`raise` → `cc_raise_kind`, `compile_raise`; reserved globals `args`,
  `module_file`, `current_dir` → `cc_is_reserved`; an imported file that declares
  one of them has its own (`cc_has_its_own`).
  - **Constant folding & dead-branch elimination**: `cc_const_val` /
    `cc_emit_const` evaluate pure compile-time literal expressions
    (integers, strings, booleans, `none`, short-circuit `and`/`or`,
    ternary `?:`) without ever folding runtime errors (overflow, divide
    by zero, bad shift counts, type errors), and `if`/`elif`/ternary
    skip unreachable constant branches.
  - **`std/` import resolution**: `cc_resolve_import_path` resolves
    regular imports relative to the importing file; for `std/...`
    imports it appends `.omg` if omitted and searches relative to the
    importing file, beside the running executable (`bin/std/`),
    relative to `current_dir`, and in the executable's parent directory
    (`<repo>/std/`).
  - **Static import call lowering**: `cc_find_safe_import_aliases` and
    `cc_resolve_static_import_call` compile unconditional, unreassigned,
    unshadowed top-level `alias.proc(...)` calls (with matching arity)
    directly to `CALL`/`TCALL`, falling back to `ATTR` + `CALL_VALUE`
    otherwise.
  - **Zero-new-opcode AST lowering (Wave 5, Wave 6 & OOP)**: all Wave 5
    syntax (`..`/`..=`, `in`/`not in`, `?:`, list comprehensions,
    destructuring, bare `return`, `match`/`case`), Wave 6 syntax (`??`,
    `|>`, `**`, dict comprehensions, list/dict spread `*`/`**`, 3-arg
    slice steps via `cc_emit_slice_step_helper`, `try`/`except`/`finally`
    with a re-raise of the same error (`cc_emit_reraise`), `except` for
    some kinds (`parse_excepts` makes one block of all with an `if` that
    compares the front of the text),
    destructuring `for`), and first-class OOP (`class`, `extends`,
    `super`, implicit `self`, `static`, `is`/`is not` via
    `cc_compile_class`, `cc_emit_class_helpers`, `cc_emit_is_helper`)
    lower directly to the existing `.omgb` opcode set with no bytecode
    format change.
  - **Bytecode peephole optimizer (`cc_optimize_code` / `cc_optimize_once`)**:
    runs up to 4 fixed-point iterations over the emitted bytecode before
    serialization, performing jump threading (`JUMP` / `JUMP_IF_FALSE` /
    `SETUP_EXCEPT`), CFG reachability dead-code elimination (preserving
    `HALT` and function entry points), pure literal `PUSH_*` + `POP`
    elimination, fall-through `JUMP` removal, and exact PC/line-table
    remapping.
- **Names that nothing declares** (`cc_check_declared`, `cc_check_member`,
  `cc_check_type`, `cc_check_left_out` for what is never compiled): noted in
  `cc_unknown` where code for them would be made. At the end
  `cc_refuse_unknown` ends the compile, and `unknown_names()` gives all of
  them with what was probably meant: names that are alike, what other
  languages call it (`CC_OTHER_NAMES`, `CC_OTHER_PROCS`), `self.`, the
  standard library, the variables of other procs. A new kind of node that
  reads a name has to call these, and so has `chk_expr`. For raw mode
  `leave_names_open()` turns it off, and so does a call of something that
  begins with `__` and is not declared, as only raw mode has it
  ([decision 95](../adr/0095-a-name-that-nothing-declares.md)).
- **The name of a builtin as a value** (`cc_builtin_value`): read where it
  means nothing else, it is a proc `__mod_999999__length` that calls the
  builtin. `cc_make_builtin_values` makes one for each name that was read,
  from text, and begins the program with a `MAKE_FUNC` for it
  ([decision 98](../adr/0098-the-name-of-a-builtin-is-a-value.md)).
  Keys, fields and methods are looked up when the error happens:
  `rt_near_key` and `rt_buf_way` in `core.omg`, and `vm_say_which` in the VM.
- **Writer** `encode_instr`, `write_bytecode` (writes into a byte-list
  `wb_buf` and uses `O(F log F)` merge sort and dict-backed tables,
  making compiling `src/omg.omg` ~11x faster than the earlier quadratic
  version). Entry points: `compile_file(path)` → bytes,
  `do_compile(in, out)`, `compile_source(text, path)`,
  `compile_source_with_globals(text, path, known)`, `check_file(path)`
  → diagnostic list.

Compile-time checks the language relies on: duplicate top-level
`alloc`, arity of direct calls to top-level procs
(`cc_check_direct_call_arity`), a nested proc using an enclosing local
declared later (`cc_check_declared`), a name that nothing declares,
`return` outside a proc. `omg --check` (`check_file` / `chk_unit`) reports
such names too, in every file at once, and wrong argument counts for
procs of modules.

### `src/types.omg`: which kinds of value can there be?

`flow.check_all` hands it the trees that `check_file` read. It looks at each
proc by itself: a parameter without a type can be anything.
A type in there is a list: a mask of kinds (one bit for each number that
`type_of` gives), the classes of an object, the type of the items, of the
values, and what is known of a proc or class. Every variable, proc result
and class has one. The program is read again and again, and what is stored
into a variable is joined to its type, until nothing changes (3 or 4
rounds for the programs here). One more round reports.

It reports only what cannot be right: two types with nothing in common.
Where nothing is known the mask is `ALL`, which has something in common
with everything. So a change there must keep to one rule: when in doubt,
`T_ANY`. `failing_nodes()` gives the nodes it said fail each time, and the
fuzzer's reference interpreter complains when one of them goes well.
`operator_kinds` and `BUILTINS` are the tables of what operators and
builtins take and give; `tests/types/tables.omg` tries every entry with
values of all kinds, both ways.

### `src/flow.omg`: which values get there?

The same question for the whole program, with what the callers give. The head of
the file says how: *things* (what a line of the program makes: a list, a dict, a
class and its objects, a proc), *types* (numbers, each a set of kinds and
things), *cells* (what holds a value) and *units* (a proc, the top level of a
file). `settle()` reads units again while anything that they have read grows, and
`report()` reads each once more and says what fails for all that can be there.

What a change there has to keep to:

- A type may hold too much, never too little. Whatever hands a value on has to
  say so: a new builtin that keeps or returns what it is given, a new kind of
  statement. What goes where nobody can follow it is opened (`open()`): it can
  hold anything from then on, and its procs may be called with anything.
- A type only grows while `settle()` runs, or it never ends. So does what is
  worked out from types: the answer to "is this branch dead?" may go from yes to
  no and not back.
- A set of more than `MOST` things becomes one thing for them all.
- Several rules only keep it quiet, and are there because of programs that were
  right: a missing key is only reported when no line of the program uses its name
  for something it stores, less is said about imported files (`is_ours`), and
  nothing about a member that is missing inside `try`.

Four things show mistakes in it: `tests/types/flow.omg`, where each marked line
must be reported and no other; the programs of the repository, about which it has
to be silent (`tests/types.sh`); the fuzzer, whose reference interpreter complains
when one of `failing_nodes()` goes well; and, by hand, a VM that notes the
lines that run, against the lines that were never read here.

### `src/outdated.omg`: what will go away?

`omg --check` also names the lines that use something with a comment
`# Outdated since 0.4.0: use list.min(xs).` above it ([ADR 83](../adr/0083-what-stays.md#how-outdated-things-are-marked)).
The compiler notes every `module.name` while it checks (`cc_members_used`), so shadowed names are
no trouble; this file reads the comments and picks those that are marked. The language server
reads the same comments with `marks()`, and finds the uses itself.

## The bytecode (`.omgb`)

Defined three times, in `src/compiler.omg` (writer), `src/vm.omg`
(numeric dispatch) and `src/bytecode.omg` (string-tagged reader for the
back ends). `tests/driver.sh` checks the three opcode tables agree.
`BC_VERSION` is 513 (0.2.1).

Container, little-endian:

```
"OMGB"  u32 version
u32 file_count   { u32 len, utf8 path }...
u32 func_count   { str name, u32 nparams, str param..., u32 address, u32 file_index }...   sorted by name
u32 code_length  { u8 opcode, operands }...
u32 map_length   { u32 file_index, u32 place }...     one per instruction: the line, and from bit 21 on the column
```

Strings are `u32 len + UTF-8` inline; there is no constant pool.

| # | Opcode | Operand | | # | Opcode | Operand |
| - | ------ | ------- |-| - | ------ | ------- |
| 0 | PUSH_INT | i64 | | 28 | SLICE | |
| 1 | PUSH_STR | str | | 29 | JUMP | u32 target |
| 2 | PUSH_BOOL | u8 | | 30 | JUMP_IF_FALSE | u32 target |
| 3 | BUILD_LIST | u32 n | | 31 | CALL | str name |
| 4 | BUILD_DICT | u32 n | | 32 | TCALL | str name |
| 5 | LOAD | str | | 33 | BUILTIN | str name, u32 argc |
| 6 | STORE | str | | 34 | POP | |
| 7-11 | ADD SUB MUL DIV MOD | | | 35 | PUSH_NONE | |
| 12-17 | EQ NE LT LE GT GE | | | 36 | RET | |
| 18-22 | BAND BOR BXOR SHL SHR | | | 37 | EMIT | |
| 23 | AND | | | 38 | HALT | |
| 24 | OR | | | 39 | STORE_INDEX | |
| 25 | NOT (bitwise `~`) | | | 40 | ATTR | str |
| 26 | NEG | | | 41 | STORE_ATTR | str |
| 27 | INDEX | | | 42 | ASSERT | |
| 43 | CALL_VALUE | u32 argc | | 52 | MAKE_FUNC | str |
| 44 | SETUP_EXCEPT | u32 handler | | 53 | STORE_LOCAL | str |
| 45 | POP_BLOCK | | | 54 | PUSH_FLOAT | f64 bits |
| 46 | RAISE | u8 kind | | 55 | FLOOR_DIV | |
| 57 | EXPECT | str what, u32 kinds | | 56 | CALL_METHOD | str name, u32 argc |
| 60 | HAS_OBJECT | u32 how | | | | |

47 to 51 are unused. RAISE kinds: 0 generic (RuntimeError), 1 syntax,
2 type, 3 undefined identifier, 4 value, 5 module import, 6 an error that
comes again after `finally` or with `raise()` (the text has its kind in
front, and the place where it began is kept), 7 one with a kind that the
program chose (`raise(kind, text)`: the text has it in front too).

A runtime knows where the error came from that was caught last. A handler that
may raise its own again, and the copy of a `finally` block for an error, begins
with BUILTIN `error_trail`, which gives these places as a value, and keeps it in
a variable beside the text of the error. BUILTIN `error_trail_back` with both
comes right before RAISE 6. What the value is only the runtime knows. Programs
cannot call the two: they are not in `cc_builtins`. `traceback()` is a builtin that
gives the same places as a text. In a handler the compiler puts `error_trail_back` in
front of it, with what the handler kept, so it is about the handler's own error (the
call is `_omg_traceback_of` in the syntax tree, a name that no program can write).

Layout and conventions (see them with `bin/omg --disasm f.omg`):

- Top-level code first, ending in HALT; proc bodies after it. Jump
  targets are absolute instruction indexes. Every body ends
  `PUSH_NONE, RET`.
- `alloc` → STORE_LOCAL, `:=` → STORE.
- `and`/`or`: JUMP_IF_FALSE, PUSH_BOOL and AND/OR, so the result is
  always a Bool. Logical `not x` is `(x or false) == false`; opcode
  NOT is bitwise `~`.
- `try` → SETUP_EXCEPT handler, body, POP_BLOCK, JUMP end; the handler
  starts with STORE_LOCAL of the error name. `return`, `break` and tail
  calls inside `try` emit POP_BLOCKs first.
- A call to a top-level proc — or to an exported proc of a safe static
  top-level import alias with matching arity — is CALL; `return f(...)`
  or `return alias.f(...)` outside `try` is TCALL. A call to anything
  else (a nested proc, a value, a reassigned/shadowed/conditional or
  wrong-arity module member) is LOAD/ATTR then CALL_VALUE, or
  CALL_METHOD when it is written `x.name(...)`.
- EXPECT looks at the value on top of the stack and leaves it there: a
  TypeError (`<what>, not <kind>`) unless its kind is one of those in the
  mask (bit n for kind n of `type_of`). It stands behind LOAD, POP at the
  start of a body for each parameter with a type, before the store into a
  variable with one, and before RET. It is left out where `cc_kinds_of`
  sees that the value fits. A type with a class in it is tested by a proc
  that the compiler adds, `__omg_expect`, with the builtin `_omg_fits`, which `is` calls too;
  procs the compiler adds have
  line 0, and tracebacks leave such lines out.
- HAS_OBJECT looks at the values on top of the stack, leaves them there and
  pushes a Bool: is there an object among them, or a list or dict that could
  have one in it? `how` says which operands count and what is asked (`CC_OBJECT`
  and the others in `compiler.omg`). It stands in front of operators, with a
  JUMP_IF_FALSE and a CALL of a proc `__omg_op_add` and the like, which asks the
  class for its method, and only when a class of the program has a method for that
  operator (`cc_ask_objects`, ADR 80): the back ends know nothing of operators of
  classes. `asks.omg` takes out the questions that are always answered with no
  before a back end sees the program.
- `omg --build --many` (ADR 72) is the compiler's: `compile_many()` in
  `compiler.omg` compiles a small start that looks at the name, and the
  programs behind it like imported files. The code of each file at the top level is
  behind `LOAD __omg_many_N`, `JUMP_IF_FALSE`: N stands for the set of
  programs that need the file. No back end has to know of it. Those that
  work out what is set for certain leave this test out of account
  (`is_many_test()` in `backend.omg` says why that is right); without that
  the 27 programs with a window took 74 MB in place of 64.
- A program carries a table of its lines for tracebacks
  (`gen_line_rows()` in `native-x64.omg`, read by `rt_trace_row()` in
  `core.omg`): every 64th row in full, the others as what is different from
  the row before, two bytes for most. The procs, names and files have
  tables of their own, and debug information is written apart from it.
- MAKE_FUNC binds a proc's name to a value where it is defined. A
  top-level proc can be *called* from the start of the program, because
  a CALL finds it in the function table; as a value (`f` without
  parentheses) it exists once its `proc` statement has run. A nested proc's function-table name is
  `__mod_N__name`, stripped by the runtimes when binding. Anonymous
  inline `proc(...) { ... }` expressions compile to `MAKE_FUNC` with a
  generated `__anon_N` name followed by `LOAD`.
- `import`: the module's code is inlined, then PUSH_STR/LOAD pairs,
  BUILD_DICT, BUILTIN freeze, STORE_LOCAL alias. When the module was inlined in a
  block, which may not have run, MAKE_FUNC of its procs stands in front.
- `CALL_VALUE` supports callable dicts carrying `"__call__"` across all
  four runtimes (`src/vm.omg`, `rt_call_prep` in `src/runtime/x64/core.omg`,
  `src/runtime/omg_rt.h`, and `src/runtime/omg_rt.js`), unwrapping up to
  16 hops and raising `TypeError` on plain dicts or cycles.
- A class is a dict: `__methods__` (its own methods and the inherited
  ones, by name, without the constructor), `__fields__` (the names of
  the fields an instance starts with), `__init__`,
  `__init_fields__(self)`, `__new__(cls, ...)`, `__name__`,
  `__parent__`, `__id__`, and its static members. Calling a class calls
  its `__new__` with the class itself. An instance is a dict with
  `__class__` and its fields. Every method takes the object as its first
  parameter.
- An instance does not hold its methods, so nothing in it points back at
  it and its count reaches 0. Each runtime does the lookup: when ATTR,
  INDEX or `has_key` finds no such key in a dict, it looks in
  `d.__class__.__methods__` (`rt_method_of`, `omg_method_of`,
  `vm_method_of`). ATTR then makes a *bound* closure of the object and
  the method; two of those are equal when both parts are. CALL_METHOD
  `[name, argc]` (stack: base, arguments) is ATTR and CALL_VALUE in one
  and calls the method with the object without making that closure.
- The procs of a class are named `__cls_<number>_<kind>$<class>$<name>`.
  `display_name` in `backend.omg` (and `vm_display_name`) turns that
  into `Class.name` for tracebacks, and `hidden_params` says whether the
  first parameter is one that the caller does not write, which messages
  about the number of arguments leave out.
- **Default values** ([ADR 27](../adr/0027-default-values-of-parameters.md)):
  `proc f(a, b := 10, c := a + b)` is compiled as `f(a, b, c)` and as
  `f$1` and `f$2` (`cc_compile_shorter`), which work out what is missing
  and end with a call of `f`. The number counts all parameters, also the
  hidden one. A call that knows its proc goes to `f$n`, or passes what is
  missing itself where that is a literal (`cc_compile_args`). A call of a
  value finds the version when the number of arguments does not fit:
  `vm_version`; in C the wrapper of `f` (`c_arity_check`); in JavaScript
  `f.shorter`; in machine code the rows behind that of `f` in the table of
  names (`rt_row_version`, `rt_closure_version`). In a proc inside of
  another one the versions share what `f` captured, and find the value
  that was called under the name `f$`. `display_name` leaves the number
  out of tracebacks.

- **Arguments with names** ([ADR 86](../adr/0086-arguments-with-names.md), "Arguments with names" in
  `compiler.omg`): where the compiler knows the parameters, `cc_put_in_place` makes the call one without
  names. Elsewhere the number in CALL_VALUE and CALL_METHOD has the number K of the list of names above its 16 lowest
  bits: `g(1, width: 3)` is CALL_VALUE `2 | K << 16`. For each such number N, `cc_make_versions` writes a version
  `f$N` for every proc that can take these names, as `f$1` for fewer arguments, and the back ends find it in the
  same places: `vm_version`, `c_arity_check`, `f.named` in JavaScript, the rows behind the shorter versions in machine code. For a method N
  counts the object too. The names of number K are the parameters of a proc `__omg_names_K`, which only messages read.
  Take `arg_count()` in `backend.omg` for how many values such a call takes from the stack.
  A default value in the middle that is no literal is a version too, `f$(i | K << 16)` where K stands for `=height`.

## `src/vm.omg`: the interpreter

The same machine written in OMG and run by whatever runtime `omg` was
built on. Operand stack, globals dict, a flat env per call whose cells
are one-element lists (so closures can share them), a block stack for
`try`, frames for tracebacks. Dispatch is an `if op == OP_X` chain in
`step_inner`; `decode_one` and `OPNAME_TO_INT` turn bytes into
instructions. Stacks grow by doubling (`vm_grown`). Closures are dicts
`{__omg_closure__: [name, captured, bare_name]}`. Guest arithmetic is
host arithmetic, and the VM has no builtins of its own: BUILTIN goes
through `call_builtin` to the host runtime. That is why a new builtin
needs `rt_bi_add` in the x64 runtime to work under `omg --vm f.omg`. For
`ffi_callback`, `src/vm.omg` wraps the guest callable in a host-level
re-entrant callback wrapper that invokes the VM interpreter on each
native C call-in (supporting `qsort`, Win32 `WndProc`, `EnumWindows`,
and C event hooks).

The debugger works with it on systems where it cannot hold machine code
(`tools/debugger/guest.omg`). `VM_LOOK` (256, so it is in no file) stands in
`vm_code` where the debugger wants to be asked, with the instruction that
belongs there inside it; `vm_watch` says who is asked. `vm_state` hands out
the machine's own lists, `vm_run_for` is `run` for so many instructions, and
`vm_at_error` hears of an error before anything is taken off the stacks.
Nothing of that costs a program that is not debugged anything.

## The back ends

All take parsed bytecode from `src/bytecode.omg` and share
`src/backends/backend.omg`: scope analysis (each name is a parameter,
a local, a captured cell or a global: `analyze_all_functions`,
`resolve_function`), `strip_mod_prefix`, and the `buf_*` output
builder.

### What a program needs: `src/backends/needed.omg`

Before a back end sees a program, `only_needed(parsed)` leaves out the procs
that nothing can reach. The compiler makes a frozen dict of each import, with
the names of all procs in it, so first the imports have to go: where a program
reads `module.name`, the variable or the proc behind it is put in place, and
an import that is not used as a dict in any other way is not made. That needs
two things to be certain. The variable is stored into once, and the import has
been made when its name is read: `reached` has the instruction of the top level
from which on each proc can run. A `CALL_METHOD` of an import becomes a
`CALL_VALUE` or a `CALL`; `use_of` finds the one that belongs to a `LOAD`, past
the arguments in between.

In JavaScript all procs of the program's own file stay, because what is around it
can call them: `omg_func_table.get("name").fn(...)`. The VM runs programs as they
are. A new instruction needs its line in `STACK_EFFECTS`; without it more stays
than has to.

### Small procs without a call: `src/backends/small.omg`

The first thing that `mg_setup` does with a program for machine code, on both
processors ([ADR 109](../adr/0109-small-procs-without-a-call.md)). `choose` picks
the calls, `small_one` gets a proc ready with the small ones in it, `put` writes
its code in place of a call. A proc that is called nowhere after that is left out.

- The variables of such a proc are `proc:variable` in the caller. An argument that
  is a constant, or a variable that nothing in between can change (`stands`), needs
  none. Behind the code comes `LET_GO` for the others, so when a proc ends, nothing in a
  variable with a `:` is left, unless an error was caught in it. With a `;` it
  belongs to a call that was the last thing the caller did, and ends with it.
- Where several ways through the code meet, the answer is in the variable `proc:`,
  if values of the caller wait on the stack; those are read after it.
- A place (`mg_places`) whose file has a number behind the last of `mg_files` stands for
  row `file - length(mg_files)` of `mg_calls`: `[proc, its file, file and place of the
  call]`, or -1 and 0 if the caller was gone by then. `gen_tables` writes these
  rows for the traceback, `hosted_map` for `--profile`. Use `rt_trace_deep` and
  `rt_trace_line` for a place, never the file of a row as it is.
- An instruction that is new goes into `FITS` with about how much machine code
  it makes, if it may stand in a small proc. One that jumps goes into `JUMPS`, too, and in
  both cases `names_fit`, `stands` and `sets` have to hold for it: whatever can change
  a variable of the file is in `RUNS`, or a builtin that is not in `quick`.
- With `--debug`, and in the build that counts steps, all calls stay.
- **Methods** ([ADR 132](../adr/0132-objects-without-the-runtime.md)). `find_classes` knows them
  by the names of their procs, `__cls_N_m$Class$name`. A site can have several procs then,
  and `put` writes `LOAD x; RUNS_THIS [name, arguments, proc]; JUMP_IF_FALSE` in front of the code
  of each, and the call behind them all. The arguments lie in the variables of the first one, where all
  find them. For `Point(1, 2)` the name is `""`. `rt_runs` in `core.omg` gives the answer, and what a
  place remembers of it holds until `rt_methods_changed`.

### What is certain: `src/backends/kinds.omg`

Machine code and C both ask it. `start(...)` goes over the whole program
once and writes down where values go: every variable, parameter, result and
the items of every list and dictionary is a node, and a rule says that one
can hold what another holds, or what an operation makes of it. `follow()`
applies the rules until nothing new comes of them. What it says then holds in
every run, so the back ends leave out the tests that it answers.

- `held(who, name)` is the set of kinds a variable can hold (`INT | NONE`),
  `items_held` the one of its items, `left_by(i)` what instruction `i` leaves,
  `worked_on(i)` what it works on, calls, or calls a method of, `given_by(name)` what a proc gives.
  `ALL` means that nothing is known.
- `unset`, `is_set` and `always_set` say whether a variable has a value for
  certain where it is read. That is a question of ways through the code and
  not of kinds, so a kind alone never lets a back end leave out the test for a
  variable that is not set.
- `constant(name)` is the value of a global variable that is set once, to a
  number, a text or `true`; `direct(who, i)` the variable behind `module.name`.
- `fixed_lists()` has the global lists and byte lists that are made once and
  never grow or shrink. The back ends give their items a fixed place, so that
  an index is a multiplication and nothing has to be loaded first.
- `shorter(...)` gives the program once more, with constants in place of
  variables and two instructions that only back ends know. `SWITCH` stands
  for a row of tests that compare one variable with four numbers or more, when
  it certainly holds an Int, or with four texts or more, whatever it holds
  (`find` in `rows.omg` does not look for a shape: it follows the program once
  for each of them). `JOIN` and `SPLIT` stand for 2, 4 or 8 items of a byte list
  that are put together into a number or made of one. Every instruction stays
  where it was, and what nothing leads to any more becomes `NOP`.

- Behind the test of `x: Int` at the start of a proc x is an Int, whatever the
  callers give. Where they can give something else, `start` makes two variables
  of the parameter, in the program itself: `x`, which only the test looks at,
  and `__sure_x`, which everything after it works with. That is done for
  numbers, Bools and `Bytes`; a parameter that another proc captures stays one.

**Whoever adds a way for a value to get somewhere has to say so here.** A new
opcode without a case in `body()` makes it give up on the program (`lost`):
slow, but right. A new builtin counts as one that keeps what it is given and
gives anything back; `BUILTINS` and `READERS` say it more exactly. One that
*calls* a proc it is given needs a case next to `ffi_callback`. Everything
that is hidden from this analysis makes wrong code, which is what
`tests/kinds.sh` looks for: `tests/kinds/watch.omg` puts a test of what is said
behind every instruction, and the VM runs that. The fuzzer writes programs
for it with `--sure 1`.

One thing it takes for granted: a proc of a module is called through a text
only if that text is somewhere in the program as a whole. See
[known-issues.md](known-issues.md).

### Machine code: `src/backends/native-x64.omg`

Entry point `generate(program, runtime, target, source_path)` → list of
bytes, for one of the targets with machine code (`MACHINES` in omg.omg).

- `x_*`: the instruction encoder. `pp_*`: a pre-pass (stack depths in
  `pp_depths`, and/or/not patterns, jump threading). `rw_*`: raw mode,
  for the runtime — including zero-`libffi` raw-mode FFI intrinsics
  `__ffi_call` (Windows x64 ABI dispatch: 32-byte shadow space, dual
  `rcx..r9` + `xmm0..xmm3`, stack args 4..5), `__f64_to_f32` /
  `__f32_to_f64` (`f32` float conversions), and a 64-slot static
  callback trampoline table (`ffi_cb_tramp_0..63` + `ffi_cb_dispatch` +
  `__ffi_cb_addr` / `__ffi_cb_call_omg`, zero `libffi` and zero RWX/W^X
  JIT). `mg_*`: managed mode, for
  user programs. `elf_image`, `pe_image`: the file writers. `symbols()`:
  proc addresses, for profiling.
- **Debug information** (`omg --build --debug`): `debug_wanted(true, dir)`
  before `generate*` sets `x_debug`. Then `x_enter`/`x_leave` note where
  a frame is there and where not (`x_frames`), `gen_debug` notes each
  proc with its variables, and `elf_with_sections` adds the sections (without
  `--debug` only the names of the procs, and nothing for `omg foo.omg`), for
  Windows `pe_image` itself;
  [`dwarf.omg`](../../src/backends/dwarf.omg) writes what is in them and
  knows nothing of the rest. The code does not change, and neither does
  a build without it. A stub that makes a frame has to do it with
  `x_enter` and `x_leave` or `x_pop_frame`, or gdb loses its way there:
  `tests/gdb/stacks.py` checks that at 3000 instructions in a row, and
  for ARM through qemu-aarch64 and gdb-multiarch, for Windows in Wine with
  gdb-mingw-w64. On ARM the stack is x20
  and the way back begins in x30: `arm_state()`.
  `omg --build --steps` is that and `steps_wanted(true)`, for debuggers that
  stop at lines: no fast version of any proc (`mg_opt`) and nothing certain
  from `kinds.omg` (`kinds.forget()`), so every variable has its slot, with
  its tag, `T_UNSET` at first, and is read from there each time. Rows of the
  line table where no statement begins (code for rare cases behind a proc, a
  `return` that goes on after a `finally`) are marked as such (`mg_asides`).
  gdb's picture of a value is in `value_types()`: a change to the
  objects' layout (`core.omg`) has to go there and into
  `scripts/gdb-omg.py` and `scripts/lldb_omg.py`. In a program for macOS the sections are in
  a segment without an address, `__DWARF` (`macho.omg`), as Go does it, and not in a file of their own beside it.
- Managed values are two words (tag, payload). Tags:
  `T_INT 0, T_FLOAT 1, T_BOOL 2, T_NONE 3, T_UNSET 4`, heap tags from 8:
  `T_STR 8, T_LIST 9, T_DICT 10, T_CLOSURE 11, T_CELL 12, T_BYTES 13`.
  Heap objects are reference counted. Lists, dicts, closures and cells
  are "nodes" with pages of their own, so that `rt_collect` can find the
  ones that only hold each other. Most searches pass over old pages
  (`PAGE_AGE`): what a node in an old page holds counts as held from outside.
- A virtual operand stack keeps most values out of memory; Int
  arithmetic and comparisons are in line with a deferred call to the
  runtime as fallback; `return f(...)` replaces the frame.
- **Inline SSE2 float fast paths**: `TAG_FLOAT` arithmetic (`ADD`,
  `SUB`, `MUL`, `DIV`, `NEG`), comparisons (`EQ`, `NE`, `LT`, `LE`,
  `GT`, `GE`), `sqrt` (`SQRTSD`), and `int(float)` (`CVTTSD2SI` with
  range/NaN guard) execute inline using SSE2 scalar-double registers,
  with float-loop tracking (`mg_float_ranges`) avoiding unnecessary
  deopts in float-heavy loops. Non-finite/special
  cases and mixed types fall back cleanly to deferred runtime helpers.
- Every proc is compiled twice (`mg_body` runs `mg_run` twice): a fast
  version that guesses Int operands and in-range Int indexes, and the
  careful version. A wrong guess jumps (`mg_deopt`) to the same point
  in the careful version; loop heads can jump back. Of the careful
  version only what can be reached that way is written
  (`mg_find_live`). `mg_opt := false` turns the fast version
  off, which is the first thing to try when a built program misbehaves
  and the VM does not.
- **The top level is made in parts** (`mg_parts`). Its variables that no
  proc works with (`be.shared_globals`) are in its frame, as a proc's
  locals are, and its loops get two versions. What is between the loops is
  there once and without guesses, since it runs once and is long in a
  program of many modules (`mg_apart`). Both versions of a loop go on
  there, so behind a loop only that counts as known which was known before
  it of variables that it does not store into (`mg_part_facts`). Without a
  loop all variables of the top level are in the zero-filled section and
  there is nothing of this. Through C the same variables are locals of
  `omg_main()`, unless it has a `try`: `setjmp` would lose their values.
- **Variables of loops are in registers**, in the fast version only.
  `mg_facts` maps a frame slot to `[slot, tag, register]`: what the
  variable holds for certain, and where a copy of it is (-1: nowhere;
  16 and up: xmm). A register is only ever a *copy*: every assignment
  also goes to the frame, so the careful version, handlers, tracebacks
  and unwinding need to know nothing about registers. RBX and R12 to R15
  hold Ints, xmm10 to xmm15 Floats, xmm6 to xmm9 what an expression
  leaves on the way (the entry kind `VK_XMM`). Raw-mode code keeps all of
  them; a call of managed code keeps none (`mg_lose_regs`).
  - `mg_choose_homes` gives them out at the head of a loop, by how often
    the loop uses each variable (`mg_count_uses`, inner loops weigh 8
    times as much). `mg_heads` is what the head may rely on; every jump
    back tests and loads what is missing (`mg_back_checks`), and a jump
    into the loop goes to a place in front of it that does the same.
  - A variable that the loop stores something unknown into can be promised as
    well (`mg_find_soft`): the place in a program that an interpreter runs, the
    list that this is in. It has to be used as an Int, or as a list, and a turn
    has to read it before it stores into it (`mg_live_at`). Only a jump back
    where nobody knows what it holds tests it. In a loop that is often in its
    careful version one of these promises may be wrong: print `mg_loop_soft`.
  - `mg_tree` makes one jump through a table out of a tree of tests of a variable
    that is known to hold an Int there, as an interpreter written with
    `if op < 16 { if op < 8 {` has it. `tree` in `rows.omg` follows the program for
    ranges of numbers until it does something else. Only the fast version has the
    jump; the careful one still tests. What only the tests led to is left out
    (`mg_tests`), and where they lead becomes a label, also if it had none.
  - `mg_guess_kinds` guesses for a whole proc what is a Float and what
    an Int: forward from constants and operations, then backward from
    what a value is used for. A guess may be wrong; it is tested where
    it is used and costs a detour through the careful version. The
    constant that a variable starts with says nothing (`vague`) when it later
    gets values from lists and calls, and its items or its kind are asked for.
  - `mg_arith` and `mg_float_arith` compute straight into the register
    of a variable when the next instruction stores there; they do that
    store as well and set `mg_stored`, so `mg_run` skips it.
- **Lists, byte lists, dictionaries and texts** are all read with `a[i]`.
  [`sources.omg`](../../src/backends/sources.omg) says which of them the
  code should have first: it goes back from the use to where the value is
  made, over variables, parameters, fields, results and items. That is a
  guess as well. `mg_guess_seqs` asks it for every index in a proc, and a
  loop tests at its head what it reads in every turn, once for all turns.
  Where it knows of bytes and of something unknown, bytes are the guess.
- **`o.text := o.text + more`** (`mg_into`): the runtime gets the owner and the
  key with the operands, finds what is there now, and lets it grow when nobody
  else has it (`rt_add_into`). `mg_into` only decides what is worth asking.
- **A value that is only looked at has no count** (`mg_find_lent`): the one in the
  middle of `grid[y][x]`, `self.items[i]`, `length(o.name)` or `a[i].kind == k`.
  It is lent (`MG_LENT_ACC`, or not `owned` on the machine stack) if nothing between
  the instruction that takes it out and the one that looks at it can take it away from
  where it is, and if that is itself a variable or lent. A new instruction is taken
  for one that can, until it is in `MG_LOOKS`; a new builtin, until it is in
  `MG_LOOKING`. Whatever hands a value on, instead of looking at it, has to ask
  `mg_needs_drop` first, or go through `mg_take_owned`. Sometimes the runtime makes the
  value, as with a letter that is not ASCII: `.lend` gives that to `rt_keep_lent`,
  which has it until 16 others have come.
- **Ints that wait for the other operand are in R8 to R11** (`VK_REG`,
  given out by `mg_free_reg`), and arithmetic with a constant changes
  them there. Only the fast version does this. An instruction that can
  call the runtime and come back has to call `mg_park` first, which puts
  them on the machine stack. The runtime rarely touches R8 to R11, so a
  missing `mg_park` goes unnoticed for long: to look for one, let
  `x_call` overwrite these registers before every call.
- **What is certain** about a variable's kind is in `mg_sure` (a number
  whose tag is written once, at the start of the proc) and `mg_tags`; both
  come from `kinds.omg`, and both versions of a proc may rely on them.
- **Tests that cannot fail are left out.** `mg_ranges` and the third part
  of a `VK_REG` say between which numbers an Int lies, because it is a
  byte, or was masked, shifted or computed from such. No overflow test
  is written where the result fits for certain, and no test for 0 to 255
  when it goes into a byte list. Ranges are forgotten at every label. In
  `s[i + 2]` the test of the index finds the overflow too
  (`mg_goes_into_list`).
- **Variables that never hold anything with a count** (`mg_light`) are
  not released when they are stored to or when the proc ends. This one is
  no guess: whatever is not certain is not in there.
- **A place remembers where it found a field.** `a.b`, `a.b := v`,
  `a["b"]` and `a.b()` each have a word of their own (`mg_site`) with the
  number of the entry the name was in last time. The next time that entry
  is looked at first, and the name is compared by its address.
- **Objects have shapes** ([ADR 36](../adr/0036-objects-have-shapes.md)): a
  number in the dict (`D_CLASS`) for its class and its keys in their order.
  `a.b()` compares it with the one that its place has noted and calls the
  method that it noted with it; only otherwise `rt_method_prep` looks. Runtime
  code that changes the keys of a dict has to change the shape or end it
  (`SHAPE_NONE`), and what changes the methods of a class calls
  `rt_methods_changed`.
- **Several fields of one variable are found together**
  ([ADR 96](../adr/0096-fields-of-one-object-are-found-together.md)): every
  dict has a shape, not only objects, and `mg_find_groups` looks for fields that
  are read or set with nothing in between that could change the variable or
  take a key away. The first one compares the shape with what the place has
  noted (`mg_look_at`; `rt_fields_at` looks when it is a new one), the others take
  their entry from there (`mg_to_field`). A field that is not there has the offset
  -1 and goes the slow way. What a group may go across is in `MG_LOOKS`,
  `MG_LOOKING`, `MG_CHANGING` and `MG_GROUP_CALM`: nothing that runs code of the
  program.
- **Values with a count that go into a list or a field** are stored after the
  body (`mg_store_counted`, `mg_set_counted`), without the runtime's help
  when the place is there: `mg_swap_in` puts the new one in and `.swap`, one
  of the four pieces of `gen_stubs`, gives back the old one.
- **`type_of(x) == 3`** and the like is a test of the tag (`mg_compare_kind`),
  and the fast version knows the kind of the variable afterwards. Where the
  number itself is wanted it is computed from the tag (`mg_kind_of`). The JavaScript
  engine of the browser asks this for both operands of nearly everything.
- **Division by a constant** is a multiplication and a shift
  (`mg_div_const`, and `rw_div_magic` in raw mode).
- **Keys of dicts are found by code written by hand** (`gen_lookup`): `.find`
  for the runtime (`__dict_find`), `.index` and `.has` for `a[b]` and
  `has_key()` in programs, `.get` for `a[b] ?? c`, `.store` for `a[b] := c`
  where the key is there. They leave the registers of variables alone, and
  what is rare they hand to the procs of `core.omg` that can do all of it
  (`rt_index`, `bi_has_key`): both have to agree on what a dict looks like. How
  wide the numbers in an index are is in two masks of the dict (`rt_index_put`), so
  that this code need not ask.
- **`a[b] ?? c` with a key in a variable is one search** (`mg_get_or`), though the bytecode
  asks first and takes then: `.get` says `TAG_ABSENT` where there is nothing.
- **A dict that is written out**, `{"x": 1, "y": f()}`, is made in one step from a
  pattern that its place keeps after the first time (`rt_dict_made`): the room, the
  index, and the hashes of the keys are known then. It gets room for an eighth more
  than is written; any other dict grows from 4 entries to 8, 16 and so on.
- **Lists are made and given back without `rt_alloc()`** while there are free
  pieces of their size: `rt_quick()` says up to which size, `rt_take()` and
  `rt_give()` do it. The memory tests set `rt_quick()` to 0, so that all of it
  goes through the checked `rt_alloc()`.
- **Objects are made and small values let go of by code written by hand, too** ([ADR 132](../adr/0132-objects-without-the-runtime.md)):
  `.object`, `.add` and `.free` in `gen_lookup`. They know what a node, an entry and the lists of
  free blocks look like, as `rt_dict_build`, `rt_store_attr_at` and `rt_destroy` do. The memory tests turn
  them off with `rt_made_by_hand` and `rt_by_hand`. `a.x := v` notes at its place what `.add` needs;
  its value has to be somewhere else than in R8 to R11.
- `BUILTIN name` calls the runtime proc `bi_<name>` (or
  `bi_<name>_<argc>`), found by name: nothing per builtin lives here.
- Output is position independent with no relocations, and the system puts it
  somewhere else each time ([ADR 40](../adr/0040-programs-anywhere-in-memory.md)):
  only distances may get into code and data, never an address. 64 MiB stack.
  Linux: raw syscalls, no libc, a static ELF file. A program with
  `ffi_open` or `ffi_sym` in its bytecode (`uses_libraries`) becomes a
  dynamic one instead (`elf_dynamic`): the dynamic linker writes the
  addresses of `dlopen`, `dlsym`, `dlclose`, `dlerror` and `exit` into
  `__sym("libraries")` before `_start`, and `os_ffi_*` call those. omg
  itself is static too, but has the same tables in its file, marked as unused.
  For such a program (run, interpreted or profiled) and for the REPL
  `start_with_libraries` marks them as used in a copy in memory, and `native_exec`
  becomes that: omg once more, with the same arguments. `executable_path()` is
  still the path of omg there.
  Windows: imports only the kernel32 and ws2_32 functions the program
  reaches (including `LoadLibraryW`, `GetProcAddress`, `FreeLibrary`,
  `HeapAlloc`, and `HeapFree` for full C FFI across all 10 builtins).
- Tracebacks and unwinding: nothing is recorded at run time; the
  frame-pointer chain is walked and return addresses looked up in
  tables in the image. `mg_fntab` also records each managed frame's
  parameter and local slot layout (`np`, `nslots`, `locals_base`), and
  `mg_held` for each call that can raise which entries of the machine
  stack hold a count, so that `rt_unwind_frames` in `core.omg` drops all
  that the unwound managed frames hold. New code in `mg_*` that calls a
  runtime proc which can raise says so with `mg_note_held` (`mg_helper`
  does it). A runtime proc borrows its arguments: when it raises they
  still belong to the caller, and what it made itself it has to drop first
  (`rt_path_error` for a path). `tests/regression/error_memory.omg` notices
  both mistakes.

### 64-bit ARM: `src/backends/arm64.omg`

The same back end with other instructions. All of `native-x64.omg` above the
encoder thinks in the registers, flags and addressing of x86-64; with `x_arm`
each `x_*` proc hands its work to the proc of that name here, which writes one
or two instructions of ARM for it. So every fast path, guess and stub exists
once. [ADR 0032](../adr/0032-machine-code-for-arm.md) says why.

- **Registers**: `REGS` maps the sixteen of x86-64. RSP is x20 and not the
  real `sp`, which has to be a multiple of 16 at every load and store and stays
  32 pages above it for signals (`apart`). x17, x15 and d17 are for in
  between and never live from one `x_*` to the next. x28 is where the zero-filled
  section begins (`GLOBALS`), from the start of the program on: a variable in its
  first 32 KB takes one instruction and not two. Whatever C or the system calls
  sets it anew (`start()`).
- **Flags**: ARM sets the carry the other way round after a subtraction and
  has no flags after most other instructions. `fl` knows what set them last,
  and `cond(cc)` turns a condition of x86-64 into one of ARM; one that cannot
  be answered is an internal error and not a wrong program. Code that comes
  together from several comparisons says `compared()`.
- **Calls**: `bl` leaves the return address in x30. `entry()`, the first
  instruction of what is called, puts it where x86-64 has it, so frames and
  tracebacks look the same. `x_begin(label)` and not `x_bind` for whatever is
  called; `leaf()` for small pieces that keep it in x30; `go_on()` for a tail
  call. The linker of labels refuses all else.
- **Reach**: a conditional jump reaches 1 MB. `islands()` puts jumps in
  between where a proc is longer. Calls reach 128 MB.
- **Peepholes** look back at the last word: two pushes are `stp`, a frame and
  its return address too, a move before an operation or a load is folded into it.
  Two loads or stores side by side are `ldp` or `stp` (`both()`), a comparison with
  0 and a jump are `cbz` or `cbnz` (`branch()`), and `x_give(dst, src)` lets the
  instruction that has just made `src` make `dst`. Each notes the position behind
  the last word and what that word did; `bound()` forgets it all, because somebody
  may jump there. Never write `x_mov_rr` where `x_give` would do: say it when the
  other register is not needed any more.
- **Two addresses are kept** as long as nothing changes what they are made of:
  that of an item in x16 (`sum_base`), for its tag and then its value, and x29 less
  a multiple of 4096 in x14 (`lower()`), for variables more than 256 bytes down in
  a frame. `sum_after()` sees every word and forgets them in time.
- Longer pieces (copying, atomics) are words from an assembler:
  `tests/raw/check/arm64.s` is their source, and `raw.sh` compares. `CASES` in
  `arm64.omg` beside it has sequences for the peepholes, what they join and what
  they must leave alone.
- The numbers of system calls are those of x86-64 everywhere; `SYSCALLS` has
  ARM's. A call it does not have is -38.
- What x86-64 does by itself: `__sync_code` after code was written, `sdiv`
  that does not trap (`trap_zero`), and the order of writes between processors,
  which the runtime does not count on.

- Windows has a register for itself, x18, which nothing here uses, passes eight arguments in registers
  (`call_windows()`), and starts a thread for Ctrl-C and one for `--profile` (`thread_begins()`). Its stack is the
  one of the program: nobody writes below `sp` there but C, so `apart` is not needed. `WINDOWS` has the constants of
  windows.omg that are others than on x86-64, first of all where the registers are in a CONTEXT.

To test on x86-64: `qemu-user`, and for whole suites let the kernel start ARM
programs with it (binfmt_misc). `omg --build src/omg.omg bin/omg --target
linux-arm64` in a copy of the repository, then `tests/run.sh`.
Programs for Windows on ARM run in the arm64 build of Wine under `qemu-user`, slowly. `fork()` needs a wineserver that
is not emulated. GitHub has real ones: `windows-11-arm`.

### macOS: `src/backends/macho.omg` and `src/runtime/x64/macos.omg`

[ADR 0033](../adr/0033-machine-code-for-macos.md) has the reasons. `macho.omg`
writes the file with its signature, and has what is different for the runtime:

- `CONSTANTS`: constants of `linux.omg` that have another value. A name that
  is not in the runtime any more is an error.
- `route`: a call such as `os_sys3(SYS_OPENAT, ...)` becomes one of `mac_openat` in
  `macos.omg`, without trailing constants that this proc does not take. So a new
  system call in `linux.omg` needs a `mac_` proc, or a branch on `OS_MAC` around it;
  building a program that reaches one without stops with its name.
- `__ccall(function, a, b, c, d, e, f, variable)` calls a function of
  `libSystem`, whose address `__import("name")` is. The last word goes on the stack,
  where macOS has the arguments of functions such as `open` that take any number.
  An `int` comes back in half a register: `mac_int`.
- Signals: `gen_signal_stub` is what macOS calls; it saves what C expects to find
  unchanged and calls a proc of the runtime.

Structs are read by the places in Apple's headers. `tests/macos/machrun.c` has them
as C structs, with their sizes checked.

### The machine code runtime: `src/runtime/x64/`

`core.omg` (values, memory, strings, lists, dicts, errors), `float.omg`
(parsing and printing floats, x87 maths), `builtins.omg` (every
`bi_*` and `rt_bi_init`), `ciphers.omg` (what `std/crypto` stands on), `coroutines.omg` (procs with a stack of their
own that can stand still, for generators and tasks; the other back ends
and the VM have theirs, [as told here](../engineering/2026-12-29-tasks.md)), and one system layer, `linux.omg` (with
`macos.omg` on macOS) or `windows.omg` (`os_*` procs). They are joined (`runtime_parts` in `native-x64.omg`
says which, for everybody) and compiled on every
`--build` (about 0.1 s) in **raw mode**: one untagged 64-bit word per
value, wrapping arithmetic, UPPER_CASE top-level Int `alloc` as
constants, memory and system calls through reserved names (`__peek64`,
`__poke8`, `__memcpy`, `__syscall`, `__fadd`, `__f64_to_f32`,
`__f32_to_f64`, `__import`, `__wincallN`, `__ffi_call`,
`__ffi_cb_addr`, `__ffi_cb_call_omg`, ...), and no
lists, dicts, indexing, builtins, closures,
`emit` or `try`. A builtin receives each argument as two words (tag,
payload), returns the payload and sets the global `rt_tag`. A raw proc
may not have 500 or more locals. Its variables that are used most live in
registers, which [`homes.omg`](../../src/backends/homes.omg) gives out:
R8 to R10 to those that are not needed after any call, RBX and R12 to R15
to those that are worth keeping these for the caller (`WORTH`). A home is
the only place where such a variable is, so a pending expression refers to
it as `RK_VAR`, a register that may be read and not changed. Before that
[`inline.omg`](../../src/backends/inline.omg) puts small procs in place of
their calls (`MOST` instructions, `MOST_WORK` of them more than reading a
name), with their variables renamed (`name$3`), and `SETTLE` in front of a
body that changes anything: what was read before it has to be loaded by
then. [`rows.omg`](../../src/backends/rows.omg), which `kinds.omg` uses as
well, turns rows of tests of numbers into a `SWITCH`. An intrinsic such as
`__aes_there` is a whole loop, written by hand in
[`ciphers.omg`](../../src/backends/ciphers.omg) or
[`digests.omg`](../../src/backends/digests.omg) for both processors: it is
code of its own that is called, takes RDI, RSI, RCX and RDX, and may
change RAX, R11 and the first six vector registers (on ARM v0 to v5 and
v16 to v31) besides ([ADR 123](../adr/0123-secrets-in-constant-steps.md)). Only procs the
program reaches are linked. All the rules and intrinsics: [`docs/12-raw-mode.md`](../12-raw-mode.md).
`omg --build --raw` builds a program of your own in it (`generate_raw`);
`generate_bare` makes a kernel image.

`raw-c.omg` writes the same dialect as C, for other processors; its
intrinsics are in `src/runtime/raw_rt.h`. It has no front of its own: it
asks `raw_front` and `raw_proc` in `native-x64.omg`, which work out
constants and layouts and find mistakes for both.

### C: `src/backends/native-c.omg` + `src/runtime/omg_rt.h`

`generate(code, funcs, src_files, src_lines, runtime_header,
source_path)` writes one self-contained C file with `omg_rt.h` pasted
at the top. It is an optimizing, whole-program type-specializing back
end:

- **Types** come from `kinds.omg` alone: `ty_of` makes one of `TY_INT`,
  `TY_BOOL`, `TY_FLOAT`, `TY_BYTES`, `TY_INT_LIST`, `TY_FLOAT_LIST`,
  `TY_LIST` and `TY_ANY` of a set of kinds, `analyze_program` asks for every
  variable, parameter and result.
- **Direct-arity specialized functions (`omg_dN`)**: top-level procs
  without closure captures emit a specialized direct-arity C function
  `omg_dN` whose proven scalar parameters, return value, locals, and
  always-initialized globals are unboxed to `int64_t` (`TY_INT`),
  `double` (`TY_FLOAT`), or `int` (`TY_BOOL`), alongside a generic
  `OmgFn` wrapper `omg_pN` for indirect `CALL_VALUE` calls.
- **Scalar-temporary & borrowed-indexing fast emitter
  (`emit_body_fast`)**: tracks per-depth virtual slot kinds (`SK_INT`,
  `SK_BOOL`, `SK_FLOAT`, `SK_VAL`, and borrowed container slots
  `SK_BYTES_BORROW`, `SK_INTLIST_BORROW`, `SK_FLOATLIST_BORROW`,
  `SK_LIST_BORROW`) using depth-indexed scalar temporaries so hot loops
  and byte-list / homogeneous numeric-list indexing run with zero
  boxing and zero reference-count churn. Functions with `try`/`except`
  or dynamic features fall back to the classic `Value`-stack emitter
  (`emit_body_classic`), whose variables are in the proc's row, where a
  `longjmp` leaves them as they are.
- **Rows**: in a program with a `try`, what a proc owns is also on a second
  stack, from which an error gives it back
  ([what an error gives back](../06-runtime.md#what-an-error-gives-back)).
  An instruction that can raise calls `hold` in the fast emitter before it
  writes its C, or stands in `CLASSIC_FAILS`; a store to a variable is followed
  by `row_copy`. `tests/regression/error_memory.omg` shows what is forgotten.
- **Runtime parity**: `builtin_c_name` maps builtins to `omg_builtin_*`
  functions in `omg_rt.h`. Strings use length-tracked `OmgStr`
  (preserving embedded NUL bytes across strings, dicts, and I/O), and
  checked 64-bit integer arithmetic, exact int/float/NaN comparisons,
  full Unicode `chr`/`ascii`, and all 10 `ffi_*` builtins (zero-`libffi`
  ABI dispatch and pure-ISO-C 64-slot static callback trampoline pools
  supporting Windows x64, System V AMD64, and AArch64. Where whole numbers
  and fractions come in registers of their own, two procs for each slot take
  every signature; on Windows each signature with fractions needs procs of
  its own, and only the usual ones have them,
  using `LoadLibraryW` on Windows and `dlopen`/`dlsym`/`dlclose` with
  `-ldl` passed by `run_c_compiler` in `src/omg.omg` on POSIX) match the
  other back ends (`tests/ffi.sh` tests C FFI and `std/ffi` across VM,
  x86-64, `--target c`, and JS). Every heap object, strings included,
  starts with its reference count; `omg_dec` is what frees one (and
  `omg_collect` those that only hold each other), stores go
  through `omg_assign`, and string literals are static and not counted.
  Builtins borrow their arguments and the generated code drops them. Needs a GNU-compatible C compiler. It is the route for
  systems without machine code, and the bootstrap for them.

### JavaScript: `src/backends/native-js.omg` + `src/runtime/omg_rt.js`

`generate(...)` writes each body in three steps. `flow_of` finds the depth
of the operand stack and where jumps come from; `write_body` turns the
instructions into expressions and statements and the jumps into `if`,
`while` and `try` (a tree); `print_nodes` writes that out. Between two
statements nothing is left on the operand stack but literals and the
variables `_0`, `_1`, ... of its places, which is also where values are
when ways meet. `omg_place` (the number of an entry in `omg_places`) is only set
before something that can raise: an expression knows the place it needs (`X_FIRST`) and the one it leaves
(`X_LAST`). A proc as a value is an `OmgProc` of the runtime with its
cells; a proc called by its name is a plain call of its function. Runs
under node and in browsers.

An Int is a JavaScript Number from -(2^53 - 1) to 2^53 - 1, where that is
exact, and a BigInt beyond it: never the other way round, and never `-0`.
Whatever makes an Int has to keep to that (`omg_int_of(big)`,
`omg_check_i64`), or `===` between two equal Ints is false. A Float is an
`OmgFloat`, an object with the Number in it. What `kinds.omg` is certain
about needs less: `X_CAN` of an expression says what it can be, so that two
Numbers are compared with `<` and not by `omg_lt`; and a Float that is
known to be one stays a bare Number in expressions and variables (`X_RAW`,
`is_raw_variable`) until something needs a value of OMG (`as_value`). Bytes that
are put together or taken apart, and a row of tests that is a `switch`, come
from `kinds.shorter`, as for the C back end.

Of `(x << 25 | x >> 7) & 0xffffffff` nobody sees more than 32 bits, so
JavaScript's own operators do for all of it. `b.low` in `native-js.omg` has for
the text of an expression another one with only its low bits, and
`note_low_bits` puts that in its place when a mask of up to 32 bits comes. For
`+`, `-` and `*` these are functions of the runtime (`omg_low_mul` and others),
which still raise the error for what 64 bits are too few for.

Unicode code-point string operations and `chr`/`ascii` match the other
three back ends. No sockets, ptys, windows, sound, or C FFI (all 10 `ffi_*`
builtins raise a catchable `ValueError`); no tail calls but those of a
proc to itself. The web
bundles (`scripts/build-web.sh`: `src/browser/omg-web.omg` is compiler
+ VM, `omg-explorer.omg` adds the C and JS back ends) are the
toolchain itself compiled through this back end, so it must keep
working. The product site rewrites five `let` header lines of
`omg_rt.js`; `tests/web.sh` fails if they change.

## Fixed points the tests hold

- The compiler compiled and the compiler interpreted produce the same
  bytecode for the compiler's own source (`tests/parity.sh`).
- `scripts/build.sh` builds twice (the old `bin/omg` builds stage 1,
  stage 1 builds the result), and `tests/standalone.sh` checks that a
  further rebuild is byte-identical.
- `omg` writes the same `bin/omg` and `bin/omg.exe` in every folder and on
  every system (`tests/rebuild.sh`), because the table of source files has
  names from the program's own folder (`names_for_others` in
  `compiler.omg`) wherever the output is kept.

## Debugging a wrong answer

1. Run it on the VM: `bin/omg --vm f.omg`. If the VM is right and a build is
   wrong, the bug is in a back end or its runtime.
2. `bin/omg --disasm f.omg` shows the bytecode.
3. Compare all four ways (script in
   [writing-programs.md](writing-programs.md#checking-a-program-on-every-back-end)).
4. For x64-only bugs, rebuild `omg` with `mg_opt := false` in a scratch
   copy to see whether the fast version is at fault.
5. `bin/omg --emit-c f.omg f.c` gives readable C for the same program.
6. More in [`docs/07-debugging.md`](../07-debugging.md).
