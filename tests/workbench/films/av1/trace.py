"""Puts a line for each block into a copy of av1.omg."""
s=open('/tmp/w/av1/tools/video/av1.omg').read()
s=s.replace('''    write_down(h)
    if moved''','''    write_down(h)
    emit f"block r {brow} c {bcol} {bw}x{bh} mode {mode} {turned} uv {mode_uv} {turned_uv} filter {filter} alpha {alpha_u} {alpha_v} skip {skipped} part {part} listed {listed} {listed_uv} tx {tx} moved {moved} ref {ref0} {ref1} mv {down_of(mv0)} {right_of(mv0)} mv1 {down_of(mv1)} {right_of(mv1)} between {interp} motion {motion} mix {mix} {inter_intra} near {near_n} {near0[0]} {near0[1]} br {br} bp {bp}"
    if moved''')
s=s.replace('''        alloc kind := read_numbers(h, i, x, y, size)
''','''        alloc kind := read_numbers(h, i, x, y, size)
        emit f"   tx {i} at {x} {y} size {size} kind {kind} br {br} co {[v for v in turner.co[:12]]}"
''')
open('/tmp/w/av1/tools/video/av1trace.omg','w').write(s)
d=open('/tmp/av1/dump.omg').read().replace("video/av1.omg","video/av1trace.omg")
open('/tmp/av1/dumptrace.omg','w').write(d)
