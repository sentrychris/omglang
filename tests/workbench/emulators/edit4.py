p='/home/user/omglang/tools/gb/gba_core.omg'
s=open(p).read()
def sub(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90])
    s=s.replace(a,b)
def proc(name,new):
    global s
    i=s.index('proc %s('%name); j=s.index('\n}\n',i)+3
    s=s[:i]+new.lstrip('\n')+s[j:]
def swi(a,b,new):
    global s
    i=s.index('    if swi_num == %s'%a); j=s.index('    if swi_num == %s'%b,i+10)
    s=s[:i]+new.lstrip('\n')+s[j:]
sub('''    #   0x00E8: MOVS pc, lr
''','''    #   0x00E8: MOVS pc, lr
    #
    # 0x0100: the rest of an SWI that takes long, see bios_wait. SWI 0xF0 lets
    # the cycles in r12 pass.
    #   0x0100: SWI  0xF00000
    #   0x0104: B    0x00D8
''')
sub('''    for n in 0..length(code) { bios_put32(hle_bios, 0x0080 + (n << 2), code[n]) }
''','''    for n in 0..length(code) { bios_put32(hle_bios, 0x0080 + (n << 2), code[n]) }
    bios_put32(hle_bios, 0x0100, 0xEFF00000)
    bios_put32(hle_bios, 0x0104, 0xEAFFFFF3)
''')
# copies
sub('proc dma_run(ch) {','''# Copies `n` bytes at once where nothing but memory is involved, and says
# whether it did.
proc copy_run(src, dst, n) {
    alloc sr := src >> 24
    alloc dr := dst >> 24
    alloc d := 0
    if dr == 2 {
        d := dst & 0x3FFFF
        if d + n > 0x40000 { return false }
    } elif dr == 3 {
        d := dst & 0x7FFF
        if d + n > 0x8000 { return false }
    } elif dr == 6 {
        d := dst & 0x1FFFF
        if d + n > 0x18000 { return false }
    } else {
        return false
    }
    alloc from := rom
    alloc f := 0
    if sr >= 8 and sr < 13 {
        f := src & 0x1FFFFFF
        if f + n > rom_len or (f < 0xCA and (gpio_ctrl & 1) != 0) { return false }
    } elif sr == 2 {
        from := ewram
        f := src & 0x3FFFF
        if f + n > 0x40000 { return false }
    } elif sr == 3 {
        from := iwram
        f := src & 0x7FFF
        if f + n > 0x8000 { return false }
    } elif sr == 6 {
        from := vram
        f := src & 0x1FFFF
        if f + n > 0x18000 { return false }
    } else {
        return false
    }
    # One word after the other, a copy that overlaps upwards repeats itself.
    if sr == dr and f < d and f + n > d { return false }
    if dr == 6 {
        bytes_copy(from, f, vram, d, n)
        return true
    }
    alloc piece := d >> 5
    alloc last := (d + n - 1) >> 5
    if dr == 2 {
        bytes_copy(from, f, ewram, d, n)
        piece += 1024
        last += 1024
    } else {
        bytes_copy(from, f, iwram, d, n)
    }
    loop piece <= last {
        if code_ram[piece] != 0 { code_changed(piece) }
        piece += 1
    }
    return true
}

# Fills `n` bytes with the word that write32 has just put at `dst`.
proc fill_run(dst, n) {
    alloc done := 4
    loop done < n {
        alloc more := done
        if more > n - done { more := n - done }
        if not copy_run(dst, dst + done, more) { return false }
        done += more
    }
    return true
}

# What a transfer costs, as DMA does it: 2 cycles for each unit and the waits
# of both sides.
proc timing_dma(src, dst, n, wide) {
    alloc a := (src >> 24) & 15
    alloc b := (dst >> 24) & 15
    if wide { return (n << 1) + ws_n32[a] + ws_n32[b] + (n - 1) * (ws_s32[a] + ws_s32[b]) }
    return (n << 1) + ws_n16[a] + ws_n16[b] + (n - 1) * (ws_s16[a] + ws_s16[b])
}

proc dma_run(ch) {''')
sub('''        dma_int_sad[ch] := sad
        if (ctrl & 0x0200) == 0 {''','''        cpu_cyc += timing_dma(dma_int_sad[ch], dad, 4, true)
        dma_int_sad[ch] := sad
        if (ctrl & 0x0200) == 0 {''')
