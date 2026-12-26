.arm
.org 0
 b start
.org 0xC0
start:
 mov r0,#0x04000000
 ldr r1,=0x08000400
next:
 ldrh r2,[r1],#2
 ldr r3,=0xFFFF
 cmp r2,r3
end: beq end
 cmp r2,#0
 beq put
 ldrh r3,[r0,#6]
wait: ldrh r4,[r0,#6]
 cmp r4,r3
 beq wait
 mov r3,r4
 subs r2,r2,#1
 bne wait
put:
 ldrh r5,[r1],#2
 ldrh r6,[r1],#2
 strh r6,[r0,r5]
 b next
.ltorg
