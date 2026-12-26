p='/home/user/omglang/tools/gb/gba_core.omg'
s=open(p).read()
def sub(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90])
    s=s.replace(a,b)
i=s.index('proc dma_write_cnt_h('); j=s.index('\n}\n',i)+3
r=s[i:j]
assert r.count('dma_run(ch)')==1
r=r.replace('dma_run(ch)','dma_start(ch, cpu_cyc)')
s=s[:i]+'''# A transfer that starts by itself does so 3 cycles later, and until then the
# program goes on.
alloc dma_at := INF_CYC
alloc dma_waits := 0                     # one bit for each channel

proc dma_start(ch, now) {
    dma_waits |= 1 << ch
    dma_at := now + 3
    if dma_at < next_event_cyc { next_event_cyc := dma_at }
}

proc dma_begin() {
    dma_at := INF_CYC
    alloc waits := dma_waits
    dma_waits := 0
    for ch in 0..4 {
        if ((waits >> ch) & 1) != 0 and (dma_cnt_h[ch] & 0x8000) != 0 { dma_run(ch) }
    }
}

'''+r+s[j:]
sub('''    if irq_at < m { m := irq_at }
''','''    if irq_at < m { m := irq_at }
    if dma_at < m { m := dma_at }
''')
sub('''    loop cpu_cyc >= next_event_cyc and guard < 4096 {
''','''    loop cpu_cyc >= next_event_cyc and guard < 4096 {
        if cpu_cyc >= dma_at { dma_begin() }
''')
sub('''    irq_at := INF_CYC

    if use_real_bios''','''    irq_at := INF_CYC
    dma_at := INF_CYC
    dma_waits := 0

    if use_real_bios''')
sub('    alloc n := cycles + 60                 # entering and leaving\n','    alloc n := cycles + 45                 # entering and leaving\n')
sub('''    cpu_switch_mode(0x13)
    alloc sp := (reg[13] - 16)''','''    n -= 22                                # what the way through 0x0100 takes
    if n < 1 { n := 1 }
    cpu_switch_mode(0x13)
    alloc sp := (reg[13] - 16)''')
open(p,'w').write(s)