sub('''    alloc i := 0
    if is32 {
        loop i < cnt {
            alloc v := 0
            if sad''','''    alloc cost := timing_dma(sad, dad, cnt, is32)
    alloc i := 0
    alloc size := cnt * step
    if cnt >= 8 and src_inc == step and dst_inc == step and copy_run(sad, dad, size) {
        i := cnt
        sad += size
        dad += size
        if is32 {
            dma_last_val[ch] := read32(sad - 4)
        } else {
            alloc v := read16(sad - 2)
            dma_last_val[ch] := v | (v << 16)
        }
        sad &= 0x0FFFFFFF
        dad &= 0x0FFFFFFF
    }
    if is32 {
        loop i < cnt {
            alloc v := 0
            if sad''')
sub('    cpu_cyc += (cnt << 1) + 2\n','    cpu_cyc += cost\n')
# arithmetic
proc('bios_atan','''
# The BIOS computes with 32 bits and lets them overflow.
alloc atan_a := 0
alloc atan_b := 0

proc bios_atan(i) {
    alloc a := -(s32((i * i) & 0xFFFFFFFF) >> 14)
    alloc b := 0xA9
    for k in ATAN_TBL { b := (s32((b * a) & 0xFFFFFFFF) >> 14) + k }
    atan_a := a
    atan_b := b
    return s32((i * b) & 0xFFFFFFFF) >> 16
}
''')
sub('# The BIOS computes with 32 bits and lets them overflow.\n','''alloc ATAN_TBL := [0x390, 0x91C, 0xFB6, 0x16AA, 0x2081, 0x3651, 0xA2F9]

# The BIOS computes with 32 bits and lets them overflow.
''')
proc('bios_diff16',s[s.index('proc bios_diff16('):s.index('\n}\n',s.index('proc bios_diff16('))+3]+'''
# === Built-in BIOS Calls ======================================================
#
# The work of a call is done at once, but its time passes: bios_wait lets it.
# How long a call takes is counted like mGBA does for Div, Sqrt, ArcTan, CpuSet,
# CpuFastSet and LZ77. For the others it is an estimate.

# Bytes and halfwords cost the same.
proc bios_load(a) { return 2 + ws_n16[(a >> 24) & 15] }
proc bios_store(a) { return 1 + ws_n16[(a >> 24) & 15] }

proc bios_wait(cycles, ret_pc) {
    alloc n := cycles + 60                 # entering and leaving
    if cpu_cyc + n <= next_event_cyc {
        cpu_cyc += n
        return none
    }
    # Something happens before the call ends, an interrupt perhaps, and that
    # must not be late. So the processor waits at 0x0100 with the rest in r12.
    alloc old := get_cpsr()
    cpu_switch_mode(0x13)
    alloc sp := (reg[13] - 16) & 0xFFFFFFFF
    write32(sp, old)
    write32(sp + 4, reg[2])
    write32(sp + 8, reg[12])
    write32(sp + 12, ret_pc)
    reg[13] := sp
    reg[12] := n
    thumb_mode := false
    cpu_pc := 0x00000100
    cpu_branched := true
}

proc bios_wait_more() {
    alloc n := next_event_cyc - cpu_cyc
    if n < 1 { n := 1 }
    if n > reg[12] { n := reg[12] }
    cpu_cyc += n
    reg[12] -= n
    if reg[12] > 0 {
        cpu_pc := 0x00000100
        cpu_branched := true
    }
}

proc bit_length(v) {
    alloc n := 0
    alloc x := v
    loop x > 0 {
        x := x >> 1
        n += 1
    }
    return n
}

proc bios_div(num, den) {
    if den == 0 {
        if num < 0 { reg[0] := 0xFFFFFFFF } else { reg[0] := 1 }
        reg[1] := num & 0xFFFFFFFF
        reg[3] := 1
        return 24
    }
    alloc q := bios_div_trunc(num, den)
    reg[0] := q & 0xFFFFFFFF
    reg[1] := (num - q * den) & 0xFFFFFFFF
    alloc aq := q
    if aq < 0 { aq := -aq }
    reg[3] := aq & 0xFFFFFFFF
    alloc rounds := bit_length(aq)
    if rounds < 1 { rounds := 1 }
    return 11 + 13 * rounds
}

proc bios_atan2(x, y) {
    reg[3] := 0x170
    if y == 0 {
        if x < 0 { return 0x8000 }
        return 0
    }
    if x == 0 {
        if y < 0 { return 0xC000 }
        return 0x4000
    }
    alloc ax := x
    alloc ay := y
    if ax < 0 { ax := -ax }
    if ay < 0 { ay := -ay }
    alloc res := 0
    if ax > ay or (ax == ay and (x > 0 or y > 0)) {
        res := bios_atan(bios_div_trunc(s32((y << 14) & 0xFFFFFFFF), x))
        if x < 0 { res += 0x8000 }
    } else {
        res := 0x4000 - bios_atan(bios_div_trunc(s32((x << 14) & 0xFFFFFFFF), y))
        if y < 0 { res += 0x8000 }
    }
    reg[1] := atan_a & 0xFFFFFFFF
    return res & 0xFFFF
}

# The square root, found as the BIOS finds it to know how long that takes.
proc bios_sqrt(x) {
    alloc cycles := 53
    alloc upper := x
    alloc bound := 1
    loop bound < upper {
        upper := upper >> 1
        bound := bound << 1
        cycles += 6
    }
    if x == 0 {
        reg[0] := 0
        return cycles
    }
    loop true {
        cycles += 6
        upper := x
        alloc accum := 0
        alloc lower := bound
        alloc more := true
        loop more {
            cycles += 5
            alloc half := upper >> 1
            more := lower < half
            if lower <= half { lower := lower << 1 }
        }
        more := true
        loop more {
            cycles += 8
            accum := accum << 1
            if upper >= lower {
                accum += 1
                upper -= lower
            }
            more := lower != bound
            if more { lower := lower >> 1 }
        }
        alloc before := bound
        bound := (bound + accum) >> 1
        if bound >= before {
            reg[0] := before
            return cycles
        }
    }
}

proc bios_cpu_set() {
    alloc n := reg[2] & 0x1FFFFF
    alloc fill := (reg[2] & 0x01000000) != 0
    alloc wide := (reg[2] & 0x04000000) != 0
    alloc step := 2
    if wide { step := 4 }
    alloc size := n * step
    alloc src := reg[0]
    alloc dst := reg[1]
    # The BIOS does not let itself be read.
    if n == 0 or (src & 0x0E000000) == 0 or ((src + size) & 0x0E000000) == 0 { return 20 }
    # The save memory has 8 lines: there every address counts.
    alloc bent := 0
    if (src >> 25) != 7 {
        if wide { src &= 0xFFFFFFFC }
        else {
            bent := (src & 1) << 3
            src &= 0xFFFFFFFE
        }
    }
    dst &= 0x100000000 - step
    alloc a := (src >> 24) & 15
    alloc b := (dst >> 24) & 15
    alloc each := 6
    if wide {
        each += ws_n32[b]
        if not fill { each += 3 + ws_n32[a] }
    } else {
        each += ws_n16[b]
        if not fill { each += 3 + ws_n16[a] }
    }
    alloc i := 0
    if fill {
        alloc v := 0
        if wide { v := read32(src) } else { v := read16(src) >> bent }
        if size >= 32 {
            # The first word by hand, the rest at once.
            alloc ok := false
            if wide {
                write32(dst, v)
                ok := fill_run(dst, size)
            } else {
                write16(dst, v)
                write16(dst + 2, v)
                ok := fill_run(dst, size)
            }
            if ok { return 30 + n * each }
        }
        loop i < size {
            if wide { write32(dst + i, v) } else { write16(dst + i, v) }
            i += step
        }
    } elif bent != 0 or size < 16 or not copy_run(src, dst, size) {
        loop i < size {
            if wide { write32(dst + i, read32(src + i)) } else { write16(dst + i, read16(src + i) >> bent) }
            i += step
        }
    }
    return 30 + n * each
}

proc bios_cpu_fast_set() {
    alloc n := ((reg[2] & 0x1FFFFF) + 7) & 0x3FFFF8
    alloc size := n << 2
    alloc src := reg[0]
    alloc dst := reg[1] & 0xFFFFFFFC
    if n == 0 or (src & 0x0E000000) == 0 or ((src + size) & 0x0E000000) == 0 { return 20 }
    if (src >> 25) != 7 { src &= 0xFFFFFFFC }
    alloc each := 13 + timing_block_more((dst >> 24) & 15, 8)
    alloc i := 0
    if (reg[2] & 0x01000000) != 0 {
        alloc v := read32(src)
        write32(dst, v)
        if not fill_run(dst, size) {
            loop i < size {
                write32(dst + i, v)
                i += 4
            }
        }
    } else {
        each += 10 + timing_block_more((src >> 24) & 15, 8)
        if not copy_run(src, dst, size) {
            loop i < size {
                write32(dst + i, read32(src + i))
                i += 4
            }
        }
    }
    return 40 + (n >> 3) * each
}
''')
# exec_swi
sub('''    bios_last_read := 0xE3A02004
    if swi_num == 0x00 {''','''    if swi_num == 0xF0 and cur_pc == 0x0100 {
        bios_wait_more()
        return none
    }

    bios_last_read := 0xE3A02004
    alloc ret_pc := (cur_pc + 4) & 0xFFFFFFFF
    if is_thumb { ret_pc := (cur_pc + 2) & 0xFFFFFFFF }
    if swi_num == 0x00 {''')
