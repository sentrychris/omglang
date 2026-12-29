copy:
  sub x9, x0, x1
  cmp x9, #32
  b.lo 8f
  subs x7, x7, #32
  b.lo 2f
1: ldp q16, q17, [x1], #32
  stp q16, q17, [x0], #32
  subs x7, x7, #32
  b.hs 1b
2: tbz x7, #4, 3f
  ldr q16, [x1], #16
  str q16, [x0], #16
3: tbz x7, #3, 4f
  ldr x9, [x1], #8
  str x9, [x0], #8
4: tbz x7, #2, 5f
  ldr w9, [x1], #4
  str w9, [x0], #4
5: tbz x7, #1, 6f
  ldrh w9, [x1], #2
  strh w9, [x0], #2
6: tbz x7, #0, 7f
  ldrb w9, [x1]
  strb w9, [x0]
7: ret
8: cbz x7, 7b
9: ldrb w9, [x1], #1
  strb w9, [x0], #1
  subs x7, x7, #1
  b.ne 9b
  ret
fill:
  dup v16.16b, w8
  subs x7, x7, #32
  b.lo 2f
1: stp q16, q16, [x0], #32
  subs x7, x7, #32
  b.hs 1b
2: tbz x7, #4, 3f
  str q16, [x0], #16
3: tbz x7, #3, 4f
  str d16, [x0], #8
4: tbz x7, #2, 5f
  str s16, [x0], #4
5: tbz x7, #1, 6f
  str h16, [x0], #2
6: tbz x7, #0, 7f
  str b16, [x0]
7: ret
fill32:
  dup v16.4s, w8
  subs x7, x7, #8
  b.lo 2f
1: stp q16, q16, [x0], #32
  subs x7, x7, #8
  b.hs 1b
2: tbz x7, #2, 3f
  str q16, [x0], #16
3: tbz x7, #1, 4f
  str d16, [x0], #8
4: tbz x7, #0, 5f
  str s16, [x0]
5: ret
compare:
1: subs x7, x7, #8
  b.lo 2f
  ldr x9, [x1], #8
  ldr x10, [x0], #8
  cmp x9, x10
  b.eq 1b
  rev x9, x9
  rev x10, x10
  cmp x9, x10
  b 5f
2: adds x7, x7, #8
  b.eq 4f
3: ldrb w9, [x1], #1
  ldrb w10, [x0], #1
  cmp w9, w10
  b.ne 5f
  subs x7, x7, #1
  b.ne 3b
4: mov x8, #0
  ret
5: cset x8, hi
  csinv x8, x8, xzr, hs
  ret
xchg:
1: ldaxr x17, [x7]
  stlxr w16, x8, [x7]
  cbnz w16, 1b
  dmb ish
  mov x8, x17
cmpxchg:
1: ldaxr x17, [x7]
  cmp x17, x8
  b.ne 2f
  stlxr w16, x2, [x7]
  cbnz w16, 1b
2: dmb ish
  mov x8, x17
xadd:
1: ldaxr x17, [x7]
  add x15, x17, x8
  stlxr w16, x15, [x7]
  cbnz w16, 1b
  dmb ish
  mov x8, x17
sync:
  add x1, x1, x0
  and x17, x0, #-64
1: dc cvau, x17
  add x17, x17, #64
  cmp x17, x1
  b.lo 1b
  dsb ish
  and x17, x0, #-64
1: ic ivau, x17
  add x17, x17, #64
  cmp x17, x1
  b.lo 1b
  dsb ish
  isb
