#!/bin/bash
# Tests for OMG's native C Foreign Function Interface:
#   - raw FFI builtins (`ffi_open`, `ffi_sym`, `ffi_call`, `ffi_close`,
#     `ffi_alloc`, `ffi_free`, `ffi_read`, `ffi_write`,
#     `ffi_callback`, `ffi_callback_free`)
#   - `std/ffi.omg` OOP wrapper (`Library`, `Buffer`, `Struct`, `StructInstance`, `Callback`)
#   - live calls & callbacks into freshly compiled C shared libraries (`.dll` / `.so`) and `qsort`
#   - `examples/ffi_demo.omg` & `examples/win32_window.omg` end-to-end showcases
#   - `SystemError.Unsupported` in JavaScript output and, on Linux, on the VM.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

FFI_CC="$(omg_c_compiler)"
FFI_DEFAULT_TARGET="$(omg_default_target)"
FFI_HAS_NODE=""
command -v node >/dev/null 2>&1 && FFI_HAS_NODE=1

# Can programs that omg makes without a C compiler load libraries here?
FFI_LIBRARIES=1
if omg_linux; then
    FFI_LIBRARIES=""
    case "$FFI_DEFAULT_TARGET" in
        *-x64) ffi_linkers="/lib64/ld-linux-x86-64.so.2 /lib/ld-musl-x86_64.so.1" ;;
        *) ffi_linkers="/lib/ld-linux-aarch64.so.1 /lib/ld-musl-aarch64.so.1" ;;
    esac
    for f in $ffi_linkers; do [ -e "$f" ] && FFI_LIBRARIES=1; done
fi

ffi_norm() {
    tr -d '\r'
}

ffi_run_bin() {
    local bin="$1"
    shift
    if [ -n "$OMG_WINDOWS" ] && [ -x "$bin.exe" ]; then
        "$bin.exe" "$@"
    else
        "$bin" "$@"
    fi
}

# Run an OMG program across VM, native `--build`, and `--build --target c`
# (when a C compiler is available and default target isn't already `c`).
ffi_assert_native_paths() {
    local name="$1" src="$2" expected="$3"
    shift 3
    local stem got rc problems=""
    stem="$TMPDIR_TEST/$(basename "$src" .omg)"

    got=$("$OMG_NATIVE" --vm "$src" "$@" 2>&1); rc=$?
    got=$(printf '%s' "$got" | ffi_norm)
    if [ "$rc" != 0 ] || [ "$got" != "$expected" ]; then
        problems="$problems
      interpreted (rc=$rc): $(printf '%q' "$got")"
    fi

    if "$OMG_NATIVE" --build "$src" "$stem-built" >/dev/null 2>&1; then
        got=$(ffi_run_bin "$stem-built" "$@" 2>&1); rc=$?
        got=$(printf '%s' "$got" | ffi_norm)
        if [ "$rc" != 0 ] || [ "$got" != "$expected" ]; then
            problems="$problems
      built (rc=$rc):       $(printf '%q' "$got")"
        fi
    else
        problems="$problems
      built:                failed to compile"
    fi

    if [ -n "$FFI_CC" ] && [ "$FFI_DEFAULT_TARGET" != "c" ]; then
        if "$OMG_NATIVE" --build "$src" "$stem-viac" --target c >/dev/null 2>&1; then
            got=$(ffi_run_bin "$stem-viac" "$@" 2>&1); rc=$?
            got=$(printf '%s' "$got" | ffi_norm)
            if [ "$rc" != 0 ] || [ "$got" != "$expected" ]; then
                problems="$problems
      through C (rc=$rc):   $(printf '%q' "$got")"
            fi
        else
            problems="$problems
      through C:            failed to compile"
        fi
    fi

    if [ -z "$problems" ]; then
        pass "$name"
    else
        fail "$name" "expected:             $(printf '%q' "$expected")$problems"
    fi
}

# Can they load what the C compiler here makes? On Windows on ARM that may be one for
# x86-64, whose programs run there as well.
FFI_OWN_LIBRARIES="$FFI_LIBRARIES"
if [ "$FFI_DEFAULT_TARGET" = windows-arm64 ] && [ -n "$FFI_CC" ]; then
    case "$("$FFI_CC" -dumpmachine 2>/dev/null)" in aarch64*) ;; *) FFI_OWN_LIBRARIES="" ;; esac
fi

# Run a program that calls `ffi_open` across every backend that supports
# dynamic library loading on this host:
#   - Windows x64: VM, native x64 `--build`, and `--target c` (if CC present)
#   - Linux x64: run as machine code, native `--build`, and `--target c` (if CC present)
#   - macOS / C-built omg: VM and `--build` (which uses C)
ffi_assert_dl_paths() {
    local name="$1" src="$2" expected="$3"
    shift 3
    local stem got rc problems="" ran=0
    stem="$TMPDIR_TEST/$(basename "$src" .omg)"

    if [ -n "$FFI_LIBRARIES" ]; then
        ran=1
        local how
        for how in "" --vm; do
            got=$("$OMG_NATIVE" $how "$src" "$@" 2>&1); rc=$?
            got=$(printf '%s' "$got" | ffi_norm)
            if [ "$rc" != 0 ] || [ "$got" != "$expected" ]; then
                problems="$problems
      run${how:+ with $how} (rc=$rc): $(printf '%q' "$got")"
            fi
        done

        if "$OMG_NATIVE" --build "$src" "$stem-built" >/dev/null 2>&1; then
            got=$(ffi_run_bin "$stem-built" "$@" 2>&1); rc=$?
            got=$(printf '%s' "$got" | ffi_norm)
            if [ "$rc" != 0 ] || [ "$got" != "$expected" ]; then
                problems="$problems
      built (rc=$rc):       $(printf '%q' "$got")"
            fi
        else
            problems="$problems
      built:                failed to compile"
        fi
    fi

    if [ -n "$FFI_CC" ] && [ "$FFI_DEFAULT_TARGET" != "c" ]; then
        ran=1
        if "$OMG_NATIVE" --build "$src" "$stem-viac" --target c >/dev/null 2>&1; then
            got=$(ffi_run_bin "$stem-viac" "$@" 2>&1); rc=$?
            got=$(printf '%s' "$got" | ffi_norm)
            if [ "$rc" != 0 ] || [ "$got" != "$expected" ]; then
                problems="$problems
      through C (rc=$rc):   $(printf '%q' "$got")"
            fi
        else
            problems="$problems
      through C:            failed to compile"
        fi
    fi

    if [ "$ran" = 0 ]; then
        echo "  skip  $name (no C library here)"
    elif [ -z "$problems" ]; then
        pass "$name"
    else
        fail "$name" "expected:             $(printf '%q' "$expected")$problems"
    fi
}

section "FFI: raw memory builtins (ffi_alloc / ffi_read / ffi_write / ffi_free)"

cat > "$TMPDIR_TEST/ffi_mem_scalars.omg" <<'EOF'
;;;omg
proc is_bytes(x) {
    alloc c := x[0:0]
    try {
        append(c, 256)
    } except {
        return true
    }
    return false
}

alloc p := ffi_alloc(128)
facts p != 0

# Fresh allocation is zero-initialized.
alloc z := ffi_read(p, 8, 0)
emit is_bytes(z)
emit z

# Signed & unsigned integer types across aligned offsets.
ffi_write(p, "i8", 0, -128)
ffi_write(p, "u8", 1, 255)
ffi_write(p, "i16", 2, -32768)
ffi_write(p, "u16", 4, 65535)
ffi_write(p, "i32", 8, -2147483648)
ffi_write(p, "u32", 12, 4294967295)
ffi_write(p, "i64", 16, -9000000000000000000)
ffi_write(p, "u64", 24, 0x1122334455667788)

alloc ri8 := ffi_read(p, "i8", 0)
alloc ru8 := ffi_read(p, "u8", 1)
alloc ri16 := ffi_read(p, "i16", 2)
alloc ru16 := ffi_read(p, "u16", 4)
alloc ri32 := ffi_read(p, "i32", 8)
alloc ru32 := ffi_read(p, "u32", 12)
alloc ri64 := ffi_read(p, "i64", 16)
alloc ru64 := ffi_read(p, "u64", 24)
emit f"{ri8} {ru8}"
emit f"{ri16} {ru16}"
emit f"{ri32} {ru32}"
emit f"{ri64} {ru64}"

# Floats (f32 and f64), including int-to-float coercion.
ffi_write(p, "f32", 32, 3.5)
ffi_write(p, "f32", 36, -7)
ffi_write(p, "f64", 40, 3.141592653589793)
ffi_write(p, "f64", 48, -42)
alloc rf32a := ffi_read(p, "f32", 32)
alloc rf32b := ffi_read(p, "f32", 36)
alloc rf64a := ffi_read(p, "f64", 40)
alloc rf64b := ffi_read(p, "f64", 48)
emit f"{rf32a} {rf32b} {rf64a} {rf64b}"