sub('''        alloc old_cpsr := get_cpsr()
        alloc ret_pc := (cur_pc + 4) & 0xFFFFFFFF
        if is_thumb { ret_pc := (cur_pc + 2) & 0xFFFFFFFF }
        cpu_switch_mode(0x13)
        spsr_svc := old_cpsr
        reg[14] := ret_pc
        thumb_mode := false
        irq_disable := true
        if swi_num == 0x05 {''','''        alloc old_cpsr := get_cpsr()
        cpu_switch_mode(0x13)
        spsr_svc := old_cpsr
        reg[14] := ret_pc
        thumb_mode := false
        irq_disable := true
        if swi_num == 0x05 {''')
i=s.index('    if swi_num == 0x06 or swi_num == 0x07 {'); j=s.index('    if swi_num == 0x0D {',i)
s=s[:i]+'''    if swi_num == 0x06 { bios_wait(bios_div(s32(reg[0]), s32(reg[1])), ret_pc) return none }
    if swi_num == 0x07 { bios_wait(bios_div(s32(reg[1]), s32(reg[0])), ret_pc) return none }
    if swi_num == 0x08 { bios_wait(bios_sqrt(reg[0]), ret_pc) return none }
    if swi_num == 0x09 {
        reg[0] := bios_atan(s32(reg[0])) & 0xFFFFFFFF
        reg[1] := atan_a & 0xFFFFFFFF
        reg[3] := atan_b & 0xFFFFFFFF
        bios_wait(60, ret_pc)
        return none
    }
    if swi_num == 0x0A {
        reg[0] := bios_atan2(s32(reg[0]), s32(reg[1]))
        bios_wait(170, ret_pc)
        return none
    }
    if swi_num == 0x0B { bios_wait(bios_cpu_set(), ret_pc) return none }
    if swi_num == 0x0C { bios_wait(bios_cpu_fast_set(), ret_pc) return none }

'''+s[j:]
open(p,'w').write(s)
