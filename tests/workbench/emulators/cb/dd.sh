# dd.sh GAME SEED FRAMES
G=/tmp/roms/hbgb/$1.gb; ./solo_d $G $G $3 o/z r$2 r$2 1 a.bin >/dev/null; DUMP=b.bin NOCABLE=1 ./refpair_d $G $G $3 o/y r$2 r$2 1
python3 -I - <<'PY'
a=open('a.bin','rb').read(); b=open('b.bin','rb').read(); print(len(a),len(b))
at=0
for n,k,base in (('vram',0x4000,0x8000),('wram',0x8000,0xC000),('oam',160,0xFE00),('io',128,0xFF00),('hram',127,0xFF80),('sram',0x2000,0xA000),('bgpal',64,0),('objpal',64,0)):
    d=[(hex(base+i),a[at+i],b[at+i]) for i in range(k) if a[at+i:at+i+1]!=b[at+i:at+i+1]]; print(n,len(d),d[:12]); at+=k
PY