# Pointer field (real address and none -> 0).
ffi_write(p, "ptr", 56, p)
emit ffi_read(p, "ptr", 56) == p
ffi_write(p, "ptr", 56, none)
emit ffi_read(p, "ptr", 56)

# C strings (ASCII, UTF-8, empty).
ffi_write(p, "cstr", 64, "héllo 世界")
emit ffi_read(p, "cstr", 64)
ffi_write(p, "cstr", 96, "")
emit length(ffi_read(p, "cstr", 96))

# Raw byte slices (write & read, including 0-byte read).
ffi_write(p, "bytes", 104, to_bytes([0, 1, 127, 255]))
alloc rb := ffi_read(p, 4, 104)
emit is_bytes(rb)
emit rb
alloc rb0 := ffi_read(p, 0, 104)
emit is_bytes(rb0)
emit length(rb0)

# Safe no-ops for null free/close.
emit ffi_free(0) == none
emit ffi_close(0) == none

# Reflective call_builtin dispatch.
alloc p2 := call_builtin("ffi_alloc", [16])
call_builtin("ffi_write", [p2, "i32", 4, 98765])
emit call_builtin("ffi_read", [p2, "i32", 4])
call_builtin("ffi_free", [p2])

ffi_free(p)
EOF

ffi_assert_native_paths "ffi_alloc/read/write/free across all types and offsets" \
    "$TMPDIR_TEST/ffi_mem_scalars.omg" \
    "true
[0, 0, 0, 0, 0, 0, 0, 0]
-128 255
-32768 65535
-2147483648 4294967295
-9000000000000000000 1234605616436508552
3.5 -7.0 3.141592653589793 -42.0
true
0
héllo 世界
0
true
[0, 1, 127, 255]
true
0
true
true
98765"

cat > "$TMPDIR_TEST/ffi_mem_errors.omg" <<'EOF'
;;;omg
proc err_kind(e) {
    alloc i := str_find(e, ":")
    if i < 0 { return e }
    return e[0:i]
}

proc check(f) {
    try {
        f()
        emit "no-error"
    } except e {
        emit err_kind(e)
    }
}

alloc p := ffi_alloc(32)
try {
    check(proc() { ffi_alloc(0) })
    check(proc() { ffi_alloc(-8) })
    check(proc() { ffi_alloc("8") })
    check(proc() { ffi_free("0") })
    check(proc() { ffi_close("0") })
    check(proc() { ffi_read(0, "i32", 0) })
    check(proc() { ffi_read(p, "i32", -1) })
    check(proc() { ffi_read(p, "bogus", 0) })
    check(proc() { ffi_read(p, -1, 0) })
    check(proc() { ffi_read("p", "i32", 0) })
    check(proc() { ffi_write(0, "i32", 0, 1) })
    check(proc() { ffi_write(p, "i32", -1, 1) })
    check(proc() { ffi_write(p, "bogus", 0, 1) })
    check(proc() { ffi_write(p, "i32", 0, "nope") })
    check(proc() { ffi_write(p, "bytes", 0, [1, 2, 3]) })
    check(proc() { ffi_write(p, "cstr", 0, "a\0b") })
    check(proc() { ffi_open("") })
    check(proc() { ffi_open("a\0b") })
    check(proc() { ffi_open(42) })
    check(proc() { ffi_sym(0, "x") })
    check(proc() { ffi_sym(1, "") })
    check(proc() { ffi_sym("h", "x") })
    check(proc() { ffi_call(0, "void:", []) })
    check(proc() { ffi_call("f", "void:", []) })
} finally {
    ffi_free(p)
}
EOF

ffi_assert_native_paths "FFI builtins reject bad types, null pointers, negative sizes/offsets, and NULs" \
    "$TMPDIR_TEST/ffi_mem_errors.omg" \
    "ValueError
ValueError
TypeError
TypeError
TypeError
ValueError
ValueError
ValueError
ValueError
TypeError
ValueError
ValueError
ValueError
TypeError
TypeError
ValueError
ValueError
ValueError
TypeError
ValueError
ValueError
TypeError
ValueError
TypeError"

section "FFI: JavaScript backend (all 10 builtins raise SystemError.Unsupported)"

if [ -n "$FFI_HAS_NODE" ]; then
    cat > "$TMPDIR_TEST/ffi_js_errors.omg" <<'EOF'
;;;omg
proc err_kind(e) {
    alloc i := str_find(e, ":")
    if i < 0 { return e }
    return e[0:i]
}

proc check(f) {
    try {
        f()
        emit "no-error"
    } except e {
        emit err_kind(e)
    }
}

check(proc() { ffi_open("libc.so.6") })
check(proc() { ffi_sym(1, "strlen") })
check(proc() { ffi_call(1, "void:", []) })
check(proc() { ffi_close(1) })
check(proc() { ffi_alloc(16) })
check(proc() { ffi_free(1) })
check(proc() { ffi_read(1, "i32", 0) })
check(proc() { ffi_write(1, "i32", 0, 42) })
check(proc() { ffi_callback("void:", proc() { return none }) })
check(proc() { ffi_callback_free(1) })
EOF
    if "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/ffi_js_errors.omg" "$TMPDIR_TEST/ffi_js_errors.js" >/dev/null 2>&1; then
        js_got=$(node "$TMPDIR_TEST/ffi_js_errors.js" 2>&1 | ffi_norm)
        assert_eq "JS backend raises SystemError.Unsupported for all 10 ffi_* builtins" \
            "SystemError.Unsupported
SystemError.Unsupported
SystemError.Unsupported
SystemError.Unsupported
SystemError.Unsupported
SystemError.Unsupported
SystemError.Unsupported
SystemError.Unsupported
SystemError.Unsupported
SystemError.Unsupported" "$js_got"
    else
        fail "JS backend emit-js for ffi_js_errors.omg" "failed to emit JS"
    fi

    cat > "$TMPDIR_TEST/ffi_js_stdlib.omg" <<'EOF'
;;;omg
import "std/ffi" as ffi
emit ffi.sizeof("f64")
emit ffi.alignof("u32")
emit ffi.sig_arity("f64:i32,f64,ptr")
alloc S := ffi.Struct([["a", "u8"], ["b", "u32"], ["c", "f64"], ["d", "i16"]])
alloc oa := S.offset_of("a")
alloc ob := S.offset_of("b")
alloc oc := S.offset_of("c")
alloc od := S.offset_of("d")
emit f"{oa},{ob},{oc},{od} align={S.align} size={S.size}"
EOF
    if "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/ffi_js_stdlib.omg" "$TMPDIR_TEST/ffi_js_stdlib.js" >/dev/null 2>&1; then
        js_got=$(node "$TMPDIR_TEST/ffi_js_stdlib.js" 2>&1 | ffi_norm)
        assert_eq "JS backend imports std/ffi and computes ABI sizes/layouts cleanly" \
            "8
4
3
0,4,8,16 align=8 size=24" "$js_got"
    else
        fail "JS backend emit-js for std/ffi.omg" "failed to emit JS"
    fi
else
    echo "  skip  JS backend FFI checks (node not installed)"
fi

section "FFI: std/ffi.omg (sizeof/alignof, sig_arity, Buffer, Struct, StructInstance)"

cat > "$TMPDIR_TEST/ffi_stdlib_mem.omg" <<'EOF'
;;;omg
import "std/ffi" as ffi

proc err_kind(e) {
    alloc i := str_find(e, ":")
    if i < 0 { return e }
    return e[0:i]
}

proc check(f) {
    try {
        f()
        emit "no-error"
    } except e {
        emit err_kind(e)
    }
}

# 1. sizeof & alignof for all 12 scalar types
alloc kinds := ["i8", "u8", "i16", "u16", "i32", "u32", "f32", "i64", "u64", "f64", "ptr", "str"]
alloc sizes := [ffi.sizeof(k) for k in kinds]
alloc aligns := [ffi.alignof(k) for k in kinds]
emit sizes
emit aligns == sizes
check(proc() { ffi.sizeof("void") })
check(proc() { ffi.alignof(123) })

# 2. sig_arity valid & invalid cases
emit [
    ffi.sig_arity("void:"),
    ffi.sig_arity("i32:   "),
    ffi.sig_arity("i32:i32"),
    ffi.sig_arity("f64:f64,f64"),
    ffi.sig_arity("i64: i8 , u16 , i32 , f32 , f64 , ptr "),
]
check(proc() { ffi.sig_arity("no_colon") })
check(proc() { ffi.sig_arity("bad:i32") })
check(proc() { ffi.sig_arity("i32:void") })
check(proc() { ffi.sig_arity("i32:i32,") })
check(proc() { ffi.sig_arity(99) })

