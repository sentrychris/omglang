#!/bin/bash
# OMG-OS 2.0 bare-metal 64-bit OS build & disk-image verification suite (tools/os/).
#
# 1. Static-checks tools/os/build_os.omg with `omg --check`.
# 2. AOT-builds tools/os/build_os.omg and builds default omgos.{img,vhd}.
# 3. Verifies disk layout using pure OMG (zero Python/Node dependency):
#    exact 20 MiB / 20 MiB + 512 B image sizes, MBR boot signature & active
#    OMGFS partition entry 1, Stage 2 bootloader at LBA 1..8, kernel binary at
#    LBA 16 (0xFC entry stub & < 2,040 KiB budget), OMGFS 3 at
#    LBA 4096, all 10 files by way of the file table, the EFI system
#    partition at LBA 32768 with a BOOTX64.EFI that holds the same kernel, and
#    Microsoft Fixed VHD footer + one's-complement checksum.
# 4. Verifies custom `--kernel` mode builds a minimal bare-metal kernel into
#    valid custom.{img,vhd} images with a distinct kernel-derived VHD UUID.
# 5. tools/os/image.omg copies files in and out of an image, finds damage, and
#    gets by with one good copy of the file table. tools/os/omgfs.omg, which it
#    and build_os.omg use, is compared with a model of a filesystem.
# 6. tools/os/install puts the system in an image file, and refuses to write to
#    anything else, or over a file without the right words.
# 7. Syntax-checks tools/os/run-qemu.sh via `bash -n` and verifies its sound card.
# 8. Optional live VirtualBox headless boot verification when OMG_OS_LIVE_BOOT=1
#    on Windows (verifies COM1 self-test: CPUID/MHz, PCI scan, PIT preemption,
#    SB16 DMA audio, the console, PNG).

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

OS_W="$TMPDIR_TEST/os"
mkdir -p "$OS_W"

# === Static Check & Default Image Build ======================================
section "OMG-OS: build_os.omg static check & 20 MiB disk image build (tools/os)"

chk_raw=$("$OMG_NATIVE" --check tools/os/build_os.omg 2>&1)
chk_rc=$?
chk_out=$(printf '%s' "$chk_raw" | tr -d '\r')
if [ "$chk_rc" = 0 ] && [ -z "$chk_out" ]; then
    pass "tools/os/build_os.omg passes --check with 0 diagnostics"
else
    fail "tools/os/build_os.omg passes --check with 0 diagnostics" "rc=$chk_rc out=$chk_out"
fi

