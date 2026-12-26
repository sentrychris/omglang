# our core with prints of the same
cd /tmp/w/dma; rm -rf d; mkdir -p d/lib d/std; cp -r /home/user/omglang/tools/gb d/gb; cp /home/user/omglang/tools/lib/sum32.omg d/lib/
python3 -I - <<'PY'
p='d/gb/core.omg'; s=open(p).read()
a='''        scan_x := obj_attr
'''
assert s.count(a)==1
s=s.replace(a,a+'''        if dbg[0] == 0 { emit f"{dbg[1]} obj line {cur_line} i {oam_idx_buf[obj_next]} x {oam_x_buf[obj_next]} y {oam_y_buf[obj_next]} tile {hx(obj_tile, 2)} fl {hx(obj_attr, 2)} dest {dma_n} t {dot_t - line_t}" }
''')
a='''    m3_state := 1
    dots_used := false
    plan_mode3()
'''
assert s.count(a)==1
s=s.replace(a,'''    if dbg[0] == 0 and scan_blind {
        alloc l := ""
        for i in 0..obj_n { l += f" {oam_idx_buf[i]}@{oam_x_buf[i]}" }
        emit f"{dbg[1]} scan line {cur_line} n {obj_n} y {scan_y} x {scan_x} dest {dma_n}:{l}"
    }
'''+a)
f='proc fetch_step() {\n'
s=s.replace(f,f+'    if dbg[0] == 0 { emit f"{dbg[1]} fetch line {cur_line} st {fetch_st} x {dot_x} n {bgq_n} win {win_on} new {win_new} glitch {win_odd} tile {hx(fetch_tile, 2)} lo {hx(fetch_lo, 2)} hi {hx(fetch_hi, 2)} addr {hx(fetch_addr, 4)}" }\n')
a='proc dma_begin(val) {\n'
s=s.replace(a,a+'    if dbg[0] == 0 { emit f"{dbg[1]} dma line {cur_line} dot {now - line_t}" }\n')
a='proc io_write(addr, val) {\n'
assert s.count(a)==1
s=s.replace(a,a+'    if dbg[0] == 0 and addr >= 0xFF0F and addr < 0xFF80 and (addr < 0xFF10 or addr > 0xFF3F) { emit f"{palettes_shut()} {now - m0_t} {dbg[1]} write line {cur_line} dot {now - line_t} {hx(addr, 4)} {hx(val, 2)} m3 {m3_state} x {dot_x} t {dot_t - line_t} m0 {m0_t - line_t}" }\n')
s+='''
alloc dbg := [9, 0]
proc hx(v, n) {
    alloc s := ""
    for i in 0..n { s := "0123456789ABCDEF"[v & 15] + s  v := v >> 4 }
    return s
}
'''
a='''            if palettes_shut() { return 0xFF }
            return bg_cram'''
assert s.count(a)==1
s=s.replace(a,'            if dbg[0] == 0 { emit f"write read {palettes_shut()} {m3_state} {now} {m0_t} {line_t} {ds} {hx(int(bg_cram[0]),2)} {reg_lcdc}" }\n'+a)
open(p,'w').write(s)
s=open('/tmp/w/cb/solo_l.omg').read().replace("/home/user/omglang/tools/gb/","/tmp/w/dma/d/gb/")
s=s.replace("for f in 0..frames {\n","for f in 0..frames {\n    gb.dbg[0] := me\n    gb.dbg[1] := f\n")
open('d/solo.omg','w').write(s)
PY
/home/user/omglang/bin/omg --build d/solo.omg d/solo | tail -1
