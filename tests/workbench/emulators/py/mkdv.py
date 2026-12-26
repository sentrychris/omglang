s=open('/home/user/omglang/tools/gb/core.omg').read()
a='''        if halt_bug {
            halt_bug := false
        } else {
            reg_pc := (pc + 1) & 0xFFFF
        }
        if op < 0x40 {'''
assert s.count(a)==1
s=s.replace(a,'        dv_put(pc)\n'+a)
s=s.replace('proc cpu_run() {\n','''alloc dv_buf := bytes_repeat(0, 16 * 4096)
alloc dv_n := 0
alloc dv_file := none
alloc dv_t0 := -1
proc dv_open(path) { dv_file := file_open(path, "wb") }
proc dv_put(pc) {
    if dv_t0 < 0 { dv_t0 := now }
    alloc t := (now - dv_t0) << 1
    alloc p := dv_n
    dv_buf[p] := t & 255
    dv_buf[p + 1] := t >> 8 & 255
    dv_buf[p + 2] := t >> 16 & 255
    dv_buf[p + 3] := t >> 24 & 255
    dv_buf[p + 4] := pc & 255
    dv_buf[p + 5] := pc >> 8
    dv_buf[p + 6] := reg_a
    dv_buf[p + 7] := reg_f & 0xF0
    dv_buf[p + 8] := reg_b
    dv_buf[p + 9] := reg_c
    dv_buf[p + 10] := reg_d
    dv_buf[p + 11] := reg_e
    dv_buf[p + 12] := reg_h
    dv_buf[p + 13] := reg_l
    dv_buf[p + 14] := cur_line & 255
    dv_buf[p + 15] := ((now - line_t) >> 2) & 255
    dv_n += 16
    if dv_n == 16 * 4096 { file_write(dv_file, dv_buf) dv_n := 0 }
}
proc cpu_run() {
''',1)
a='proc io_write(addr, val) {\n'; assert s.count(a)==1
s=s.replace(a,a+'    if (addr >= 0xFF04 and addr <= 0xFF07) or addr == 0xFF4D or addr >= 0xFF40 { emit "W " + hex(addr) + " " + hex(val) + " t " + ((now - dv_t0) << 1) + " pc " + hex(reg_pc) }\n')
a='proc cpu_stop() {\n'; assert s.count(a)==1
s=s.replace(a,a+'    emit "STOP t " + ((now - dv_t0) << 1) + " pc " + hex(reg_pc)\n')
s=s.replace('import "','import "/home/user/omglang/tools/gb/')
open('/tmp/w/dv/core.omg','w').write(s)
r=open('/home/user/omglang/tests/gb/run_rom.omg').read()
r=r.replace('../../tools/gb/core.omg','core.omg').replace('../../tools/gb/gba_core.omg','/home/user/omglang/tools/gb/gba_core.omg')
k='    for n in 0..frames {\n'; assert r.count(k)==1
r=r.replace(k,'    gb.dv_open(args[length(args) - 1])\n'+k)
k='        if a == "--play" { play := true }\n'; assert r.count(k)==1
r=r.replace(k,k+'        elif a == "--dv" { i += 1 }\n')
open('/tmp/w/dv/run_rom.omg','w').write(r)
c=open('/tmp/w/refsb.c').read()
c=c.replace('int main(int c','''static FILE*dvf; static long tot; static unsigned char dvb[16*4096]; static int dvn;
static void ex(GB_gameboy_t*g,uint16_t pc,uint8_t op){ (void)op; static long t0=-1; long t=tot+g->cycles_since_run+g->pending_cycles; if(t0<0)t0=t; t-=t0; unsigned char*p=dvb+dvn;
 p[0]=t;p[1]=t>>8;p[2]=t>>16;p[3]=t>>24;p[4]=pc;p[5]=pc>>8;p[6]=g->a;p[7]=g->f&0xf0;p[8]=g->b;p[9]=g->c;p[10]=g->d;p[11]=g->e;p[12]=g->h;p[13]=g->l;p[14]=g->current_line;{int cl=g->cycles_for_line; p[15]=(cl<0?0:cl>1023?1023:cl)>>2;} dvn+=16; if(dvn==sizeof dvb){fwrite(dvb,1,dvn,dvf);dvn=0;} }
int main(int c''',1)
c=c.replace('  int held=-1;','  dvf=fopen(v[c-1],"wb"); GB_set_execution_callback(&gb,ex);\n  int held=-1;',1)
c=c.replace('{ t+=GB_run(&gb);','{ int q=GB_run(&gb); t+=q; tot+=q;')
c=c.replace('  return 0;}\n','  fwrite(dvb,1,dvn,dvf); return 0;}\n')
open('/tmp/w/refdv.c','w').write(c)