# Who sleeps on a channel is woken by its number, so two with the same one wake each
# other. The devices' interrupts have a range, from CHAN_MSI on.
chan_twice=$(cat tools/os/kernel/*.omg | awk '
    $1 == "alloc" && $2 ~ /^CHAN_/ { n[$2] = $4 }
    $1 == "alloc" && $2 == "MSI_MOST" { most = $4 }
    END {
        for (a in n) for (b in n) if (a < b && n[a] == n[b]) print a " and " b
        for (a in n) if (a != "CHAN_MSI" && n[a] >= n["CHAN_MSI"] && n[a] < n["CHAN_MSI"] + most) print a " and an interrupt"
        if (!("CHAN_MSI" in n) || most == 0) print "nothing found"
    }')
assert_eq "every kind of waiting in the kernel has its own number" "" "$chan_twice"

# All its files make one program, where the later of two procs with one name
# counts for whoever calls either of them.
name_twice=$(awk '
    /^(proc|alloc) / { split($2, part, "("); if (part[1] in where) print part[1] ": " where[part[1]] " and " FILENAME; where[part[1]] = FILENAME; n++ }
    END { if (n < 1000) print "nothing found" }' tools/os/kernel/*.omg)
assert_eq "every name in the kernel is there once" "" "$name_twice"

# The fields of a program (P_) and of a volume (V_) come from several files, too. A FAT volume
# has more of them, behind those of every volume.
field_twice=$(cat tools/os/kernel/*.omg | awk '
    $1 == "alloc" && $2 ~ /^(P|V|FV)_/ && $2 !~ /_(SIZE|END)$/ && $4 ~ /^[0-9]+$/ && $4 > 40 {
        what = substr($2, 1, 1) == "P" ? "P" : "V"
        if ((what, $4) in name) print name[what, $4] " and " $2
        name[what, $4] = $2
        found[$2] = 1
    }
    END { if (!("FV_BITS" in found && "P_ASKED" in found)) print "nothing found" }')
assert_eq "no two fields of a program or a volume in the kernel are at the same place" "" "$field_twice"

# The kinds of open files as well (FD_): what is compared with a kind is one.
kind_twice=$(cat tools/os/kernel/*.omg tools/os/kernel/*.omg | awk '
    { line = $0; while (match(line, /kind [=!]= FD_[A-Z_]+/)) { kind[substr(line, RSTART + 8, RLENGTH - 8)] = 1; line = substr(line, RSTART + RLENGTH) } }
    $1 == "alloc" && $2 ~ /^FD_/ { at[$2] = $4 }
    END {
        for (k in kind) { n++; if (at[k] in name) print name[at[k]] " and " k; name[at[k]] = k }
        if (n < 15) print "nothing found"
    }')
assert_eq "nor do two kinds of open files have the same number" "" "$kind_twice"

# And the devices.
dev_twice=$(awk '
    $1 == "alloc" && $2 ~ /^DEV_/ { if ($4 in name) print name[$4] " and " $2; name[$4] = $2; n++ }
    END { if (n < 15) print "nothing found" }' tools/os/kernel/dev.omg)
assert_eq "nor two devices" "" "$dev_twice"

# What each file of the kernel is for is in a table, for whoever looks for something.
part_missing=$(grep '^alloc DEFAULT_KERNEL_PARTS' tools/os/build_os.omg | grep -o '"[a-z0-9_]*"' | tr -d '"' |
    while read -r part; do
        grep -qF "| [\`tools/os/kernel/$part.omg\`](kernel/$part.omg) |" tools/os/README.md || echo "$part"
    done)
assert_eq "tools/os/README.md says what every part of the kernel is for" "" "$part_missing"

# Copy the sources beside the temporary AOT-built builder so module_file
# resolution finds them without writing build artifacts into tools/os/.
rm -rf "$OS_W/kernel" "$OS_W/efi"
cp -r tools/os/kernel "$OS_W/kernel"
cp -r tools/os/efi "$OS_W/efi"

build_tool_out=$("$OMG_NATIVE" --build tools/os/build_os.omg "$OS_W/build_os" 2>&1 | tr -d '\r')
if is_executable "$OS_W/build_os"; then
    pass "tools/os/build_os.omg builds to native executable"
else
    fail "tools/os/build_os.omg builds to native executable" "$build_tool_out"
fi

run_build_os() {
    if is_executable "$OS_W/build_os"; then
        "$OS_W/build_os" "$@"
    else
        "$OMG_NATIVE" tools/os/build_os.omg "$@"
    fi
}

img_raw=$(run_build_os "$OS_W/omgos" 2>&1)
img_rc=$?
img_out=$(printf '%s' "$img_raw" | tr -d '\r')
assert_eq "build_os builds default omgos.{img,vhd} (exit 0)" "0" "$img_rc"
assert_contains "build_os reports build completion" "OMG-OS Image Build Complete" "$img_out"
assert_contains "build_os reports kernel_main & isr_dispatch @ 0x100000" "Kernel entry: kernel_main | ISR: isr_dispatch @ 0x100000" "$img_out"

omgos_ksize=$(printf '%s\n' "$img_out" | sed -n 's/.*image=\([0-9][0-9]*\) B.*/\1/p' | head -n 1)
if [ -n "$omgos_ksize" ] && [ "$omgos_ksize" -gt 0 ] && [ "$omgos_ksize" -lt 2088960 ]; then
    pass "OMG-OS 2.0 kernel image size within 2,040 KiB budget (${omgos_ksize} B / 2,088,960 B)"
else
    fail "OMG-OS 2.0 kernel image size within 2,040 KiB budget (< 2,088,960 B)" "ksize='$omgos_ksize' out=$img_out"
fi

# === Pure-OMG Binary Verification of omgos.img & omgos.vhd ===================
section "OMG-OS: Pure-OMG binary verification (MBR, Stage 2, Kernel, OMGFS, UEFI, VHD)"

cat <<'EOF' > "$OS_W/verify_os.omg"
;;;omg

# Pure-OMG binary verifier for OMG-OS raw (.img) and Fixed VHD (.vhd) images.
# Usage: omg verify_os.omg <img_path> <vhd_path> <reported_kernel_bytes>

alloc SECTOR_SIZE := 512
alloc DISK_BYTES := 20_971_520
alloc VHD_BYTES := 20_972_032
alloc KERNEL_LBA := 16
alloc KERNEL_MAX_BYTES := 4080 * 512      # 2,088,960 B (2,040 KiB)
alloc FS_LBA_START := 4096
alloc FS_SECTORS := 28_672
alloc FS_BLOCK := 4096
alloc FS_BLOCKS := 3584
alloc ESP_LBA_START := 32_768
alloc ESP_SECTORS := 8192

alloc failures := 0

proc ok(tag, msg) {
    emit f"PASS {tag} {msg}"
    return none
}

proc bad(tag, msg) {
    failures += 1
    emit f"FAIL {tag} {msg}"
    return none
}

proc u16_le(b, o) {
    return b[o] | (b[o + 1] << 8)
}

proc u16_be(b, o) {
    return (b[o] << 8) | b[o + 1]
}

proc u32_le(b, o) {
    return b[o] | (b[o + 1] << 8) | (b[o + 2] << 16) | (b[o + 3] << 24)
}

proc u32_be(b, o) {
    return (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3]
}

proc u64_be(b, o) {
    return (u32_be(b, o) << 32) | u32_be(b, o + 4)
}

proc read_at(h, off, n) {
    file_seek(h, off)
    return file_read(h, n)
}

proc count_nonzero(b) {
    alloc c := 0
    for x in b {
        if x != 0 {
            c += 1
        }
    }
    return c
}

proc bytes_equal(a, b) {
    if length(a) != length(b) {
        return false
    }
    for i, x in a {
        if x != b[i] {
            return false
        }
    }
    return true
}

proc cstr_from_bytes(b, off, maxlen) {
    alloc out := to_bytes([])
    alloc i := 0
    loop i < maxlen {
        alloc ch := b[off + i]
        if ch == 0 {
            break
        }
        append(out, ch)
        i += 1
    }
    return bytes_to_string(out)
}

proc hex_byte(v) {
    alloc digits := "0123456789abcdef"
    return digits[(v >> 4) & 0xF] + digits[v & 0xF]
}

# The first cluster and the size of `name` in a FAT directory, or none.
proc fat_find(dir, name) {
    alloc at := 0
    loop at < length(dir) and dir[at] != 0 {
        if bytes_to_string(dir[at:at + 11]) == name {
            return [u16_le(dir, at + 26), u32_le(dir, at + 28)]
        }
        at += 32
    }
    return none
}

# === OMGFS 3, by the book ===
#
# This knows tools/os/OMGFS.md and nothing of omgfs.omg, which has made the image.

proc u64_le(b, off) { return u32_le(b, off) + (u32_le(b, off + 4) << 32) }

alloc sum_table := []

# CRC-32C, with the four bytes at `hole` as zeros, or no hole with -1.
proc sum_c(b, hole) {
    if length(sum_table) == 0 {
        for i in 0..256 {
            alloc c := i
            for k in 0..8 { c := (c >> 1) ^ ((c & 1) * 0x82F63B78) }
            append(sum_table, c)
        }
    }
    alloc c := 0xFFFFFFFF
    alloc i := 0
    for x in b {
        if hole >= 0 and i >= hole and i < hole + 4 { x := 0 }
        c := (c >> 8) ^ sum_table[(c ^ x) & 255]
        i += 1
    }
    return c ^ 0xFFFFFFFF
}

# All items below a block of the tree: [file, place, contents].
proc read_items(h, fs_off, block, sum, level, serial, out) {
    alloc b := read_at(h, fs_off + block * FS_BLOCK, FS_BLOCK)
    if bytes_to_string(b[:4]) != "OMGN" or u32_le(b, 4) != sum or sum_c(b, 4) != sum { panic(f"block {block} of the tree is damaged") }
    if u64_le(b, 8) != block or b[28] != level or u64_le(b, 16) > serial { panic(f"block {block} of the tree belongs somewhere else") }
    for i in 0..u16_le(b, 30) {
        if level > 0 {
            alloc at := 40 + i * 32
            read_items(h, fs_off, u64_le(b, at + 16), u32_le(b, at + 24), level - 1, serial, out)
        } else {
            alloc at := 40 + i * 24
            alloc from := u16_le(b, at + 16)
            append(out, [u64_le(b, at), u64_le(b, at + 8), b[from:from + u16_le(b, at + 18)]])
        }
    }
    return out
}

# What is in a file, from its items.
proc read_contents(h, fs_off, mine) {
    alloc size := 0
    alloc out := none
    for [place, data] in mine {
        if place >> 56 == 1 {
            size := u64_le(data, 16)
            out := bytes_repeat(0, size)
        } elif place >> 56 == 2 {
            if length(data) != size { panic(f"{length(data)} bytes of {size}") }
            bytes_copy(data, 0, out, 0, size)
        } elif place >> 56 == 3 {
            alloc first := place & 0xFFFFFFFFFFFFFF
            for k in 0..u32_le(data, 12) {
                alloc b := read_at(h, fs_off + (u64_le(data, 0) + k) * FS_BLOCK, FS_BLOCK)
                if sum_c(b, -1) != u32_le(data, 16 + k * 4) { panic(f"block {first + k} is damaged") }
                alloc at := (first + k) * FS_BLOCK
                bytes_copy(b, 0, out, at, min_of(FS_BLOCK, size - at))
            }
        }
    }
    return out
}

proc min_of(a, b) {
    if a < b { return a }
    return b
}

proc read_files(h, fs_off, sb) {
    # The newer state, its descriptors and the bits of the only group.
    alloc state := read_at(h, fs_off + FS_BLOCK, FS_BLOCK)
    alloc other := read_at(h, fs_off + 2 * FS_BLOCK, FS_BLOCK)
    if u64_le(other, 8) > u64_le(state, 8) { state := other }
    alloc serial := u64_le(state, 8)
    if bytes_to_string(state[:8]) != "OMGSTATE" or sum_c(state, 4092) != u32_le(state, 4092) or bytes_equal(state[16:24], sb[24:32]) == false { panic("the state is damaged") }
    alloc desc := read_at(h, fs_off + (16 + serial % 2) * FS_BLOCK, FS_BLOCK)
    if sum_c(desc, -1) != u32_le(state, 512) { panic("the descriptors are damaged") }
    alloc bits := read_at(h, fs_off + (18 + u16_le(desc, 6) % 2) * FS_BLOCK, FS_BLOCK)
    if sum_c(bits, -1) != u32_le(desc, 0) { panic("the bits are damaged") }
    alloc free := 0
    for b in bits {
        for k in 0..8 {
            if (b >> k) & 1 == 0 { free += 1 }
        }
    }
    if free != u64_le(state, 48) or free != u16_le(desc, 4) { panic(f"{free} blocks are free, and not {u64_le(state, 48)} and {u16_le(desc, 4)}") }

    alloc items := read_items(h, fs_off, u64_le(state, 24), u32_le(state, 32), u32_le(state, 36) - 1, serial, [])
    alloc files := {}                       # number: its items
    alloc names := {}                       # "directory/name": number
    alloc before := [0, 0]
    for [file, place, data] in items {
        if file < before[0] or (file == before[0] and place <= before[1]) { panic("the items are not in order") }
        before := [file, place]
        if file in files == false { files[file] := [] }
        append(files[file], [place, data])
        if place >> 56 == 4 { names[f"{file}/{bytes_to_string(data[10:10 + data[9]])}"] := u64_le(data, 0) }
    }
    alloc expected := [
        ["readme.txt", "Welcome to OMG OS."],
        ["hello.omg", "Hello from OMG OS!"],
        ["fib.omg", "fib(20)"],
        ["bin/about", "It is a compiled OMG program"],
        ["bin/fetch", "give a file name to save"],
        ["bin/omg-install", "To go on, type: "],
        ["usr/lib/boot/bios.bin", "[BOOT] Stage 2"],
        ["usr/lib/boot/bootx64.efi", "UEFI loader"],
        ["usr/lib/boot/choose.bin", "Press 1 or 2 to start this system once"],
        ["usr/lib/boot/choose.efi", "Press 1 or 2 to start this system once"],
    ]
    alloc also := [["usr/lib/boot/choose.efi", "OMGMENU1"]]     # says that it can show other systems
    for [whole, marker] in expected + also {
        alloc path := whole
        alloc at := 1
        loop length(path) > 0 {
            alloc cut := str_find(path, "/")
            alloc part := path
            alloc rest := ""
            if cut >= 0 {
                part := path[:cut]
                rest := path[cut + 1:]
            }
            path := rest
            if f"{at}/{part}" in names == false { panic(f"{whole} is missing") }
            at := names[f"{at}/{part}"]
        }
        alloc record := files[at][0][1]
        if u32_le(record, 0) & 0xF000 != 0x8000 or u32_le(record, 4) != 1 or u64_le(record, 32) == 0 { panic(f"{whole}: mode={u32_le(record, 0)} names={u32_le(record, 4)}") }
        if str_find(bytes_to_string(read_contents(h, fs_off, files[at])), marker) < 0 { panic(f"{whole}: missing marker '{marker}'") }
    }
    if u64_le(state, 56) != length(expected) or u64_le(state, 64) != 5 or length(files) != length(expected) + 5 { panic(f"{u64_le(state, 56)} files and {u64_le(state, 64)} directories") }
    return f"{length(expected)} starter files verified"
}

# The contents of \EFI\BOOT\BOOTX64.EFI, found the way a firmware does: by the
# numbers in the boot sector and cluster by cluster. Says what is wrong
# and returns none, or returns the bytes.
proc read_bootx64(h) {
    alloc at := ESP_LBA_START * SECTOR_SIZE
    alloc bpb := read_at(h, at, SECTOR_SIZE)
    alloc bytes_sector := u16_le(bpb, 11)
    alloc per_cluster := bpb[13]
    alloc fat_sectors := u16_le(bpb, 22)
    alloc root_entries := u16_le(bpb, 17)
    alloc total := u16_le(bpb, 19)
    if bpb[510] != 0x55 or bpb[511] != 0xAA or bytes_sector != SECTOR_SIZE or total != ESP_SECTORS or u32_le(bpb, 28) != ESP_LBA_START {
        return bad("efi", "bad boot sector")
    }
    alloc fat_at := at + u16_le(bpb, 14) * SECTOR_SIZE
    alloc root_at := fat_at + bpb[16] * fat_sectors * SECTOR_SIZE
    alloc data_at := root_at + root_entries * 32
    alloc clusters := (at + total * SECTOR_SIZE - data_at) // (per_cluster * SECTOR_SIZE)
    if clusters < 4085 or clusters >= 65_525 or fat_sectors * 256 < clusters + 2 {
        return bad("efi", f"{clusters} clusters are not FAT16")
    }
    alloc fat := read_at(h, fat_at, fat_sectors * SECTOR_SIZE)
    if bytes_equal(fat, read_at(h, fat_at + fat_sectors * SECTOR_SIZE, fat_sectors * SECTOR_SIZE)) == false {
        return bad("efi", "the two tables differ")
    }
    alloc step := per_cluster * SECTOR_SIZE
    alloc dir := read_at(h, root_at, root_entries * 32)
    for name in ["EFI        ", "BOOT       "] {
        alloc sub := fat_find(dir, name)
        if sub == none {
            return bad("efi", f"no directory {name}")
        }
        dir := read_at(h, data_at + (sub[0] - 2) * step, step)
    }
    alloc file := fat_find(dir, "BOOTX64 EFI")
    if file == none {
        return bad("efi", "no BOOTX64.EFI")
    }
    alloc out := bytes_repeat(0, file[1])
    alloc c := file[0]
    alloc done := 0
    loop done < file[1] {
        if c < 2 or c >= clusters + 2 {
            return bad("efi", f"the chain of clusters ends after {done} bytes")
        }
        alloc n := step
        if n > file[1] - done {
            n := file[1] - done
        }
        bytes_copy(read_at(h, data_at + (c - 2) * step, n), 0, out, done, n)
        done += n
        c := u16_le(fat, c * 2)
    }
    if c < 0xFFF8 {
        return bad("efi", "the chain of clusters goes on after the end")
    }
    return out
}

proc main() {
    if length(args) < 4 {
        emit "FAIL usage expected <img_path> <vhd_path> <kernel_bytes>"
        exit(2)
    }
    alloc img_path := args[1]
    alloc vhd_path := args[2]
    alloc ksize := int(args[3])

    # 1. Exact image sizes
    alloc img_sz := file_size(img_path)
    alloc vhd_sz := file_size(vhd_path)
    if img_sz == DISK_BYTES and vhd_sz == VHD_BYTES {
        ok("sizes", f"img={img_sz} vhd={vhd_sz}")
    } else {
        bad("sizes", f"img={img_sz} (want {DISK_BYTES}), vhd={vhd_sz} (want {VHD_BYTES})")
    }

    alloc hi := file_open(img_path, "rb")
    alloc hv := file_open(vhd_path, "rb")

    # 2. MBR boot signature (0x55 0xAA) & active partition entry 1
    alloc mbr := read_at(hi, 0, SECTOR_SIZE)
    alloc sig_ok := mbr[510] == 0x55 and mbr[511] == 0xAA
    alloc p1_boot := mbr[446]
    alloc p1_type := mbr[450]
    alloc p1_lba := u32_le(mbr, 454)
    alloc p1_secs := u32_le(mbr, 458)
    alloc p2_ok := mbr[462] == 0 and mbr[466] == 0xEF and u32_le(mbr, 470) == ESP_LBA_START and u32_le(mbr, 474) == ESP_SECTORS
    if sig_ok and p2_ok and p1_boot == 0x80 and p1_type == 0x83 and p1_lba == FS_LBA_START and p1_secs == FS_SECTORS {
        ok("mbr", "sig=0x55AA boot=0x80 type=0x83 lba=4096 secs=28672, type=0xEF lba=32768 secs=8192")
    } else {
        bad("mbr", f"sig={mbr[510]},{mbr[511]} boot={p1_boot} type={p1_type} lba={p1_lba} secs={p1_secs}")
    }

    # 3. Stage 2 non-empty code at LBA 1..8
    alloc s2 := read_at(hi, 1 * SECTOR_SIZE, 8 * SECTOR_SIZE)
    alloc s2_nz := count_nonzero(s2)
    alloc s2_str := bytes_to_string(s2)
    if s2[0] == 0xFA and s2_nz > 512 and str_find(s2_str, "[BOOT] Stage 2") >= 0 and str_find(s2_str, "Long Mode 64-bit OK") >= 0 {
        ok("stage2", f"entry=0xFA nonzero={s2_nz}/4096")
    } else {
        bad("stage2", f"entry=0x{hex(s2[0])} nonzero={s2_nz}")
    }

    # 4. Kernel binary at LBA 16: starts with 0xFC (cld) and fits < 2,040 KiB
    alloc khead := read_at(hi, KERNEL_LBA * SECTOR_SIZE, SECTOR_SIZE)
    alloc ksecs := (ksize + SECTOR_SIZE - 1) // SECTOR_SIZE
    alloc after_sec := read_at(hi, (KERNEL_LBA + ksecs) * SECTOR_SIZE, SECTOR_SIZE)
    alloc last_ksec := read_at(hi, (FS_LBA_START - 1) * SECTOR_SIZE, SECTOR_SIZE)
    if khead[0] == 0xFC and count_nonzero(khead) > 16 and ksize > 0 and ksize < KERNEL_MAX_BYTES and count_nonzero(after_sec) == 0 and count_nonzero(last_ksec) == 0 {
        ok("kernel", f"entry=0xFC size={ksize}B sectors={ksecs}/4080")
    } else {
        bad("kernel", f"entry=0x{hex(khead[0])} size={ksize} after_nz={count_nonzero(after_sec)} last_nz={count_nonzero(last_ksec)}")
    }

    # 5. OMGFS 3 at LBA 4096, read as tools/os/OMGFS.md has it
    alloc fs_off := FS_LBA_START * SECTOR_SIZE
    alloc sb := read_at(hi, fs_off, FS_BLOCK)
    alloc sb_said := f"version={u32_le(sb, 8)} block={u32_le(sb, 12)} blocks={u64_le(sb, 16)} groups={u32_le(sb, 140)} descriptors={u64_le(sb, 144)},{u64_le(sb, 152)}"
    alloc last := read_at(hi, fs_off + (FS_BLOCKS - 1) * FS_BLOCK, FS_BLOCK)
    if bytes_to_string(sb[:7]) == "OMGFS03" and sb[7] == 0 and u32_le(sb, 508) == sum_c(sb[:508], -1) and bytes_equal(sb[:512], last[:512]) and u64_le(sb, 112) + u64_le(sb, 120) + u64_le(sb, 128) == 0 and sb_said == f"version=3 block={FS_BLOCK} blocks={FS_BLOCKS} groups=32768 descriptors=16,17" {
        ok("superblock", sb_said)
    } else {
        bad("superblock", f"magic={bytes_to_string(sb[:7])} {sb_said}")
    }

    # 6. The files that are on it from the start
    alloc fs_err := ""
    alloc fs_said := ""
    try {
        fs_said := read_files(hi, fs_off, sb)
    } except err {
        fs_err := f"{err}"
    }
    if fs_err == "" {
        ok("omgfs_files", fs_said)
    } else {
        bad("omgfs_files", fs_err)
    }

    # 7. Microsoft Fixed VHD footer at offset 16,777,216
    alloc vhd_f := read_at(hv, DISK_BYTES, SECTOR_SIZE)
    alloc cookie := bytes_to_string(vhd_f[:8])
    alloc feats := u32_be(vhd_f, 8)
    alloc fmt_ver := u32_be(vhd_f, 12)
    alloc doff_ok := true
    alloc dk := 16
    loop dk < 24 {
        if vhd_f[dk] != 0xFF {
            doff_ok := false
        }
        dk += 1
    }
    alloc orig_sz := u64_be(vhd_f, 40)
    alloc cur_sz := u64_be(vhd_f, 48)
    alloc cyls := u16_be(vhd_f, 56)
    alloc heads := vhd_f[58]
    alloc spt := vhd_f[59]
    alloc dtype := u32_be(vhd_f, 60)
    alloc stored_crc := u32_be(vhd_f, 64)
    alloc sum := 0
    for idx, b in vhd_f {
        if idx < 64 or idx >= 68 {
            sum += b
        }
    }
    alloc calc_crc := (~sum) & 0xFFFF_FFFF
    alloc uuid_parts := []
    alloc uk := 68
    loop uk < 84 {
        append(uuid_parts, hex_byte(vhd_f[uk]))
        uk += 1
    }
    alloc uuid_hex := list_join(uuid_parts, "")

    if cookie == "conectix" and feats == 0x0000_0002 and fmt_ver == 0x0001_0000 and doff_ok and orig_sz == DISK_BYTES and cur_sz == DISK_BYTES and cyls == 602 and heads == 4 and spt == 17 and dtype == 2 and stored_crc == calc_crc {
        ok("vhd_footer", f"conectix fixed CHS=602/4/17 crc=0x{hex(stored_crc)} uuid={uuid_hex}")
    } else {
        bad("vhd_footer", f"cookie={cookie} feats=0x{hex(feats)} fmt=0x{hex(fmt_ver)} doff={doff_ok} sz={orig_sz}/{cur_sz} chs={cyls}/{heads}/{spt} type={dtype} crc=0x{hex(stored_crc)}!=0x{hex(calc_crc)}")
    }

    # 8. VHD disk payload matches raw .img across key regions
    alloc v_mbr := read_at(hv, 0, SECTOR_SIZE)
    alloc v_s2 := read_at(hv, 1 * SECTOR_SIZE, 8 * SECTOR_SIZE)
    alloc v_kh := read_at(hv, KERNEL_LBA * SECTOR_SIZE, SECTOR_SIZE)
    alloc v_sb := read_at(hv, FS_LBA_START * SECTOR_SIZE, FS_BLOCK)
    if bytes_equal(mbr, v_mbr) and bytes_equal(s2, v_s2) and bytes_equal(khead, v_kh) and bytes_equal(sb, v_sb) {
        ok("vhd_sync", "VHD payload matches raw image (MBR, Stage 2, kernel, OMGFS)")
    } else {
        bad("vhd_sync", "VHD payload differs from raw .img")
    }

    # 9. UEFI: a PE file for x86-64 and UEFI, with the kernel of LBA 16 in it
    alloc efi := read_bootx64(hi)
    if efi != none {
        alloc pe := u32_le(efi, 0x3C)
        alloc kernel_at := 0
        alloc k := 0
        loop k < u16_le(efi, pe + 6) {
            alloc sec := pe + 24 + u16_le(efi, pe + 20) + k * 40
            if cstr_from_bytes(efi, sec, 8) == ".kernel" {
                kernel_at := u32_le(efi, sec + 20)
            }
            k += 1
        }
        if bytes_to_string(efi[:2]) != "MZ" or u32_le(efi, pe) != 0x4550 or u16_le(efi, pe + 4) != 0x8664 or u16_le(efi, pe + 24 + 68) != 10 {
            bad("efi", "BOOTX64.EFI is not a PE file for x86-64 and UEFI")
        } elif kernel_at == 0 or bytes_equal(efi[kernel_at:kernel_at + ksize], read_at(hi, KERNEL_LBA * SECTOR_SIZE, ksize)) == false {
            bad("efi", "the kernel in BOOTX64.EFI is not the one at LBA 16")
        } else {
            ok("efi", f"BOOTX64.EFI {length(efi)} B, kernel at 0x{hex(kernel_at)}")
        }
    }

    file_close(hi)
    file_close(hv)

    if failures > 0 {
        exit(1)
    }
    return none
}

main()
EOF

verify_raw=$("$OMG_NATIVE" "$OS_W/verify_os.omg" "$OS_W/omgos.img" "$OS_W/omgos.vhd" "${omgos_ksize:-0}" 2>&1)
verify_rc=$?
verify_out=$(printf '%s' "$verify_raw" | tr -d '\r')

check_verify_tag() {
    local tag="$1" label="$2" out="$3" line
    line=$(printf '%s\n' "$out" | grep "^PASS $tag " | head -n 1)
    if [ -n "$line" ]; then
        pass "$label"
    else
        local fline
        fline=$(printf '%s\n' "$out" | grep "^FAIL $tag " | head -n 1)
        fail "$label" "${fline:-$out}"
    fi
}

check_verify_tag sizes       "omgos.img is 20,971,520 B & omgos.vhd is 20,972,032 B" "$verify_out"
check_verify_tag mbr         "MBR signature 0x55 0xAA & partitions: active OMGFS (LBA 4096, 28672 sectors), EFI system (LBA 32768, 8192 sectors)" "$verify_out"
check_verify_tag stage2      "Stage 2 bootloader non-empty code at LBA 1..8" "$verify_out"
check_verify_tag kernel      "Kernel binary at LBA 16 starts with 0xFC (cld) & fits < 2,040 KiB (2,088,960 B)" "$verify_out"
check_verify_tag superblock  "OMGFS 3 superblock at LBA 4096 (3584 blocks of 4096 bytes), and its copy at the end" "$verify_out"
check_verify_tag omgfs_files "All 10 files are in the tree, each block of them has its checksum, and the free blocks are right" "$verify_out"
check_verify_tag vhd_footer  "Fixed VHD footer (conectix, v1.0, type=2, CHS 602/4/17, CRC match)" "$verify_out"
check_verify_tag vhd_sync    "VHD payload matches raw omgos.img across boot & filesystem sectors" "$verify_out"
check_verify_tag efi         "The FAT16 partition has a BOOTX64.EFI for UEFI with the same kernel" "$verify_out"
assert_eq "Pure-OMG image verifier exits 0" "0" "$verify_rc"

omgos_uuid=$(printf '%s\n' "$verify_out" | sed -n 's/^PASS vhd_footer .*uuid=\([0-9a-f]*\).*/\1/p' | head -n 1)

# === Sound Chips ============================================================
section "OMG-OS: finding the way through a sound chip"

# The kernel's own code for that, as a Linux program that talks to made-up codecs.
{
    cat tests/raw/lib.omg
    sed -n '/^# === Controller Registers/,/^# === Talking to a Codec/p' tools/os/kernel/hda.omg
    sed -n '/^# === Reading the Codec/,/^# === The Stream/p' tools/os/kernel/hda.omg
    sed -n '1,/^# === The Stream That Records/p' tools/os/kernel/hda_in.omg
    cat tests/os/codec.omg
} > "$OS_W/codec.omg"
codec_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/codec.omg" "$OS_W/codec" 2>&1)
if [ "$(file_magic "$OS_W/codec")" != 7f454c46 ]; then
    fail "tests/os/codec.omg builds" "$codec_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/codec.omg builds (not run here)"
else
    codec_out=$("$OS_W/codec" 2>&1)
    for codec_case in "mixers behind the converters" "a selector and a mixer" "a shared selector, digital first" \
        "lists with ranges" "only HDMI" "a circle" \
        "a laptop" "headphones in" "they stay in" "headphones out" "in again" "no answer" "answers again" \
        "no answer half way" "which is done later" \
        "a socket that must be told" "told" "told of the end" "it was in there before" \
        "one question is enough" "no wire for it" "nobody knows" \
        "no sense for it" "nobody can know" "a desktop PC" "something at the back" "and at the front" \
        "only the front" "nothing" \
        "nothing to record with" "two microphones" "the built-in one" "louder" "as loud as it goes" "softer" \
        "nearly nothing" "one that is plugged in" "no answer, no change" "pulled out" "no answer half way there" "no answer to one command" \
        "answered at last" "and plugged in once more" "and it still plays" \
        "a socket that must look" "it has looked" "and again" "a socket that says nothing" \
        "rather the built-in one" "only that socket" "better than nothing" "a line input" \
        "the line is not made louder" "a microphone comes first" \
        "one amplifier for all inputs" "it is open" "for the other one too" \
        "one that the first number sets" "it is open as well" "and for the other one"; do
        assert_contains "HD Audio codec: $codec_case" "$codec_case: ok" "$codec_out"
    done
    assert_contains "the microphone stays out, a pin without a socket is left alone" "1 0 192" "$codec_out"
    assert_contains "HD Audio codec: a socket where nothing changes costs one question" "1 question" "$codec_out"
    assert_contains "HD Audio codec: the microphone in use has a voltage, and no other" "36 0 control" "$codec_out"
    assert_contains "HD Audio codec: the one that was in use is off" "0 off" "$codec_out"
    assert_contains "HD Audio codec: a line input has no voltage" "32 line" "$codec_out"
fi

# The same for what a sound card on USB says about itself: first each card that
# tests/fixtures/os/usb_card.omg imitates, then as many with random damage.
{
    cat tests/raw/lib.omg
    grep -h '^alloc \(UD_\|USB_\(FULL\|LOW\|HIGH\|ANSWER\|IS_SOUND\)\|XR_\|TRB_\|CC_\|HC_\)' \
        tools/os/kernel/usb.omg tools/os/kernel/xhci.omg
    sed -n '/^proc ring_reset/,/^}/p; /^proc trb_put/,/^}/p; /^proc ring_step/,/^}/p' tools/os/kernel/xhci.omg
    cat tools/os/kernel/pcm.omg tools/os/kernel/usb_sound.omg tools/os/kernel/usb_mic.omg tests/os/usb_around.omg tests/os/usb_sound.omg
} > "$OS_W/usb_sound.omg"
sound_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/usb_sound.omg" "$OS_W/usb_sound" 2>&1)
if [ "$(file_magic "$OS_W/usb_sound")" != 7f454c46 ]; then
    fail "tests/os/usb_sound.omg builds" "$sound_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/usb_sound.omg builds (not run here)"
else
    "$OMG_NATIVE" tests/fixtures/os/usb_card.omg --describe "$OS_W/usb_cards"
    sound_out=$("$OS_W/usb_sound" "$OS_W/usb_cards" 20000 1 2>&1)
    assert_eq "sound cards on USB: what is found in what they say" "$(cat tests/fixtures/os/usb_sound.expected)" \
        "$(printf '%s\n' "$sound_out" | sed '$d')"
    assert_contains "and nothing goes wrong when that is damaged" " transfers, 0 faults" "$sound_out"
fi

# === USB Keyboards and Mice =================================================
section "OMG-OS: finding keys, buttons and axes in reports"

{
    cat tests/raw/lib.omg
    grep -h '^alloc \(UD_\|USB_\(ANSWER\|IS_\)\|XR_\|TRB_\|CC_\|HC_\|CHAN_USB\|XH_SLOT\|UR_CLEAR\|PLACE_MAX\)' \
        tools/os/kernel/usb.omg tools/os/kernel/xhci.omg tools/os/kernel/events.omg
    sed -n '/^proc ring_reset/,/^}/p; /^proc trb_put/,/^}/p; /^proc ring_step/,/^}/p' tools/os/kernel/xhci.omg
    echo 'alloc usb_wanted := 0'
    sed '/^# === Self-Test/,$d' tools/os/kernel/usb_hid.omg
    cat tests/os/usb_around.omg tests/os/usb_hid.omg
} > "$OS_W/usb_hid.omg"
hid_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/usb_hid.omg" "$OS_W/usb_hid" 2>&1)
if [ "$(file_magic "$OS_W/usb_hid")" != 7f454c46 ]; then
    fail "tests/os/usb_hid.omg builds" "$hid_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/usb_hid.omg builds (not run here)"
else
    hid_out=$("$OS_W/usb_hid" 50000 1 2>&1)
    assert_eq "keyboards, mice and headsets, as they describe themselves" "$(cat tests/fixtures/os/usb_hid.expected)" \
        "$(printf '%s\n' "$hid_out" | sed '$d')"
    assert_contains "and nothing goes wrong when that is damaged" " keys, 0 faults" "$hid_out"
fi

# === USB Devices for Programs ===============================================
section "OMG-OS: programs that use USB devices themselves"

# With a controller that is imitated, and rings so short that they often begin again.
{
    cat tests/raw/lib.omg
    printf 'alloc %s\n' 'XH_RING := 48' 'usb_task_slot := 0' 'usb_wanted := 0'
    grep -h '^alloc \(UD_\|USB_\(FULL\|LOW\|HIGH\|LIMIT_US\|ANSWER\)\|XR_\|TRB_\|CC_\|HC_\|UR_\|CHAN_USB\)' \
        tools/os/kernel/usb.omg tools/os/kernel/xhci.omg
    grep '^alloc HID_REPORT' tools/os/kernel/usb_hid.omg
    grep -h '^alloc \(E[A-Z]*\|FD_\(FLAGS\|POS\|FILE\)\|O_ACCMODE\|O_RDONLY\|POLL_\(OUT\|ERROR\|HANG_UP\)\) *:=' \
        tools/os/kernel/fs.omg tools/os/kernel/icmp.omg tools/os/kernel/proc.omg tools/os/kernel/syscall.omg
    sed -nE '/^proc (ring_[a-z]*|trb_put)\(/,/^}/p' tools/os/kernel/xhci.omg
    sed -nE '/^proc usb_(sleep|endpoint_command|endpoint_clear|control|control_now|descriptor|context|input_[a-z]*|exponent|more|burst|open|open_at|start_over|address_again)\(/,/^}/p' \
        tools/os/kernel/usb.omg
    sed -nE '/^proc cstr_eq(_omg)?\(/,/^}/p' tools/os/kernel/hal.omg
    sed -n '/^proc hid_is_of(/,/^}/p' tools/os/kernel/usb_hid.omg
    cat tools/os/kernel/usb_files.omg tools/os/kernel/usb_iso.omg tools/os/kernel/usb_calls.omg tests/os/usb_around.omg tests/os/usb_files.omg
} > "$OS_W/usb_files.omg"
uf_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/usb_files.omg" "$OS_W/usb_files" 2>&1)
if [ "$(file_magic "$OS_W/usb_files")" != 7f454c46 ]; then
    fail "tests/os/usb_files.omg builds" "$uf_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/usb_files.omg builds (not run here)"
else
    uf_out=$("$OS_W/usb_files" 3000 1 2>&1)
    assert_contains "transfers at any moment, with errors, and the device is pulled out" $'rounds 3000\n' "$uf_out"
    assert_contains "nothing is lost, comes twice, or is waited for in vain" "faults 0" "$uf_out"
fi

# === USB Controllers from before xHCI =======================================
section "OMG-OS: older USB controllers"

# They are imitated, with a hub that translates for slow devices, which QEMU does not have.
# Each access to memory that a controller can see is a moment for it to come in between.
{
    cat tests/raw/lib.omg
    echo 'alloc XH_RING := 64'
    grep -h '^alloc \(USB_\(FULL\|LOW\|HIGH\) \|XR_\|TRB_\|CC_\|HC_\|PORT_\|XH_SLOT_MOST\|CHAN_USB \)' \
        tools/os/kernel/usb.omg tools/os/kernel/xhci.omg tools/os/kernel/usb_files.omg tools/os/kernel/usb_iso.omg
    sed -nE '/^proc (ring_[a-z]*|trb_put)\(/,/^}/p' tools/os/kernel/xhci.omg
    sed -n '/^proc uf_take_back(/,/^}/p' tools/os/kernel/usb_files.omg
    sed 's/__peek32(/get32(/g; s/__poke32(/set32(/g; s/__inw(/get16(/g; s/__out[wl](/set16(/g
        s/__rdtsc()/get_time()/g; s/__pause()/step()/g' tools/os/kernel/usb_old.omg \
        tools/os/kernel/old_iso.omg tools/os/kernel/ehci.omg tools/os/kernel/ehci_iso.omg \
        tools/os/kernel/ohci.omg tools/os/kernel/uhci.omg
    cat tests/os/usb_around.omg tests/os/usb_old.omg
} > "$OS_W/usb_old.omg"
old_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/usb_old.omg" "$OS_W/usb_old" 2>&1)
if [ "$(file_magic "$OS_W/usb_old")" != 7f454c46 ]; then
    fail "tests/os/usb_old.omg builds" "$old_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/usb_old.omg builds (not run here)"
else
    old_out=$("$OS_W/usb_old" 3000 1 2>&1)
    assert_contains "EHCI, OHCI and UHCI: every byte arrives once, whatever goes wrong on its way" \
        "rounds 3000 faults 0" "$old_out"
fi

# === Hubs of USB ============================================================
section "OMG-OS: hubs of USB 2 and USB 3"

# A hub is imitated, whose devices come and go at any moment, and some have no link.
{
    cat tests/raw/lib.omg tests/os/usb_around.omg
    grep -h '^alloc \(U[DR]_\|USB_\|HUB_\|LINK_\|HC_\|TRB_\|usb_hub_\)' tools/os/kernel/usb.omg tools/os/kernel/xhci.omg
    sed -nE '/^proc usb_(is_fast|hub_[a-z]*)\(/,/^}/p' tools/os/kernel/usb.omg
    cat tests/os/usb_hub.omg
} > "$OS_W/usb_hub.omg"
hub_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/usb_hub.omg" "$OS_W/usb_hub" 2>&1)
if [ "$(file_magic "$OS_W/usb_hub")" != 7f454c46 ]; then
    fail "tests/os/usb_hub.omg builds" "$hub_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/usb_hub.omg builds (not run here)"
else
    hub_out=$("$OS_W/usb_hub" 20000 1 2>&1)
    assert_contains "every device that works is there once, whatever is pulled out meanwhile" \
        "rounds 20000 faults 0" "$hub_out"
fi

# === Disks on USB ===========================================================
section "OMG-OS: disks on USB"

# A disk is imitated that takes several commands at a time (UASP), or one, or both ways.
{
    cat tests/raw/lib.omg tests/os/usb_around.omg
    grep -h '^alloc \(U[DR]_\|USB_\|HC_\|XH_CPARAMS\|XR_\|TRB_\|CC_\|CHAN_USB\)' \
        tools/os/kernel/usb.omg tools/os/kernel/xhci.omg tools/os/kernel/usb_files.omg
    sed -nE '/^proc (ring_[a-z]*|trb_put)\(/,/^}/p' tools/os/kernel/xhci.omg
    sed -nE '/^proc usb_(burst|more|put_data)\(/,/^}/p' tools/os/kernel/usb.omg
    sed 's/^proc uas_going(/proc uas_going_now(/' tools/os/kernel/usb_disk.omg tools/os/kernel/usb_uas.omg
    cat tests/os/usb_uas.omg
} > "$OS_W/usb_uas.omg"
uas_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/usb_uas.omg" "$OS_W/usb_uas" 2>&1)
if [ "$(file_magic "$OS_W/usb_uas")" != 7f454c46 ]; then
    fail "tests/os/usb_uas.omg builds" "$uas_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/usb_uas.omg builds (not run here)"
else
    uas_out=$("$OS_W/usb_uas" 10000 1 2>&1)
    assert_contains "what is read is what was written, and one mistake of the disk alone does no harm" \
        "rounds 10000 faults 0" "$uas_out"
fi

# === Disks behind Intel's VMD ===============================================
section "OMG-OS: what is behind a VMD"

# A VMD is imitated, and behind it bridges and devices as the firmware may have left them.
{
    cat tests/raw/lib.omg tests/os/usb_around.omg
    {
        grep -h '^alloc \(PCI_\|pci_\|MSI\)' tools/os/kernel/hw_ext.omg tools/os/kernel/msi.omg tools/os/kernel/pci_files.omg
        sed -nE '/^proc (pci_record|pci_entry_ptr)\(/,/^}/p' tools/os/kernel/hw_ext.omg
        sed '/^proc pci_write32(/,/^}/d; /^# === DMA Memory/,$d' tools/os/kernel/pci.omg
        sed -nE '/^proc (pci_capability|msi_aim)\(/,/^}/p' tools/os/kernel/msi.omg
        sed -n '/^proc klog_digit(/,/^}/p' tools/os/kernel/klog.omg
        sed '/^# A line for each: where it starts/,$d' tools/os/kernel/pcilist.omg
        sed -nE '/^proc (pci_name|fmt_low)\(/,/^}/p' tools/os/kernel/pcilist.omg
        cat tools/os/kernel/vmd.omg
    } | sed 's/__peek32(/get32(/g; s/__poke32(/set32(/g'
    cat tests/os/vmd.omg
} > "$OS_W/vmd.omg"
vmd_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/vmd.omg" "$OS_W/vmd" 2>&1)
if [ "$(file_magic "$OS_W/vmd")" != 7f454c46 ]; then
    fail "tests/os/vmd.omg builds" "$vmd_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/vmd.omg builds (not run here)"
else
    vmd_out=$("$OS_W/vmd" 3000 1 2>&1)
    assert_contains "every device behind it is found once, has its place and its own interrupt" \
        "rounds 3000 faults 0" "$vmd_out"
fi

# === Filters ================================================================
section "OMG-OS: filters of sockets"

# Filters of sockets, beside those of the system that this runs on.
{
    echo ';;;omg'
    sed '/^# === Filters of Sockets/,$d' tools/os/kernel/bpf.omg
    sed -nE '/^proc get_be(16|32)\(/,/^}/p' tools/os/kernel/ip.omg
    sed -n '/^proc to_int(/,/^}/p' tools/os/kernel/linux.omg
    cat tests/os/bpf.omg
} > "$OS_W/bpf.omg"
bpf_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/bpf.omg" "$OS_W/bpf" 2>&1)
if [ "$(file_magic "$OS_W/bpf")" != 7f454c46 ]; then
    fail "tests/os/bpf.omg builds" "$bpf_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/bpf.omg builds (not run here)"
else
    assert_eq "filters of sockets do what Linux's do" "all the same" "$("$OS_W/bpf" 50000 1 2>&1)"
fi

# === The Clock ==============================================================
section "OMG-OS: how fast the processor counts"

# The kernel's own code for that, with made-up measurements.
{
    cat tests/raw/lib.omg
    sed -n '/^# === Which Measurement Is Right/,/^# === When It Stands Still/p' tools/os/kernel/timing.omg
    sed -n '/^# === Looking at It/,$p' tools/os/kernel/pmtimer.omg
    sed -n '/^proc sock_until(/,/^}/p' tools/os/kernel/syssock.omg
    sed -n '/^proc wait_left(/,/^}/p' tools/os/kernel/signal.omg
    cat tests/os/timing.omg
} > "$OS_W/timing.omg"
timing_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/timing.omg" "$OS_W/timing" 2>&1)
if [ "$(file_magic "$OS_W/timing")" != 7f454c46 ]; then
    fail "tests/os/timing.omg builds" "$timing_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/timing.omg builds (not run here)"
else
    assert_eq "a measurement that is wrong does not count" "$(cat tests/os/timing.expected)" "$("$OS_W/timing" 2>&1)"
fi

# === Encrypted Disks ========================================================
section "OMG-OS: encrypted disks (tools/os/crypt, tools/os/unlock)"

out=$("$OMG_NATIVE" --build tests/crypt/crypt_test.omg "$OS_W/crypt_test" 2>&1 && "$OS_W/crypt_test" 2>&1 | tr -d '\r')
OS_SUM=$(printf '%s\n' "$out" | sed -n 's/^PASS \[crypt\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$OS_SUM" ]; then
    pass "published examples of the ciphers, the format, power cuts, typing a password: $OS_SUM checks"
else
    fail "published examples of the ciphers, the format, power cuts, typing a password" "$(printf '%s\n' "$out" | tail -n 25)"
fi
for os_p in unlock/unlock crypt/disk; do
    assert_eq "tools/os/$os_p.omg builds" "0" \
        "$("$OMG_NATIVE" --build "tools/os/$os_p.omg" "$OS_W/$(basename "$os_p")" >/dev/null 2>&1; echo $?)"
done
# The screen that asks, in every language: its letters are put in place when the system is built.
"$OMG_NATIVE" tools/os/unlock/make_texts.omg "$OS_W/texts" 2>&1
assert_contains "everything that asks for the password is there in every language, and fits" "PASS [texts of unlock]" \
    "$("$OMG_NATIVE" tests/crypt/texts_test.omg "$OS_W/texts" 2>&1 | tail -n 25)"
assert_contains "omg-disk is for OMG OS only" "for a computer that runs OMG OS" "$("$OS_W/disk" 2>&1)"

# Linux's own program for such disks, where it is installed. It works on a file here.
export PATH="$PATH:/usr/sbin:/sbin"
if command -v cryptsetup >/dev/null; then
    os_opens() { printf '%s' "$2" | cryptsetup open --test-passphrase --key-file - "$OS_W/luks.img" >/dev/null 2>&1; assert_eq "$1" "$3" "$?"; }
    os_fast=(--pbkdf argon2id --pbkdf-force-iterations 4 --pbkdf-memory 64 --pbkdf-parallel 1)
    "$OS_W/crypt_test" make "$OS_W/luks.img" "of ours"
    os_opens "cryptsetup opens what we have made" "of ours" 0
    os_opens "but not with another password" "of others" 2
    printf 'of theirs' > "$OS_W/luks.new"
    printf 'of ours' | cryptsetup luksAddKey --batch-mode "${os_fast[@]}" --key-file - "$OS_W/luks.img" "$OS_W/luks.new" 2>&1
    assert_eq "a password that cryptsetup adds opens it here" "1" "$("$OS_W/crypt_test" open "$OS_W/luks.img" "of theirs")"
    "$OS_W/crypt_test" add "$OS_W/luks.img" "of theirs" "one more"
    "$OS_W/crypt_test" remove "$OS_W/luks.img" 0
    os_opens "one that we add opens it there" "one more" 0
    os_opens "one that we remove does not" "of ours" 2
    truncate -s 0 "$OS_W/luks.img"
    truncate -s 20M "$OS_W/luks.img"
    printf 'made on Linux' | cryptsetup luksFormat --batch-mode --type luks2 --key-size 512 --sector-size 512 "${os_fast[@]}" --key-file - "$OS_W/luks.img" 2>&1
    assert_eq "what cryptsetup makes is opened here" "0" "$("$OS_W/crypt_test" open "$OS_W/luks.img" "made on Linux")"
    printf 'made on Linux' | cryptsetup luksFormat --batch-mode --type luks2 --key-size 512 --sector-size 4096 "${os_fast[@]}" --key-file - "$OS_W/luks.img" 2>&1
    assert_eq "with sectors of 4096 bytes as well" "0" "$("$OS_W/crypt_test" open "$OS_W/luks.img" "made on Linux")"
    printf 'made on Linux' | cryptsetup luksFormat --batch-mode --type luks2 --key-size 512 --sector-size 512 "${os_fast[@]/argon2id/argon2i}" --key-file - "$OS_W/luks.img" 2>&1
    assert_eq "and with Argon2i, as Linux did it until 2021" "0" "$("$OS_W/crypt_test" open "$OS_W/luks.img" "made on Linux")"
elif [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
    fail "cryptsetup is installed" "OMG_OS_REQUIRE_QEMU is set and it is not there"
else
    echo "  (skipped: cryptsetup is not installed)"
fi

# The kernel's own AES, as a Linux program: the way for every processor, and the one
# with instructions for it, against tools/lib/xts.omg, which is checked above.
{
    cat tests/raw/lib.omg
    sed -n '/^proc cpu_hex_digit/,/^proc cpu_ops_init/p' tools/os/kernel/cpu.omg | sed '$d'
    sed -n '/^proc cpu_cpuid_reg/,/^}/p' tools/os/kernel/cpu.omg
    cat tools/os/kernel/aes.omg tests/os/aes.omg
} > "$OS_W/aes.omg"
aes_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/aes.omg" "$OS_W/aes" 2>&1)
if [ "$(file_magic "$OS_W/aes")" != 7f454c46 ]; then
    fail "tests/os/aes.omg builds" "$aes_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/aes.omg builds (not run here)"
else
    aes_ways=slow
    if grep -qw aes /proc/cpuinfo; then aes_ways="slow fast"; fi
    for aes_way in $aes_ways; do
        for aes_first in "0" "4294967301" "0 large" "4294967304 large"; do
            # shellcheck disable=SC2086
            "$OS_W/crypt_test" sample "$OS_W/aes.in" "$OS_W/aes.want" $aes_first
            # shellcheck disable=SC2086
            "$OS_W/aes" "$aes_way" seal $aes_first < "$OS_W/aes.in" | cmp - "$OS_W/aes.want" 2>&1
            assert_eq "the kernel encrypts, the $aes_way way, from sector $aes_first" "0 0" "${PIPESTATUS[*]}"
            # shellcheck disable=SC2086
            { head -c 64 "$OS_W/aes.in"; cat "$OS_W/aes.want"; } | "$OS_W/aes" "$aes_way" open $aes_first > "$OS_W/aes.out"
            tail -c +65 "$OS_W/aes.in" | cmp - "$OS_W/aes.out" 2>&1
            assert_eq "and decrypts" "0 0" "${PIPESTATUS[*]}"
        done
    done
fi

# === The Filesystem =========================================================
section "OMG-OS: the filesystem"

# kernel_files <test> [parts]: the kernel's own code for files, or these parts of it, with
# tests/os/<test>.omg behind it, as the source of a Linux program. With all of it comes the
# task that writes to the disk.
kernel_files() {
    cat tests/raw/lib.omg
    sed -n '/^# === String & Number Utilities/,/^# === Kernel Command Line/p' tools/os/kernel/hal.omg
    for file in ${2:-kinds writes checksum fstree fsfree held fsents fsattrs fsdisk files atimes fs fat exfat memfs fuse fuse_change fuse_dev mount}; do
        cat "tools/os/kernel/$file.omg"
    done
    [ -n "${2:-}" ] || cat tests/os/writer.omg
    cat tests/os/around.omg "tests/os/$1.omg"
}

# kernel_procs <part> <name>...: these procs and constants of one of the kernel's files.
kernel_procs() {
    local file="tools/os/kernel/$1.omg"
    shift
    awk -v names="$*" '
        BEGIN { split(names, list, " "); for (i in list) wanted[list[i]] = 1 }
        { name = $2; sub(/\(.*/, "", name) }
        $1 == "alloc" && /^alloc/ && name in wanted { print }
        /^proc / && name in wanted { on = 1 }
        on { print }
        on && (/^}/ || /^proc .*}$/) { on = 0 }' "$file"
}

# Of two procs with one name only the last stays: a stand-in for what the kernel has.
last_counts() {
    awk '
        /^proc / { name = $2; sub(/\(.*/, "", name); count[name]++; on = 1 }
        { line[NR] = $0; if (on) { of[NR] = name; which[NR] = count[name] } }
        on && (/^}/ || /^proc .*}$/) { on = 0 }
        END { for (i = 1; i <= NR; i++) if (!(i in of) || which[i] == count[of[i]]) print line[i] }'
}

FILES_W="$OS_W/files"
mkdir -p "$FILES_W"
kernel_files files | last_counts > "$FILES_W/files.omg"
# With few different hashes, few entries in a block of the tree, and what is known about
# the blocks of a file in small pieces.
sed -e 's/^alloc HASH_MASK  *:= .*/alloc HASH_MASK := 0x1F/' \
    -e 's/^alloc CHUNK_SHIFT  *:= .*/alloc CHUNK_SHIFT := 2/' \
    -e 's/^alloc CHUNK_BLOCKS  *:= .*/alloc CHUNK_BLOCKS := 4/' \
    -e 's/^alloc CHILDREN_MOST  *:= .*/alloc CHILDREN_MOST := 10/' "$FILES_W/files.omg" > "$FILES_W/few.omg"
kernel_files tree "checksum fstree fsfree" > "$FILES_W/tree.omg"
files_built=1
for program in files few tree; do
    build_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$FILES_W/$program.omg" "$FILES_W/$program" 2>&1)
    [ "$(file_magic "$FILES_W/$program")" = 7f454c46 ] || { files_built=0; fail "$program.omg builds" "$build_out"; }
done
build_out=$("$OMG_NATIVE" --build tests/fixtures/os/omgfs-rules.omg "$FILES_W/rules" 2>&1)
is_executable "$FILES_W/rules" || { files_built=0; fail "omgfs-rules.omg builds" "$build_out"; }
build_out=$("$OMG_NATIVE" --build tests/fixtures/os/omgfs-rescue.omg "$FILES_W/rescue" 2>&1)
is_executable "$FILES_W/rescue" || { files_built=0; fail "omgfs-rescue.omg builds" "$build_out"; }
assert_eq "few hashes and small blocks are really that" "4" \
    "$(grep -c -e '^alloc HASH_MASK := 0x1F$' -e '^alloc CHUNK_SHIFT := 2$' -e '^alloc CHUNK_BLOCKS := 4$' -e '^alloc CHILDREN_MOST := 10$' "$FILES_W/few.omg")"
if [ "$files_built" = 0 ]; then
    echo "  (not run, because not everything was built)"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "the filesystem's tests build (not run here)"
    files_out=$("$FILES_W/rules" 2>&1)
    assert_contains "images hold what a model holds: writing, overwriting, removing, links" "omgfs ok" "$files_out"
    assert_contains "damaged disks are whole after a repair, with everything that was not damaged" "omgfs-rescue ok" "$("$FILES_W/rescue" 1 60 2>&1)"
else
    files_out=$(tests/os/files.sh "$FILES_W" 2>&1)
    assert_contains "thousands of random changes, and all is as in the model" "ok random changes" "$files_out"
    assert_contains "and so with the tree alone" "ok random changes of the tree" "$files_out"
    assert_contains "the next leaf fits the bounds of every block above it" "ok bounds of the next leaf" "$files_out"
    assert_contains "what others write into the tree in memory does not get to the disk" "ok mistakes of others" "$files_out"
    assert_contains "after a power cut at any moment there is one of the last states" "ok power cuts" "$files_out"
    assert_contains "after an error of the disk it goes on from the last of them" "ok errors of the disk" "$files_out"
    assert_contains "when there is no memory nothing is lost" "ok no memory" "$files_out"
    assert_contains "a disk made to do harm does none" "ok hostile disks" "$files_out"
    assert_contains "sizes, holes, links, full and damaged disks, other versions" "ok special cases" "$files_out"
    assert_contains "images hold what a model holds: writing, overwriting, removing, links" "ok outside of the kernel" "$files_out"
    assert_contains "the kernel and the tools read each other's disks" "ok both read the same" "$files_out"
    assert_contains "damaged disks are whole after a repair, with everything that was not damaged" "ok repaired disks" "$files_out"
    assert_contains "and the kernel reads on them what the tools read" "ok both read the same on repaired disks" "$files_out"
fi

# What measures it also runs on Linux, and stays in order that way.
{ cat tests/fixtures/os/rawlib.omg; tail -n +2 benchmarks/os/filebench.omg; } > "$FILES_W/filebench.omg"
build_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$FILES_W/filebench.omg" "$FILES_W/filebench" 2>&1)
if [ "$(file_magic "$FILES_W/filebench")" != 7f454c46 ]; then
    fail "benchmarks/os/filebench.omg builds" "$build_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "benchmarks/os/filebench.omg builds (not run here)"
else
    assert_contains "benchmarks/os/filebench.omg runs" "filebench done, errors 0" "$(cd "$FILES_W" && ./filebench 64 2>&1)"
fi

# === FAT Disks ==============================================================
section "OMG-OS: FAT disks and partitions"

# The kernel's own code for that, as a Linux program that has a file for a disk.
{
    kernel_files fat
    sed -n '/^proc disk_large/,/^}/p' tools/os/kernel/disk.omg
    cat tests/os/hostile.omg
} > "$OS_W/fat.omg"
fat_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/fat.omg" "$OS_W/fat" 2>&1)
if [ "$(file_magic "$OS_W/fat")" != 7f454c46 ]; then
    fail "tests/os/fat.omg builds" "$fat_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/fat.omg builds (not run here)"
elif ! PATH="$PATH:/usr/sbin:/sbin" command -v mkfs.fat >/dev/null || ! command -v mcopy >/dev/null; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "dosfstools and mtools are installed" "OMG_OS_REQUIRE_QEMU is set and there is no mkfs.fat or mcopy"
    else
        echo "  (skipped: dosfstools and mtools are not installed)"
    fi
else
    mkdir -p "$OS_W/fat-images"
    "$OMG_NATIVE" tests/fixtures/os/omgfs-disk.omg "$OS_W/fat-images/omgfs.img" 1024
    fat_out=$(tests/os/fat.sh "$OS_W/fat" "$OS_W/fat-images" 2>&1)
    assert_contains "thousands of random changes, and Linux finds the same on the disk" "ok random changes" "$fat_out"
    assert_contains "and so when it gets full" "ok until it is full" "$fat_out"
    assert_contains "a power cut at any moment loses nothing that was there" "ok power cuts" "$fat_out"
    assert_contains "a damaged disk does no harm" "ok damaged disks" "$fat_out"
    assert_contains "nor one that somebody made to do harm" "ok disks from strangers" "$fat_out"
    assert_contains "nor do full memory, a full table, bad addresses and the like" "ok special cases" "$fat_out"
    assert_contains "partitions are where sfdisk puts them" "ok partitions" "$fat_out"
    assert_contains "a stick that Windows has encrypted is no FAT" "ok sticks that Windows has encrypted" "$fat_out"
    assert_contains "a volume covers the directory it is mounted on" "ok two volumes" "$fat_out"
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        assert_eq "exfatprogs and sleuthkit are installed, for the same with exFAT" "" \
            "$(printf '%s\n' "$fat_out" | grep 'skipped exFAT')"
    else
        case "$fat_out" in *"skipped exFAT"*) echo "  (exFAT skipped: exfatprogs or sleuthkit is not installed)" ;; esac
    fi