# 3. Buffer round-trips, empty bytes, UTF-8 cstr, lifecycle
alloc b1 := ffi.from_bytes(to_bytes([10, 20, 30, 40]))
emit b1 is ffi.Buffer
emit b1.size
emit b1.bytes()
b1.write("u16", 0, 0x1234)
emit b1.read("u16", 0)
b1.free()
b1.free()
emit b1.freed
check(proc() { b1.read("u8", 0) })
check(proc() { b1.write("u8", 0, 1) })
check(proc() { b1.bytes() })
check(proc() { b1.cstr() })

alloc b_empty := ffi.Buffer.from_bytes(to_bytes(""))
emit b_empty.size
emit length(b_empty.bytes())
b_empty.free()

alloc b_str := ffi.from_cstr("café 🚀")
emit b_str.cstr()
b_str.free()
check(proc() { ffi.from_cstr("a\0b") })

# 3b. UTF-16LE wide strings (Buffer.from_wstr / ffi.from_wstr / wstr())
alloc bw_ascii := ffi.from_wstr("Win32")
emit bw_ascii.size
emit bw_ascii.bytes()
emit bw_ascii.wstr()
bw_ascii.free()
check(proc() { bw_ascii.wstr() })

alloc bw_empty := ffi.Buffer.from_wstr("")
emit bw_empty.size
emit bw_empty.bytes()
emit length(bw_empty.wstr())
bw_empty.free()

alloc bw_uni := ffi.from_wstr("café 🚀")
emit bw_uni.wstr()
bw_uni.free()
check(proc() { ffi.from_wstr("a\0b") })
check(proc() { ffi.from_wstr(123) })

# 4. Mixed-alignment C Struct layout & StructInstance
alloc Rec := ffi.struct_def([
    ["tag", "u8"],
    ["count", "u32"],
    ["ratio", "f64"],
    ["flag", "i16"],
])
emit Rec is ffi.Struct
emit [Rec.offset_of("tag"), Rec.offset_of("count"), Rec.offset_of("ratio"), Rec.offset_of("flag")]
emit f"align={Rec.align} size={Rec.size}"
check(proc() { Rec.offset_of("missing") })

alloc r := Rec()
emit r is ffi.StructInstance
r.set("tag", 200)
r.set("count", 123456)
r.set("ratio", 1.5)
r.set("flag", -321)
emit r.to_dict()
r.free()
r.free()
check(proc() { r.get("tag") })
check(proc() { r.set("tag", 1) })
check(proc() { r.to_dict() })

# 5. Inline arrays (u8[6] + i32[3] + f64[2]) + str pointer field + wrap()
alloc Packet := ffi.Struct([
    ["hdr", "u16"],
    ["raw", "u8", 6],
    ["nums", "i32", 3],
    ["vec", "f64", 2],
    ["label", "str"],
])
emit [
    Packet.offset_of("hdr"),
    Packet.offset_of("raw"),
    Packet.offset_of("nums"),
    Packet.offset_of("vec"),
    Packet.offset_of("label"),
    Packet.align,
    Packet.size,
]

alloc raw_buf := ffi.buffer(Packet.size)
alloc lbl_buf := ffi.from_cstr("sensor-A")
alloc pkt := Packet.wrap(raw_buf.ptr)
try {
    pkt.set("hdr", 0xABCD)
    pkt.set("raw", to_bytes([1, 2, 3, 4, 5, 6]))
    emit pkt.get("raw")
    # Shorter write zero-pads the tail.
    pkt.set("raw", to_bytes([9, 8]))
    emit pkt.get("raw")
    pkt.set("nums", [-10, 20, 300])
    pkt.set("vec", [0.5, -2.25])
    emit pkt.get("label") == none
    pkt.set("label", lbl_buf.ptr)
    emit pkt.to_dict()
    check(proc() { pkt.set("raw", to_bytes([1, 2, 3, 4, 5, 6, 7])) })
    check(proc() { pkt.set("nums", [1, 2, 3, 4]) })
} finally {
    # Non-owning free does not free raw_buf!
    pkt.free()
}
emit raw_buf.read("u16", 0) == 0xABCD
lbl_buf.free()
raw_buf.free()

# 6. Struct validation & empty struct edge cases
alloc Empty := ffi.Struct([])
emit f"empty align={Empty.align} size={Empty.size}"
alloc ei := Empty.allocate()
emit ei.to_dict()
ei.free()
check(proc() { Empty.wrap(0) })
check(proc() { Empty.wrap("bad") })
check(proc() { ffi.Struct([["x", "i32"], ["x", "u32"]]) })
check(proc() { ffi.Struct([["", "i32"]]) })
check(proc() { ffi.Struct([["a", "i32", 0]]) })
check(proc() { ffi.Struct([["a", "nope"]]) })
check(proc() { ffi.Struct([["a"]]) })
EOF

ffi_assert_native_paths "std/ffi sizeof/alignof, sig_arity, Buffer, Struct ABI & arrays" \
    "$TMPDIR_TEST/ffi_stdlib_mem.omg" \
    "[1, 1, 2, 2, 4, 4, 4, 8, 8, 8, 8, 8]
true
ValueError
TypeError
[0, 0, 1, 2, 6]
ValueError
ValueError
ValueError
ValueError
TypeError
true
4
[10, 20, 30, 40]
4660
true
ValueError
ValueError
ValueError
ValueError
0
0
café 🚀
ValueError
12
[87, 0, 105, 0, 110, 0, 51, 0, 50, 0, 0, 0]
Win32
ValueError
2
[0, 0]
0
café 🚀
ValueError
TypeError
true
[0, 4, 8, 16]
align=8 size=24
KeyError
true
{tag: 200, count: 123456, ratio: 1.5, flag: -321}
ValueError
ValueError
ValueError
[0, 2, 8, 24, 40, 8, 48]
[1, 2, 3, 4, 5, 6]
[9, 8, 0, 0, 0, 0]
true
{hdr: 43981, raw: [9, 8, 0, 0, 0, 0], nums: [-10, 20, 300], vec: [0.5, -2.25], label: \"sensor-A\"}
ValueError
ValueError
true
empty align=1 size=0
{}
ValueError
TypeError
ValueError
ValueError
ValueError
ValueError
ValueError"

FFI_LIBC=""
case "$FFI_DEFAULT_TARGET" in
    linux-*) FFI_LIBC=libc.so.6 ;;
    macos-*) FFI_LIBC=/usr/lib/libSystem.B.dylib ;;
esac
if [ -n "$FFI_LIBC" ]; then
    section "FFI: the C library of the system, without a C compiler"
    sed "s#LIBC#$FFI_LIBC#" > "$TMPDIR_TEST/ffi_libc.omg" <<'EOF'
;;;omg
proc err_kind(e) {
    alloc i := str_find(e, ":")
    if i < 0 { return e }
    return e[0:i]
}
alloc libc := none
try {
    libc := ffi_open("LIBC")
} except e {
    emit err_kind(e)
    exit(4)
}
emit ffi_call(ffi_sym(libc, "strlen"), "i64:str", ["hello"])
# What C prints stays between the lines around it, in a pipe as well.
emit "before"
ffi_call(ffi_sym(libc, "puts"), "i32:str", ["from C"])
emit "after"
try { ffi_open("libnot-there.so") } except e { emit e[0:length("SystemError: ffi_open: cannot load 'libnot-there.so': ")] }
try { ffi_sym(libc, "not_there") } except e { emit err_kind(e) }
emit [length(args), args[-1]]
# What is left in C's buffers is written when the program ends.
ffi_call(ffi_sym(libc, "printf"), "i32:str", ["the end"])
if args[-1] == "panic" { panic("oh") }
exit(3)
EOF
    ffi_wanted="5
