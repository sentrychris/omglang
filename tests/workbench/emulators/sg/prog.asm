org 0x150
; plays a script at 1000h: 0 end; 1 N: N packets of 16 bytes, 2 N: wait N pictures,
; 3 P: the 4 KB at 4000h + P * 1000h on the screen; 4: read the joypads eight times; 5: LCD off, 6: LCD on
start:
    di
    ld sp, 0xDFF0
    ld de, 0xC000
    push de
    ld hl, 0x1000
next:
    ld a, [hl+]
    cp 0
    jr z, done
    cp 1
    jp z, send
    cp 2
    jp z, wait
    cp 3
    jp z, page
    cp 4
    jp z, pads
    cp 5
    jp z, off
    jp on
done:
    jr done
wait:
    ld a, [hl+]
    ld b, a
wait1:
    call vblank
    dec b
    jr nz, wait1
    jp next
vblank:
    ld a, [0xFF00+0x44]
    cp 144
    jr z, vblank
vb1:
    ld a, [0xFF00+0x44]
    cp 144
    jr nz, vb1
    ret
off:
    call vblank
    ld a, 0x11
    ld [0xFF00+0x40], a
    jp next
on:
    ld a, 0x91
    ld [0xFF00+0x40], a
    jp next
page:
    call vblank
    ld a, 0x11
    ld [0xFF00+0x40], a
    ld a, [hl+]
    push hl
    swap a
    add a, 0x40
    ld h, a
    ld l, 0
    ld de, 0x8000
    ld bc, 0x1000
copy:
    ld a, [hl+]
    ld [de], a
    inc de
    dec bc
    ld a, b
    or c
    jr nz, copy
    ; the map: 20 tiles a line
    ld hl, 0x9800
    ld d, 18
    xor a
    ld e, a
row:
    ld b, 20
cell:
    ld a, e
    ld [hl+], a
    inc e
    dec b
    jr nz, cell
    ld bc, 12
    add hl, bc
    dec d
    jr nz, row
    ld a, 0xE4
    ld [0xFF00+0x47], a
    xor a
    ld [0xFF00+0x42], a
    ld [0xFF00+0x43], a
    ld a, 0x91
    ld [0xFF00+0x40], a
    pop hl
    jp next
send:
    ld a, [hl+]
    ld c, a
packet:
    xor a
    ld [0xFF00+0], a
    ld a, 0x30
    ld [0xFF00+0], a
    ld b, 16
byte:
    ld a, [hl+]
    ld d, a
    ld e, 8
bit:
    rr d
    ld a, 0x10
    jr c, one
    ld a, 0x20
one:
    ld [0xFF00+0], a
    ld a, 0x30
    ld [0xFF00+0], a
    dec e
    jr nz, bit
    dec b
    jr nz, byte
    ld a, 0x20
    ld [0xFF00+0], a
    ld a, 0x30
    ld [0xFF00+0], a
    ld de, 7000
pause:
    nop
    nop
    nop
    dec de
    ld a, d
    or e
    jr nz, pause
    dec c
    jr nz, packet
    jp next
pads:
    pop de
    ld b, 8
pad1:
    ld a, [0xFF00+0]
    ld [de], a
    inc de
    ld a, 0x20
    ld [0xFF00+0], a
    ld a, [0xFF00+0]
    ld a, [0xFF00+0]
    ld [de], a
    inc de
    ld a, 0x10
    ld [0xFF00+0], a
    ld a, [0xFF00+0]
    ld a, [0xFF00+0]
    ld [de], a
    inc de
    ld a, 0x30
    ld [0xFF00+0], a
    dec b
    jr nz, pad1
    push de
    jp next
