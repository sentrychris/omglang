import re
p='tools/gb/gba_core.omg'
s=open(p).read()
def sub(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90])
    s=s.replace(a,b)
def proc(name,new):
    global s
    i=s.index('proc %s('%name); j=s.index('\n}\n',i)+3
    s=s[:i]+new.lstrip('\n')+s[j:]
# --- 1. I/O happens at the start of the instruction
i=s.index('proc cpu_run() {'); j=s.index('proc reschedule()') if s.index('proc reschedule()')>i else len(s)
r=s[i:j]
r=r.replace('cpu_cyc := cyc\n                cpu_pc := base','cpu_cyc := cyc - ((w >> 8) & 255)\n                cpu_pc := base')
r=re.sub(r'(cyc := cpu_cyc) (\+ tm_data\[(?:0x[123]00 \| )?here \| \(region & 15\)\])',r'\1 + ((w >> 8) & 255) \2',r)
r=r.replace('''            cpu_cyc := cyc
            cpu_pc := base + ((at - 1) << shift)
            if op == 38''','''            cpu_cyc := cyc - ((w >> 8) & 255)
            cpu_pc := base + ((at - 1) << shift)
            if op == 38''').replace('cyc := cpu_cyc + tm_data[here | ((a >> 24) & 15)]','cyc := cpu_cyc + ((w >> 8) & 255) + tm_data[here | ((a >> 24) & 15)]')
s=s[:i]+r+s[j:]
# --- 2. interrupts
sub('alloc irq_check_pending := false\n','''alloc irq_check_pending := false
alloc irq_at := INF_CYC                  # when the processor notices an interrupt
''')
sub('''proc irq_waits() {''','''# The processor notices an interrupt 7 cycles after it was raised or allowed.
proc irq_look(now) {
    if (reg_ie & reg_if) != 0 and irq_at == INF_CYC {
        irq_at := now + 7
        if irq_at < next_event_cyc { next_event_cyc := irq_at }
    }
}

proc irq_raise(bit, now) {
    reg_if |= bit
    irq_look(now)
}

proc irq_waits() {''')
s=re.sub(r'reg_if \|= ([^\n]+)\n(\s+)irq_check_pending := true\n',lambda m:'irq_raise(%s, cpu_cyc)\n'%m[1].strip().removeprefix('(').removesuffix(')') if m[1].startswith('(1 <<') else 'irq_raise(%s, cpu_cyc)\n'%m[1],s)
s=s.replace('''        reg_ie := v & 0x3FFF
        irq_check_pending := true
''','''        reg_ie := v & 0x3FFF
        irq_look(cpu_cyc)
''')
s=s.replace('''        if reg_ime != 0 {
            irq_check_pending := true
        }''','''        if reg_ime != 0 { irq_look(cpu_cyc) }''')
s=s.replace('if reg_ime != 0 { irq_check_pending := true }','if reg_ime != 0 { irq_look(cpu_cyc) }')
sub('''    if was_dis and not irq_disable {
        irq_check_pending := true
    }''','''    if was_dis and not irq_disable { irq_look(cpu_cyc) }''')
sub('''    cpu_halted := false
    cpu_cyc += 3
}''','''    cpu_halted := false
    cpu_cyc += tm_b32[0]
}''')
sub('''    if tmr_next_ovf[3] < m { m := tmr_next_ovf[3] }
    next_event_cyc := m
''','''    if tmr_next_ovf[3] < m { m := tmr_next_ovf[3] }
    if irq_at < m { m := irq_at }
    next_event_cyc := m
''')
sub('''        reschedule()
        guard += 1
    }
    if cpu_halted and (reg_ie & reg_if) != 0 {
        cpu_halted := false
    }
''','''        if cpu_cyc >= irq_at {
            irq_at := INF_CYC
            irq_check_pending := true
            cpu_halted := false
        }
        reschedule()
        guard += 1
    }
''')
proc('step_instruction','''
proc step_instruction() {
    if cpu_halted {
        if (reg_ie & reg_if) != 0 and irq_at == INF_CYC {
            cpu_halted := false
        } else {
            alloc before_h := cpu_cyc
            if next_event_cyc > cpu_cyc {
                cpu_cyc := next_event_cyc
            }
            process_events()
            return cpu_cyc - before_h
        }
    }
    if irq_check_pending {
        irq_check_pending := false
        if irq_waits() { cpu_enter_irq() }
    }
    alloc before := cpu_cyc
    if thumb_mode {
        exec_thumb()
    } else {
        exec_arm()
    }
    if cpu_cyc >= next_event_cyc {
        process_events()
    }
    if irq_check_pending {
        irq_check_pending := false
        if irq_waits() { cpu_enter_irq() }
    }
    return cpu_cyc - before
}
''')
sub('''            if (reg_ie & reg_if) != 0 {
                cpu_halted := false
            } else {
                alloc target := next_event_cyc''','''            if (reg_ie & reg_if) != 0 and irq_at == INF_CYC {
                cpu_halted := false
            } else {
                alloc target := next_event_cyc''')
