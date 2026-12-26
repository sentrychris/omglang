#!/bin/bash
# debug copy of the core with a getter for its plain variables
cd /tmp/w/dbg
python3 - <<'P'
import re
s=open('/home/user/omglang/tools/gb/gba_core.omg').read()
names=[m for m in re.findall(r'^alloc (\w+) :=',s,re.M)]
g='\nproc dbg_get(n) {\n'
for n in names:
    if n.isupper(): continue
    g+='    if n == "%s" { return %s }\n'%(n,n)
g+='    return none\n}\n'
s=s.replace('../lib','/home/user/omglang/tools/lib')

a='proc io_write16(off, val) {\n'
assert a in s
s=s.replace(a,a+'    if dbg_on { emit "W " + hex(off & 0x3FF) + "=" + hex(val & 0xFFFF) + " y" + ppu_vcount + " hb" + ppu_in_hblank + " cyc" + (cpu_cyc - ppu_next_cyc) + " pc " + hex(cpu_pc) }\n')
a='proc cpu_enter_irq() {\n'
assert a in s
s=s.replace(a,a+'    if dbg_on { emit "IRQ if " + hex(reg_if) + " ie " + hex(reg_ie) + " y" + ppu_vcount + " hb" + ppu_in_hblank + " cyc" + (cpu_cyc - ppu_next_cyc) + " pc " + hex(cpu_pc) }\n')
a='proc timer_read_cnt(t) {\n'
assert a in s
s=s.replace(a,a+'    if dbg_on { emit "RD t" + t + " cyc" + (cpu_cyc - ppu_next_cyc) + " pc " + hex(cpu_pc) }\n')
g+='alloc dbg_on := false\nproc dbg_set(v) { dbg_on := v }\n'
open('/tmp/w/dbg/core.omg','w').write(s+g)
P
grep -n '^import' core.omg
sed -E 's#"../../../home/user/omglang/tools/gb/gba_core.omg"#"core.omg"#; s/gba\.(cpu_pc|thumb_mode|cpu_halted|cpu_mode|irq_disable|reg_[a-z0-9]+|save_type_name|save_size|has_rtc|ppu_vcount|cpu_cyc)/gba.dbg_get("\1")/g' dbg.omg > d.omg
cd /home/user/omglang; /tmp/w/buildc.sh dbgr /tmp/w/dbg/d.omg