fi

# === Filesystems of Programs ================================================
section "OMG-OS: filesystems that programs look after"

# The same with a program that answers what the kernel asks: at random, often wrongly or not
# at all, while memory runs out and signals come.
kernel_files fuse | last_counts > "$OS_W/fuse.omg"
fuse_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/fuse.omg" "$OS_W/fuse" 2>&1)
if [ "$(file_magic "$OS_W/fuse")" != 7f454c46 ]; then
    fail "tests/os/fuse.omg builds" "$fuse_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/fuse.omg builds (not run here)"
else
    fuse_out=$("$OS_W/fuse" 1 800 2>&1)
    assert_contains "every call ends, nothing wrong is read, and all memory comes back" \
        "all is as it should be" "$(tail -n 3 <<< "$fuse_out")"
fi

# And one that lets files be changed. Three programs make calls at random, there and on an
# ordinary filesystem of OMG OS, which has to do the same. Then two calls at the same time, in
# every order.
{
    kernel_files changes
    kernel_procs users ID_MAX ID_SAME files_uid files_gid user_in_group user_may vol_may ent_may fs_may fs_owns \
        fs_may_share fs_may_remove fs_may_link fs_new_owner fs_chown_entry fs_chown_locked id_is_bad
    kernel_procs privileges CAP_CHOWN CAP_DAC_OVERRIDE CAP_DAC_READ_SEARCH CAP_FOWNER CAP_FSETID CAPS_LAST CAPS_ALL \
        CAPS_NOW user_can
    kernel_procs syscall O_NOATIME S_IFREG S_IFDIR S_IFLNK DIRENT_NAME DIR_VOLUMES OPEN_GO_ON dir_next dir_type \
        dir_ino sys_open_look sys_open_node sys_open_locked sys_open_file file_move file_fill file_set_len file_cut stat_fill stat_time stat_give stat_entry stat_unsaved \
        dirent_put dir_look dir_read sys_fsync
    kernel_procs dev open_wants
    kernel_procs linux utimes_set
} | last_counts > "$OS_W/changes.omg"
fuse_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/changes.omg" "$OS_W/changes" 2>&1)
if [ "$(file_magic "$OS_W/changes")" != 7f454c46 ]; then
    fail "tests/os/changes.omg builds" "$fuse_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/changes.omg builds (not run here)"