before
from C
after
SystemError: ffi_open: cannot load 'libnot-there.so': 
SystemError.NotFound
[2, \"one\"]
the end 3"
    if [ -n "$FFI_LIBRARIES" ]; then
        got=$("$OMG_NATIVE" "$TMPDIR_TEST/ffi_libc.omg" one 2>&1; echo " $?")
        assert_eq "libc in a program that omg runs" "$ffi_wanted" "$got"
        "$OMG_NATIVE" --build "$TMPDIR_TEST/ffi_libc.omg" "$TMPDIR_TEST/ffi_libc" >/dev/null 2>&1
        got=$("$TMPDIR_TEST/ffi_libc" one 2>&1; echo " $?")
        assert_eq "libc in an executable" "$ffi_wanted" "$got"
        if omg_linux; then
            "$OMG_NATIVE" --build --debug "$TMPDIR_TEST/ffi_libc.omg" "$TMPDIR_TEST/ffi_libc_debug" >/dev/null 2>&1
            got=$("$TMPDIR_TEST/ffi_libc_debug" one 2>&1; echo " $?")
            assert_eq "libc in an executable with debug information" "$ffi_wanted" "$got"
        fi
        got=$("$OMG_NATIVE" --vm "$TMPDIR_TEST/ffi_libc.omg" one 2>&1; echo " $?")
        assert_eq "libc on the VM" "$ffi_wanted" "$got"
        "$OMG_NATIVE" --compile "$TMPDIR_TEST/ffi_libc.omg" "$TMPDIR_TEST/ffi_libc.omgb"
        got=$("$OMG_NATIVE" --vm "$TMPDIR_TEST/ffi_libc.omgb" one 2>&1; echo " $?")
        assert_eq "libc on the VM, compiled before" "$ffi_wanted" "$got"
        # On Linux omg becomes another program for that, which has no file. A
        # program that starts itself again asks for this path all the same.
        got=$(printf 'alloc h := ffi_open("%s")\nh != none\nexecutable_path()\n' "$FFI_LIBC" | "$OMG_NATIVE" 2>&1 | grep '^>>>' | sed 's/^\(>>> \)*//' | sed 1q)
        assert_eq "a library in the REPL" "true" "$got"
        if omg_linux; then
            got=$(printf 'executable_path()\n' | "$OMG_NATIVE" 2>&1 | grep '^>>> "' | tr -d '">')
            assert_eq "where omg is, asked in the REPL" " $("$OMG_NATIVE" -e 'emit executable_path()')" "$got"
            got=$("$OMG_NATIVE" -e 'if false { ffi_open("x") } emit executable_path()')
            assert_eq "where omg is, asked beside a library" "$("$OMG_NATIVE" -e 'emit executable_path()')" "$got"
        fi
        if [ "$FFI_DEFAULT_TARGET" = linux-x64 ] || [ "$FFI_DEFAULT_TARGET" = windows-x64 ]; then
            got=$("$OMG_NATIVE" --profile "$TMPDIR_TEST/ffi_libc.omg" one 2>/dev/null; echo " $?")
            assert_eq "libc in a program that is profiled" "$ffi_wanted" "$got"
        fi
        got=$("$TMPDIR_TEST/ffi_libc" panic 2>/dev/null | tail -1; echo " ${PIPESTATUS[0]}")
        assert_eq "C's buffers are written after an error too" "the end 1" "$got"
    else
        got=$("$OMG_NATIVE" "$TMPDIR_TEST/ffi_libc.omg" 2>&1; echo " $?")
        assert_eq "no C library here: an error that can be caught" "SystemError.Unsupported
 4" "$got"
    fi
fi

if omg_linux; then
    # A program that loads no library stays one that needs nothing.
    printf ';;;omg\nalloc p := ffi_alloc(8)\nemit ffi_read(p, "i64", 0)\n' > "$TMPDIR_TEST/ffi_static.omg"
    "$OMG_NATIVE" --build "$TMPDIR_TEST/ffi_static.omg" "$TMPDIR_TEST/ffi_static" >/dev/null 2>&1
    assert_eq "no dynamic linker in a program without ffi_open" "0" \
        "$(grep -c 'ld-linux' "$TMPDIR_TEST/ffi_static")"
fi

section "FFI: compiled C shared library (.dll / .so)"

if [ -n "$FFI_CC" ]; then
    cat > "$TMPDIR_TEST/ffi_testlib.c" <<'EOF'
#include <stdint.h>
#include <stddef.h>
#include <string.h>

#ifdef _WIN32
#define OMG_EXPORT __declspec(dllexport)
#else
#define OMG_EXPORT __attribute__((visibility("default")))
#endif

typedef struct {
    uint8_t tag;
    int32_t count;
    double scale;
    int16_t flag;
} OmgTestRec;

OMG_EXPORT int32_t omg_zero(void) {
    return 42;
}

OMG_EXPORT int8_t omg_neg_i8(int8_t x) {
    return (int8_t)(-x);
}

OMG_EXPORT uint16_t omg_u16_echo(uint16_t x) {
    return x;
}

OMG_EXPORT int32_t omg_add_i32(int32_t a, int32_t b) {
    return a + b;
}

OMG_EXPORT float omg_f32_mul_add(float a, float b, float c) {
    return a * b + c;
}

OMG_EXPORT double omg_alt4(double a, int32_t b, double c, int32_t d) {
    return a + (double)b + c + (double)d;
}

OMG_EXPORT void omg_fill_rec(OmgTestRec *r, uint8_t tag, int32_t count, double scale, int16_t flag) {
    if (!r) return;
    r->tag = tag;
    r->count = count;
    r->scale = scale;
    r->flag = flag;
}

OMG_EXPORT int32_t omg_rec_sizeof(void) {
    return (int32_t)sizeof(OmgTestRec);
}

OMG_EXPORT int64_t omg_sum6_i64(int64_t a, int64_t b, int64_t c, int64_t d, int64_t e, int64_t f) {
    return a + b + c + d + e + f;
}

OMG_EXPORT double omg_mix6(int32_t a, double b, float c, int64_t d, double e, float f) {
    return (double)a + b + (double)c + (double)d + e + (double)f;
}

OMG_EXPORT int32_t omg_str_len_or_null(const char *s) {
    if (!s) return -1;
    return (int32_t)strlen(s);
}

OMG_EXPORT const char *omg_greet_or_null(const char *s) {
    if (!s) return NULL;
    if (s[0] == 'h') return "hello-from-c";
    return "other-from-c";
}

OMG_EXPORT void omg_xor_buf(uint8_t *buf, int32_t n, uint8_t key) {
    for (int32_t i = 0; i < n; i++) {
        buf[i] ^= key;
    }
}
EOF

    if [ -n "$OMG_WINDOWS" ]; then
        FFI_LIB_PATH="$TMPDIR_TEST/ffi_testlib.dll"
        cc_out=$("$FFI_CC" -shared -O2 "$TMPDIR_TEST/ffi_testlib.c" -o "$FFI_LIB_PATH" 2>&1)
        cc_rc=$?
    else
        FFI_LIB_PATH="$TMPDIR_TEST/ffi_testlib.so"
        cc_out=$("$FFI_CC" -shared -fPIC -O2 "$TMPDIR_TEST/ffi_testlib.c" -o "$FFI_LIB_PATH" 2>&1)
        cc_rc=$?
    fi

    if [ "$cc_rc" != 0 ]; then
        fail "compile C FFI test shared library" "$cc_out"
    else
        pass "compile C FFI test shared library ($FFI_CC)"

        cat > "$TMPDIR_TEST/ffi_clib_test.omg" <<'EOF'
;;;omg
import "std/ffi" as ffi

proc err_kind(e) {
    alloc i := str_find(e, ":")
    if i < 0 { return e }
    return e[0:i]
}

proc check(f) {
    try {
        f()
        emit "no-error"
    } except e {
        emit err_kind(e)
    }
}

# No such library.
check(proc() { ffi.open("/no/such/omg_missing_lib_12345.so") })

alloc lib := ffi.open(args[1])
emit lib is ffi.Library

# Symbol lookup caching returns identical function pointer.
alloc fp1 := lib.sym("omg_add_i32")
alloc fp2 := lib.sym("omg_add_i32")
emit fp1 != 0 and fp1 == fp2

# No such name in it.
check(proc() { lib.sym("omg_no_such_symbol_xyz") })

# Direct lib.call()
emit lib.call("omg_add_i32", "i32:i32,i32", [19, 23])

# Bind every arity 0..6 and call like native OMG procs!
alloc c_zero := lib.bind("omg_zero", "i32:")
alloc c_neg_i8 := lib.bind("omg_neg_i8", "i8:i8")
alloc c_u16 := lib.bind("omg_u16_echo", "u16:u16")
alloc c_add := lib.bind("omg_add_i32", "i32:i32,i32")
alloc c_fma := lib.bind("omg_f32_mul_add", "f32:f32,f32,f32")
alloc c_alt4 := lib.bind("omg_alt4", "f64:f64,i32,f64,i32")
alloc c_fill := lib.bind("omg_fill_rec", "void:ptr,u8,i32,f64,i16")
alloc c_sizeof := lib.bind("omg_rec_sizeof", "i32:")
alloc c_sum6 := lib.bind("omg_sum6_i64", "i64:i64,i64,i64,i64,i64,i64")
alloc c_mix6 := lib.bind("omg_mix6", "f64:i32,f64,f32,i64,f64,f32")
alloc c_slen := lib.bind("omg_str_len_or_null", "i32:str")
alloc c_greet := lib.bind("omg_greet_or_null", "str:str")
alloc c_xor := lib.bind("omg_xor_buf", "void:ptr,i32,u8")

emit c_zero()
emit f"{c_neg_i8(42)} {c_neg_i8(-17)} {c_u16(60000)}"
emit c_add(-100, 142)
emit c_fma(2.5, 4.0, 1.25)
emit c_alt4(1.5, 10, 2.25, -4)
emit c_sum6(10000000000, 20000000000, 30000000000, 40000000000, 50000000000, 60000000000)
emit c_mix6(10, 2.5, 1.25, 100, -3.75, 0.5)

# Wrong arity on bound exact-arity closure raises TypeError; >6 args bind & bad ffi_call sig/args raise ValueError/TypeError.
check(proc() { c_add(1) })
check(proc() { lib.bind("omg_zero", "i32:i32,i32,i32,i32,i32,i32,i32") })
check(proc() { lib.call("omg_add_i32", "i32:i32,i32", [1]) })
check(proc() { lib.call("omg_add_i32", "bad_sig", [1, 2]) })
check(proc() { c_slen("a\0b") })
check(proc() { c_add("not_int", 2) })

# String args + str return + none <-> NULL.
alloc sl_a := c_slen("hello")
alloc sl_b := c_slen("")
alloc sl_c := c_slen(none)
emit f"{sl_a} {sl_b} {sl_c}"
emit c_greet("hi")
emit c_greet("bye")
emit c_greet(none) == none

# C Struct ABI parity with compiled C sizeof(OmgTestRec).
alloc OmgTestRec := ffi.Struct([
    ["tag", "u8"],
    ["count", "i32"],
    ["scale", "f64"],
    ["flag", "i16"],
])
emit OmgTestRec.size == c_sizeof()
alloc rec := OmgTestRec.new()
c_fill(rec.ptr, 99, -777, 6.25, -1234)
emit rec.to_dict()
rec.free()

# Zero-copy OmgBytes passed directly as `ptr` and mutated in place by C.
alloc payload := to_bytes("OMG!")
c_xor(payload, length(payload), 0x5A)
emit payload
c_xor(payload, length(payload), 0x5A)
emit bytes_to_string(payload)

# Idempotent close + post-close sym/call/bind raise ValueError.
lib.close()
lib.close()
emit lib.closed
check(proc() { lib.sym("omg_zero") })
check(proc() { lib.call("omg_zero", "i32:", []) })
check(proc() { lib.bind("omg_zero", "i32:") })
EOF

        FFI_LIBRARIES="$FFI_OWN_LIBRARIES" ffi_assert_dl_paths "compiled C shared library (0..6 args, floats, strings, NULL, struct ABI, zero-copy bytes)" \
            "$TMPDIR_TEST/ffi_clib_test.omg" \
            "SystemError
true
true
SystemError.NotFound
42
42
-42 17 60000
42
11.25
9.75
210000000000
110.5
TypeError
ValueError
ValueError
ValueError
ValueError
TypeError
5 0 -1
hello-from-c
other-from-c
true
true
{tag: 99, count: -777, scale: 6.25, flag: -1234}
[21, 23, 29, 123]
OMG!
true
ValueError
ValueError
ValueError" "$FFI_LIB_PATH"
    fi
else
    echo "  skip  compiled C shared library FFI tests (no C compiler found)"
fi

section "FFI: examples/ffi_demo.omg end-to-end showcase"

assert_exit_code "examples/ffi_demo.omg passes --check" 0 \
    "$OMG_NATIVE" --check "$REPO_ROOT/examples/ffi_demo.omg"

verify_demo_output() {
    local label="$1" out="$2" rc="$3"
    if [ "$rc" != 0 ]; then
        fail "examples/ffi_demo.omg ($label)" "exit code $rc: $out"
        return
    fi
    local missing=""
    for pat in \
        "=== OMG Native C FFI Showcase ===" \
        "C strlen(\"Hello from OMG!\") = 15" \
        "C abs(-1337) = 1337" \
        "C hypot(3.0, 4.0) = 5.0" \
        "Struct offsets: tag=0, count=4, ratio=8, flag=16" \
        "Struct layout:  align=8, padded size=24 bytes" \
        "Struct.to_dict: {tag: 7, count: 4096, ratio: 3.14159, flag: -12}"; do
        case "$out" in
            *"$pat"*) ;;
            *) missing="$missing\n      missing: $pat" ;;
        esac
    done
    if [ -n "$OMG_WINDOWS" ]; then
        for pat in "GetTickCount64:" "GetSystemTime (UTC):" "GlobalMemoryStatusEx:"; do
            case "$out" in
                *"$pat"*) ;;
                *) missing="$missing\n      missing: $pat" ;;
            esac
        done
    else
        case "$out" in
            *"POSIX getpid():"*) ;;
            *) missing="$missing\n      missing: POSIX getpid():" ;;
        esac
    fi
    if [ -z "$missing" ]; then
        pass "examples/ffi_demo.omg ($label)"
    else
        fail "examples/ffi_demo.omg ($label)" "$(printf '%b' "$missing")"
    fi
}

