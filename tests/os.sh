#!/bin/bash
# OMG-OS 2.0 bare-metal 64-bit OS build & disk-image verification suite (tools/os/).
#
# 1. Static-checks tools/os/build_os.omg with `omg --check`.
# 2. AOT-builds tools/os/build_os.omg and builds default omgos.{img,vhd}.
# 3. Verifies disk layout using pure OMG (zero Python/Node dependency):
#    exact 20 MiB / 20 MiB + 512 B image sizes, MBR boot signature & active
#    OMGFS partition entry 1, Stage 2 bootloader at LBA 1..8, kernel binary at
#    LBA 16 (0xFC entry stub & < 2,040 KiB budget), OMGFS 2 superblock at
#    LBA 4096, all 17 files by way of the file table, the EFI system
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
#    OMG-VM fib(15)=610 & sysinfo.omg, SB16 DMA audio, Desktop ready, PNG).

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
alloc FS_TABLE := 28                      # blocks in one copy of the file table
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

    # 5. OMGFS 2 superblock at LBA 2048
    alloc fs_off := FS_LBA_START * SECTOR_SIZE
    alloc sb := read_at(hi, fs_off, SECTOR_SIZE)
    alloc sb_magic := bytes_to_string(sb[:7])
    alloc sb_ver := u32_le(sb, 8)
    alloc sb_bs := u32_le(sb, 12)
    alloc sb_blocks := u32_le(sb, 16)
    alloc sb_table := u32_le(sb, 20)
    if sb_magic == "OMGFS02" and sb[7] == 0 and sb_ver == 2 and sb_bs == FS_BLOCK and sb_blocks == FS_BLOCKS and sb_table == FS_TABLE {
        ok("superblock", "OMGFS02 v2 blocks=3584 of 4096 table=28")
    } else {
        bad("superblock", f"magic={sb_magic} ver={sb_ver} block={sb_bs} blocks={sb_blocks} table={sb_table}")
    }

    # 6. All files that are on it from the start, by the newer copy of the file table: blocks 1 and
    # 2 have the serial numbers of the copies, which start at blocks 3 and 33
    alloc copy_at := 3
    if u32_le(read_at(hi, fs_off + 2 * FS_BLOCK, 16), 8) > u32_le(read_at(hi, fs_off + FS_BLOCK, 16), 8) {
        copy_at := 3 + FS_TABLE
    }
    alloc table := read_at(hi, fs_off + copy_at * FS_BLOCK, FS_TABLE * FS_BLOCK)
    alloc expected := [
        ["readme.txt", "Welcome to OMG-OS 2.0"],
        ["hello.omg", "Hello from OMG-OS!"],
        ["fib.omg", "fib(15)"],
        ["primes.omg", "is_prime"],
        ["melody.omg", "beep("],
        ["notes.txt", "OMGFS"],
        ["plasma.omg", "OMG Plasma"],
        ["mandelbrot.omg", "Mandelbrot"],
        ["bounce.omg", "Neon Orbs"],
        ["sysinfo.omg", "cpu_mhz()"],
        ["about", "It is a compiled OMG program"],
        ["fetch", "give a file name to save"],
        ["omg-install", "To go on, type: "],
        ["bios.bin", "[BOOT] Stage 2"],
        ["bootx64.efi", "UEFI loader"],
        ["choose.bin", "Press 1 or 2 to start this system once"],
        ["choose.efi", "Press 1 or 2 to start this system once"],
    ]
    alloc fs_err := ""
    alloc active_cnt := 0
    alloc places := {}
    for idx in 1..FS_TABLE * 32 {
        alloc ent := idx * 128
        alloc kind := u32_le(table, ent)
        if kind == 1 { active_cnt += 1 }
        if kind != 0 { places[cstr_from_bytes(table, ent + 64, 64)] := idx }
    }
    for [exp_name, exp_marker] in expected {
        if exp_name in places == false {
            fs_err := f"{exp_name} is missing"
            break
        }
        alloc ent := places[exp_name] * 128
        alloc parent := 0
        if exp_name in ["about", "fetch", "omg-install"] { parent := places["bin"] }
        if exp_name in ["bios.bin", "bootx64.efi", "choose.bin", "choose.efi"] { parent := places["boot"] }
        alloc fsize := u32_le(table, ent + 8)
        alloc start := u32_le(table, ent + 40)
        if u32_le(table, ent + 4) != parent or fsize == 0 or u32_le(table, ent + 16) == 0 {
            fs_err := f"{exp_name}: parent={u32_le(table, ent + 4)} size={fsize} mtime={u32_le(table, ent + 16)}"
            break
        }
        if u32_le(table, ent + 28) != 1 or start < 3 + 2 * FS_TABLE or start + (fsize + FS_BLOCK - 1) // FS_BLOCK > FS_BLOCKS {
            fs_err := f"{exp_name}: extents={u32_le(table, ent + 28)} start={start}"
            break
        }
        alloc ftext := bytes_to_string(read_at(hi, fs_off + start * FS_BLOCK, fsize))
        if str_find(ftext, exp_marker) < 0 {
            fs_err := f"{exp_name}: missing marker '{exp_marker}'"
            break
        }
    }
    if fs_err == "" and active_cnt != length(expected) {
        fs_err := f"expected {length(expected)} files, got {active_cnt}"
    }
    if fs_err == "" {
        ok("omgfs_files", f"{active_cnt} starter files verified")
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
    alloc v_sb := read_at(hv, FS_LBA_START * SECTOR_SIZE, SECTOR_SIZE)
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
check_verify_tag superblock  "OMGFS 2 superblock at LBA 4096 (3584 blocks of 4096 bytes, 28 for the file table)" "$verify_out"
check_verify_tag omgfs_files "All 17 files are in the file table, with their contents where it says" "$verify_out"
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
    cat tests/os/codec.omg
} > "$OS_W/codec.omg"
codec_out=$("$OMG_NATIVE" --build --raw "$OS_W/codec.omg" "$OS_W/codec" 2>&1)
if [ "$(file_magic "$OS_W/codec")" != 7f454c46 ]; then
    fail "tests/os/codec.omg builds" "$codec_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/codec.omg builds (not run here)"