else
    fuse_out=$("$OS_W/changes" 1 800 2>&1)
    assert_contains "changes are made once, and all is as on an ordinary filesystem" \
        "all is as it should be" "$(tail -n 3 <<< "$fuse_out")"
    fuse_out=$("$OS_W/changes" pairs 0 23 2>&1)
    assert_eq "the pairs of calls finish successfully" "0" "$?"
    assert_contains "also when two calls are made at the same time, in every order" \
        "all is as it should be" "$(tail -n 3 <<< "$fuse_out")"
fi

# === The Network ============================================================
section "OMG-OS: the network and strangers"

# The kernel's own code for the network, without a card. What the settings of /proc/sys have
# to do with other things is left out.
kernel_net() {
    cat tests/raw/lib.omg
    sed -n '/^# === String & Number Utilities/,/^# === Kernel Command Line/p' tools/os/kernel/hal.omg
    sed '/^# === The Files/,$d' tools/os/kernel/text.omg
    sed -e '/knob_one("unix\//,/knob_add("kernel\/domainname"/d' -e '/^# The setting that the file is about/,$d' tools/os/kernel/sysctl.omg
    for file in checksum ifaces routes routes6 rules net ip sockets counters icmp rawip bpf packet packet_ring ip6 nd \
        groups frag tcp tcp_memory tcp_cookie tcp_loss tcp_rate tcp_pace tcp_speed tcp_bbr tcp_info tcp_urgent \
        tcp_stamps dns dhcp netcfg firewall; do
        # how often a segment that is on its way is looked at is counted
        sed 's/^proc seg_at(sk, i) {$/alloc seg_looks := 0\n&\n    seg_looks += 1/' "tools/os/kernel/$file.omg"
    done
    sed -n -e '/^alloc SOCK_PIECE /p' -e '/^# === Pieces =/,/^# === Sending =/p' tools/os/kernel/sockmsg.omg
    sed -n '/^alloc fenced /,/^# === Memory ===/p' tests/os/around.omg
    cat tests/os/net_around.omg tests/os/net.omg
}
kernel_net > "$OS_W/net.omg"
net_out=$("$OMG_NATIVE" --build --raw --target linux-x64 "$OS_W/net.omg" "$OS_W/net" 2>&1)
if [ "$(file_magic "$OS_W/net")" != 7f454c46 ]; then
    fail "tests/os/net.omg builds" "$net_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/net.omg builds (not run here)"
