P='/home/user/omglang/tools/gb/gba_core.omg'; s=open(P).read()
def rep(a,b,n=1):
    global s
    c=s.count(a); assert c==n,(c,a[:200]); s=s.replace(a,b)
def cut(a,b,new):
    global s
    assert s.count(a)==1,(s.count(a),a); i=s.index(a); j=s.index(b,i); s=s[:i]+new+s[j:]
rep('''# Registers 16 and 17 do not exist on the real processor: 16 always reads as 0,
# so that "register plus immediate" serves both forms of an instruction, and
# 17 takes results that nobody wants (CMP, TST, CMN, TEQ).
''','''# Registers 16 to 18 do not exist on the real processor: 16 always reads as 0,
# so that "register plus immediate" serves both forms of an instruction, 17
# takes results that nobody wants (TST, CMN, TEQ), and 18 holds an address that
# an operation of its own worked out: LDRB r0, [r1], #1 becomes OP_POST and
# LDRB r0, [r18].
#
# A shifted operand is kept in place of the immediate: bits 32..37 say how far to
# the left, 38..43 how far to the right, 44 that the sign is copied, and 45 that
# the result is taken off (see shift_code). One of the two distances is 0.
''')
rep('''alloc code_op := list_repeat(0, 131072)
alloc code_op2 := list_repeat(0, 131072)   # the operation behind a condition
alloc code_ctl := list_repeat(0, 131072)   # register lists, shifts and the like
alloc code_page := list_repeat(-1, 49616)
''','''# The numbers lie in bytes, lowest first, which the compiler reads in one go.
# These three are the largest arrays of the program; see "static" in the README.
alloc code_op := bytes_repeat(0, 1048576)
alloc code_op2 := bytes_repeat(0, 1048576) # the operation behind a condition
alloc code_ctl := bytes_repeat(0, 1048576) # the operation behind an address, or a register list
alloc code_page := bytes_repeat(0, 49616)  # slot + 1, or 0
''')
rep("alloc OP_MEM := 68\n","alloc OP_INDEX := 68\n")
rep("alloc OP_LDR_LSL := 72\n","")
rep('''alloc OP_IF := 240                         # 240..253, by condition: do code_op2 or nothing
''','''alloc OP_AND_SH := 76                      # 76..83: AND EOR SUB RSB ADD ORR BIC MVN with a shift
alloc OP_SUBS_SH := 84
alloc OP_RSBS_SH := 85
alloc OP_ADDS_SH := 86
alloc OP_POST := 87                        # [rn], #imm
alloc OP_PRE := 88                         # [rn, #imm]!
alloc OP_POST_INDEX := 89                  # [rn], rm
alloc OP_PRE_INDEX := 90                   # [rn, rm]!
alloc OP_ALU_I := 91
alloc OP_IF := 112                         # 112..125, by condition: do code_op2 or nothing
''')
rep('''    return op | (cost << 8) | (rd << 16) | (rn << 21) | (rm << 26) | ((imm & 0xFFFFFFFF) << 32)
}
''','''    return op | (cost << 8) | (rd << 16) | (rn << 21) | (rm << 26) | ((imm & 0xFFFFFFFF) << 32)
}

proc code_put(into, at, w) {
    alloc k := 0
    loop k < 8 {
        into[(at << 3) + k] := (w >> (k << 3)) & 255
        k += 1
    }
}

# How a register is shifted, by the shift of ARM: 0 LSL, 1 LSR, 2 ASR.
proc shift_code(type, n) {
    if type == 0 { return n }
    return (n << 6) | ((type >> 1) << 12)
}
''')
rep('''            code_page[slot_page[s]] := -1
''','''            code_page[slot_page[s]] := 0
''')
rep("    alloc s := code_page[first + number]\n","    alloc s := code_page[first + number] - 1\n")
rep("        s := code_page[first + number - 1]\n","        s := code_page[first + number - 1] - 1\n")
rep('''        code_op[at + i] := 0
''','''        code_op[(at + i) << 3] := 0
''')
rep("    alloc s := code_page[page]\n","    alloc s := code_page[page] - 1\n")
rep("            if slot_page[s] >= 0 { code_page[slot_page[s]] := -1 }\n","            if slot_page[s] >= 0 { code_page[slot_page[s]] := 0 }\n")
rep("        code_page[page] := s\n","        code_page[page] := s + 1\n")
rep("    code_op[at] := w\n    alloc region","    code_put(code_op, at, w)\n    alloc region")
rep("code_ctl[at] := code_list(list)","code_put(code_ctl, at, code_list(list))",s.count("code_ctl[at] := code_list(list)"))
rep("code_ctl[at] := code_list(imm8)","code_put(code_ctl, at, code_list(imm8))",s.count("code_ctl[at] := code_list(imm8)"))
rep('''# What OP_ALU finds in code_ctl: how the second operand is made, and the operation.
''','''# What OP_ALU has as its immediate: how the second operand is made, and the operation.
''')
rep('''        code_op2[at] := OP_ONE | (f << 16)
    } else {
        code_op2[at] := w - (f << 8)
    }''','''        code_put(code_op2, at, OP_ONE | (f << 16))
    } else {
        code_put(code_op2, at, w - (f << 8))
    }''')