# From here on what CASES in arm64.omg ask for, in the same order.
# Two loads side by side.
  ldp x8, x2, [x7, #16]
  ldp x8, x2, [x7, #16]
  ldr x7, [x7, #16]
  ldr x2, [x7, #24]
  ldp x7, x2, [x7, #16]
  ldr x8, [x7, #16]
  ldr x8, [x7, #24]
  ldr x8, [x7, #16]
  ldr x2, [x7, #32]
  ldr x8, [x7, #16]
  ldr x2, [x19, #24]
  ldr x8, [x7, #16]
  ldr x2, [x7, #24]
  ldp x8, x2, [x7, #504]
  ldr x8, [x7, #512]
  ldr x2, [x7, #520]
  ldp x8, x2, [x7, #16]
  ldr x19, [x7, #32]
  stp x7, x2, [x7, #16]
  str x7, [x7, #16]
  ldr x2, [x7, #24]
# The loads of a register that was only moved.
  ldr x7, [x19, #8]
  mov x7, x19
  ldr x2, [x7, #8]
# Comparisons and jumps.
  cbz x8, 1f
1: cbnz x7, 1f
1: cmp x7, #0
  b.lt 1f
1: cmp x7, #1
  b.eq 1f
1: tst x8, x7
  b.eq 1f
1: cmp x7, #0
  mov x8, x7
  b.eq 1f
1: cbz x7, .
  cmp x7, #0
  b.lt .
# A result goes where it is wanted.
  lsl x19, x8, #3
  adds x19, x8, x7
  ldp x19, x2, [x7, #8]
  adds x8, x8, x7
  str x8, [x29]
  mov x19, x8
  adds x8, x8, x7
  mov x19, x8
  mov x19, x7
# Variables far down.
  ldur x8, [x29, #-256]
  sub x14, x29, #4096
  ldr x2, [x14, #3832]
  str x7, [x14]
  sub x14, x29, #8192
  ldr x7, [x14, #4088]
  sub x14, x29, #4096
  ldr x7, [x14]
  sub x14, x29, #4096
  str x8, [x14, #3584]
  blr x8
  sub x14, x29, #4096
  str x8, [x14, #3584]
  sub x14, x29, #4096
  str x8, [x14, #3584]
# The place of an item.
  add x16, x7, x8, lsl #4
  ldr x2, [x16, #8]
  ldr x19, [x16, #24]
  add x16, x7, x8, lsl #4
  ldr x2, [x16, #8]
  adds x8, x8, #1
  add x16, x7, x8, lsl #4
  ldr x2, [x16, #8]
  add x16, x7, x8, lsl #4
  ldr x7, [x16, #8]
  add x16, x7, x8, lsl #4
  ldr x2, [x16, #8]
  add x16, x7, x8, lsl #4
  ldr x2, [x16, #8]
  blr x19
  add x16, x7, x8, lsl #4
  ldr x2, [x16, #8]
  add x16, x7, x8, lsl #4
  ldr x2, [x16, #8]
  svc #0
  mov x8, x0
  add x16, x7, x8, lsl #4
  ldr x2, [x16, #8]
  add x16, x20, x8, lsl #4
  ldr x2, [x16, #8]
  str x2, [x20, #-8]!
  add x16, x20, x8, lsl #4
  ldr x2, [x16, #8]
# Two words that are pushed.
  ldp x15, x17, [x7]
  stp x15, x17, [x20, #-16]!
  ldr x17, [x7, #16]
  str x17, [x20, #-8]!
  ldp x15, x17, [x20, #16]
  stp x15, x17, [x20, #-16]!
  str x8, [x20, #-8]!
  ldr x17, [x20]
  str x17, [x20, #-8]!
  ldr x17, [x7, #8]
  str x17, [x20, #-8]!
  ldr x17, [x20]
  str x17, [x20, #-8]!
# Global data.
  ldr x8, [x28, #32760]
  str x8, [x28]
  ldr x17, [x28, #64]
  adds x17, x17, #1
  str x17, [x28, #64]
  add x8, x28, #4095
# The upper bits of these addresses are put in when the program is linked.
  .inst 0x90000010
  ldr x8, [x16]
  .inst 0x90000010
  ldr x8, [x16]
  .inst 0x90000008
  add x8, x8, #0
# Functions of Windows.
  mov x17, sp
  str x17, [x20, #-8]!
  stp d6, d7, [x20, #-16]!
  and x17, x20, #-16
  sub sp, x17, #0
  ldr x0, [x20, #32]
  ldr x1, [x20, #24]
  ldr x16, [x20, #40]
  blr x16
  ldp d6, d7, [x20], #16
  ldr x17, [x20], #8
  mov sp, x17
  mov x8, x0
  mov x17, sp
  str x17, [x20, #-8]!
  stp d6, d7, [x20, #-16]!
  and x17, x20, #-16
  sub sp, x17, #32
  ldr x17, [x20, #40]
  str x17, [sp, #0]
  ldr x17, [x20, #32]
  str x17, [sp, #8]
  ldr x17, [x20, #24]
  str x17, [sp, #16]
  ldr x0, [x20, #104]
  ldr x1, [x20, #96]
  ldr x2, [x20, #88]
  ldr x3, [x20, #80]
  ldr x4, [x20, #72]
  ldr x5, [x20, #64]
  ldr x6, [x20, #56]
  ldr x7, [x20, #48]
  ldr x16, [x20, #112]
  blr x16
  ldp d6, d7, [x20], #16
  ldr x17, [x20], #8
  mov sp, x17
  mov x8, x0
