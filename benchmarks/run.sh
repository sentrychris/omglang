#!/bin/bash
# Measure the toolchain, the back ends and OMG OS, and print the
# numbers as Markdown. Takes about a minute.
#
# Usage:
#   benchmarks/run.sh                 everything
#   benchmarks/run.sh lang            the language on every back end
#   benchmarks/run.sh toolchain os    chosen parts
#
# Keep a run beside the others with
#   benchmarks/run.sh > benchmarks/results/$(date +%F)-NAME.md
#
# Compare only runs from the same machine with nothing else running.
# Each figure is the best of three runs, except for the VM and
# JavaScript, which do a twentieth of the work, once: they are there to
# show the order of magnitude. Parts that need a C compiler, node or
# QEMU are left out when it is missing, and say so.
set -u
cd "$(dirname "$0")/.."

OMG="${OMG_NATIVE:-bin/omg}"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
VM_DIV=20

PARTS=("$@")
[ ${#PARTS[@]} -gt 0 ] || PARTS=(lang toolchain os)

now_ms() { date +%s%3N; }

# Milliseconds a command takes, best of three. Output is dropped.
best_ms() {
    local best= i t0 t
    for i in 1 2 3; do
        t0=$(now_ms)
        "$@" >/dev/null 2>&1 || { echo failed; return; }
        t=$(( $(now_ms) - t0 ))
        if [ -z "$best" ] || [ "$t" -lt "$best" ]; then best=$t; fi
    done
    echo "$best"
}

# best_of_three OUT CMD...: run a micro-benchmark three times and keep
# the lowest time of each line. A checksum that changes is an error.
best_of_three() {
    local out=$1 i
    shift
    for i in 1 2 3; do "$@" > "$WORK/run.$i" || return 1; done
    cat "$WORK"/run.[123] | awk -F'\t' '
        !($1 in ms) { order[++n] = $1; ms[$1] = $2; sum[$1] = $3; next }
        sum[$1] != $3 { print "checksum of " $1 " changed between runs" > "/dev/stderr"; exit 1 }
        $2 < ms[$1] { ms[$1] = $2 }
        END { for (i = 1; i <= n; i++) print order[i] "\t" ms[order[i]] "\t" sum[order[i]] }
    ' > "$out"
}

# The value in column $3 of the line named $2 in file $1, or "-".
cell() {
    [ -f "$1" ] || { echo "-"; return; }
    awk -F'\t' -v name="$2" -v col="$3" '$1 == name { print $col; found = 1 } END { if (!found) print "-" }' "$1"
}

part_lang() {
    local src=benchmarks/micro.omg name note a b
    echo "## The language, on every back end"
    echo
    "$OMG" --build "$src" "$WORK/x64" >/dev/null && best_of_three "$WORK/r.x64" "$WORK/x64" || STATUS=1
    "$WORK/x64" "$VM_DIV" > "$WORK/r.ref"
    if command -v cc >/dev/null 2>&1; then
        "$OMG" --build "$src" "$WORK/c" --target c >/dev/null && best_of_three "$WORK/r.c" "$WORK/c" || STATUS=1
    fi
    "$OMG" --vm "$src" "$VM_DIV" > "$WORK/r.vm"
    if command -v node >/dev/null 2>&1; then
        "$OMG" --emit-js "$src" "$WORK/m.js" >/dev/null && node "$WORK/m.js" "$VM_DIV" > "$WORK/r.js"
    fi

    echo "Milliseconds. The last two columns do 1/$VM_DIV of the work of the first two."
    echo
    echo "| Benchmark | x86-64 | C | VM, 1/$VM_DIV | JavaScript, 1/$VM_DIV |"
    echo "| --------- | -----: | -: | -------: | ---------------: |"
    while IFS=$'\t' read -r name _ _; do
        echo "| $name | $(cell "$WORK/r.x64" "$name" 2) | $(cell "$WORK/r.c" "$name" 2) | $(cell "$WORK/r.vm" "$name" 2) | $(cell "$WORK/r.js" "$name" 2) |"
    done < "$WORK/r.x64"
    echo

    # Same work, same answer: a wrong checksum is a bug, not a result.
    note=
    while IFS=$'\t' read -r name _ a; do
        b=$(cell "$WORK/r.c" "$name" 3)
        [ "$b" = "-" ] || [ "$a" = "$b" ] || note="$note C/$name"
    done < "$WORK/r.x64"
    while IFS=$'\t' read -r name _ a; do
        for b in vm js; do
            [ "$(cell "$WORK/r.$b" "$name" 3)" = "-" ] || [ "$(cell "$WORK/r.$b" "$name" 3)" = "$a" ] || note="$note $b/$name"
        done
    done < "$WORK/r.ref"
    if [ -n "$note" ]; then
        echo "**Wrong checksums:**$note"
        STATUS=1
    else
        echo "Checksums agree on every back end that ran."
    fi
    echo
}

part_toolchain() {
    local lines
    lines=$(cat src/*.omg src/backends/*.omg | wc -l)
    echo "## The toolchain"
    echo
    echo "| What | Result |"
    echo "| ---- | -----: |"
    echo "| Compile \`src/omg.omg\` ($lines lines with its modules) to bytecode | $(best_ms "$OMG" --compile src/omg.omg "$WORK/omg.omgb") ms |"
    echo "| Build \`src/omg.omg\` into an executable | $(best_ms "$OMG" --build src/omg.omg "$WORK/omg") ms |"
    echo "| Build hello world into an executable | $(best_ms "$OMG" --build examples/hello_world.omg "$WORK/hello") ms |"
    echo "| Size of \`omg\` | $(wc -c < "$WORK/omg") bytes |"
    echo "| Size of hello world | $(wc -c < "$WORK/hello") bytes |"
    echo "| Start and run hello world, built | $(best_ms "$WORK/hello") ms |"
    echo "| Compile and run hello world (\`omg hello_world.omg\`) | $(best_ms "$OMG" examples/hello_world.omg) ms |"
    echo "| The same on the VM (\`omg --vm\`) | $(best_ms "$OMG" --vm examples/hello_world.omg) ms |"
    echo
}

# Boot an image without a screen and print the milliseconds from
# starting QEMU until the desktop says it is ready.
boot_ms() {
    local img=$1 log="$WORK/boot.log" t0 t pid
    : > "$log"
    t0=$(now_ms)
    qemu-system-x86_64 -m 128M -drive "format=raw,file=$img" -snapshot \
        -display none -serial "file:$log" -no-reboot >/dev/null 2>&1 &
    pid=$!
    t=timeout
    while [ $(( $(now_ms) - t0 )) -lt 30000 ]; do
        if grep -aEq "(Desktop|Console) ready" "$log"; then
            t=$(( $(now_ms) - t0 ))
            break
        fi
        sleep 0.02
    done
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    echo "$t"
}

part_os() {
    local out best= i t
    echo "## OMG OS"
    echo
    # The builder finds the kernel sources beside itself.
    mkdir -p "$WORK/os"
    cp -r tools/os/kernel "$WORK/os/kernel"
    "$OMG" --build tools/os/build_os.omg "$WORK/os/build_os" >/dev/null
    out=$("$WORK/os/build_os" "$WORK/os/omgos") || { echo "The image did not build."; STATUS=1; return; }
    echo "| What | Result |"
    echo "| ---- | -----: |"
    echo "| Build the disk image (native builder) | $(best_ms "$WORK/os/build_os" "$WORK/os/omgos") ms |"
    echo "| Size of the kernel image | $(printf '%s\n' "$out" | sed -n 's/.*image=\([0-9]*\) B.*/\1/p' | head -n 1) bytes |"
    if command -v qemu-system-x86_64 >/dev/null 2>&1; then
        for i in 1 2 3; do
            t=$(boot_ms "$WORK/os/omgos.img")
            if [ "$t" != timeout ] && { [ -z "$best" ] || [ "$t" -lt "$best" ]; }; then best=$t; fi
        done
        echo "| Power on to desktop (QEMU, no KVM, self-test included) | ${best:-timeout} ms |"
        [ -n "$best" ] || STATUS=1
    else
        echo "| Power on to desktop | not measured: no QEMU |"
    fi
    echo
}

STATUS=0
echo "# Benchmarks"
echo
echo "- Date: $(date -u +%F)"
echo "- Commit: $(git rev-parse --short HEAD 2>/dev/null || echo unknown)"
echo "- Machine: $(uname -sm), $(sed -n 's/^model name[^:]*: //p' /proc/cpuinfo 2>/dev/null | head -n 1), $(nproc 2>/dev/null) cores"
echo "- omg: $("$OMG" --version)"
command -v cc >/dev/null 2>&1 && echo "- cc: $(cc --version | head -n 1)"
command -v node >/dev/null 2>&1 && echo "- node: $(node --version)"
echo
for part in "${PARTS[@]}"; do
    case "$part" in
        lang|toolchain|os) "part_$part" ;;
        *) echo "No such part: $part (lang, toolchain, os)" >&2; exit 2 ;;
    esac
done
exit "$STATUS"
