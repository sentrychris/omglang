#!/bin/bash
# OMG OS on processors of other kinds than the one that QEMU makes when nobody asks.
#
# Bochs imitates Intel's processors one by one, with what they can and with some of
# what they do at bad moments. The kernel chooses its way in and out of programs by the
# processor (tools/os/kernel/apart.omg and guesses.omg), so each of these machines runs
# another one. The same test programs run in all of them, one after the other, and have
# to say what they say on Linux.
#
# Needs bochs with its X display, Xvfb and SeaBIOS; without them only the machine in QEMU
# runs, unless OMG_OS_REQUIRE_QEMU=1, when that is a failure.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

OSP_W="$TMPDIR_TEST/os-processors"
OSP_QEMU="${QEMU:-qemu-system-x86_64}"
OSP_BOCHS="${BOCHS:-bochs-bin}"
OSP_BIOS="${OMG_SEABIOS:-/usr/share/seabios}"
OSP_SILENCE="${OMG_OS_BOOT_TIMEOUT:-90}"
OSP_X=""
mkdir -p "$OSP_W"

section "OMG OS: other processors"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ] || ! command -v "$OSP_QEMU" > /dev/null 2>&1; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "qemu-system-x86_64 is installed" "OMG_OS_REQUIRE_QEMU is set and $OSP_QEMU was not found"
    else
        echo "  (skipped: needs qemu-system-x86_64 on Linux)"
    fi
    end_suite
fi

for osp_p in urunner umovss uguesses urest uthreads utrace usignals; do
    { cat tests/fixtures/os/rawlib.omg; tail -n +2 "tests/fixtures/os/$osp_p.omg"; } > "$OSP_W/$osp_p.omg"
    osp_said=$("$OMG_NATIVE" --build --raw "$OSP_W/$osp_p.omg" "$OSP_W/$osp_p" 2>&1)
    assert_contains "$osp_p builds" "built:" "$osp_said"
done
osp_said=$("$OMG_NATIVE" tools/os/build_os.omg --add "$OSP_W/urunner=bin/init" --add "$OSP_W/uguesses=bin/test1" \
    --add "$OSP_W/umovss=bin/test2" --add "$OSP_W/urest=bin/test3" --add "$OSP_W/utrace=bin/test4" \
    --add "$OSP_W/uthreads=bin/test5" --add "$OSP_W/usignals=bin/test6" "$OSP_W/os" 2>&1)
assert_eq "a disk with them on it is built" "0" "$?"

# osp_wait <log> <process>: until all tests have run, the machine is gone, or nothing new has
# been said for a while.
osp_wait() {
    local log="$1" pid="$2" size=0 now still=0
    while [ "$still" -lt $((OSP_SILENCE * 5)) ]; do
        sleep 0.2
        grep -aq '^all tests have run\|^\[PANIC\].*has stopped' "$log" 2> /dev/null && break
        kill -0 "$pid" 2> /dev/null || break
        now=$(wc -c < "$log" 2> /dev/null || echo 0)
        still=$((still + 1))
        [ "$now" != "$size" ] && still=0
        size=$now
    done
    sleep 0.2
    kill "$pid" 2> /dev/null
    wait "$pid" 2> /dev/null
}

# osp_bochs <name> <model> <cores>
osp_bochs() {
    local w="$OSP_W/$1" size cylinders pid
    mkdir -p "$w"
    size=$(wc -c < "$OSP_W/os.img")
    cylinders=$(((size + 516095) / 516096))
    cp "$OSP_W/os.img" "$w/disk"
    truncate -s $((cylinders * 516096)) "$w/disk"
    # The clock chip's memory is where SeaBIOS looks for the number of cores (0x5F) and the
    # size of the memory: here 256 MiB (0x34 and 0x35, 64 KiB each, from 16 MiB on).
    printf "$(printf '\\x00%.0s' {1..24})\\xFC$(printf '\\x00%.0s' {1..24})\\xFC\\x00\\x00\\x00\\x0F$(printf '\\x00%.0s' {1..41})\\x0$(($3 - 1))$(printf '\\x00%.0s' {1..32})" > "$w/cmos"
    cat > "$w/rc" <<EOF
megs: 256
cpu: model=$2, count=$3, ips=60000000, reset_on_triple_fault=0
romimage: file=$OSP_BIOS/bios.bin
vgaromimage: file=$OSP_BIOS/vgabios-stdvga.bin
display_library: x
vga: extension=vbe, update_freq=1
pci: enabled=1, chipset=i440fx, slot1=pcivga
ata0-master: type=disk, path=$w/disk, mode=flat, cylinders=$cylinders, heads=16, spt=63
boot: disk
cmosimage: file=$w/cmos, rtc_init=time0
com1: enabled=1, mode=file, dev=$w/log
clock: sync=none, time0=utc
log: $w/bochs.log
panic: action=report
error: action=report
info: action=ignore
debug: action=ignore
sound: driver=dummy
plugin_ctrl: speaker=0
EOF
    echo c > "$w/go"
    : > "$w/log"
    (cd "$w" && DISPLAY="$OSP_X" exec "$OSP_BOCHS" -q -f rc -rc go > out 2>&1 < /dev/null) &
    pid=$!
    osp_wait "$w/log" "$pid"
    cp "$w/log" "$OSP_W/$1.log" 2> /dev/null
    rm -f "$w/disk"
}