if [ -n "$FFI_LIBRARIES" ]; then
    demo_out=$("$OMG_NATIVE" "$REPO_ROOT/examples/ffi_demo.omg" 2>&1); demo_rc=$?
    demo_out=$(printf '%s' "$demo_out" | ffi_norm)
    verify_demo_output "run" "$demo_out" "$demo_rc"

    if "$OMG_NATIVE" --build "$REPO_ROOT/examples/ffi_demo.omg" "$TMPDIR_TEST/ffi_demo-built" >/dev/null 2>&1; then
        demo_out=$(ffi_run_bin "$TMPDIR_TEST/ffi_demo-built" 2>&1); demo_rc=$?
        demo_out=$(printf '%s' "$demo_out" | ffi_norm)
        verify_demo_output "built" "$demo_out" "$demo_rc"
    else
        fail "examples/ffi_demo.omg (built)" "failed to compile"
    fi
fi

if [ -n "$FFI_CC" ] && [ "$FFI_DEFAULT_TARGET" != "c" ]; then
    if "$OMG_NATIVE" --build "$REPO_ROOT/examples/ffi_demo.omg" "$TMPDIR_TEST/ffi_demo-viac" --target c >/dev/null 2>&1; then
        demo_out=$(ffi_run_bin "$TMPDIR_TEST/ffi_demo-viac" 2>&1); demo_rc=$?
        demo_out=$(printf '%s' "$demo_out" | ffi_norm)
        verify_demo_output "through C" "$demo_out" "$demo_rc"
    else
        fail "examples/ffi_demo.omg (through C)" "failed to compile"
    fi
fi

section "FFI: callbacks lifecycle, slot reuse, errors & direct invocation"

cat > "$TMPDIR_TEST/ffi_cb_lifecycle.omg" <<'EOF'
;;;omg
import "std/ffi" as ffi

proc err_kind(e) {
    alloc i := str_find(e, ":")
    if i < 0 { return e }
    return e[0:i]
}

proc check(f) {
    try {
        f()
        emit "no-error"
    } except e {
        emit err_kind(e)
    }
}

# 1. ffi_callback_free(0) is a safe no-op; bad pointers / types raise cleanly.
emit ffi_callback_free(0) == none
check(proc() { ffi_callback_free(123456) })
check(proc() { ffi_callback_free("bad") })

# 2. Validation errors on ffi_callback & ffi.Callback.
check(proc() { ffi_callback(123, proc() { return 0 }) })
check(proc() { ffi_callback("bad_sig", proc() { return 0 }) })
check(proc() { ffi_callback("i32:void", proc(x) { return x }) })
check(proc() { ffi_callback("i32:i32,i32,i32,i32,i32,i32,i32", proc(a, b, c, d, e, f, g) { return a }) })
check(proc() { ffi_callback("i32:i32", 42) })
check(proc() { ffi_callback("i32:i32", none) })
check(proc() { ffi_callback("i32:i32,i32", proc(a) { return a }) })
check(proc() { ffi.Callback("bad:i32", proc(x) { return x }) })

# 3. Direct invocation of raw callback pointer & double-free detection.
alloc raw_cb := ffi_callback("i32:i32,i32", proc(a, b) { return a * 10 + b })
emit raw_cb != 0
emit ffi_call(raw_cb, "i32:i32,i32", [4, 2])
emit ffi_callback_free(raw_cb) == none
check(proc() { ffi_callback_free(raw_cb) })

# 4. OOP std/ffi.Callback + ffi.callback helper + idempotent free.
alloc cb := ffi.callback("i32:i32", proc(x) { return x * x })
emit cb is ffi.Callback
emit cb.sig
emit cb.ptr != 0
emit cb.freed
emit ffi_call(cb.ptr, "i32:i32", [9])
cb.free()
cb.free()
emit f"{cb.freed} {cb.ptr} {cb.fn == none}"