else
    net_out=$("$OS_W/net" 2>&1)
    assert_contains "what packets of a stranger could once do they cannot any more" "ok what was possible once" "$net_out"
    for seed in 1 2 3 4; do
        net_out=$("$OS_W/net" 4000 $seed 2>&1)
        assert_contains "any packets at all do no harm (seed $seed)" "ok any packet at all" "$net_out"
    done
fi

# === Custom --kernel Mode ====================================================
section "OMG-OS: Custom --kernel mode"

cat <<'EOF' > "$OS_W/custom_kernel.omg"
;;;omg

# Minimal custom raw-mode x86-64 kernel for testing build_os.omg --kernel.
proc kernel_main() {
    __outb(0x3F8, 79)
    __outb(0x3F8, 75)
    __outb(0x3F8, 10)
    return 0
}
EOF

custom_raw=$(run_build_os --kernel "$OS_W/custom_kernel.omg" "$OS_W/custom" 2>&1)
custom_rc=$?
custom_out=$(printf '%s' "$custom_raw" | tr -d '\r')
assert_eq "build_os --kernel builds minimal bare-metal kernel (exit 0)" "0" "$custom_rc"
assert_contains "build_os --kernel reports kernel_main with no ISR" "Kernel entry: kernel_main | ISR: (none) @ 0x100000" "$custom_out"

