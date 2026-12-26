#!/bin/bash
# Game Boy Advance (GBA) emulator test suite (tools/gb/).
#
# 1. Builds tests/gb/verify_gba.omg once and runs all 11 hardware subsystem suites
#    (ARM ALU + barrel shifter + 64-bit MUL + MRS/MSR/banking, ARM memory +
#    unaligned loads + SWP + LDM/STM^ + interworking + Undefined vector, all 19
#    THUMB formats, HLE BIOS SWIs + VBlankIntrWait IRQ + BIOS protection,
#    Timers 0..3 + Cascade + DMA 0..3 + HBlank raster split + HALTCNT,
#    PPU Modes 0..5 + affine + sprites + windows + blending + mosaic + LCD/Raw,
#    APU Direct Sound FIFO A/B + PSG CH1..4 + SOUNDBIAS + CRC, Save media
#    SRAM/Flash64/Flash128/EEPROM/RTC + KEYCNT + OGAS save states, kinds of
#    save + sensors of game paks, cycles of BIOS calls, DMA and interrupts,
#    HYPER STAR ADVANCE + PNG), random programs on the fast path of the
#    processor and in single steps, damaged files and wild values, plus VM vs AOT parity on arm_alu.
# 2. Builds tools/gb/omggb.omg and tests its GBA CLI / headless modes
#    (--demo-gba --info, --frames 60 --crc --screenshot, --dump-demo-gba, and
#    auto-detected .gba ROM playback parity).

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

GBA_W="$TMPDIR_TEST/gba"
mkdir -p "$GBA_W"

gba_verify() { "$GBA_W/verify_gba" "$@" 2>&1 | tr -d '\r'; }

# === Hardware Verification Suite =============================================
section "Game Boy Advance: ARM7TDMI, BIOS, DMA/Timer, PPU, APU, saves & demo (tools/gb)"

"$OMG_NATIVE" --build tests/gb/verify_gba.omg "$GBA_W/verify_gba" >/dev/null 2>&1
if is_executable "$GBA_W/verify_gba"; then
    pass "GBA hardware verifier builds"
else
    fail "GBA hardware verifier builds"
fi

run_gba_subsystem() {
    local sub="$1" label="$2" out code
    out=$(gba_verify "$sub")
    code=$?
    if [ "$code" = 0 ] && printf '%s\n' "$out" | grep -q "^PASS $sub "; then
        pass "$label"
    else
        fail "$label" "$out"
    fi
}

run_gba_subsystem arm_alu    "ARM7TDMI ARM ALU, barrel shifter, 64-bit MUL, MRS/MSR & mode banking"
run_gba_subsystem arm_mem    "ARM7TDMI memory, unaligned loads, SWP, LDM/STM^, interworking & Undef"
run_gba_subsystem thumb      "ARM7TDMI THUMB execution (all 19 instruction formats)"
run_gba_subsystem bios       "GBA HLE BIOS SWIs, VBlankIntrWait IRQ & BIOS read protection"
run_gba_subsystem dma_timer  "GBA Timers 0..3, Cascade, DMA 0..3, HBlank raster split & HALTCNT"
run_gba_subsystem ppu        "GBA PPU Modes 0..5, affine, sprites, windows, blending, mosaic & LCD/Raw"
run_gba_subsystem apu        "GBA APU Direct Sound FIFO A/B, PSG CH1..4, SOUNDBIAS & audio CRC"
run_gba_subsystem save_state "GBA SRAM/Flash64/128/EEPROM/RTC, KEYCNT IRQ & atomic OGAS save states"
run_gba_subsystem paks       "GBA kinds of save, EEPROM files, clock, light, gyroscope, tilt & motor"
run_gba_subsystem timing     "GBA cycles of BIOS calls, DMA and timer interrupts"
run_gba_subsystem demo       "HYPER STAR ADVANCE GBA demo ROM, controls, HUD, pause & 240x160 PNG"

# Random programs: the fast path of the processor against single steps
"$OMG_NATIVE" --build tests/gb/random_code.omg "$GBA_W/random_code" >/dev/null 2>&1
random_out=$("$GBA_W/random_code" 1 300 2>&1 | tr -d '\r')
assert_eq "300 random programs end the same on the fast path and in single steps" \
    "300 programs end the same in single steps and on the fast path" "$random_out"

# Damaged ROMs, saves and saved states, and any value in any register (both consoles)
"$OMG_NATIVE" --build tests/gb/broken.omg "$GBA_W/broken" >/dev/null 2>&1
broken_out=$("$GBA_W/broken" 1 60 2>&1 | tr -d '\r')
assert_eq "60 rounds of damaged files and wild values stop neither emulator" "60 rounds, 0 errors" "$broken_out"

# VM vs AOT parity check on ARM ALU
aot_alu=$(gba_verify arm_alu)
vm_alu=$("$OMG_NATIVE" --vm tests/gb/verify_gba.omg arm_alu 2>&1 | tr -d '\r')
assert_eq "ARM7TDMI ARM ALU: VM == AOT parity" "$aot_alu" "$vm_alu"

# === omggb GBA CLI & Headless Rendering ======================================
section "Game Boy Advance: omggb CLI, headless rendering & .gba ROM auto-detect"

