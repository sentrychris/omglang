p='/home/user/omglang/tools/gb/gba_core.omg'
s=open(p).read()
i=s.index('    #   0x0080: STMFD sp!, {r2, r12, lr}\n'); j=s.index('    for n in 0..length(code) { bios_put32')
s=s[:i]+'''    #   0x0080: STMFD sp!, {r2, r12, lr}
    #   0x0084: MRS  r2, spsr
    #   0x0088: STMFD sp!, {r2}
    #   0x008C: MOV  r12, #0x04000000
    #   0x0090: MOV  r3, #0
    #   0x0094: MSR  cpsr_c, #0x13          ; from here on IME alone holds them back
    #   0x0098: CMP  r0, #0
    #   0x009C: BEQ  0x00B0
    #   0x00A0: STRB r3, [r12, #0x208]      ; IME = 0
    #   0x00A4: LDRH r2, [r12, #-8]         ; 0x03007FF8, set by the game's handler
    #   0x00A8: BIC  r2, r2, r1
    #   0x00AC: STRH r2, [r12, #-8]
    #   0x00B0: STRB r3, [r12, #0x208]      ; look: IME = 0
    #   0x00B4: LDRH r2, [r12, #-8]
    #   0x00B8: ANDS r0, r2, r1
    #   0x00BC: BICNE r2, r2, r1            ; it came: forget it
    #   0x00C0: STRHNE r2, [r12, #-8]
    #   0x00C4: MOV  r2, #1
    #   0x00C8: STRB r2, [r12, #0x208]      ; IME = 1
    #   0x00CC: BNE  0x00D8
    #   0x00D0: STRB r3, [r12, #0x301]      ; HALTCNT: sleep until an interrupt
    #   0x00D4: B    0x00B0
    #   0x00D8: MSR  cpsr_c, #0x93
    #   0x00DC: LDMFD sp!, {r2}
    #   0x00E0: MSR  spsr_cxsf, r2
    #   0x00E4: LDMFD sp!, {r2, r12, lr}
    #   0x00E8: MOVS pc, lr
    alloc code := [
        0xE92D5004, 0xE14F2000, 0xE92D0004, 0xE3A0C404, 0xE3A03000, 0xE321F013,
        0xE3500000, 0x0A000003, 0xE5CC3208, 0xE15C20B8, 0xE1C22001, 0xE14C20B8,
        0xE5CC3208, 0xE15C20B8, 0xE0120001, 0x11C22001, 0x114C20B8, 0xE3A02001,
        0xE5CC2208, 0x1A000001, 0xE5CC3301, 0xEAFFFFF5, 0xE321F093, 0xE8BD0004,
        0xE16FF002, 0xE8BD5004, 0xE1B0F00E]
'''+s[j:]
open(p,'w').write(s)
