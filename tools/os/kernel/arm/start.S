/* The first instructions of OMG OS on 64-bit ARM, the way into the kernel at
 * an interrupt and the way out, and what OMG has no words for.
 *
 * The loader starts this like Linux: at a multiple of 2 MiB and 1 MiB more,
 * with the memory unit off and the address of the device tree in x0. RAM
 * from that multiple on is what the kernel calls physical memory from 0 on,
 * so that all of its low addresses mean the same as on x86-64. Only entries
 * of page tables and devices know the real ones.
 */

#define BOOT_PML4   0x20000             /* with four more pages: see below */
#define BOOT_STACK  0x9F000

/* The frame of an interrupt: layout.omg has the same numbers. */
#define F_X0        0
#define F_FP        232                 /* x29 */
#define F_LR        240                 /* x30 */
#define F_PC        248
#define F_FLAGS     256
#define F_CS        264
#define F_SP        272
#define F_VEC       280
#define F_ERR       288
#define F_ARG0      296
#define F_ADDRESS   304
#define F_SIZE      320

#define FLAG_IRQS   9                   /* the bit that says that interrupts are on */
#define FLAG_STEP   21                  /* as in SPSR_EL1: SS */
#define USER_CS     0x23
#define KERNEL_CS   0x08

        .section .head, "ax"
        .globl  _start
_start: b       start
        .long   0
        .quad   0x100000                /* from a multiple of 2 MiB */
        .quad   _end - _start
        .quad   0xA                     /* little endian, 4 KiB pages, anywhere in RAM */
        .quad   0, 0, 0
        .ascii  "ARM\x64"
        .long   0

/* U-Boot leaves the first core at EL2, and the firmware starts the others there.
 * Nothing is of interest there. */
        .macro  leave_el2
        mrs     x0, CurrentEL
        cmp     x0, #8
        b.ne    2f
        mov     x0, #1 << 31
        msr     hcr_el2, x0
        mrs     x0, cnthctl_el2
        orr     x0, x0, #3
        msr     cnthctl_el2, x0
        msr     cntvoff_el2, xzr
        mov     x0, #0x33ff
        msr     cptr_el2, x0
        msr     hstr_el2, xzr
        mrs     x0, id_aa64dfr0_el1             /* debugging and counting are ours, all counters */
        ubfx    x0, x0, #8, #4
        sub     x1, x0, #1
        cmp     x1, #14
        mov     x0, xzr
        b.hs    1f
        mrs     x0, pmcr_el0
        ubfx    x0, x0, #11, #5
1:      msr     mdcr_el2, x0
        msr     vttbr_el2, xzr
        mrs     x0, midr_el1
        msr     vpidr_el2, x0
        mrs     x0, mpidr_el1
        msr     vmpidr_el2, x0
        ldr     x0, =0x30d00800
        msr     sctlr_el1, x0
        mov     x0, #0x3c5
        msr     spsr_el2, x0
        adr     x0, 2f
        msr     elr_el2, x0
        eret

2:
        .endm

/* What each core has for itself, and the first tables no longer. */
        .macro  core_ready
        ldr     x0, =vectors
        msr     vbar_el1, x0
        mov     x0, #3 << 20                    /* programs and we may use the registers for fractions, */
        msr     cpacr_el1, x0
        mov     x0, #2                          /* and programs may read the clock */
        msr     cntkctl_el1, x0
        msr     mdscr_el1, xzr                  /* nobody debugs yet, but it would be possible */
        msr     osdlr_el1, xzr
        msr     oslar_el1, xzr
        isb
        .endm

/* How far it got: last.omg. Only where the loader has left the stage before. */
        .macro  stage before, now
        ldr     x0, =0x07000118
        ldr     w1, [x0]
        ldr     w2, =0x4f574e00 + \before
        cmp     w1, w2
        b.ne    1f
        add     w2, w2, #\now - \before
        str     w2, [x0]
1:
        .endm

start:  msr     daifset, #15
        mov     x19, x0
        adrp    x20, _start
        sub     x20, x20, #0x100, lsl #12       /* where RAM begins for us */

        stage   1, 2
        leave_el2

        /* The first page tables. The first GiB, where the devices are, and the
         * one RAM begins in are at their own addresses; RAM is at DIRECT_BASE. */
        add     x21, x20, #BOOT_PML4 >> 12, lsl #12
        mov     x0, x21
        add     x1, x21, #0x5000