else
    codec_out=$("$OS_W/codec" 2>&1)
    for codec_case in "mixers behind the converters" "a selector and a mixer" "a shared selector, digital first" \
        "lists with ranges" "only HDMI" "a circle"; do
        assert_contains "HD Audio codec: $codec_case" "$codec_case: ok" "$codec_out"
    done
    assert_contains "the microphone stays out, a pin without a socket is left alone" "1 0 192" "$codec_out"
fi


# === The Clock ==============================================================
section "OMG-OS: how fast the processor counts"

# The kernel's own code for that, with made-up measurements.
{
    cat tests/raw/lib.omg
    sed -n '/^# === Which Measurement Is Right/,/^# === Reading It/p' tools/os/kernel/timing.omg
    cat tests/os/timing.omg
} > "$OS_W/timing.omg"
timing_out=$("$OMG_NATIVE" --build --raw "$OS_W/timing.omg" "$OS_W/timing" 2>&1)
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
aes_out=$("$OMG_NATIVE" --build --raw "$OS_W/aes.omg" "$OS_W/aes" 2>&1)
if [ "$(file_magic "$OS_W/aes")" != 7f454c46 ]; then
    fail "tests/os/aes.omg builds" "$aes_out"
elif [ "$(uname -s)-$(uname -m)" != Linux-x86_64 ]; then
    pass "tests/os/aes.omg builds (not run here)"
else
    aes_ways=slow
    if grep -qw aes /proc/cpuinfo; then aes_ways="slow fast"; fi
    for aes_way in $aes_ways; do
        for aes_first in 0 4294967301; do
            "$OS_W/crypt_test" sample "$OS_W/aes.in" "$OS_W/aes.want" "$aes_first"
            "$OS_W/aes" "$aes_way" seal "$aes_first" < "$OS_W/aes.in" | cmp - "$OS_W/aes.want" 2>&1
            assert_eq "the kernel encrypts, the $aes_way way, from sector $aes_first" "0 0" "${PIPESTATUS[*]}"
            { head -c 64 "$OS_W/aes.in"; cat "$OS_W/aes.want"; } | "$OS_W/aes" "$aes_way" open "$aes_first" > "$OS_W/aes.out"
            tail -c +65 "$OS_W/aes.in" | cmp - "$OS_W/aes.out" 2>&1
            assert_eq "and decrypts" "0 0" "${PIPESTATUS[*]}"
        done
    done
fi

# === FAT Disks ==============================================================
section "OMG-OS: FAT disks and partitions"

# The kernel's own code for that, as a Linux program that has a file for a disk.
{
    cat tests/raw/lib.omg
    sed -n '/^# === String & Number Utilities/,/^# === Kernel Command Line/p' tools/os/kernel/hal.omg
    cat tools/os/kernel/fs.omg tools/os/kernel/fat.omg tools/os/kernel/memfs.omg \
        tools/os/kernel/mount.omg tests/os/fat.omg
} > "$OS_W/fat.omg"
fat_out=$("$OMG_NATIVE" --build --raw "$OS_W/fat.omg" "$OS_W/fat" 2>&1)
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
    fat_out=$(tests/os/fat.sh "$OS_W/fat" "$OS_W/fat-images" 2>&1)
    assert_contains "thousands of random changes, and Linux finds the same on the disk" "ok random changes" "$fat_out"
    assert_contains "and so when it gets full" "ok until it is full" "$fat_out"
    assert_contains "a power cut at any moment loses nothing that was there" "ok power cuts" "$fat_out"
    assert_contains "a damaged disk does no harm" "ok damaged disks" "$fat_out"
    assert_contains "nor do full memory, a full table, bad addresses and the like" "ok special cases" "$fat_out"
    assert_contains "partitions are where sfdisk puts them" "ok partitions" "$fat_out"
    assert_contains "a volume covers the directory it is mounted on" "ok two volumes" "$fat_out"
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

