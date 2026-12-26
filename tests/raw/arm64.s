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