custom_ksize=$(printf '%s\n' "$custom_out" | sed -n 's/.*image=\([0-9][0-9]*\) B.*/\1/p' | head -n 1)
custom_vraw=$("$OMG_NATIVE" "$OS_W/verify_os.omg" "$OS_W/custom.img" "$OS_W/custom.vhd" "${custom_ksize:-0}" 2>&1)
custom_vrc=$?
custom_verify=$(printf '%s' "$custom_vraw" | tr -d '\r')
custom_pass_cnt=$(printf '%s\n' "$custom_verify" | grep -c '^PASS ')
if [ "$custom_vrc" = 0 ] && [ "$custom_pass_cnt" = 9 ]; then
    pass "custom --kernel images pass all 9 binary layout & VHD checksum checks"
else
    fail "custom --kernel images pass all 9 binary layout & VHD checksum checks" "rc=$custom_vrc pass_cnt=$custom_pass_cnt out=$custom_verify"
fi

custom_uuid=$(printf '%s\n' "$custom_verify" | sed -n 's/^PASS vhd_footer .*uuid=\([0-9a-f]*\).*/\1/p' | head -n 1)
if [ -n "$omgos_uuid" ] && [ -n "$custom_uuid" ] && [ "$omgos_uuid" != "$custom_uuid" ]; then
    pass "VHD UUID is kernel-dependent (omgos=$omgos_uuid != custom=$custom_uuid)"
else
    fail "VHD UUID is kernel-dependent" "omgos='$omgos_uuid' custom='$custom_uuid'"
fi

# === Files in Disk Images ====================================================
section "OMG-OS: files in disk images (tools/os/image.omg)"

"$OMG_NATIVE" --build tools/os/image.omg "$OS_W/image" > "$OS_W/image.out" 2>&1
if is_executable "$OS_W/image"; then
    pass "tools/os/image.omg builds to native executable"
else
    fail "tools/os/image.omg builds to native executable" "$(cat "$OS_W/image.out")"
fi

# image <args>: image.omg on a copy of the default image.
image() {
    "$OS_W/image" "$@" 2>&1 | tr -d '\r'
}
# damage <file> <byte>: change four bytes of the image.
damage() {
    printf '\125\252\125\252' | dd of="$1" bs=1 seek="$2" conv=notrunc 2>/dev/null
}

cp "$OS_W/omgos.img" "$OS_W/files.img"
cp "$OS_W/omgos.vhd" "$OS_W/files.vhd"
head -c 300000 "$OS_W/omgos.img" > "$OS_W/large.bin"
printf 'short\n' > "$OS_W/short.txt"
FS_OFF=$((4096 * 512))

# How much is free depends on the size of the programs on it.
OS_NEW=$(image check "$OS_W/files.img")
assert_eq "a new image has 10 files and nothing wrong" "10 files, 4 directories, N KiB free, 0 problems" \
    "$(printf '%s\n' "$OS_NEW" | sed 's/[0-9]* KiB/N KiB/')"
image put "$OS_W/files.img" "$OS_W/large.bin" some/where/large.bin
image put "$OS_W/files.img" "$OS_W/short.txt"
image get "$OS_W/files.img" some/where/large.bin "$OS_W/large.back"
if cmp -s "$OS_W/large.bin" "$OS_W/large.back"; then
    pass "a file goes in and comes out the same"
else
    fail "a file goes in and comes out the same" "$(ls -l "$OS_W/large.back" 2>&1)"
fi
# Git Bash would make a path of Windows out of this one.
assert_eq "ls shows what is in a directory" "large.bin  300000" \
    "$(MSYS2_ARG_CONV_EXCL=/some image ls "$OS_W/files.img" /some/where)"
assert_contains "and what is at the top" "short.txt  6" "$(image ls "$OS_W/files.img")"
image put "$OS_W/files.img" "$OS_W/short.txt" some/where/large.bin
assert_eq "putting a file replaces the one before" "large.bin  6" "$(image ls "$OS_W/files.img" some/where)"
assert_contains "a directory with something in it stays" "is not empty" "$(image rm "$OS_W/files.img" some)"
assert_contains "a file that is not there is an error" "there is no nothing.txt" "$(image rm "$OS_W/files.img" nothing.txt)"
image link "$OS_W/files.img" ../../short.txt some/where/link
assert_contains "a link is shown with what it leads to" "link -> ../../short.txt" "$(image ls "$OS_W/files.img" some/where)"
assert_contains "check counts it" "12 files, 6 directories, 1 links, " "$(image check "$OS_W/files.img")"
assert_contains "it has no contents of its own" "is a link to ../../short.txt" "$(image get "$OS_W/files.img" some/where/link "$OS_W/link.txt")"
assert_contains "and is not written over" "is a link to ../../short.txt" "$(image put "$OS_W/files.img" "$OS_W/short.txt" some/where/link)"
assert_contains "nor is a file by a link" "is there already" "$(image link "$OS_W/files.img" x short.txt)"
image name "$OS_W/files.img" short.txt some/second.txt
image rm "$OS_W/files.img" short.txt
assert_contains "a file has two names, and stays when the first one goes" "second.txt  6" "$(image ls "$OS_W/files.img" some)"
assert_contains "check counts it once" "12 files, 6 directories, 1 links, " "$(image check "$OS_W/files.img")"
image rm "$OS_W/files.img" some/second.txt
image rm "$OS_W/files.img" some/where/link
image rm "$OS_W/files.img" some/where/large.bin
image rm "$OS_W/files.img" some/where
image rm "$OS_W/files.img" some
assert_eq "after removing it all the image is as full as before" "$OS_NEW" \
    "$(image check "$OS_W/files.img")"
image put "$OS_W/files.vhd" "$OS_W/short.txt"
assert_eq "a .vhd keeps its size and footer" "$(tail -c 512 "$OS_W/omgos.vhd" | cksum) $(wc -c < "$OS_W/omgos.vhd")" \
    "$(tail -c 512 "$OS_W/files.vhd" | cksum) $(wc -c < "$OS_W/files.vhd")"

# There are two states (tools/os/OMGFS.md), and the older one is from before the last
# change. A state that is not whole is what a power cut leaves, and the other one counts:
# one of these two images loses the newer state, the other one the older.
image put "$OS_W/files.img" "$OS_W/short.txt" first.txt
image put "$OS_W/files.img" "$OS_W/short.txt" second.txt
cp "$OS_W/files.img" "$OS_W/hurt.img"
cp "$OS_W/files.img" "$OS_W/older.img"
damage "$OS_W/hurt.img" $((FS_OFF + 1 * 4096 + 700))
damage "$OS_W/files.img" $((FS_OFF + 2 * 4096 + 700))
one="$(image ls "$OS_W/hurt.img" | grep -c 'first\|second')$(image ls "$OS_W/files.img" | grep -c 'first\|second')"
case "$one" in
    12|21) pass "with one state cut off the other one is used" ;;
    *) fail "with one state cut off the other one is used" "$one" ;;