"$OMG_NATIVE" --build tests/fixtures/os/omgfs-rules.omg "$OS_W/omgfs-rules" > "$OS_W/rules.out" 2>&1 \
    && "$OS_W/omgfs-rules" >> "$OS_W/rules.out" 2>&1 &
rules_pid=$!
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
assert_eq "a new image has 17 files and nothing wrong" "17 files, 4 directories, N KiB free, 0 problems" \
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
assert_contains "check counts it" "19 files, 6 directories, 1 links, " "$(image check "$OS_W/files.img")"
assert_contains "it has no contents of its own" "is a link to ../../short.txt" "$(image get "$OS_W/files.img" some/where/link "$OS_W/link.txt")"
assert_contains "and is not written over" "is a link to ../../short.txt" "$(image put "$OS_W/files.img" "$OS_W/short.txt" some/where/link)"
assert_contains "nor is a file by a link" "is there already" "$(image link "$OS_W/files.img" x short.txt)"
image name "$OS_W/files.img" short.txt some/second.txt
image rm "$OS_W/files.img" short.txt
assert_contains "a file has two names, and stays when the first one goes" "second.txt  6" "$(image ls "$OS_W/files.img" some)"
assert_contains "check counts it once" "19 files, 6 directories, 1 links, " "$(image check "$OS_W/files.img")"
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

# The older copy of the table is from before the last change, and is what counts
# when the newer one is damaged. One of these two images loses the newer copy,
# the other one the older copy.
image put "$OS_W/files.img" "$OS_W/short.txt" first.txt
image put "$OS_W/files.img" "$OS_W/short.txt" second.txt
cp "$OS_W/files.img" "$OS_W/hurt.img"
damage "$OS_W/hurt.img" $((FS_OFF + 3 * 4096 + 700))
damage "$OS_W/files.img" $((FS_OFF + 33 * 4096 + 700))
one="$(image ls "$OS_W/hurt.img" | grep -c 'first\|second')$(image ls "$OS_W/files.img" | grep -c 'first\|second')"
case "$one" in
    12|21) pass "with one copy of the file table damaged the other one is used" ;;
    *) fail "with one copy of the file table damaged the other one is used" "$one" ;;
esac
# The one that lost the newer copy is not written to until someone says so.
hurt="$OS_W/older.img"
whole="$OS_W/files.img"
if [ "$one" = 21 ]; then
    whole="$OS_W/hurt.img"
    cp "$OS_W/files.img" "$hurt"
else
    cp "$OS_W/hurt.img" "$hurt"
fi
assert_contains "check says when it is the newer one" "the newest table of the files is damaged" "$(image check "$hurt")"
assert_contains "and when it is not, nothing is wrong" ", 0 problems" "$(image check "$whole")"
assert_contains "an image that lost it is not changed" "nothing is changed" "$(image put "$hurt" "$OS_W/short.txt" third.txt)"
image older "$hurt"
image put "$hurt" "$OS_W/short.txt" third.txt
assert_contains "until it is told to go on with the older one" ", 0 problems" "$(image check "$hurt")"
assert_eq "which has the file from before and the new one" "1 0 1" \
    "$(for name in first second third; do image ls "$hurt" | grep -c "$name"; done | xargs)"
damage "$OS_W/files.img" $((FS_OFF + 3 * 4096 + 700))
assert_contains "with both damaged it says so" "both copies of the table are damaged" "$(image check "$OS_W/files.img")"
damage "$OS_W/files.img" $((FS_OFF + 16))
assert_contains "and with the superblock damaged" "the superblock is damaged" "$(image check "$OS_W/files.img")"
assert_contains "a file that is no disk image is refused" "this is not a disk image" "$(image check "$OS_W/short.txt")"

wait "$rules_pid"
assert_contains "omgfs.omg does what a model of a filesystem does, 1500 times" "omgfs ok" "$(tr -d '\r' < "$OS_W/rules.out")"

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
fi
rm -f "$OS_W/disk.img" "$OS_W/efi.img"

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
assert_contains "without it nobody trusts it" "signed with the key 'good', which this system does not know" \
    "$("$OS_W/update" --key "$OS_UP/other.pub" --check "$OS_UP/next.update" 2>&1)"
sed 's/ other / good /' "$OS_UP/other.pub" > "$OS_UP/false.pub"
assert_contains "nor with another one of the same name" "is not what was signed with the key 'good'" \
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
            assert_contains "COM1 log verifies OMG-VM fib.omg -> fib(15) = 610" "[SELFTEST] OMG-VM fib.omg (rc=0) -> fib(15) = 610" "$ser_log"
            assert_contains "COM1 log verifies OMG-VM 2.0 sysinfo.omg (rc=0)" "[SELFTEST] OMG-VM sysinfo.omg (rc=0)" "$ser_log"
            assert_contains "COM1 log verifies Sound Blaster 16 ISA DMA presence" "[SELFTEST] SB16: present=1" "$ser_log"
            assert_contains "COM1 log verifies Desktop ready" "[OMG-OS] Desktop ready" "$ser_log"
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
