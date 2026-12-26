P='/home/user/omglang/tools/gb/gba_core.omg'; s=open(P).read()
def rep(a,b,n=1):
    global s
    c=s.count(a); assert c==n,(c,a[:200]); s=s.replace(a,b)
def proc(name,new):
    global s
    i=s.index("\nproc %s("%name)+1; j=s.index("\n}\n",i)+3; s=s[:i]+new+s[j:]
def rd(b,o,n): return " | ".join([f"{b}[{o}]"]+[f"{b}[{o} + {k}] << {8*k}" for k in range(1,n)])
def rdb(b,o,n): return " | ".join([f"{b}[{o}] << {8*(n-1)}"]+[f"{b}[{o} + {k}] << {8*(n-1-k)}" if k<n-1 else f"{b}[{o} + {k}]" for k in range(1,n)])
def wr(b,o,v,n): return " ".join([f"{b}[{o}] := {v} & 255"]+[f"{b}[{o} + {k}] := {v} >> {8*k} & 255" for k in range(1,n)])
rep("alloc gba_active_lut := gba_lut_lcd\n","alloc gba_lut := bytes_repeat(0, 131072)   # the one in use, four bytes for a colour\n")
rep('''    if gba_palette_mode == 0 {
        gba_active_lut := gba_lut_lcd
    } else {
        gba_active_lut := gba_lut_raw
    }
    gba_luts_ready := true
}
''','''    lut_choose()
    gba_luts_ready := true
}

proc lut_choose() {
    alloc from := gba_lut_raw
    if gba_palette_mode == 0 { from := gba_lut_lcd }
    alloc c := 0
    loop c < 32768 {
        alloc at := c << 2
        alloc v := from[c]
        '''+wr("gba_lut","at","v",4)+'''
        c += 1
    }
}
''')
rep('''        pal_raw[i] := c
        pal_rgb[i] := gba_active_lut[c]
        i += 1
''','''        pram_update_color(i << 1)
        i += 1
''')
rep('''        alloc c := pram[i << 1] | ((pram[(i << 1) + 1] & 0x7F) << 8)
        pram_update''','''        pram_update''')
rep('''    pal_rgb[at >> 1] := gba_active_lut[c]
''','''    at := at << 1
    c := c << 2
    alloc v := '''+rd("gba_lut","c",4)+'''
    '''+wr("pal_rgb","at","v",4)+'''
''')
rep("alloc pal_rgb := list_repeat(0, 512)","alloc pal_rgb := bytes_repeat(0, 2048)    # as the screen shows them, four bytes each")
rep("alloc line := list_repeat(0, 256)","alloc line := list_repeat(0, 264)")
s=s.replace("line[p & 255] := pal_rgb[pal | v]","line[p & 255] := pal_colour(pal | v)")
s=s.replace("line[p & 255] := pal_rgb[256 | v]","line[p & 255] := pal_colour(256 | v)")
s=s.replace("line[x & 255] := pal_rgb[(pal | v) & 511]","line[x & 255] := pal_colour((pal | v) & 511)")
s=s.replace("line[x & 255] := pal_rgb[colour]","line[x & 255] := pal_colour(colour)")
rep("    alloc behind := pal_rgb[0]\n","    alloc behind := pal_colour(0)\n")
# text
def px4(first, pairs):
    o=[]
    for k in range(first,first+4):
        off="q" if k==0 else f"q + {k}"
        sh=4*k-2
        ix=f"(bits << 2) & 60" if k==0 else f"(bits >> {sh}) & 60"
        if not pairs:
            o.append(f"if (bits & 0x{15<<(4*k):X}) != 0 {{ a := pal | (({ix})) line[{off}] := {rd('pal_rgb','a',4)} }}".replace("((((","((").replace("| (((","| ((").replace("60)))","60))"))
        else:
            ix2="bits & 15" if k==0 else f"(bits >> {4*k}) & 15"
            o.append(f"if (bits & 0x{15<<(4*k):X}) != 0 {{ line[{off}] := (line[{off}] << 32) | pal_raw[pal | ({ix2})] | tag }}")
    return o
def px8(first,pairs):
    o=[]
    for k in range(first,first+4):
        off="q" if k==0 else f"q + {k}"
        ix="bits & 255" if k==0 else f"(bits >> {8*k}) & 255"
        o.append(f"v := {ix}")
        if not pairs: o.append(f"if v != 0 {{ a := v << 2 line[{off}] := {rd('pal_rgb','a',4)} }}")
        else: o.append(f"if v != 0 {{ line[{off}] := (line[{off}] << 32) | pal_raw[v] | tag }}")
    return o