osp_qemu() {
    "$OSP_QEMU" -m 256M -display none -vga std -serial "file:$OSP_W/$1.log" -no-reboot -snapshot -nic none \
        -drive "format=raw,file=$OSP_W/os.img" -smp "$2" \
        -fw_cfg name=opt/omgos/cmdline,string="$3" > /dev/null 2>&1 &
    osp_wait "$OSP_W/$1.log" "$!"
}

osp_qemu apart 4 pti=on &

osp_all=(apart)
if command -v "$OSP_BOCHS" > /dev/null 2>&1 && command -v Xvfb > /dev/null 2>&1 && [ -r "$OSP_BIOS/bios.bin" ]; then
    Xvfb -displayfd 5 -screen 0 1280x1024x24 -nolisten tcp -noreset 5> "$OSP_W/display" > /dev/null 2>&1 &
    osp_xvfb=$!
    for ((i = 0; i < 100; i++)); do
        [ -s "$OSP_W/display" ] && break
        sleep 0.1
    done
    OSP_X=":$(cat "$OSP_W/display")"
    osp_bochs penryn core2_penryn_t9600 1 &
    osp_bochs broadwell broadwell_ult 2 &
    osp_bochs tigerlake tigerlake 2 &
    osp_all=(apart penryn broadwell tigerlake)
elif [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
    fail "Bochs is installed" "OMG_OS_REQUIRE_QEMU is set, and $OSP_BOCHS, Xvfb or $OSP_BIOS/bios.bin was not found"
else
    echo "  (only QEMU: there is no Bochs with its X display, no Xvfb or no SeaBIOS)"
fi
for job in $(jobs -p); do
    [ "$job" = "${osp_xvfb:-}" ] || wait "$job"
done
[ -n "${osp_xvfb:-}" ] && kill "$osp_xvfb"

osp_text() {
    case $1 in
        meltdown) printf '%s\n' "Mitigation: PTI" "Mitigation: PTE Inversion" "Vulnerable" "Vulnerable" \
            "Vulnerable; RSB filling" ;;
        # QEMU's own processor has none of it. Here it was told to act as if.
        apart) printf '%s\n' "Mitigation: PTI" "Not affected" "Not affected" "Vulnerable" "Vulnerable; RSB filling" ;;
        tigerlake) printf '%s\n' "Not affected" "Not affected" "Mitigation: Clear CPU buffers; SMT vulnerable" \
            "Vulnerable" "Mitigation: Enhanced / Automatic IBRS; IBPB: conditional; RSB filling" ;;
    esac
}

# osp_part <log> <n>: what test n has said there, without what the kernel says in between,
# also in the middle of a line.
osp_part() {
    tr -d '\r' < "$1" | sed '1,/Starting \/bin\/init/d' | sed -z 's/\[PROGRAM\] [^\n]*\n//g; s/\[OMG-OS\] [^\n]*\n//g' |
        awk -v n="$2" 'BEGIN { at = 1 } /^test[0-9] ended with / { if (at == n) print "ended with " $4; at++; next } at == n { print }'
}

"$OSP_W/urest" > "$OSP_W/urest.linux" 2>&1
"$OSP_W/uthreads" > "$OSP_W/uthreads.linux" 2>&1
"$OSP_W/utrace" > "$OSP_W/utrace.linux" 2>&1
"$OSP_W/usignals" > "$OSP_W/usignals.linux" 2>&1
for m in "${osp_all[@]}"; do
    osp_log="$OSP_W/$m.log"
    case $m in
        apart) osp_kind="QEMU, page tables apart, four cores" osp_does=apart ;;
        penryn) osp_kind="Core 2 of 2008" osp_does=meltdown ;;
        broadwell) osp_kind="Core of 2015, two of them" osp_does=meltdown ;;
        tigerlake) osp_kind="Core of 2020, two of them" osp_does=tigerlake ;;
    esac
    assert_contains "$osp_kind: the kernel is well" "RESULT PASS" "$(grep -a 'RESULT\|FAIL' "$osp_log")"
    assert_eq "$osp_kind: what the kernel does for it" "$(osp_text "$osp_does")
read the kernel's memory = 11
ended with 0" "$(osp_part "$osp_log" 1)"
    if [ "$m" != apart ]; then
        assert_eq "$osp_kind: a watched word right before a system call" "watch the word = 0
also when it is only read = 0
how often it stopped = 0
how it ended = 0
right answers of the kernel = 1000
ended with 0" "$(osp_part "$osp_log" 2)"
    fi
    assert_eq "$osp_kind: calls for files, memory and turns are as on Linux" "$(cat "$OSP_W/urest.linux")
ended with 0" "$(osp_part "$osp_log" 3)"
    assert_eq "$osp_kind: a debugger sees the same" "$(cat "$OSP_W/utrace.linux")
ended with 0" "$(osp_part "$osp_log" 4)"
    assert_eq "$osp_kind: and threads do the same" "$(cat "$OSP_W/uthreads.linux")
ended with 0" "$(osp_part "$osp_log" 5)"
    assert_eq "$osp_kind: faults and signals are as on Linux" "$(cat "$OSP_W/usignals.linux")
ended with 0" "$(osp_part "$osp_log" 6)"
    assert_eq "$osp_kind: nothing panicked" "" "$(grep -a '^\[PANIC\]\|^\[FAULT\]\|^BUG' "$osp_log")"
done

end_suite