esac
assert_eq "and nothing is wrong either way" "0 problems 0 problems" \
    "$(for name in hurt files; do image check "$OS_W/$name.img" | sed -n 's/.* free, //p'; done | xargs)"
# When the newer one is whole and what it leads to is not, that is damage, and nothing is
# written until someone says so.
hurt="$OS_W/older.img"
# state <image> <1 or 2> <where in it>: a number from one of the states.
state() {
    od -An -tu8 -j $((FS_OFF + $2 * 4096 + $3)) -N 8 "$1" | tr -d ' '
}
newer=1
if [ "$(state "$hurt" 2 8)" -gt "$(state "$hurt" 1 8)" ]; then newer=2; fi
damage "$hurt" $((FS_OFF + $(state "$hurt" $newer 24) * 4096 + 100))
assert_contains "check says when the newest files are damaged" "the newest state of the files is damaged" "$(image check "$hurt")"
assert_contains "an image like that is not changed" "nothing is changed" "$(image put "$hurt" "$OS_W/short.txt" third.txt)"
image older "$hurt"
image put "$hurt" "$OS_W/short.txt" third.txt
assert_contains "until it is told to go on with the older one" ", 0 problems" "$(image check "$hurt")"
assert_eq "which has the file from before and the new one" "1 0 1" \
    "$(for name in first second third; do image ls "$hurt" | grep -c "$name"; done | xargs)"
damage "$OS_W/files.img" $((FS_OFF + 1 * 4096 + 700))
assert_contains "with both states cut off it says so" "both states of the filesystem are damaged" "$(image check "$OS_W/files.img")"
damage "$OS_W/hurt.img" $((FS_OFF + 16))
assert_contains "with the first block damaged there is its copy" "the first block is damaged, and this is with its copy" "$(image check "$OS_W/hurt.img")"
assert_contains "and the files are there" "first.txt" "$(image ls "$OS_W/hurt.img")"
# Which blocks are free is in block 18 or 19, whichever was written last.
damage "$OS_W/hurt.img" $((FS_OFF + 18 * 4096))
damage "$OS_W/hurt.img" $((FS_OFF + 19 * 4096))
assert_contains "and when it is not known which blocks are free" "the bits of group 0 are damaged" "$(image check "$OS_W/hurt.img")"
assert_eq "what can be known from the rest is made again" \
    "mended: the first block is damaged, and this is with its copy at the end mended: the bits of group 0 are damaged" \
    "$(image mend "$OS_W/hurt.img" | paste -sd' ' -)"
assert_contains "and nothing is wrong any more" ", 0 problems" "$(image check "$OS_W/hurt.img")"
damage "$OS_W/hurt.img" $((FS_OFF + 16))
damage "$OS_W/hurt.img" $((FS_OFF + 3583 * 4096 + 16))
assert_contains "and with that damaged too it says so" "the superblock is damaged" "$(image check "$OS_W/hurt.img")"
damage "$hurt" $((FS_OFF + $(image where "$hurt" bin/fetch | sed -n '1s/ .*//p') * 4096 + 5000))
assert_contains "a damaged block of a file is found" "/bin/fetch is damaged in its block 1" "$(image check "$hurt")"
assert_contains "and not handed out" "a block of the file is damaged" "$(image get "$hurt" bin/fetch "$OS_W/fetch.back")"
assert_contains "a file that is no disk image is refused" "this is not a disk image" "$(image check "$OS_W/short.txt")"

# === Installing into an Image File ============================================
section "OMG-OS: installing (tools/os/install)"

"$OMG_NATIVE" --build tools/os/install/install.omg "$OS_W/install" > "$OS_W/install.out" 2>&1
if is_executable "$OS_W/install"; then
    pass "tools/os/install/install.omg builds to native executable"
else
    fail "tools/os/install/install.omg builds to native executable" "$(cat "$OS_W/install.out")"
fi

# Every write fails once, which takes a while, so these run side by side.
"$OMG_NATIVE" --build tests/fixtures/os/install-rules.omg "$OS_W/install-rules" > "$OS_W/rules.out" 2>&1
install_rules() {
    assert_contains "$1: a disk that fails at any moment, or loses what is written to it, is noticed" \
        "all ok" "$(cat "$OS_W/rules.out"; "$OS_W/install-rules" "$1" 2>&1 | tr -d '\r')"
}
side_by_side install_rules "install" "install encrypted" "repair encrypted" "repair" "repair without a start" "repair without a record"

# In the free space of a disk that has another system.
"$OMG_NATIVE" --build tests/fixtures/os/beside-rules.omg "$OS_W/beside-rules" > "$OS_W/beside.out" 2>&1
beside_rules() {
    assert_contains "beside others, $1: whatever fails, no byte of them changes" \
        "all ok" "$(cat "$OS_W/beside.out"; "$OS_W/beside-rules" "$1" 2>&1 | tr -d '\r')"
}
side_by_side beside_rules "Windows" "Windows, encrypted" "large sectors" "tables"
"$OMG_NATIVE" --build tests/fixtures/os/firmware-rules.omg "$OS_W/firmware-rules" > "$OS_W/firmware.out" 2>&1
assert_contains "the entries of others in the firmware stay, and in their order" "all ok" \
    "$(cat "$OS_W/firmware.out"; "$OS_W/firmware-rules" 2>&1 | tr -d '\r')"

# A disk with sectors of 4096 bytes, and what Linux says about that.
assert_contains "a disk with large sectors, too" "all ok" "$("$OS_W/install-rules" "large sectors" "$OS_W/large.img" 2>&1 | tr -d '\r')"
if [ "$(uname -s)" = Linux ] && command -v fdisk >/dev/null && command -v fsck.fat >/dev/null; then
    assert_eq "fdisk finds the same three partitions" "256 8192 BIOS 8448 66560 EFI 75008 32256 unknown " \
        "$(fdisk -b 4096 -l -o Start,Sectors,Type "$OS_W/large.img" 2>&1 | sed '1,/^ *Start/d' | awk '{ print $1, $2, $3 }' | tr '\n' ' ')"
    assert_eq "and nothing wrong with the tables" "" "$(fdisk -b 4096 -l "$OS_W/large.img" 2>&1 | grep -i 'corrupt\|mismatch\|wrong')"
    dd if="$OS_W/large.img" of="$OS_W/large.efi" bs=4096 skip=8448 count=66560 status=none
    os_out=$(fsck.fat -n "$OS_W/large.efi" 2>&1)
    assert_eq "fsck.fat has nothing to say about the one for UEFI" "0" "$?"
    assert_contains "which has a file in directories" "4 files" "$os_out"
fi

# install <args>: the installer with the system of the default image. What is
# typed comes from stdin.
install() {
    "$OS_W/install" "$@" 2>&1 | tr -d '\r'
}
# refused <description> <why> <args>: it says why, and exits with an error.
refused() {
    local name="$1" why="$2" out rc
    shift 2
    out=$("$OS_W/install" "$@" 2>&1 < /dev/null)
    rc=$?
    if [ "$rc" != 0 ]; then
        assert_contains "$name" "$why" "$out"
    else
        fail "$name" "it ended without an error: $out"
    fi
}

# Except on OMG OS it writes to ordinary files and to nothing else. The devices
# here are ones that nothing can be lost on.
OS_FROM=(--from "$OS_W/omgos.img")
refused "without an image file there is nothing to install on" "only be put in an image file" "${OS_FROM[@]}"
refused "nor are there disks to show" "a computer that runs OMG OS" --list
refused "a directory is refused" "is not an ordinary file" "${OS_FROM[@]}" --image "$OS_W"
# There is no computer with so many disks, but the name is what counts.
refused "a disk of Windows is refused by its name" "never to a device" "${OS_FROM[@]}" --image '\\.\PhysicalDrive999'
refused "written either way" "never to a device" "${OS_FROM[@]}" --image '//?/PhysicalDrive999'
if [ -z "$OMG_WINDOWS" ]; then
    refused "a device is refused" "never to a device" "${OS_FROM[@]}" --image /dev/null
    ln -sf /dev/null "$OS_W/to-null.img"
    refused "and a link to one" "never to a device" "${OS_FROM[@]}" --image "$OS_W/to-null.img"
    ln -sf "$OS_W/not-there" "$OS_W/to-nothing.img"
    refused "and a link to nothing" "a link to something that is not there" "${OS_FROM[@]}" --image "$OS_W/to-nothing.img"
    rm -f "$OS_W/pipe.img"
    mkfifo "$OS_W/pipe.img"
    refused "and a pipe" "is not an ordinary file" "${OS_FROM[@]}" --image "$OS_W/pipe.img"
    # A disk whose number (240, for experiments) has no driver. Only root can make one.
    rm -f "$OS_W/disk.img"
    if mknod "$OS_W/disk.img" b 240 0 2>/dev/null; then
        refused "and a disk" "never to a device" "${OS_FROM[@]}" --image "$OS_W/disk.img"
        rm -f "$OS_W/disk.img"
    fi
fi
refused "an image that is too small is refused" "is too small" "${OS_FROM[@]}" --image "$OS_W/disk.img" --size 50M
refused "and a name that cannot be one" "cannot be the name of a computer" "${OS_FROM[@]}" --image "$OS_W/disk.img" --name "my pc"
refused "and a time zone that is not there" "there is no time zone" "${OS_FROM[@]}" --image "$OS_W/disk.img" --zone Mars
refused "and a source that is not OMG OS" "" --from "$OS_W/short.txt" --image "$OS_W/disk.img"
if [ -e "$OS_W/disk.img" ]; then
    fail "and none of that makes a file" "$(ls -l "$OS_W/disk.img")"
else
    pass "and none of that makes a file"
fi

# A file that is there is only written to after "erase" and its name.
truncate -s 200M "$OS_W/disk.img"
printf 'precious' | dd of="$OS_W/disk.img" bs=1 seek=5000 conv=notrunc 2>/dev/null
OS_SUM=$(cksum < "$OS_W/disk.img")
for answer in "yes" "erase" "erase disk" "ERASE disk.img" ""; do
    out=$(printf 'attic\nUTC\n%s\n' "$answer" | install "${OS_FROM[@]}" --image "$OS_W/disk.img")
    assert_contains "'$answer' is not enough to go on" "Nothing was changed." "$out"
done
assert_contains "nor is the end of the input" "Nothing was changed." \
    "$(install "${OS_FROM[@]}" --image "$OS_W/disk.img" < /dev/null)"
# Nor is one written to when there is nothing to put in it.
cp "$OS_W/omgos.img" "$OS_W/no-boot.img"
image rm "$OS_W/no-boot.img" usr/lib/boot/bios.bin
assert_contains "a system that cannot start is not installed" "it has no /usr/lib/boot/bios.bin" \
    "$(printf 'attic\nUTC\nerase disk.img\n' | install --from "$OS_W/no-boot.img" --image "$OS_W/disk.img")"
assert_eq "and the file is as it was" "$OS_SUM" "$(cksum < "$OS_W/disk.img")"
truncate -s 200M "$OS_W/large.img"
"$OS_W/install" "${OS_FROM[@]}" --image "$OS_W/large.img" --name a --zone UTC <<< "erase large.img" >/dev/null 2>&1
OS_SUM=$(cksum < "$OS_W/large.img")
assert_contains "an image is not installed over itself" "is the same file as" \
    "$(printf 'attic\nUTC\nerase large.img\n' | install --from "$OS_W/large.img" --image "$OS_W/large.img")"
assert_eq "and is as it was" "$OS_SUM" "$(cksum < "$OS_W/large.img")"
rm -f "$OS_W/large.img"
out=$(printf 'my pc\nattic\nnew\nnew_york\nerase disk.img\n' | install "${OS_FROM[@]}" --image "$OS_W/disk.img")
assert_contains "a name that cannot be one is asked for again" "only letters, digits and hyphens" "$out"
assert_contains "and so is a time zone that could be several" "America/New_York, America/North_Dakota/New_Salem" "$out"
assert_contains "with the right words it installs" "OMG OS is installed in" "$out"

assert_contains "nothing is wrong with the files" ", 0 problems" "$(image check "$OS_W/disk.img")"
# Without the first slash: Git's shell on Windows would make a path of
# its own from /etc/hostname.
for file in bin/about bin/omg-install usr/lib/boot/bios.bin; do
    image get "$OS_W/omgos.img" "$file" "$OS_W/was"
    image get "$OS_W/disk.img" "system/1/$file" "$OS_W/is"
    if [ -s "$OS_W/was" ] && cmp -s "$OS_W/was" "$OS_W/is"; then
        pass "/$file is there"
    else
        fail "/$file is there" "$(ls -l "$OS_W/was" "$OS_W/is" 2>&1)"
    fi