# 5. Reflective call_builtin dispatch.
alloc rcb := call_builtin("ffi_callback", ["i32:", proc() { return 777 }])
emit ffi_call(rcb, "i32:", [])
emit call_builtin("ffi_callback_free", [rcb]) == none

# 6. Slot reuse across 80 alloc/free cycles (> 64-slot static trampoline table).
alloc sum := 0
for i in 0..80 {
    alloc k := i
    alloc c := ffi.Callback("i32:i32", proc(x) { return x + k })
    sum += ffi_call(c.ptr, "i32:i32", [1])
    c.free()
}
emit sum
EOF

ffi_assert_native_paths "ffi_callback / ffi_callback_free / std/ffi.Callback lifecycle & 80x slot reuse" \
    "$TMPDIR_TEST/ffi_cb_lifecycle.omg" \
    "true
ValueError
TypeError
TypeError
ValueError
ValueError
ValueError
TypeError
TypeError
TypeError
ValueError
true
42
true
ValueError
true
i32:i32
true
false
81
true 0 true
777
true
3240"

cat > "$TMPDIR_TEST/ffi_cb_loops.omg" <<'EOF'
;;;omg
# C calls back into OMG from the middle of a loop. Both the loop and the
# procedure called have several numbers of each kind in use, as many as a
# back end has registers for, and C has its own.
proc inner(x) {
    alloc a := 1
    alloc b := 2
    alloc c := 3
    alloc d := 4
    alloc f := 0.5
    alloc g := 1.5
    alloc h := 2.5
    alloc k := 0
    loop k < 20 {
        a := (a * 3 + b) % 1009
        b := (b + c * k) % 1013
        c := (c ^ d) + 1
        d := (d + a) & 1023
        f := f * 0.75 + g
        g := g * 0.5 + h * 0.125
        h := h - f * 0.0625
        k := k + 1
    }
    return a + b + c + d + x + round((f + g + h) * 1000.0)
}

proc outer(cb, n) {
    alloc a := 1
    alloc b := 2
    alloc c := 3
    alloc d := 4
    alloc f := 0.5
    alloc g := 1.5
    alloc h := 2.5
    alloc sum := 0
    alloc i := 0
    loop i < n {
        a := (a * 5 + b) % 10007
        b := (b + c * i) % 10009
        f := f * 0.5 + g
        sum := sum + ffi_call(cb, "i64:i64", [i * a])
        c := (c ^ d) + 1
        d := (d + a) & 65535
        g := g * 0.25 + h
        h := h - f * 0.125
        i := i + 1
    }
    return [a, b, c, d, sum, f, g, h]
}

proc plain(n) {
    alloc a := 1
    alloc b := 2
    alloc c := 3
    alloc d := 4
    alloc f := 0.5
    alloc g := 1.5
    alloc h := 2.5
    alloc sum := 0
    for i in 0..n {
        a := (a * 5 + b) % 10007
        b := (b + c * i) % 10009
        f := f * 0.5 + g
        sum := sum + inner(i * a)
        c := (c ^ d) + 1
        d := (d + a) & 65535
        g := g * 0.25 + h
        h := h - f * 0.125
    }
    return [a, b, c, d, sum, f, g, h]
}

alloc cb := ffi_callback("i64:i64", inner)
emit outer(cb, 200) == plain(200)
emit outer(cb, 200)[0:5]
ffi_callback_free(cb)
EOF

ffi_assert_native_paths "numbers in use in a loop survive a callback from C" \
    "$TMPDIR_TEST/ffi_cb_loops.omg" \
    "true
[337, 4826, 23079, 36941, 96432449]"

# Whole numbers and fractions in any order, all that a signature can have.
cat > "$TMPDIR_TEST/ffi_cb_mixed.omg" <<'EOF'
;;;omg
proc through(sig, f, args) {
    alloc cb := ffi_callback(sig, f)
    alloc given := ffi_call(cb, sig, args)
    ffi_callback_free(cb)
    return given
}
emit through("f64:i32,f32,str,f64,u8,f32", proc(a, b, c, d, e, f) { emit [a, b, c, d, e, f] return b * d }, [-7, 0.5, "seven", 1e100, 255, -2.25])
emit through("f32:f64,ptr,f32", proc(a, b, c) { emit [a, b, c] return a + b + c }, [0.25, 4096, 1.5])
emit through("str:f32,f32,f32,f32,f32,f64", proc(a, b, c, d, e, f) { return f"{a} {b} {c} {d} {e} {f}" }, [1, 2.5, 3, 4.5, 5, 6.125])
emit through("i8:f64,i64,f64,i64,f64,i64", proc(a, b, c, d, e, f) { emit [a, b, c, d, e, f] return -128 }, [1.5, 9000000000000000000, 2.5, -1, 3.5, 0])
through("void:f32,i16", proc(a, b) { emit [a, b] }, [-0.125, -32768])
# All that there can be at once.
proc adds(n) { return ffi_callback("f64:f64", proc(x) { return x + n }) }
alloc many := [adds(n) for n in 0..64]
alloc sum := 0.0
for cb in many { sum += ffi_call(cb, "f64:f64", [0.5]) }
emit sum
for cb in many { ffi_callback_free(cb) }
EOF

# Windows passes a fraction in the register of its place, and what goes through C
# has procs there for the usual signatures only (docs/agents/known-issues.md).
ffi_cc_kept="$FFI_CC"
[ -z "$OMG_WINDOWS" ] || FFI_CC=""
ffi_assert_native_paths "whole numbers and fractions in any order in a callback, 64 of them at once" \
    "$TMPDIR_TEST/ffi_cb_mixed.omg" \
    "[-7, 0.5, \"seven\", 1e+100, 255, -2.25]
5e+99
[0.25, 4096, 1.5]
4097.75
1.0 2.5 3.0 4.5 5.0 6.125
[1.5, 9000000000000000000, 2.5, -1, 3.5, 0]
-128
[-0.125, -32768]
2048.0"
FFI_CC="$ffi_cc_kept"

section "FFI: real C qsort() with OMG capturing closure comparator"

cat > "$TMPDIR_TEST/ffi_cb_qsort.omg" <<'EOF'
;;;omg
import "std/ffi" as ffi

proc main() {
    alloc crt := ffi.libc()
    alloc arr := ffi.buffer(8 * 4)
    alloc vals := [42, -7, 100, 3, 3, -99, 17, 0]
    for i in 0..8 {
        arr.write("i32", i * 4, vals[i])
    }
    alloc qsort := crt.bind("qsort", "void:ptr,u64,u64,ptr")
    alloc dir := 1
    alloc cmp_calls := 0
    proc cmp(pa, pb) {
        cmp_calls += 1
        alloc a := ffi_read(pa, "i32", 0)
        alloc b := ffi_read(pb, "i32", 0)
        if a < b { return -1 * dir }
        if a > b { return 1 * dir }
        return 0
    }
    alloc cb := ffi.Callback("i32:ptr,ptr", cmp)
    try {
        qsort(arr.ptr, 8, 4, cb.ptr)
        alloc asc := [arr.read("i32", i * 4) for i in 0..8]
        emit asc

        dir := -1
        qsort(arr.ptr, 8, 4, cb.ptr)
        alloc desc := [arr.read("i32", i * 4) for i in 0..8]
        emit desc
        emit cmp_calls > 0
    } finally {
        cb.free()
        arr.free()
        crt.close()
    }
}

main()
EOF

ffi_assert_dl_paths "C qsort() sorting i32 array ascending & descending via capturing OMG closure" \
    "$TMPDIR_TEST/ffi_cb_qsort.omg" \
    "[-99, -7, 0, 3, 3, 17, 42, 100]
[100, 42, 17, 3, 3, 0, -7, -99]
true"

section "FFI: compiled C shared library callback suite (0..6 args, floats, __call__, re-entrancy, exceptions)"

if [ -n "$FFI_CC" ]; then
    cat > "$TMPDIR_TEST/ffi_cblib.c" <<'EOF'
#include <stdint.h>
#include <stddef.h>

#ifdef _WIN32
#define OMG_EXPORT __declspec(dllexport)
#else
#define OMG_EXPORT __attribute__((visibility("default")))
#endif

OMG_EXPORT int32_t omg_cb_call0(int32_t (*fn)(void)) {
    return fn();
}

OMG_EXPORT int32_t omg_cb_call1(int32_t (*fn)(int32_t), int32_t a) {
    return fn(a);
}

OMG_EXPORT int32_t omg_cb_call2(int32_t (*fn)(int32_t, int32_t), int32_t a, int32_t b) {
    return fn(a, b);
}