sub('''            irq_check_pending := false
            if irq_waits() { cpu_enter_irq() }
            cpu_run()''','''            if irq_check_pending {
                irq_check_pending := false
                if irq_waits() { cpu_enter_irq() }
            }
            cpu_run()''')
# --- 3. timers
proc('timer_sync','''
proc timer_sync(t) {
    alloc ctrl := tmr_ctrl[t]
    if (ctrl & 0x80) == 0 or (t > 0 and (ctrl & 0x04) != 0) {
        tmr_next_ovf[t] := INF_CYC
        return none
    }
    alloc sh := TMR_SHIFT[ctrl & 3]
    alloc ticks := (cpu_cyc - tmr_base_cyc[t]) >> sh
    if ticks > 0 {
        tmr_base_cyc[t] += ticks << sh
        alloc nv := tmr_cnt[t] + ticks
        if nv >= 0x10000 {
            alloc rem := nv - 0x10000
            alloc period := 0x10000 - tmr_reload[t]
            alloc ovfs := 1 + (rem // period)
            tmr_cnt[t] := tmr_reload[t] + (rem % period)
            tmr_ovf_cyc := tmr_base_cyc[t] - (rem << sh)
            timer_handle_overflow(t, ovfs)
        } else {
            tmr_cnt[t] := nv
        }
    }
    timer_next(t)
}

# When the counter is full, unless its clock is the timer before it.
proc timer_next(t) {
    alloc ctrl := tmr_ctrl[t]
    if (ctrl & 0x80) != 0 and (t == 0 or (ctrl & 0x04) == 0) {
        tmr_next_ovf[t] := tmr_base_cyc[t] + ((0x10000 - tmr_cnt[t]) << TMR_SHIFT[ctrl & 3])
    } else {
        tmr_next_ovf[t] := INF_CYC
    }
}
''')
proc('timer_read_cnt','''
proc timer_read_cnt(t) {
    idle_no := true
    alloc ctrl := tmr_ctrl[t]
    if (ctrl & 0x84) != 0x80 or cpu_cyc >= tmr_next_ovf[t] {
        timer_sync_chain(t)
        ctrl := tmr_ctrl[t]
        if (ctrl & 0x84) != 0x80 { return tmr_cnt[t] & 0xFFFF }
    }
    # A program sees the counter as it was 2 cycles ago.
    return (tmr_cnt[t] + ((cpu_cyc - 2 - tmr_base_cyc[t]) >> TMR_SHIFT[ctrl & 3])) & 0xFFFF
}
''')
proc('timer_write_ctrl','''
proc timer_write_ctrl(t, val) {
    timer_sync_chain(t)
    alloc was := tmr_ctrl[t]
    alloc nv := val & 0xC7
    if t == 0 { nv &= 0xC3 }             # nothing comes before timer 0
    tmr_ctrl[t] := nv
    if (nv & 0x80) != 0 {
        if (was & 0x80) == 0 { tmr_cnt[t] := tmr_reload[t] }
        if (was & 0x87) != (nv & 0x87) {
            # The dividers run all the time, whether a timer uses them or not.
            alloc sh := TMR_SHIFT[nv & 3]
            tmr_base_cyc[t] := (cpu_cyc >> sh) << sh
        }
    }
    timer_next(t)
    reschedule()
}
''')
sub('''proc timer_handle_overflow(t, count) {
    alloc ctrl := tmr_ctrl[t]
    if (ctrl & 0x40) != 0 {
        irq_raise(1 << (3 + t), cpu_cyc)
    }
''','''alloc tmr_ovf_cyc := 0                   # when the overflow happened

proc timer_handle_overflow(t, count) {
    alloc ctrl := tmr_ctrl[t]
    if (ctrl & 0x40) != 0 { irq_raise(1 << (3 + t), tmr_ovf_cyc) }
''')
sub('alloc tmr_sub := [0, 0, 0, 0]\n','')
open(p,'w').write(s)