done
assert_eq "and /bin and /usr lead to the system that is running" "bin -> /system/now/bin,usr -> /system/now/usr" \
    "$(image ls "$OS_W/disk.img" | grep -- '->' | paste -sd, -)"
image get "$OS_W/disk.img" etc/hostname "$OS_W/is"
assert_eq "the computer has its name" "attic" "$(cat "$OS_W/is")"
image get "$OS_W/disk.img" etc/timezone "$OS_W/is"
assert_eq "and its time zone" "America/New_York" "$(cat "$OS_W/is")"
image get "$OS_W/disk.img" etc/localtime "$OS_W/is"
if [ "$(uname -s)" = Linux ]; then
    assert_eq "which other systems can read" "2026-07-01 08:00 EDT, 2026-12-01 07:00 EST" \
        "$(for day in 2026-07-01 2026-12-01; do TZ=":$OS_W/is" date -d "$day 12:00 UTC" "+%F %H:%M %Z"; done | paste -sd, | sed 's/,/, /')"
fi

# What the tools of Linux say about the partitions.
PATH="$PATH:/usr/sbin:/sbin"
if ! command -v sfdisk >/dev/null || ! command -v fsck.fat >/dev/null; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "sfdisk and fsck.fat are installed" "OMG_OS_REQUIRE_QEMU is set and they are not there"
    else
        echo "  (skipped: sfdisk and fsck.fat are not installed)"
    fi
else
    assert_eq "sfdisk finds nothing wrong with the partitions" "No errors detected." \
        "$(sfdisk --verify "$OS_W/disk.img" 2>&1 | sed -n 2p)"
    assert_eq "for a BIOS, for UEFI, and for the files" "2048 65536 21686148-6449-6E6F-744E-656564454649
67584 131072 C12A7328-F81F-11D2-BA4B-00A0C93EC93B
198656 208896 EDA1483A-C765-4D17-A9D8-7F614E070F28" \
        "$(sfdisk -d "$OS_W/disk.img" 2>/dev/null | sed -n 's/.*start= *\([0-9]*\), size= *\([0-9]*\), type=\([^,]*\),.*/\1 \2 \3/p')"
    dd if="$OS_W/disk.img" of="$OS_W/efi.img" bs=1M skip=33 count=64 2>/dev/null
    if out=$(fsck.fat -n "$OS_W/efi.img" 2>&1); then
        pass "fsck.fat finds nothing wrong with the EFI partition"
    else
        fail "fsck.fat finds nothing wrong with the EFI partition" "$out"
    fi

    # Beside what is there, which sfdisk has made.
    truncate -s 300M "$OS_W/shared.img"
    printf '%s\n' 'label: gpt' 'start=2048,size=40960,type=U,name=EFI' 'start=593920,size=16384,type=L,name=home' | sfdisk -q "$OS_W/shared.img"
    printf 'precious' | dd of="$OS_W/shared.img" bs=512 seek=593920 conv=notrunc 2>/dev/null
    cp "$OS_W/shared.img" "$OS_W/before.img"
    assert_contains "in free space no words are wanted" "OMG OS is installed in" \
        "$(install "${OS_FROM[@]}" --image "$OS_W/shared.img" --beside --plain < /dev/null)"
    assert_eq "it has three partitions of its own there, that no other system takes for theirs" "2048 40960 C12A7328-F81F-11D2-BA4B-00A0C93EC93B
593920 16384 0FC63DAF-8483-4772-8E79-3D69D8477DE4
43008 65536 278E90BA-7F4F-42D8-9AA4-86831559FB35
108544 131072 132C7DEF-4A2C-4991-A219-620D69838F79
239616 354304 EDA1483A-C765-4D17-A9D8-7F614E070F28" \
        "$(sfdisk -d "$OS_W/shared.img" 2>/dev/null | sed -n 's/.*start= *\([0-9]*\), size= *\([0-9]*\), type=\([^,]*\),.*/\1 \2 \3/p')"
    assert_contains "sfdisk finds nothing wrong with that" "No errors detected." "$(sfdisk --verify "$OS_W/shared.img" 2>&1)"
    assert_contains "nor is anything wrong with the files" ", 0 problems" "$(image check "$OS_W/shared.img")"
    assert_eq "what was there stays" "0 0" "$(cmp -n $((40960 * 512)) -i $((2048 * 512)) "$OS_W/shared.img" "$OS_W/before.img" 2>&1; printf '%s ' $?
        cmp -n $((16384 * 512)) -i $((593920 * 512)) "$OS_W/shared.img" "$OS_W/before.img" 2>&1; printf '%s' $?)"
    OS_SUM=$(cksum < "$OS_W/shared.img")
    refused "another one beside that is refused" "it has an OMG OS already" "${OS_FROM[@]}" --image "$OS_W/shared.img" --beside
    assert_eq "and nothing was changed" "$OS_SUM" "$(cksum < "$OS_W/shared.img")"
    printf 'label: dos\nstart=2048,size=40960,type=7\n' | sfdisk -q "$OS_W/before.img"
    refused "so is a disk that is divided for a BIOS" "in the way of computers without UEFI (MBR)" "${OS_FROM[@]}" --image "$OS_W/before.img" --beside
fi
rm -f "$OS_W/disk.img" "$OS_W/efi.img" "$OS_W/shared.img" "$OS_W/before.img"

# === Updates =================================================================
section "OMG-OS: updates (tools/os/update)"

for os_p in update/update build_update; do
    assert_eq "tools/os/$os_p.omg builds" "0" \
        "$("$OMG_NATIVE" --build "tools/os/$os_p.omg" "$OS_W/$(basename "$os_p")" >/dev/null 2>&1; echo $?)"
done
rm -rf "$OS_W/up"
mkdir -p "$OS_W/up/files"
out=$("$OMG_NATIVE" --build tests/update/update_test.omg "$OS_W/update_test" 2>&1 \
    && (umask 077; "$OS_W/update_test" "$OS_W/up/files" 2>&1) | tr -d '\r')
OS_SUM=$(printf '%s\n' "$out" | sed -n 's/^PASS \[update\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$OS_SUM" ] && [ -n "$OMG_WINDOWS" ]; then
    # Files have no permissions there, so nothing can be installed.
    pass "a damaged file, and what is wrong in a signed one: $OS_SUM checks"
elif [ -n "$OS_SUM" ]; then
    pass "a damaged file, every write that fails, a power cut at any step: $OS_SUM checks"
else
    fail "a damaged file, every write that fails, a power cut at any step" "$(printf '%s\n' "$out" | tail -n 25)"
fi
if command -v openssl >/dev/null; then
    assert_eq "OpenSSL says that a signature is right" "Verified OK" "$(cd "$OS_W/up/files" \
        && openssl dgst -sha256 -verify key.der -keyform DER -signature signature.der signed 2>&1)"
fi

# The two commands. There is nothing to update here, but a file can be looked at.
OS_UP="$OS_W/up"
(cd "$OS_UP" && "$OS_W/build_update" --new-key good && "$OS_W/build_update" --new-key other) >/dev/null 2>&1
assert_contains "a key is never written over" "is there already" "$(cd "$OS_UP" && "$OS_W/build_update" --new-key good 2>&1)"
[ -n "$OMG_WINDOWS" ] || assert_eq "a secret key is for its owner only" "600" "$(stat -c %a "$OS_UP/good.key" 2>/dev/null || stat -f %Lp "$OS_UP/good.key")"
assert_contains "an update is made from an image" "7 files, " "$("$OS_W/build_update" --key "$OS_UP/good.key" \
    --name "The next one" --when 1800000000 "$OS_W/omgos.img" "$OS_UP/next.update" 2>&1)"
assert_contains "whoever has the key can read it" "The next one, made 2027-01-15, 7 files, " \
    "$("$OS_W/update" --key "$OS_UP/good.pub" --check "$OS_UP/next.update" 2>&1)"
assert_contains "without it nobody trusts it" "signed with the key “good”, which this system does not know" \
    "$("$OS_W/update" --key "$OS_UP/other.pub" --check "$OS_UP/next.update" 2>&1)"
sed 's/ other / good /' "$OS_UP/other.pub" > "$OS_UP/false.pub"
assert_contains "nor with another one of the same name" "is not what was signed with the key “good”" \
    "$("$OS_W/update" --key "$OS_UP/false.pub" --check "$OS_UP/next.update" 2>&1)"
for os_do in "$OS_UP/next.update" --back --works --when-up ""; do
    out=$("$OS_W/update" --key "$OS_UP/good.pub" $os_do 2>&1)
    os_rc=$?
    if [ "$os_do" = --when-up ]; then
        assert_eq "at the start of another system it has nothing to do" "0 " "$os_rc $out"
    else
        assert_contains "'omg-update${os_do:+ ${os_do##*/}}' is for an installed OMG OS" "this is not an installed OMG OS" "$out"
    fi
done
rm -rf "$OS_UP"

# === Launcher Scripts ========================================================
section "OMG-OS: launcher scripts"

qemu_chk=$(bash -n tools/os/run-qemu.sh 2>&1)
qemu_rc=$?
if [ "$qemu_rc" = 0 ]; then
    pass "tools/os/run-qemu.sh passes bash -n syntax check"
else
    fail "tools/os/run-qemu.sh passes bash -n syntax check" "$qemu_chk"
fi

qemu_src=$(cat tools/os/run-qemu.sh)
assert_contains "tools/os/run-qemu.sh configures HD Audio (-device intel-hda)" "-device intel-hda -device hda-output" "$qemu_src"

if [ -n "$OMG_WINDOWS" ]; then
    if vbox_out=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests/os/vbox.ps1 2>&1); then
        pass "the VirtualBox launcher leaves other machines and their files alone"
    else
        fail "the VirtualBox launcher leaves other machines and their files alone" "$vbox_out"
    fi
fi

# === Optional Live Hypervisor Boot Check (OMG_OS_LIVE_BOOT=1) ================
if [ "${OMG_OS_LIVE_BOOT:-0}" = "1" ] && [ -n "$OMG_WINDOWS" ]; then
    vbox_found=0
    if command -v VBoxManage >/dev/null 2>&1 || \
       command -v VBoxManage.exe >/dev/null 2>&1 || \
       [ -f "/c/Program Files/Oracle/VirtualBox/VBoxManage.exe" ] || \
       [ -f "/c/Program Files (x86)/Oracle/VirtualBox/VBoxManage.exe" ]; then
        vbox_found=1
    elif [ -n "${VBOX_MSI_INSTALL_PATH:-}" ] && [ -f "$VBOX_MSI_INSTALL_PATH/VBoxManage.exe" ]; then
        vbox_found=1
    fi

    if [ "$vbox_found" = 1 ]; then
        section "OMG-OS: Live VirtualBox headless boot & COM1 self-test"
        live_log="$OS_W/vbox-boot.log"
        live_png="$OS_W/vbox-boot.png"
        rm -f "$live_log" "$live_png"

        vbox_raw=$(powershell.exe -NoProfile -ExecutionPolicy Bypass \
            -File tools/os/run-vbox.ps1 \
            -VhdPath "$OS_W/omgos.vhd" \
            -Headless \
            -SerialLog "$live_log" \
            -Screenshot "$live_png" \
            -WaitSec 10 \
            -VmName "OMG-OS-Test-$$" 2>&1)
        vbox_rc=$?
        vbox_out=$(printf '%s' "$vbox_raw" | tr -d '\r')
        assert_eq "VirtualBox headless boot completes cleanly (exit 0)" "0" "$vbox_rc"

        if [ -f "$live_log" ]; then
            ser_log=$(tr -d '\r' < "$live_log")
            assert_contains "COM1 log verifies real CPUID & calibrated MHz" "[SELFTEST] CPU:" "$ser_log"
            assert_contains "COM1 log verifies real PCI bus enumeration" "[SELFTEST] PCI:" "$ser_log"
            assert_contains "COM1 log verifies PIT preemptive ticks" "[SELFTEST] PIT ticks=" "$ser_log"
            assert_contains "COM1 log verifies Sound Blaster 16 ISA DMA presence" "[SELFTEST] SB16: present=1" "$ser_log"
            assert_contains "COM1 log verifies the console" "[OMG-OS] Console ready" "$ser_log"
        else
            fail "VirtualBox headless boot produced COM1 serial log" "$vbox_out"
        fi

        if [ -f "$live_png" ] && [ "$(file_magic "$live_png")" = "89504e47" ]; then
            pass "VirtualBox headless boot captured valid framebuffer PNG"
        else
            fail "VirtualBox headless boot captured valid framebuffer PNG" "$vbox_out"
        fi
    fi
fi
