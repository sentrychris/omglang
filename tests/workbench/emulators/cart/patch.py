import subprocess
P='/home/user/omglang/tools/gb/core.omg'
s=subprocess.run(['git','-C','/home/user/omglang','show','HEAD:tools/gb/core.omg'],capture_output=True,text=True).stdout
rd=lambda f: open('/tmp/w/cart/'+f).read()
def cut(a,b,new):
    global s
    i=s.index(a); j=s.index(b,i); s=s[:i]+new+s[j:]
def sub(a,b,n=1):
    global s
    assert s.count(a)>=1,a
    s=s.replace(a,b) if n==0 else s.replace(a,b,n)
def rmproc(name):
    global s
    i=s.index("proc "+name+"("); j=s.index("\n}\n",i)+3
    s=s[:i]+s[j:].lstrip("\n")
cut("alloc mbc_kind := 0\n","alloc has_battery",rd('decl.omg'))
sub("alloc mbc_rtc_sel := 0\nalloc mbc_rtc_latch := 0\n","")
cut("alloc rtc_lat_dh := 0\n","\n",rd('vars.omg').rstrip("\n"))
i=s.index("alloc rtc_last_ms"); s=s[:i]+s[s.index("\n",i)+1:]
i=s.index("proc update_mbc_offsets("); k=s.rfind("\n# ===",0,i); print(repr(s[k:i][:300]))
rmproc("update_mbc_offsets")
i=s.index("# === MBC3 Real-Time Clock"); j=s.index("# === Time, Events",i); s=s[:i]+rd('section.omg')+s[j:]
for p in ("eram_read","eram_write","mbc_write"):
    # the old ones stand after the new section
    a=s.index("proc "+p+"("); b=s.index("proc "+p+"(",a+5); e=s.index("\n}\n",b)+3
    k=s.rfind("\n\n",0,b)+2; print(p,repr(s[k:b])); s=s[:k]+s[e:].lstrip("\n")
