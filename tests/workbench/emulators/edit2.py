p='/home/user/omglang/tools/gb/gba_core.omg'
s=open(p).read()
def sub(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90])
    s=s.replace(a,b)
sub('alloc TMR_MASK := [0, 63, 255, 1023]\n','')
sub('                tmr_sub[b] := 0\n','')
sub('        tmr_sub[i] := 0\n','')
sub('        ss_put_u16(hdr, tmr_sub[i])\n','        ss_put_u16(hdr, 0)             # was the part of a tick since tmr_base_cyc\n')
sub('''        tmr_base_cyc[i] := tb
        alloc ts := ss_get_u16(data, pos) & TMR_MASK[tc & 3] pos += 2
        tmr_sub[i] := ts
''','''        alloc sh := TMR_SHIFT[tc & 3]
        tb -= ss_get_u16(data, pos) & ((1 << sh) - 1) pos += 2
        tmr_base_cyc[i] := tb
''')
sub('''            alloc sh := TMR_SHIFT[tc & 3]
            alloc no := tb + ((0x10000 - tmr_cnt[i]) << sh) - ts
''','''            alloc no := tb + ((0x10000 - tmr_cnt[i]) << sh)
''')
sub('''    pos += 4                       # what an unmapped read found; made up when needed now
    cpu_branched := false
    irq_check_pending := false
''','''    # How far the processor is from noticing an interrupt. Older states have
    # another number here, which irq_look below makes good.
    alloc notice := ss_get_u32(data, pos) pos += 4
    cpu_branched := false
    irq_check_pending := notice == 16
    irq_at := INF_CYC
    if notice >= 1 and notice <= 7 { irq_at := cpu_cyc + notice }
''')
sub('''    reg_if := ss_get_u16(data, pos) & 0x3FFF pos += 2
''','''    reg_if := ss_get_u16(data, pos) & 0x3FFF pos += 2
    if not irq_check_pending { irq_look(cpu_cyc) }
''')
sub('''    cpu_cyc := 0
    irq_check_pending := false
''','''    cpu_cyc := 0
    irq_check_pending := false
    irq_at := INF_CYC
''')
i=s.index('ss_put_u32(hdr, bios_last_read)\n'); k=s.index('\n',i)+1; e=s.index('\n',k)
print(repr(s[k:e]))
s=s[:k]+'''    alloc notice := 0
    if irq_check_pending { notice := 16 }
    elif irq_at != INF_CYC { notice := irq_at - cpu_cyc }
    ss_put_u32(hdr, notice)'''+s[e:]
open(p,'w').write(s)