if [ -f tools/gb/omggb.omg ]; then
    "$OMG_NATIVE" --build tools/gb/omggb.omg "$GBA_W/omggb" >/dev/null 2>&1
    if is_executable "$GBA_W/omggb"; then
        pass "omggb builds with GBA support"
    else
        fail "omggb builds with GBA support"
    fi

    # --demo-gba --info
    info_out=$("$GBA_W/omggb" --demo-gba --info 2>&1 | tr -d '\r')
    assert_contains "omggb --demo-gba --info reports HYPER STAR title" "HYPER STAR" "$info_out"
    assert_contains "omggb --demo-gba --info reports HSTA game code" "HSTA" "$info_out"
    assert_contains "omggb --demo-gba --info reports GBA (240x160)" "GBA (240x160)" "$info_out"
    assert_contains "omggb --demo-gba --info reports SRAM 32K" "SRAM 32K" "$info_out"
    assert_contains "omggb --demo-gba --info header checksum OK" "(OK)" "$info_out"
    assert_contains "omggb --demo-gba --info reports Header line" "Header:" "$info_out"
    assert_contains "omggb --demo-gba --info reports Logo OK" "Logo:        OK" "$info_out"
    assert_contains "omggb --demo-gba --info reports BIOS HLE" "BIOS:        HLE" "$info_out"

    # --demo-gba --frames 60 --crc --screenshot
    shot_png="$GBA_W/hs.png"
    rm -f "$shot_png"
    demo_out=$("$GBA_W/omggb" --demo-gba --frames 60 --crc --screenshot "$shot_png" 2>&1 | tr -d '\r')
    demo_rc=$?
    assert_eq "omggb --demo-gba --frames 60 exits 0" "0" "$demo_rc"

    png_dim=$(od -An -tx1 -j16 -N8 "$shot_png" 2>/dev/null | tr -d ' \n')
    if [ -f "$shot_png" ] && [ "$(file_magic "$shot_png")" = "89504e47" ] && [ "$png_dim" = "000000f0000000a0" ]; then
        pass "omggb --demo-gba --screenshot writes valid 240x160 PNG"
    else
        fail "omggb --demo-gba --screenshot writes valid 240x160 PNG" "magic=$(file_magic "$shot_png" 2>/dev/null || echo missing) dim=$png_dim"
    fi

    demo_fb_crc=$(printf '%s\n' "$demo_out" | sed -n 's/.*fb_crc=\(0x[0-9a-fA-F]*\).*/\1/p' | head -n 1)
    demo_au_crc=$(printf '%s\n' "$demo_out" | sed -n 's/.*audio_crc=\(0x[0-9a-fA-F]*\).*/\1/p' | head -n 1)
    demo_fps=$(printf '%s\n' "$demo_out" | sed -n 's/.*fps=\([0-9]*\)\..*/\1/p' | head -n 1)

    if [ -n "$demo_fb_crc" ] && [ "$demo_fb_crc" != "0x00000000" ] && \
       [ -n "$demo_au_crc" ] && [ "$demo_au_crc" != "0x00000000" ]; then
        pass "omggb --demo-gba --crc produces non-zero fb_crc ($demo_fb_crc) and audio_crc ($demo_au_crc)"
    else
        fail "omggb --demo-gba --crc produces non-zero fb_crc and audio_crc" "$demo_out"
    fi

    if [ -n "$demo_fps" ] && [ "$demo_fps" -ge 60 ]; then
        pass "omggb GBA headless performance >= 60 FPS (${demo_fps} FPS)"
    else
        fail "omggb GBA headless performance >= 60 FPS" "$demo_out"
    fi

    # --dump-demo-gba + running the dumped .gba auto-detects GBA & matches --demo-gba CRC bit-for-bit
    dump_rom="$GBA_W/hs.gba"
    rm -f "$dump_rom"
    "$GBA_W/omggb" --dump-demo-gba "$dump_rom" >/dev/null 2>&1
    dump_sz=$(wc -c < "$dump_rom" 2>/dev/null | tr -d ' ')
    if [ -n "$dump_sz" ] && [ "$dump_sz" -ge 32768 ]; then
        pass "omggb --dump-demo-gba writes valid .gba ROM ($dump_sz bytes >= 32768)"
    else
        fail "omggb --dump-demo-gba writes valid .gba ROM (>= 32768 bytes)" "size=$dump_sz"
    fi

    file_out=$("$GBA_W/omggb" "$dump_rom" --frames 60 --crc 2>&1 | tr -d '\r')
    file_rc=$?
    file_fb_crc=$(printf '%s\n' "$file_out" | sed -n 's/.*fb_crc=\(0x[0-9a-fA-F]*\).*/\1/p' | head -n 1)
    file_au_crc=$(printf '%s\n' "$file_out" | sed -n 's/.*audio_crc=\(0x[0-9a-fA-F]*\).*/\1/p' | head -n 1)
    assert_eq "omggb dumped .gba exits 0" "0" "$file_rc"
    assert_eq "omggb dumped .gba auto-detect matches --demo-gba fb_crc" "$demo_fb_crc" "$file_fb_crc"
    assert_eq "omggb dumped .gba auto-detect matches --demo-gba audio_crc" "$demo_au_crc" "$file_au_crc"
else
    echo "  (omggb GBA CLI tests skipped: tools/gb/omggb.omg not present)"
fi