def ind(ls,n): return "\n".join(" "*n+l for l in ls)
rep('''proc draw_text(bg, y, from, to, pairs) {''','''# Draws the tiles of one line. All eight dots of a tile come from memory at once,
# the leftmost in the lowest bits, and nothing is written where they are 0.
proc draw_text(bg, y, from, to, pairs) {''')
i=s.index("        alloc k := sx & 7\n        alloc n := 8 - k\n        if n > to - x { n := to - x }\n        alloc r := row\n",s.index("proc draw_text(bg")); j=s.index("        x += n\n        sx += n\n",i)
s=s[:i]+f'''        alloc k := sx & 7
        alloc n := 8 - k
        if n > to - x {{ n := to - x }}
        alloc r := row
        if (e & 0x800) != 0 {{ r := 7 - row }}
        alloc q := x & 255
        alloc a := 0
        alloc bits := 0
        if deep {{
            alloc t := chars + ((e & 0x3FF) << 6) + (r << 3)
            if t < 0x10000 {{
                if (e & 0x400) == 0 {{ bits := {rd("vram","t",8)} }}
                else {{ bits := {rdb("vram","t",8)} }}
            }}
            if n < 8 {{ bits := (bits >> (k << 3)) & ((1 << (n << 3)) - 1) }}
            alloc v := 0
            if bits == 0 {{
            }} elif pairs {{
{ind(px8(0,True)+px8(4,True),16)}
            }} else {{
{ind(px8(0,False)+px8(4,False),16)}
            }}
        }} else {{
            alloc t := chars + ((e & 0x3FF) << 5) + (r << 2)
            if t < 0x10000 {{
                if (e & 0x400) == 0 {{ bits := {rd("vram","t",4)} }}
                else {{
                    bits := {rdb("vram","t",4)}
                    bits := ((bits & 0x0F0F0F0F) << 4) | ((bits >> 4) & 0x0F0F0F0F)
                }}
            }}
            if n < 8 {{ bits := (bits >> (k << 2)) & ((1 << (n << 2)) - 1) }}
            if pairs {{
                alloc pal := (e >> 8) & 0xF0
                if (bits & 0xFFFF) != 0 {{
{ind(px4(0,True),20)}
                }}
                if (bits >> 16) != 0 {{
{ind(px4(4,True),20)}
                }}
            }} else {{
                alloc pal := (e >> 6) & 0x3C0
                if (bits & 0xFFFF) != 0 {{
{ind(px4(0,False),20)}
                }}
                if (bits >> 16) != 0 {{
{ind(px4(4,False),20)}
                }}
            }}
        }}
'''+s[j:]
# affine
LINE=lambda idx: f"line[x & 255] := {rd('pal_rgb',idx,4)}"
rep('''    alloc x := from
    alloc px := cx + pa * from
    alloc py := cy + pc * from
    loop x < to {
        if mos > 1 {
            px := cx + pa * (x - x % mos)
            py := cy + pc * (x - x % mos)
        }
        alloc tx := px >> 8
        alloc ty := py >> 8
        px += pa
        py += pc
        if wrap {''',f'''    alloc x := from
    alloc px := cx + pa * from
    alloc py := cy + pc * from
    alloc keep := dim - 1
    alloc up := (4 + size) & 7
    if mos == 1 {{
        # The usual case: `outside` has the bits that a dot beyond the edge has.
        alloc outside := -dim
        if wrap {{ outside := 0 }}
        loop x < to {{
            alloc tx := px >> 8
            alloc ty := py >> 8
            px += pa
            py += pc
            if ((tx | ty) & outside) == 0 {{
                tx &= keep
                ty &= keep
                alloc v := vram[(map + ((ty >> 3) << up) + (tx >> 3)) & 0xFFFF]
                v := vram[(chars | (v << 6) | ((ty & 7) << 3) | (tx & 7)) & 0xFFFF]
                if v != 0 {{
                    if pairs {{ line[x & 255] := (line[x & 255] << 32) | pal_raw[v] | tag }}
                    else {{
                        v := v << 2
                        {LINE("v")}
                    }}
                }}
            }}
            x += 1
        }}
        return none
    }}
    loop x < to {{
        px := cx + pa * (x - x % mos)
        py := cy + pc * (x - x % mos)
        alloc tx := px >> 8
        alloc ty := py >> 8
        if wrap {{''')