OMG_EXPORT int32_t omg_cb_call3(int32_t (*fn)(int32_t, int32_t, int32_t), int32_t a, int32_t b, int32_t c) {
    return fn(a, b, c);
}

OMG_EXPORT int64_t omg_cb_wndproc4(
    int64_t (*fn)(void*, uint32_t, uint64_t, int64_t),
    void *hwnd, uint32_t msg, uint64_t wp, int64_t lp
) {
    return fn(hwnd, msg, wp, lp);
}

OMG_EXPORT int64_t omg_cb_call5(
    int64_t (*fn)(int64_t, int64_t, int64_t, int64_t, int64_t),
    int64_t base
) {
    return fn(base, base + 1, base + 2, base + 3, base + 4);
}

OMG_EXPORT int64_t omg_cb_call6(
    int64_t (*fn)(int64_t, int64_t, int64_t, int64_t, int64_t, int64_t),
    int64_t base
) {
    return fn(base + 1, base + 2, base + 3, base + 4, base + 5, base + 6);
}

OMG_EXPORT double omg_cb_f64(double (*fn)(double, double), double a, double b) {
    return fn(a, b);
}

OMG_EXPORT float omg_cb_f32(float (*fn)(float, float), float a, float b) {
    return fn(a, b);
}

OMG_EXPORT double omg_cb_mix_fp(double (*fn)(int32_t, double, float), int32_t a, double b, float c) {
    return fn(a, b, c);
}

OMG_EXPORT const char *omg_cb_str(const char *(*fn)(const char *), const char *in) {
    return fn(in);
}

OMG_EXPORT void omg_cb_void_loop(void (*fn)(int32_t), int32_t n) {
    for (int32_t i = 0; i < n; i++) {
        fn(i);
    }
}

OMG_EXPORT int32_t omg_cb_reenter(int32_t (*fn)(int32_t), int32_t depth) {
    return fn(depth);
}

/* Takes a megabyte of stack for each n. */
OMG_EXPORT int32_t omg_deep(int32_t n) {
    volatile char room[1 << 20];
    for (int32_t i = 0; i < (1 << 20); i += 1024) room[i] = (char)n;
    return n == 0 ? 0 : omg_deep(n - 1) + (room[1024] == (char)n);
}

OMG_EXPORT int32_t omg_cb_throw(int32_t (*fn)(int32_t), int32_t x) {
    int32_t r = fn(x);
    return r + 100;
}
EOF

    if [ -n "$OMG_WINDOWS" ]; then
        FFI_CBLIB_PATH="$TMPDIR_TEST/ffi_cblib.dll"
        cc_out=$("$FFI_CC" -shared -O2 "$TMPDIR_TEST/ffi_cblib.c" -o "$FFI_CBLIB_PATH" 2>&1)
        cc_rc=$?
    else
        FFI_CBLIB_PATH="$TMPDIR_TEST/ffi_cblib.so"
        cc_out=$("$FFI_CC" -shared -fPIC -O2 "$TMPDIR_TEST/ffi_cblib.c" -o "$FFI_CBLIB_PATH" 2>&1)
        cc_rc=$?
    fi

    if [ "$cc_rc" != 0 ]; then
        fail "compile C FFI callback test shared library" "$cc_out"
    else
        pass "compile C FFI callback test shared library ($FFI_CC)"

        cat > "$TMPDIR_TEST/ffi_cb_clib_test.omg" <<'EOF'
;;;omg
import "std/ffi" as ffi

class AffineCallable {
    proc init(scale, bias) {
        self.scale := scale
        self.bias := bias
    }
    proc __call__(a, b) {
        return (a + b) * self.scale + self.bias
    }
}

proc err_kind(e) {
    alloc i := str_find(e, ":")
    if i < 0 { return e }
    return e[0:i]
}

proc main() {
    alloc lib := ffi.open(args[1])
    alloc c0 := lib.bind("omg_cb_call0", "i32:ptr")
    alloc c1 := lib.bind("omg_cb_call1", "i32:ptr,i32")
    alloc c2 := lib.bind("omg_cb_call2", "i32:ptr,i32,i32")
    alloc c3 := lib.bind("omg_cb_call3", "i32:ptr,i32,i32,i32")
    alloc c4 := lib.bind("omg_cb_wndproc4", "i64:ptr,ptr,u32,u64,i64")
    alloc c5 := lib.bind("omg_cb_call5", "i64:ptr,i64")
    alloc c6 := lib.bind("omg_cb_call6", "i64:ptr,i64")
    alloc cf64 := lib.bind("omg_cb_f64", "f64:ptr,f64,f64")
    alloc cf32 := lib.bind("omg_cb_f32", "f32:ptr,f32,f32")
    alloc cmix := lib.bind("omg_cb_mix_fp", "f64:ptr,i32,f64,f32")
    alloc cstr := lib.bind("omg_cb_str", "str:ptr,str")
    alloc cvoid := lib.bind("omg_cb_void_loop", "void:ptr,i32")
    alloc creenter := lib.bind("omg_cb_reenter", "i32:ptr,i32")
    alloc cthrow := lib.bind("omg_cb_throw", "i32:ptr,i32")

    alloc cb0 := ffi.Callback("i32:", proc() { return 123 })
    alloc cb1 := ffi.Callback("i32:i32", proc(a) { return a * 3 })
    alloc cb2 := ffi.Callback("i32:i32,i32", proc(a, b) { return a - b })
    alloc cb3 := ffi.Callback("i32:i32,i32,i32", proc(a, b, c) { return a * b + c })
    alloc cb4 := ffi.Callback("i64:ptr,u32,u64,i64", proc(h, m, w, l) { return h + m + w + l })
    alloc cb5 := ffi.Callback("i64:i64,i64,i64,i64,i64", proc(a, b, c, d, e) { return a + b + c + d + e })
    alloc cb6 := ffi.Callback("i64:i64,i64,i64,i64,i64,i64", proc(a, b, c, d, e, f) { return a + b + c + d + e + f })
    alloc cbf64 := ffi.Callback("f64:f64,f64", proc(a, b) { return a * b + 0.5 })
    alloc cbf32 := ffi.Callback("f32:f32,f32", proc(a, b) { return a + b * 2.0 })
    alloc cbmix := ffi.Callback("f64:i32,f64,f32", proc(a, b, c) { return a + b + c })
    alloc cbstr := ffi.Callback("str:str", proc(s) { return "hi:" + s })
    alloc seen := []
    alloc cbvoid := ffi.Callback("void:i32", proc(i) { append(seen, i * i) })

    # OOP callable class (__call__)
    alloc affine := AffineCallable(10, 7)
    alloc cboop := ffi.Callback("i32:i32,i32", affine)

    # 6-deep re-entrant callback (OMG -> C -> OMG -> C -> ... 6 levels)
    alloc re_cb_ptr := 0
    alloc trace := []
    proc nested_fn(d) {
        append(trace, d)
        if d <= 1 {
            return 1
        }
        return d + creenter(re_cb_ptr, d - 1)
    }
    alloc cbre := ffi.Callback("i32:i32", nested_fn)
    re_cb_ptr := cbre.ptr

    # Callback that throws an exception (must unwind & surface catchably after ffi_call!)
    alloc cbboom := ffi.Callback("i32:i32", proc(x) {
        if x < 0 {
            panic("boom-inside-cb")
        }
        if x == 0 {
            return 1 // x
        }
        return x * 2
    })

    try {
        emit c0(cb0.ptr)
        emit c1(cb1.ptr, 14)
        emit c2(cb2.ptr, 50, 8)
        emit c3(cb3.ptr, 6, 7, 1)
        emit c4(cb4.ptr, 1000, 15, 200, -15)
        emit c5(cb5.ptr, 10)
        emit c6(cb6.ptr, 100)
        emit cf64(cbf64.ptr, 3.0, 4.5)
        emit cf32(cbf32.ptr, 1.5, 2.25)
        emit cmix(cbmix.ptr, 10, 2.5, 1.25)
        emit cstr(cbstr.ptr, "omg")
        cvoid(cbvoid.ptr, 5)
        emit seen
        emit c2(cboop.ptr, 3, 4)

        # 6-deep re-entrancy: 6 + 5 + 4 + 3 + 2 + 1 = 21
        emit creenter(cbre.ptr, 6)
        emit trace

        # Exception propagation from inside C callback + clean recovery afterwards
        emit cthrow(cbboom.ptr, 5)
        try {
            cthrow(cbboom.ptr, -1)
            emit "no-error"
        } except e {
            emit err_kind(e)
        }
        try {
            cthrow(cbboom.ptr, 0)
            emit "no-error"
        } except e {
            emit err_kind(e)
        }
        # A kind of the program's own, however long, comes out as it was.
        alloc cbown := ffi.callback("i32:i32", proc(x) { raise("Own.KindWithANameThatIsLongerThanSixtyThreeLettersBecauseThatWasOnceTheMost", "text: " + x) })
        try { cthrow(cbown.ptr, 1) } except e: Own { emit e }
        cbown.free()
        # Runtime remains completely healthy after caught callback exceptions!
        emit cthrow(cbboom.ptr, 9)
    } finally {
        cbboom.free()
        cbre.free()
        cboop.free()
        cbvoid.free()
        cbstr.free()
        cbmix.free()
        cbf32.free()
        cbf64.free()
        cb6.free()
        cb5.free()
        cb4.free()
        cb3.free()
        cb2.free()
        cb1.free()
        cb0.free()
        lib.close()
    }
}

