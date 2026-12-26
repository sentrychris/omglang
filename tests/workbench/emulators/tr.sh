#!/bin/bash
# tr.sh build | tr.sh MODE FRAMES FILTER ROM...: writes and reads of PPU registers with their dots
D=$PWD; cd /tmp/w/tr
if [ "$1" = build ]; then
python3 - <<'P'
s=open('/home/user/omglang/tools/gb/core.omg').read()
a='proc io_write(addr, val) {\n'; assert s.count(a)==1
s=s.replace(a,a+'    if trace_on and addr >= 0xFF40 and addr < 0xFF50 { emit "W " + hex(addr) + " " + hex(val) + " ly " + cur_line + " dot " + (now - line_t) + " m3 " + m3_state + " x " + dot_x + " pc " + hex(reg_pc) }\n    if trace_on and addr == 0xFF0F { emit "W IF " + hex(val) + " ly " + cur_line + " dot " + (now - line_t) }\n')
a='proc io_read(addr) {\n'; assert s.count(a)==1
s=s.replace(a,a+'    if trace_on and (addr == 0xFF41 or addr == 0xFF0F) { emit "R " + hex(addr) + " ly " + cur_line + " dot " + (now - line_t) + " mode " + ppu_mode + " if " + reg_if + " m0 " + (m0_t - line_t) }\n')
a='proc enter_irq() {\n'
if s.count(a)==1: s=s.replace(a,a+'    if trace_on { emit "IRQ ly " + cur_line + " dot " + (now - line_t) + " if " + reg_if }\n')
s=s.replace('import "','import "/home/user/omglang/tools/gb/').replace('alloc win_line := -1\n','alloc win_line := -1\nalloc trace_on := false\nproc set_trace(v) { trace_on := v == true }\n',1)
open('core.omg','w').write(s)
open('tr.omg','w').write(''';;;omg
import "core.omg" as gb
proc main() {
    alloc f := file_open(args[3], "rb")
    alloc rom := file_read(f)
    file_close(f)
    if args[1] == "1" { rom[0x143] := 0 } elif args[1] == "2" { rom[0x143] := 0x80 }
    gb.init(rom)
    alloc n := int(args[2])
    for i in 0..n { if i == n - 1 or n < 0 { gb.set_trace(true) } gb.step_frame() }
}
main()
''')
P
grep -n '^import' core.omg
/home/user/omglang/bin/omg --build tr.omg tr
else
M=$1; F=$2; G=$3; shift 3
for r in "$@"; do [[ $r = /* ]] || r=$D/$r; echo "== $(basename $r)"; ./tr $M $F $r | grep -E "$G" | uniq | head -${N:-12}; done
fi