rep('''            alloc number := vram[(map + ((ty >> 3) << (4 + size)) + (tx >> 3)) & 0xFFFF]''','''            alloc number := vram[(map + ((ty >> 3) << up) + (tx >> 3)) & 0xFFFF]''')
s=s.replace("line[x & 255] := pal_rgb[v]","line[x & 255] := pal_colour(v)")
# a colour, for the places where it does not matter much
rep('''proc pram_update_color(off) {''','''proc pal_colour(n) {
    alloc at := n << 2
    return '''+rd("pal_rgb","at",4)+'''
}

proc pram_update_color(off) {''')
# bitmap
i=s.index("    alloc x := from\n    if pa == 256 and pc == 0 and mos == 1 and not pairs"); j=s.index("\n}\n",i)
s=s[:i]+f'''    alloc x := from
    alloc px := cx + pa * from
    alloc py := cy + pc * from
    if pc == 0 and mos == 1 {{
        # Not turned, which is nearly always so: one line of the picture.
        alloc ty := py >> 8
        if ty < 0 or ty >= h {{ return none }}
        loop x < to and (px >> 8) < 0 and pa > 0 {{
            px += pa
            x += 1
        }}
        alloc q := 0
        if mode == 4 {{
            alloc start := page + ty * 240
            loop x < to {{
                alloc tx := px >> 8
                if tx < 0 or tx >= 240 {{ return none }}
                alloc v := vram[(start + tx) & 0xFFFF]
                if v != 0 {{
                    if pairs {{ line[x & 255] := (line[x & 255] << 32) | pal_raw[v] | 0x40000 }}
                    else {{
                        v := v << 2
                        {LINE("v")}
                    }}
                }}
                px += pa
                x += 1
            }}
            return none
        }}
        alloc start := page + ((ty * w) << 1)
        loop x < to {{
            alloc tx := px >> 8
            if tx < 0 or tx >= w {{ return none }}
            q := (start + (tx << 1)) & 0x1FFFE
            if q >= 0x18000 {{ return none }}
            alloc c := {rd("vram","q",2)}
            if pairs {{ line[x & 255] := (line[x & 255] << 32) | (c & 0x7FFF) | 0x40000 }}
            else {{
                c := (c & 0x7FFF) << 2
                line[x & 255] := {rd("gba_lut","c",4)}
            }}
            px += pa
            x += 1
        }}
        return none
    }}
    loop x < to {{
        if mos > 1 {{
            px := cx + pa * (x - x % mos)
            py := cy + pc * (x - x % mos)
        }}
        alloc tx := px >> 8
        alloc ty := py >> 8
        px += pa
        py += pc
        if tx >= 0 and tx < w and ty >= 0 and ty < h {{
            alloc c := 0
            alloc shows := true
            if mode == 4 {{
                alloc v := vram[(page + ty * 240 + tx) & 0xFFFF]
                shows := v != 0
                c := pal_raw[v]
            }} else {{
                alloc at := (page + ((ty * w + tx) << 1)) & 0x1FFFE
                if at < 0x18000 {{ c := {rd("vram","at",2)} }}
                c &= 0x7FFF
            }}
            if shows {{
                if pairs {{ line[x & 255] := (line[x & 255] << 32) | c | 0x40000 }}
                else {{
                    c := c << 2
                    line[x & 255] := {rd("gba_lut","c",4)}
                }}
            }}
        }}
        x += 1
    }}'''+s[j:]
# mixing
rep('''    alloc x := from
    loop x < to {
        alloc v := line[x & 255]
        alloc c := v & 0x7FFF
        alloc how := 0
        if (v & front) != 0 { how := mode }
''','''    alloc x := from
    alloc changes := front | 0x400000
    loop x < to {
        alloc v := line[x & 255]
        alloc c := v & 0x7FFF
        alloc how := 0
        if (v & changes) == 0 {
            # Shown as it is.
            c := c << 2
            alloc o := row + x
            if o >= 0 and o < 38400 { fb[o] := '''+rd("gba_lut","c",4)+''' }
            x += 1
            continue
        }
        if (v & front) != 0 { how := mode }
''')
rep('''        fb[row + x] := gba_active_lut[c]
''','''        c := (c & 0x7FFF) << 2
        fb[row + x] := '''+rd("gba_lut","c",4)+'''
''')
rep('''        x := 0
        loop x < 240 {
            fb[row + x] := line[x & 255]
            x += 1
        }
''','''        x := 0
        loop x < 240 {
            alloc o := row + x
            if o >= 0 and o < 38393 {
'''+"\n".join(f"                fb[o{' + %d'%k if k else ''}] := line[x{' + %d'%k if k else ''}]" for k in range(8))+'''
            }
            x += 8
        }
''')
rep("alloc fb := big_list(GBA_PIXELS)","alloc fb := list_repeat(0, 38400)")
open(P,'w').write(s)