rep('''                code_ctl[at] := rs | (rd << 4) | (((ins >> 20) & 15) << 8)
                return enc(OP_MUL, f, rn, rd, rm, 0)
''','''                return enc(OP_MUL, f, rn, rd, rm, rs | (((ins >> 20) & 15) << 8))
''')
rep('''        code_ctl[at] := alu_ctl(op, set_flags, 5, 0) | (turned << 21)
        return enc(OP_ALU, f, rd, rn, 16, imm)
''','''        return enc(OP_ALU_I, f, rd, rn, op | (set_flags << 4) | (turned << 5), imm)
''')
rep('''        code_ctl[at] := alu_ctl(op, set_flags, 6, rs) | (((ins >> 5) & 3) << 17)
        return enc(OP_ALU, f + 1, rd, rn, rm, 0)
''','''        return enc(OP_ALU, f + 1, rd, rn, rm, alu_ctl(op, set_flags, 6, rs) | (((ins >> 5) & 3) << 17))
''')
rep('''        code_ctl[at] := alu_ctl(op, set_flags, 5, 0)
        return enc(OP_ALU, f, rd, rn, rm, 0)
''','''        return enc(OP_ALU, f, rd, rn, rm, alu_ctl(op, set_flags, 5, 0))
''')
rep('''    code_ctl[at] := alu_ctl(op, set_flags, type, n)
    return enc(OP_ALU, f, rd, rn, rm, 0)
''','''    if type < 3 {
        alloc sh := shift_code(type, n)
        if set_flags == 0 {
            if op < 5 { return enc(OP_AND_SH + op, f, rd, rn, rm, sh) }
            if op == 12 { return enc(OP_AND_SH + 5, f, rd, rn, rm, sh) }
            if op > 13 { return enc(OP_AND_SH + op - 8, f, rd, rn, rm, sh) }
        }
        else if op == 2 or op == 10 { return enc(OP_SUBS_SH, f, rd, rn, rm, sh) }
        else if op == 3 { return enc(OP_RSBS_SH, f, rd, rn, rm, sh) }
        else if op == 4 or op == 11 { return enc(OP_ADDS_SH, f, rd, rn, rm, sh) }
    }
    return enc(OP_ALU, f, rd, rn, rm, alu_ctl(op, set_flags, type, n))
''')
cut("# What OP_MEM finds in code_ctl:","proc decode_arm_word",'''# A load or a store that moves its base or has a shifted index. The address is
# worked out by an operation of its own; `plain` is the load or store behind it.
proc decode_moving(at, f, rn, rm, off, before, keeps, plain) {
    code_put(code_ctl, at, plain)
    if rm == 16 {
        if before == 0 { return enc(OP_POST, f, rn, rn, 16, off) }
        return enc(OP_PRE, f, rn, rn, 16, off)
    }
    if keeps == 0 { return enc(OP_INDEX, f, 0, rn, rm, off) }
    if before == 0 { return enc(OP_POST_INDEX, f, rn, rn, rm, off) }
    return enc(OP_PRE_INDEX, f, rn, rn, rm, off)
}

''')
rep('''        alloc op := OP_STR
        if is_load == 1 { op := OP_LDR }
        if is_byte == 1 {
            op := OP_STRB
            if is_load == 1 { op := OP_LDRB }
        }
        return enc(op, cost, rd, rn, 16, off)
''','''        return enc(op, cost, rd, rn, 16, off)
''')
rep('''    alloc off := ins & 0xFFF
    if up == 0 { off := -off }
    if by_reg''','''    alloc op := OP_STR
    if is_load == 1 { op := OP_LDR }
    if is_byte == 1 {
        op := OP_STRB
        if is_load == 1 { op := OP_LDRB }
    }
    alloc off := ins & 0xFFF
    if up == 0 { off := -off }
    if by_reg''')
cut('''    alloc kind := is_byte
    if is_load == 0 { kind := 5 + is_byte }
''','''proc decode_arm_half''','''    if is_load == 0 and keeps == 1 and rd == rn { return OP_ONE }
    alloc plain := enc(op, cost - f, rd, 18, 16, 0)
    if by_reg == 0 { return decode_moving(at, f, rn, 16, off, before, keeps, plain) }
    alloc type := (ins >> 5) & 3
    alloc n := (ins >> 7) & 31
    if type == 0 and n == 0 and up == 1 and keeps == 0 { return enc(op, cost, rd, rn, rm, 0) }
    if type == 3 { return OP_ONE }
    if type != 0 and n == 0 { n := 32 }
    return decode_moving(at, f, rn, rm, shift_code(type, n) | ((1 - up) << 13), before, keeps, plain)
}

''')
rep('''    if keeps == 0 and up == 1 {
        if is_load == 0 { return enc(OP_STRH, cost, rd, rn, rm, off) }
        if sort == 1 { return enc(OP_LDRH, cost, rd, rn, rm, off) }
        if sort == 2 { return enc(OP_LDRSB, cost, rd, rn, rm, off) }
        return enc(OP_LDRSH, cost, rd, rn, rm, off)
    }
    alloc kind := 7
    if is_load == 1 { kind := 1 + sort }
    code_ctl[at] := mem_ctl(kind, 5, 0, 1 - up, before, keeps)
    return enc(OP_MEM, cost, rd, rn, rm, off)
''','''    alloc op := OP_STRH
    if is_load == 1 {
        op := OP_LDRH
        if sort == 2 { op := OP_LDRSB }
        if sort == 3 { op := OP_LDRSH }
    }
    if keeps == 0 and up == 1 { return enc(op, cost, rd, rn, rm, off) }
    if is_load == 0 and keeps == 1 and rd == rn { return OP_ONE }
    if by_reg == 1 { off := (1 - up) << 13 }
    return decode_moving(at, f, rn, rm, off, before, keeps, enc(op, cost - f, rd, 18, 16, 0))
''')
open(P,'w').write(s)