3:      stp     xzr, xzr, [x0], #16
        cmp     x0, x1
        b.lo    3b
        add     x0, x21, #0x1000
        orr     x0, x0, #3
        str     x0, [x21]                       /* PML4[0] */
        add     x0, x21, #0x3000
        orr     x0, x0, #3
        str     x0, [x21, #128 * 8]             /* PML4[128] */
        add     x0, x21, #0x2000
        orr     x0, x0, #3
        str     x0, [x21, #0x1000]              /* the first GiB */
        ldr     x2, =0x701                      /* a block: memory */
        and     x0, x20, #~((1 << 30) - 1)
        lsr     x1, x0, #30
        orr     x0, x0, x2
        add     x3, x21, #0x1000
        str     x0, [x3, x1, lsl #3]            /* the one RAM begins in */
        add     x0, x21, #0x4000
        orr     x0, x0, #3
        str     x0, [x21, #0x3000]
        ldr     x0, =0x60000000000405           /* a block: devices */
        add     x1, x21, #0x2000
        mov     x4, #512
4:      str     x0, [x1], #8
        add     x0, x0, #0x200, lsl #12
        subs    x4, x4, #1
        b.ne    4b
        orr     x0, x20, x2
        add     x1, x21, #0x4000
        mov     x4, #511                        /* RAM may begin 2 MiB late */
5:      str     x0, [x1], #8
        add     x0, x0, #0x200, lsl #12
        subs    x4, x4, #1
        b.ne    5b
        dsb     sy
        mov     x0, x21
        add     x1, x21, #0x5000
6:      dc      ivac, x0                        /* nothing old in a cache */
        add     x0, x0, #64
        cmp     x0, x1
        b.lo    6b
        dsb     sy

        bl      memory_on
        ldr     x0, =7f                         /* and up to where we belong */
        br      x0
7:      ldr     x0, =BOOT_STACK + 0x400000000000
        mov     sp, x0
        core_ready
        msr     tpidr_el1, xzr                  /* the first core */
        stage   2, 3
        adrp    x0, __bss_start
        ldr     x1, =_end
8:      stp     xzr, xzr, [x0], #16
        cmp     x0, x1
        b.lo    8b
        mov     x29, xzr
        mov     x30, xzr
        bl      raw_globals
        mov     x0, x19
        mov     x1, x20
        bl      arm_main
9:      wfi
        b       9b

/* Where the firmware starts another core (cores.omg). On the first tables it gets to
 * the kernel's own address, and there it finds the rest: the kernel's tables, its
 * stack, its number and the proc to go on with. */
        .globl  arm_core_in
arm_core_in:
        msr     daifset, #15
        adrp    x20, _start
        sub     x20, x20, #0x100, lsl #12
        leave_el2
        add     x21, x20, #BOOT_PML4 >> 12, lsl #12
        bl      memory_on
        ldr     x0, =3f
        br      x0
3:      core_ready
        ldr     x1, =core_words
        ldp     x2, x3, [x1]
        ldp     x4, x5, [x1, #16]
        msr     ttbr0_el1, x2
        isb
        tlbi    vmalle1
        dsb     nsh
        isb
        mov     sp, x3
        msr     tpidr_el1, x4
        mov     x29, xzr
        mov     x30, xzr
        blr     x5
4:      wfi
        b       4b

/* x21: the tables. Memory is cached and shared between the cores. */
memory_on:
        ldr     x0, =0x4404ff                   /* 0: memory, 1: devices, 2: memory without the cache */
        msr     mair_el1, x0
        mrs     x1, id_aa64mmfr0_el1
        and     x1, x1, #7
        cmp     x1, #5
        mov     x2, #5
        csel    x1, x1, x2, ls
        ldr     x0, =0x80903510                 /* 48 bits below, nothing above, 4 KiB */
        orr     x0, x0, x1, lsl #32
        msr     tcr_el1, x0
        msr     ttbr0_el1, x21
        isb
        tlbi    vmalle1
        ic      iallu
        dsb     nsh
        isb
        ldr     x0, =0x34d5d81d
        msr     sctlr_el1, x0
        isb
        ret
        .ltorg

/* === Interrupts and exceptions ========================================== */

        .text
        .macro  way_in kind, user
        .balign 128
        sub     sp, sp, #F_SIZE
        stp     x0, x1, [sp]
        stp     x2, x3, [sp, #16]
        mov     x0, #\kind
        .if \user
        mov     x1, #USER_CS
        mrs     x2, sp_el0
        .else
        mov     x1, #KERNEL_CS
        add     x2, sp, #F_SIZE
        .endif
        b       isr_common
        .endm

        .balign 2048
        .globl  vectors
vectors:
        way_in  0, 0                            /* with sp_el0 in the kernel: never */
        way_in  1, 0
        way_in  2, 0
        way_in  3, 0
        way_in  0, 0                            /* the kernel */
        way_in  1, 0
        way_in  2, 0
        way_in  3, 0
        way_in  0, 1                            /* programs */
        way_in  1, 1
        way_in  2, 1
        way_in  3, 1
        way_in  4, 1                            /* programs of 32 bits */
        way_in  4, 1
        way_in  4, 1
        way_in  4, 1

/* x0: which of the four, x1: where from, x2: its stack. */
isr_common:
        stp     x4, x5, [sp, #32]
        stp     x6, x7, [sp, #48]
        stp     x8, x9, [sp, #64]
        stp     x10, x11, [sp, #80]
        stp     x12, x13, [sp, #96]
        stp     x14, x15, [sp, #112]
        stp     x16, x17, [sp, #128]
        stp     x18, x19, [sp, #144]
        stp     x20, x21, [sp, #160]
        stp     x22, x23, [sp, #176]
        stp     x24, x25, [sp, #192]
        stp     x26, x27, [sp, #208]
        stp     x28, x29, [sp, #224]
        mrs     x3, elr_el1
        stp     x30, x3, [sp, #F_LR]
        mrs     x4, spsr_el1
        and     x5, x4, #0xf0000000             /* the four conditions */
        ubfx    x6, x4, #FLAG_STEP, #1          /* a debugger wants one instruction, and it is not done */
        orr     x5, x5, x6, lsl #FLAG_STEP
        mvn     x4, x4
        ubfx    x4, x4, #7, #1
        orr     x5, x5, x4, lsl #FLAG_IRQS
        orr     x5, x5, #2
        stp     x5, x1, [sp, #F_FLAGS]
        str     x2, [sp, #F_SP]
        mov     x1, x0
        mov     x0, sp
        bl      arm_trap

/* x0: the frame to go on with, of this task or another. */
        mov     sp, x0
        ldp     x2, x3, [sp, #F_FLAGS]
        and     x4, x2, #0xf0000000
        and     x5, x2, #1 << FLAG_STEP
        orr     x4, x4, x5
        orr     x4, x4, #0x300                  /* debugging, errors and fast interrupts stay off */
        orr     x4, x4, #0x40
        tbz     x2, #FLAG_IRQS, 1f
        /* From here on another core may go on with the task that was here: so
         * the kernel lock goes back now and not earlier. */
        mrs     x5, tpidr_el1
        add     w5, w5, #1
        adrp    x6, klock_word
        add     x6, x6, :lo12:klock_word
        ldr     w7, [x6]
        cmp     w7, w5
        b.ne    2f
        stlr    wzr, [x6]
        b       2f
1:      orr     x4, x4, #0x80
2:      ldr     x5, [sp, #F_SP]
        ldp     x30, x6, [sp, #F_LR]
        msr     elr_el1, x6
        ldp     x8, x9, [sp, #64]
        ldp     x10, x11, [sp, #80]
        ldp     x12, x13, [sp, #96]
        ldp     x14, x15, [sp, #112]
        ldp     x16, x17, [sp, #128]
        ldp     x18, x19, [sp, #144]
        ldp     x20, x21, [sp, #160]
        ldp     x22, x23, [sp, #176]
        ldp     x24, x25, [sp, #192]
        ldp     x26, x27, [sp, #208]
        ldp     x28, x29, [sp, #224]
        tst     x3, #3
        b.eq    3f
        msr     spsr_el1, x4
        msr     sp_el0, x5
        ldp     x4, x5, [sp, #32]
        ldp     x6, x7, [sp, #48]
        ldp     x2, x3, [sp, #16]
        ldp     x0, x1, [sp], #F_SIZE
        eret
        /* The kernel itself. Its stack can be another one, and there is no
         * register left for that: the last two go over there first. */
3:      orr     x4, x4, #4                      /* its own stack pointer */
        orr     x4, x4, #1
        msr     spsr_el1, x4
        and     x0, x5, #~15
        ldp     x2, x3, [sp]
        stp     x2, x3, [x0, #-16]!
        ldp     x4, x5, [sp, #32]
        ldp     x6, x7, [sp, #48]
        ldp     x2, x3, [sp, #16]
        mov     sp, x0
        ldp     x0, x1, [sp], #16
        eret

/* === For __icall ======================================================== */

        .globl  arm_cmpxchg32, arm_fpu_save, arm_fpu_load, arm_smc, arm_debug_load
        .globl  arm_copy_from, arm_copy_to, arm_copy_failed

/* (at, old, new): what was there */
arm_cmpxchg32:
1:      ldaxr   w3, [x0]
        cmp     w3, w1
        b.ne    2f
        stlxr   w4, w2, [x0]
        cbnz    w4, 1b
2:      dmb     ish
        mov     w0, w3
        ret

/* (16 breakpoints, 16 watchpoints), each an address and what of it: debug.omg. This one
 * has some of the first and some of the others. */
arm_debug_load:
        mrs     x1, id_aa64dfr0_el1
        ubfx    x2, x1, #12, #4                 /* how many there are, less one */
        ubfx    x3, x1, #20, #4
        .irp    n, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15
        ldp     x4, x5, [x0, #16 * \n]
        msr     dbgbvr\n\()_el1, x4
        msr     dbgbcr\n\()_el1, x5
        cbz     x2, 1f
        sub     x2, x2, #1
        .endr
1:      add     x0, x0, #256
        .irp    n, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15
        ldp     x4, x5, [x0, #16 * \n]
        msr     dbgwvr\n\()_el1, x4
        msr     dbgwcr\n\()_el1, x5
        cbz     x3, 2f
        sub     x3, x3, #1
        .endr
2:      isb
        mov     x0, xzr
        ret

/* (to, from, how many bytes): from a program's memory, and to it. 0, or 1 when it had to
 * stop. A page fault in here ends at arm_copy_failed when there is no such page: copy.omg. */
        .macro  copies name, from, to
\name:
        subs    x2, x2, #64
        b.lo    2f
1:      \from   x3, [x1]
        \from   x4, [x1, #8]
        \from   x5, [x1, #16]
        \from   x6, [x1, #24]
        \from   x7, [x1, #32]
        \from   x8, [x1, #40]
        \from   x9, [x1, #48]
        \from   x10, [x1, #56]
        \to     x3, [x0]
        \to     x4, [x0, #8]
        \to     x5, [x0, #16]
        \to     x6, [x0, #24]
        \to     x7, [x0, #32]
        \to     x8, [x0, #40]
        \to     x9, [x0, #48]
        \to     x10, [x0, #56]
        add     x1, x1, #64
        add     x0, x0, #64
        subs    x2, x2, #64
        b.hs    1b
2:      adds    x2, x2, #56                     /* now it is how many are left, less 8 */
        b.lt    4f
3:      \from   x3, [x1]
        \to     x3, [x0]
        add     x1, x1, #8
        add     x0, x0, #8
        subs    x2, x2, #8
        b.ge    3b
4:      tbz     x2, #2, 5f
        \from   w3, [x1]
        \to     w3, [x0]
        add     x1, x1, #4
        add     x0, x0, #4
5:      tbz     x2, #1, 6f
        \from\()h w3, [x1]
        \to\()h w3, [x0]
        add     x1, x1, #2
        add     x0, x0, #2
6:      tbz     x2, #0, 7f
        \from\()b w3, [x1]
        \to\()b w3, [x0]
7:      mov     x0, xzr
        ret
        .endm
        copies  arm_copy_from, ldtr, str
        copies  arm_copy_to, ldr, sttr
arm_copy_failed:
        mov     x0, #1
        ret

        .arch_extension fp
        .arch_extension simd
arm_fpu_save:
        stp     q0, q1, [x0]
        stp     q2, q3, [x0, #32]
        stp     q4, q5, [x0, #64]
        stp     q6, q7, [x0, #96]
        stp     q8, q9, [x0, #128]
        stp     q10, q11, [x0, #160]
        stp     q12, q13, [x0, #192]
        stp     q14, q15, [x0, #224]
        stp     q16, q17, [x0, #256]
        stp     q18, q19, [x0, #288]
        stp     q20, q21, [x0, #320]
        stp     q22, q23, [x0, #352]
        stp     q24, q25, [x0, #384]
        stp     q26, q27, [x0, #416]
        stp     q28, q29, [x0, #448]
        stp     q30, q31, [x0, #480]
        mrs     x1, fpsr
        mrs     x2, fpcr
        str     w1, [x0, #512]
        str     w2, [x0, #516]
        ret
arm_fpu_load:
        ldp     q0, q1, [x0]
        ldp     q2, q3, [x0, #32]
        ldp     q4, q5, [x0, #64]
        ldp     q6, q7, [x0, #96]
        ldp     q8, q9, [x0, #128]
        ldp     q10, q11, [x0, #160]
        ldp     q12, q13, [x0, #192]
        ldp     q14, q15, [x0, #224]
        ldp     q16, q17, [x0, #256]
        ldp     q18, q19, [x0, #288]
        ldp     q20, q21, [x0, #320]
        ldp     q22, q23, [x0, #352]
        ldp     q24, q25, [x0, #384]
        ldp     q26, q27, [x0, #416]
        ldp     q28, q29, [x0, #448]
        ldp     q30, q31, [x0, #480]
        ldr     w1, [x0, #512]
        ldr     w2, [x0, #516]
        msr     fpsr, x1
        msr     fpcr, x2
        mov     x0, xzr
        ret

/* where the addresses of who called whom begin */
        .globl  arm_frame
arm_frame:
        mov     x0, x29
        ret

/* (function, a, b, c): asks the firmware */
arm_smc:
        smc     #0
        ret
arm_hvc:
        .globl  arm_hvc
        hvc     #0
        ret

        .bss
        .balign 64
        .globl  klock_word
klock_word: .skip 64
        .globl  core_words
core_words: .skip 64
        .globl  say_grid
say_grid: .skip 3200                    /* lcd.omg: 40 lines of 80 letters */
