#!/bin/bash
# a copy of the decoder that remembers the largest number in the transforms, and tools with it
mkdir -p /tmp/vpx/dbg/tools/draw /tmp/vpx/dbg/tools/video; cd /tmp/vpx/dbg; { cat /tmp/w/vpx/tools/video/vp8.omg; echo "proc vector_of(m) { return mb_vector[m] }"; echo "proc moves_of(mx) { return moves[mx * 16:mx * 16 + 16] }"; } > tools/video/vp8.omg; python3 -I - <<'P'
s=open('/tmp/w/vpx/tools/draw/vp8.omg').read()
s=s.replace('proc add_block(pl, o, st, at) {\n','alloc most := [0, 0]\nproc see(i, v) { v := v < 0 ? -1 - v : v\n if v > most[i] { most[i] := v } }\nproc add_block(pl, o, st, at) {\n    alloc q := 0\n    loop q < 16 { see(0, co[at + q])\n q += 1 }\n',1)
s=s.replace('        t[i + 3] := e0 - e3\n','        t[i + 3] := e0 - e3\n        q := 0\n        loop q < 4 { see(1, t[i + q])\n q += 1 }\n',1)
s=s.replace('proc spread_y2() {\n','proc spread_y2() {\n    alloc q := 384\n    loop q < 400 { see(0, 2 * co[q])\n q += 1 }\n',1)
s=s.replace('proc add_flat(pl, o, st, at) {\n','proc add_flat(pl, o, st, at) {\n    see(0, co[at])\n',1)
open('tools/draw/vp8.omg','w').write(s)
w=open('/tmp/vpx/where.omg').read().replace('/tmp/w/vpx/tools','/tmp/vpx/dbg/tools').replace('0 - 0','0').replace('    at += 12 + size\n','    at += 12 + size\n    emit f"   most {still.most}"\n',1)
open('where.omg','w').write(w)
w=open('/tmp/vpx/ivf.omg').read().replace('/tmp/w/vpx/tools','/tmp/vpx/dbg/tools')
w=w.replace('as vp8\n','as vp8\nimport "/tmp/vpx/dbg/tools/draw/vp8.omg" as still\n',1).replace('    alloc s := vp8.Stream()\n','    alloc s := vp8.Stream()\n    still.most[0] := 0\n    still.most[1] := 0\n').replace('    emit f"{path} ','    if still.most[0] > 32767 or still.most[1] > 8000 { list_push_dummy(path) } else { emit f"{path} ').replace('" ")}"\n','" ")}" }\n',1)
w+='proc list_push_dummy(p) { return none }\n'
open('ivf.omg','w').write(w)
P
/tmp/w/vpx/bin/omg --build ivf.omg /tmp/vpx/ivfd >/dev/null
