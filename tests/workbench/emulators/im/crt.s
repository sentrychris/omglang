.section .init,"ax"
.arm
.global _start
_start:
  b go
  .space 188
go:
  mov r0, #0x12
  msr cpsr_c, r0
  ldr sp, =0x03007FA0
  mov r0, #0x1F
  msr cpsr_c, r0
  ldr sp, =0x03007F00
  ldr r0, =__data_lma
  ldr r1, =__data
  ldr r2, =__data_end
1: cmp r1, r2
  ldrlo r3, [r0], #4
  strlo r3, [r1], #4
  blo 1b
  ldr r1, =__bss
  ldr r2, =__bss_end
  mov r3, #0
2: cmp r1, r2
  strlo r3, [r1], #4
  blo 2b
  ldr r0, =main
  mov lr, pc
  bx r0
3: b 3b
.ltorg
.section .iwram,"ax"
.arm
.global irq
irq:                      @ nested, as games do it
  mov r3, #0x04000000
  add r3, r3, #0x200
  ldr r2, [r3]
  and r1, r2, r2, lsr #16 @ asked and enabled
  bic r12, r2, r1
  mrs r2, spsr
  stmfd sp!, {r2, r12, lr}
  strh r1, [r3, #2]
  ldr r12, =0x03007FF8
  ldrh r2, [r12]
  orr r2, r2, r1
  strh r2, [r12]
  ldr r12, =nest
  ldr r2, [r12]
  add r2, r2, #1
  str r2, [r12]
  cmp r2, #3              @ no deeper than three
  bhi 9f
  mrs r2, cpsr
  bic r2, r2, #0xDF
  orr r2, r2, #0x1F
  msr cpsr_c, r2
  stmfd sp!, {r4, lr}
  mov r0, r1
  ldr r2, =onirq
  mov lr, pc
  bx r2
  ldmfd sp!, {r4, lr}
  mrs r2, cpsr
  bic r2, r2, #0xDF
  orr r2, r2, #0x92
  msr cpsr_c, r2
9:
  ldr r12, =nest
  ldr r2, [r12]
  sub r2, r2, #1
  str r2, [r12]
  ldmfd sp!, {r2, r12, lr}
  msr spsr, r2
  bx lr
.ltorg
@ u32 regs(u32 *r): runs SWI number r[8] with r0..r3 from r and checks that the others stay
.arm
.global call
call:
  stmfd sp!, {r4-r11, lr}
  mov r12, r0
  ldr r4, =0x44444444
  ldr r5, =0x55555555
  ldr r6, =0x66666666
  ldr r7, =0x77777777
  ldr r8, =0x88888888
  ldr r9, =0x99999999
  ldr r10, =0xAAAAAAAA
  stmfd sp!, {r12}
  mov r11, sp
  ldr lr, [r12, #16]
  ldmia r12, {r0-r3}
  ldr r12, =0xCCCCCCCC
  stmfd sp!, {r11}
  mov r11, pc
  bx lr
  ldr r12, [sp, #4]
  stmia r12, {r0-r3}
  mov r0, #0
  ldr r1, =0x44444444
  cmp r4, r1
  addne r0, r0, #1
  ldr r1, =0x55555555
  cmp r5, r1
  addne r0, r0, #2
  ldr r1, =0x66666666
  cmp r6, r1
  addne r0, r0, #4
  ldr r1, =0x77777777
  cmp r7, r1
  addne r0, r0, #8
  ldr r1, =0x88888888
  cmp r8, r1
  addne r0, r0, #16
  ldr r1, =0x99999999
  cmp r9, r1
  addne r0, r0, #32
  ldr r1, =0xAAAAAAAA
  cmp r10, r1
  addne r0, r0, #64
  ldmfd sp!, {r11}
  cmp r11, sp
  addne r0, r0, #128
  ldmfd sp!, {r12}
  ldmfd sp!, {r4-r11, lr}
  bx lr
.ltorg
.macro S n
.thumb
.thumb_func
.global t\n
t\n: swi \n
  bx r11
.arm
.global a\n
a\n: swi \n<<16
  bx r11
.endm
.irp n,2,4,5,6,7,8,9,10,11,12,14,15,16,17,18,19,20,21,22,23,24
S \n
.endr