sub("update_mbc_offsets()","cart_map()",0)
cut("    mbc_rtc_sel := 0\n","    cart_map()\n","    mbc_ram_reg := 0\n")
i=s.index("    cart_map()\n",s.index("    mbc_ram_reg := 0\n    mbc_ram_reg := 0\n"))
sub("    mbc_ram_reg := 0\n    mbc_ram_reg := 0\n    cart_map()\n","""    mbc_ram_reg := 0
    if mbc_kind == CART_MMM01 { mbc_rom_lo := 0 }
    huc_index := 0 huc_read := 0 huc_flags := 0
    mm_locked := false mm_mix := false mm_mode_off := false
    mm_rom_mask := 0 mm_rom_mid := 0 mm_rom_high := 0
    mm_ram_mask := 3 mm_ram_high := 0
    m7_open := false
    m7_x := 0x8000 m7_y := 0x8000
    m7_pins := 0 m7_do := 1 m7_cmd := 0 m7_left := 0 m7_word := 0 m7_out := 0xFFFF
    m7_write_on := false
    cam_reg0 := 0
    cam_busy := false
    cam_at := NEVER
    rumbling := false
    rumble_t := now
    rumble_sum := 0
    rumble_seen := now
    cart_map()
""")
sub("    rtc_last_ms := time_ms()\n","    rtc_sub := 0\n    huc_minutes := 0 huc_days := 0\n    huc_alarm_minutes := 0 huc_alarm_days := 0 huc_alarm := false\n    rtc_wind()\n")
cut("proc get_sram()","proc sram_dirty()",rd('sram.omg'))
# events
sub("alloc wake_at := NEVER\n","alloc wake_at := NEVER\nalloc cam_at := NEVER       # the camera is ready\n")
sub("    if wy_at < t { t := wy_at }\n    ev_next := t","    if wy_at < t { t := wy_at }\n    if cam_at < t { t := cam_at }\n    ev_next := t")
sub("        if wake_at <= now {\n            wake_at := NEVER\n            halted := false\n        }\n","        if wake_at <= now {\n            wake_at := NEVER\n            halted := false\n        }\n        if cam_at <= now { camera_event() }\n")
# init
cut("    alloc padded_len := raw_len\n","    if raw_len > 0 {","""    # Banks are chosen by address lines, so there is a power of two of them.
    alloc padded_len := 32768
    loop padded_len < raw_len { padded_len *= 2 }
    rom := bytes_repeat(0xFF, padded_len)
""")
cut("    if cart_type >= 0x01 and cart_type <= 0x03 {","    ram_size := int(hdr.ram_size)","    mbc_kind := find_cart(raw_len)\n")
cut("    ram_banks := int(hdr.ram_banks)\n","    if (cart_type == 0x08","""    if mbc_kind == CART_MMM01 {
        # The menu came first in the file. It belongs at the end.
        alloc menu := rom[:32768]
        bytes_copy(rom, 32768, rom, 0, padded_len - 32768)
        bytes_copy(menu, 0, rom, padded_len - 32768, 32768)
    } else if raw_len == padded_len and raw_len > 65536 and same_logo(padded_len - 32768) {
        alloc last := padded_len - 32768
        alloc t := rom[last + 0x147]
        if (t >= 0x0B and t <= 0x0D) or t == 0x11 {
            mbc_kind := CART_MMM01
            has_rtc := false
            has_battery := t == 0x0D
            ram_size := int(RAM_SIZES[rom[last + 0x149] % 6])
        }
    }
    if mbc_kind == CART_MBC7 { ram_size := 256 }
""")
sub("        ram_size := 8192\n        ram_banks := 1\n","        ram_size := 8192\n")
sub("    eram := bytes_repeat(0xFF, ram_size)\n","    ram_mask := ram_size - 1\n    eram := bytes_repeat(0xFF, ram_size)\n    tilt_set := false\n    tilt_x := 0\n    tilt_y := 0\n")
# header
sub('{ mbc_name := "HuC3" }','{ mbc_name := "HuC3+TIMER+RAM+BATTERY" batt := true rtc := true }')
sub('    else if ct == 0xFE {','    else if ct == 0xFC { mbc_name := "POCKET CAMERA" batt := true }\n    else if ct == 0xFD { mbc_name := "TAMA5" batt := true }\n    else if ct == 0xFE {')
# states
sub("    mbc_rtc_sel := st1(mbc_rtc_sel)\n    mbc_rtc_latch := st1(mbc_rtc_latch)\n","")
sub("    rtc_last_ms := st(rtc_last_ms, 8)\n","""    rtc_at := stt(rtc_at)
    rtc_sub := st(rtc_sub, 4)
    rtc_wall_t := stt(rtc_wall_t)
    rtc_wall_ms := st(rtc_wall_ms, 8)
    huc_minutes := st(huc_minutes, 2) & 0xFFFF huc_days := st(huc_days, 2) & 0xFFFF
    huc_alarm_minutes := st(huc_alarm_minutes, 2) & 0xFFFF huc_alarm_days := st(huc_alarm_days, 2) & 0xFFFF
    huc_alarm := stb(huc_alarm)
    huc_index := st1(huc_index) huc_read := st1(huc_read) huc_flags := st1(huc_flags)
    mm_locked := stb(mm_locked) mm_mix := stb(mm_mix) mm_mode_off := stb(mm_mode_off)
    mm_rom_mask := st1(mm_rom_mask) mm_rom_mid := st1(mm_rom_mid) mm_rom_high := st1(mm_rom_high)
    mm_ram_mask := st1(mm_ram_mask) mm_ram_high := st1(mm_ram_high)
    m7_open := stb(m7_open)
    m7_x := st(m7_x, 2) & 0xFFFF m7_y := st(m7_y, 2) & 0xFFFF
    m7_pins := st1(m7_pins) m7_do := st1(m7_do) m7_left := st1(m7_left)
    m7_cmd := st(m7_cmd, 2) & 0x7FF m7_word := st(m7_word, 4) m7_out := st(m7_out, 2) & 0xFFFF
    m7_write_on := stb(m7_write_on)
    cam_reg0 := st1(cam_reg0)
    cam_busy := stb(cam_busy)
    cam_at := stt(cam_at)
""")
open(P,'w').write(s)