main()
EOF

        FFI_LIBRARIES="$FFI_OWN_LIBRARIES" ffi_assert_dl_paths "C callbacks: 0..6 args, floats, str, void, __call__, 6-deep re-entrancy, exceptions" \
            "$TMPDIR_TEST/ffi_cb_clib_test.omg" \
            "123
42
42
43
1200
60
621
14.0
6.0
13.75
hi:omg
[0, 1, 4, 9, 16]
77
21
[6, 5, 4, 3, 2, 1]
110
RuntimeError
ZeroDivisionError
Own.KindWithANameThatIsLongerThanSixtyThreeLettersBecauseThatWasOnceTheMost: text: 1
118" "$FFI_CBLIB_PATH"

        # A coroutine has a stack of a megabyte. C gets the large one of the program,
        # in callbacks too, and nobody can stand still on top of it.
        cat > "$TMPDIR_TEST/ffi_coroutines.omg" <<'EOF'
;;;omg
alloc lib := ffi_open(args[1])
alloc deep := ffi_sym(lib, "omg_deep")
alloc call := ffi_sym(lib, "omg_cb_call1")
proc deeper(n) { return ffi_call(deep, "i32:i32", [n]) }
proc back(work) { return ffi_callback("i32:i32", work) }
proc through_c(fn, x) { return ffi_call(call, "i32:ptr,i32", [fn, x]) }
proc all_of(work) {
    alloc c := co_make(work)
    alloc out := []
    loop co_run(c) { append(out, co_value(c)) }
    append(out, co_value(c))
    return out
}
emit deeper(6)
emit all_of(proc() { co_rest(deeper(6)) return deeper(7) })

alloc more := back(proc(x) { return x + deeper(3) })
emit all_of(proc() { co_rest(through_c(more, 5)) return "end" })

# In the callback a coroutine that calls C again, once from another one and once from the program.
alloc sums := back(proc(x) {
    alloc inner := co_make(proc() { co_rest(deeper(x)) co_rest(through_c(more, 1)) })
    alloc n := 0
    loop co_run(inner) { n += co_value(inner) }
    return n
})
emit all_of(proc() { return through_c(sums, 5) })
emit through_c(sums, 5)

# One that was begun in a callback goes on after C has come back.
alloc kept := none
alloc keeps := back(proc(x) {
    kept := co_make(proc() { co_rest(deeper(2)) co_rest(deeper(4)) })
    co_run(kept)
    return co_value(kept)
})
emit all_of(proc() { return through_c(keeps, 5) })
co_run(kept)
emit co_value(kept)

# Nobody can stand still in there, and after the error all goes on.
alloc rests := back(proc(x) { co_rest(1) return x })
try { all_of(proc() { return through_c(rests, 5) }) } except err { emit err[0:12] }
alloc waits := back(proc(x) {
    alloc inner := co_make(proc() { co_wait(1) })
    co_run(inner)
    return co_value(inner)
})
alloc task := co_make(proc() {
    try { through_c(waits, 5) } except err { emit err[0:12] }
    emit co_wait(5)
    return "fine"
}, "owner")
emit [co_run(task), co_value(task)]
emit [co_run(task, "went on"), co_value(task)]
EOF
        # ("run" interprets where there is no machine code)
        for ffi_way in run "$(omg_default_target)" c; do
            if [ "$ffi_way" != c ] && [ -n "$FFI_LIBRARIES" ] && [ -z "$FFI_OWN_LIBRARIES" ]; then
                echo "  skip  C called by coroutines ($ffi_way): the C compiler here is for another processor"
                continue
            fi
            ffi_co() { "$OMG_NATIVE" "$TMPDIR_TEST/ffi_coroutines.omg" "$FFI_CBLIB_PATH"; }
            if [ "$ffi_way" != run ]; then
                "$OMG_NATIVE" --build "$TMPDIR_TEST/ffi_coroutines.omg" "$TMPDIR_TEST/ffi_coroutines_$ffi_way" --target "$ffi_way" >/dev/null 2>&1
                ffi_co() { "$TMPDIR_TEST/ffi_coroutines_$ffi_way" "$FFI_CBLIB_PATH"; }
            fi
            assert_eq "C that takes seven megabytes of stack, called by coroutines ($ffi_way)" "6
[6, 7]
[8, \"end\"]
[9]
9
[2]
4
RuntimeError
RuntimeError
[true, 5]
went on
[false, \"fine\"]" "$(ffi_co 2>&1 | tr -d '\r')"
        done
    fi
else
    echo "  skip  compiled C callback library tests (no C compiler found)"
fi

section "FFI: examples/win32_window.omg pure-OMG Win32 GUI showcase"

assert_exit_code "examples/win32_window.omg passes --check" 0 \
    "$OMG_NATIVE" --check "$REPO_ROOT/examples/win32_window.omg"

if [ -n "$OMG_WINDOWS" ]; then
    verify_win32_gui() {
        local label="$1" out="$2" rc="$3" ppm="$4"
        if [ "$rc" != 0 ]; then
            fail "examples/win32_window.omg ($label)" "exit code $rc: $out"
            return
        fi
        local problems=""
        for pat in \
            "OMG Pure-OMG Native Win32 GUI Showcase" \
            "GDI paint passes completed: 4" \
            "GDI pattern-brush blit verified: ok" \
            "Rendered 4 frames (640x400)"; do
            case "$out" in
                *"$pat"*) ;;
                *) problems="$problems
      missing output: $pat" ;;
            esac
        done
        local cb_n
        cb_n=$(printf '%s\n' "$out" | sed -n 's/^Win32 WndProc callbacks handled: \([0-9][0-9]*\)$/\1/p')
        if [ -z "$cb_n" ] || [ "$cb_n" -le 0 ] 2>/dev/null; then
            problems="$problems
      expected positive Win32 WndProc callbacks handled, got: '$cb_n'"
        fi
        if [ ! -f "$ppm" ]; then
            problems="$problems
      missing PPM screenshot: $ppm"
        else
            local hdr sz
            hdr=$(head -n 3 "$ppm" | tr '\r\n' ' ')
            sz=$(wc -c < "$ppm" | tr -d ' ')
            if [ "$hdr" != "P6 640 400 255 " ]; then
                problems="$problems
      bad PPM header: '$hdr'"
            fi
            if [ "$sz" != "768015" ]; then
                problems="$problems
      bad PPM byte size: expected 768015, got $sz"
            fi
        fi
        if [ -z "$problems" ]; then
            pass "examples/win32_window.omg ($label, $cb_n WndProc callbacks, valid 640x400 PPM)"
        else
            fail "examples/win32_window.omg ($label)" "$problems"
        fi
    }

    w32_vm_ppm="$TMPDIR_TEST/win32_vm.ppm"
    w32_out=$("$OMG_NATIVE" "$REPO_ROOT/examples/win32_window.omg" --screenshot "$w32_vm_ppm" --frames 4 2>&1); w32_rc=$?
    w32_out=$(printf '%s' "$w32_out" | ffi_norm)
    verify_win32_gui "interpreted" "$w32_out" "$w32_rc" "$w32_vm_ppm"

    w32_x64_ppm="$TMPDIR_TEST/win32_x64.ppm"
    if "$OMG_NATIVE" --build "$REPO_ROOT/examples/win32_window.omg" "$TMPDIR_TEST/win32_window-built" >/dev/null 2>&1; then
        w32_out=$(ffi_run_bin "$TMPDIR_TEST/win32_window-built" --screenshot "$w32_x64_ppm" --frames 4 2>&1); w32_rc=$?
        w32_out=$(printf '%s' "$w32_out" | ffi_norm)
        verify_win32_gui "built" "$w32_out" "$w32_rc" "$w32_x64_ppm"
    else
        fail "examples/win32_window.omg (built)" "failed to compile"
    fi
else
    echo "  skip  examples/win32_window.omg live Win32 GUI checks (not Windows)"
fi
