#!/bin/bash
# Game Boy (DMG) and Game Boy Color (GBC) emulator test suite (tools/gb/).
#
# 1. Builds tests/gb/verify.omg once and runs all 12 hardware subsystem suites
#    (SM83 ALU + 4096-case DAA, CB prefix, control flow / EI / HALT / HALT bug /
#    IRQ priority, Timer, MBC0/1/2/3+RTC/5, saved clocks and rarer
#    cartridges, DMG PPU, GBC PPU + double speed + GDMA/HDMA, 4-channel APU,
#    Joypad / Serial / Save States, Super Game Boy, STAR BOY + PNG), plus VM
#    vs AOT parity on cpu_alu. tests/gb/verify_cheats.omg: codes of GameShark,
#    Game Genie, Action Replay and CodeBreaker, for both emulators.
#    tests/gb/verify_cable.omg: the link cable between two programs, for both.
#    tests/gb/moments.omg: what happens at which moment of a line.
# 2. Builds tools/gb/omggb.omg and tests CLI modes (--info, --demo, --dump-demo,
#    --dmg, --crc, --screenshot) and live two-process TCP Game Link Cable exchange.
# 3. Builds tests/gb/verify_ui.omg and verifies OMG Boy's headless Desktop GUI
#    (tools/gb/ui.omg): menus, File Browser, modals, resize & 3x render throughput.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

GB_W="$TMPDIR_TEST/gb"
GB_LINK_PORT=19881
mkdir -p "$GB_W"

gb_verify() { "$GB_W/verify" "$@" 2>&1 | tr -d '\r'; }

# === Hardware Verification Suite =============================================
section "Game Boy: SM83 CPU, mappers, PPU, APU, state & demo (tools/gb)"

"$OMG_NATIVE" --build tests/gb/verify.omg "$GB_W/verify" >/dev/null 2>&1
if is_executable "$GB_W/verify"; then
    pass "hardware verifier builds"
else
    fail "hardware verifier builds"
fi

run_gb_subsystem() {
    local sub="$1" label="$2" out code
    out=$(gb_verify "$sub")
    code=$?
    if [ "$code" = 0 ] && printf '%s\n' "$out" | grep -q "^PASS $sub "; then
        pass "$label"
    else
        fail "$label" "$out"
    fi
}

run_gb_subsystem cpu_alu             "SM83 CPU ALU, loads, flags & 4096-case DAA (built)"
run_gb_subsystem cpu_cb              "SM83 CPU CB-prefix rotates, shifts & bit ops"
run_gb_subsystem cpu_ctrl            "SM83 CPU branches, EI delay, HALT wakeup, HALT bug & IRQ priority"
run_gb_subsystem timer               "Timer DIV reset, all 4 TAC rates, TIMA->TMA reload & IRQ"
run_gb_subsystem mappers             "Cartridge mappers MBC0, MBC1, MBC2, MBC3+RTC+SRAM & MBC5"
run_gb_subsystem cartridges          "Saved clocks, MBC1 collections, MMM01, MBC7, HuC1, HuC3, rumble & camera"
run_gb_subsystem ppu_dmg             "DMG PPU BG, scroll, STAT split, Window, DMA, sprites & 5 palettes"
run_gb_subsystem ppu_gbc             "GBC PPU double speed, WRAM/VRAM banks, palettes, attrs & GDMA/HDMA"
run_gb_subsystem apu                 "APU CH1..CH4, sweep, Wave RAM, LFSR, stereo panning, length & CRC"
run_gb_subsystem joypad_serial_state "Joypad matrix & IRQ, Serial standalone/link API & bit-exact save states"
run_gb_subsystem super_game_boy      "Super Game Boy: packets, palettes, tables, masks, joypads & saved states"
run_gb_subsystem gbc_colours         "Old games in the colours of a Game Boy Color: titles, buttons, with the adapter"
run_gb_subsystem demo_game           "STAR BOY demo ROM (GBC + DMG), controls, pause & PNG encoder"

# VM vs AOT parity check on CPU ALU + 4096-case DAA
aot_alu=$(gb_verify cpu_alu)
vm_alu=$("$OMG_NATIVE" --vm tests/gb/verify.omg cpu_alu 2>&1 | tr -d '\r')
assert_eq "SM83 CPU ALU + 4096-case DAA: VM == AOT parity" "$aot_alu" "$vm_alu"

gb_cheats=$("$OMG_NATIVE" tests/gb/verify_cheats.omg 2>&1 | tr -d '\r')
gb_summary=$(printf '%s\n' "$gb_cheats" | sed -n 's/^PASS \[cheats\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$gb_summary" ]; then
    pass "Cheats: files, encrypted codes, questions, changes of the ROM ($gb_summary checks)"
else
    fail "Cheats: files, encrypted codes, questions, changes of the ROM" "$(printf '%s\n' "$gb_cheats" | tail -n 25)"
fi

# What happens at which moment of a line: the same in one go, in many steps, and
# with a state saved and loaded all the time.
"$OMG_NATIVE" --build tests/gb/moments.omg "$GB_W/moments" >/dev/null 2>&1
for how in whole steps saved; do "$GB_W/moments" $how 2>&1 | tr -d '\r' > "$GB_W/moments.$how" & done
wait
gb_want=$(grep -v '^#' tests/gb/moments.txt)
assert_eq "121 programs that do one thing at each moment of a line" "$gb_want" "$(cat "$GB_W/moments.whole")"
assert_eq "The same in many steps" "$gb_want" "$(cat "$GB_W/moments.steps")"
assert_eq "The same with a state saved and loaded all the time" "$gb_want" "$(cat "$GB_W/moments.saved")"

"$OMG_NATIVE" --build tests/gb/verify_cable.omg "$GB_W/verify_cable" >/dev/null 2>&1
gb_cable=$("$GB_W/verify_cable" 2>&1 | tr -d '\r')
gb_summary=$(printf '%s\n' "$gb_cable" | sed -n 's/^PASS cable (\([0-9]*\) checks, 0 failed)$/\1/p')
if [ -n "$gb_summary" ]; then
    pass "Link cable: two consoles exchange values in all modes, games change, nonsense ($gb_summary checks)"
else
    fail "Link cable: two consoles exchange values in all modes, games change, nonsense" "$(printf '%s\n' "$gb_cable" | tail -n 25)"
fi

# === omggb CLI & Two-Process TCP Game Link Cable =============================
section "Game Boy: omggb CLI, headless rendering & TCP Game Link Cable"

if [ -f tools/gb/omggb.omg ]; then
    "$OMG_NATIVE" --build tools/gb/omggb.omg "$GB_W/omggb" >/dev/null 2>&1
    if is_executable "$GB_W/omggb"; then
        pass "omggb builds"
    else
        fail "omggb builds"
    fi

    # --demo --info
    info_out=$("$GB_W/omggb" --demo --info 2>&1 | tr -d '\r')
    assert_contains "omggb --demo --info reports STAR BOY title" "Title:           STAR BOY" "$info_out"
    assert_contains "omggb --demo --info reports GBC mode" "GBC" "$info_out"
    assert_contains "omggb --demo --info header checksum OK" "Header Checksum:" "$info_out"
    assert_contains "omggb --demo --info checksums valid" "(OK)" "$info_out"

    # --demo --frames 60 --crc --screenshot
    shot_png="$GB_W/starboy.png"
    rm -f "$shot_png"
    demo_out=$("$GB_W/omggb" --demo --frames 60 --crc --screenshot "$shot_png" 2>&1 | tr -d '\r')
    demo_rc=$?
    assert_eq "omggb --demo --frames 60 exits 0" "0" "$demo_rc"

    if [ -f "$shot_png" ] && [ "$(file_magic "$shot_png")" = "89504e47" ]; then
        pass "omggb --screenshot writes valid PNG"
    else
        fail "omggb --screenshot writes valid PNG" "magic=$(file_magic "$shot_png" 2>/dev/null || echo missing)"
    fi

    demo_fb_crc=$(printf '%s\n' "$demo_out" | sed -n 's/.*fb_crc=\(0x[0-9a-fA-F]*\).*/\1/p' | head -n 1)
    demo_au_crc=$(printf '%s\n' "$demo_out" | sed -n 's/.*audio_crc=\(0x[0-9a-fA-F]*\).*/\1/p' | head -n 1)
    demo_fps=$(printf '%s\n' "$demo_out" | sed -n 's/.*fps=\([0-9]*\)\..*/\1/p' | head -n 1)

    if [ -n "$demo_fb_crc" ] && [ "$demo_fb_crc" != "0x00000000" ] && \
       [ -n "$demo_au_crc" ] && [ "$demo_au_crc" != "0x00000000" ]; then
        pass "omggb --demo --crc produces non-zero fb_crc ($demo_fb_crc) and audio_crc ($demo_au_crc)"
    else
        fail "omggb --demo --crc produces non-zero fb_crc and audio_crc" "$demo_out"
    fi

    if [ -n "$demo_fps" ] && [ "$demo_fps" -ge 60 ]; then
        pass "omggb headless performance >= 60 FPS (${demo_fps} FPS)"
    else
        fail "omggb headless performance >= 60 FPS" "$demo_out"
    fi

    # --dump-demo + running the dumped .gbc matches --demo CRC bit-for-bit
    dump_rom="$GB_W/starboy.gbc"
    rm -f "$dump_rom"
    "$GB_W/omggb" --dump-demo "$dump_rom" >/dev/null 2>&1
    dump_sz=$(wc -c < "$dump_rom" 2>/dev/null | tr -d ' ')
    assert_eq "omggb --dump-demo writes 32768-byte .gbc ROM" "32768" "$dump_sz"

    file_out=$("$GB_W/omggb" "$dump_rom" --frames 60 --crc 2>&1 | tr -d '\r')
    file_fb_crc=$(printf '%s\n' "$file_out" | sed -n 's/.*fb_crc=\(0x[0-9a-fA-F]*\).*/\1/p' | head -n 1)
    file_au_crc=$(printf '%s\n' "$file_out" | sed -n 's/.*audio_crc=\(0x[0-9a-fA-F]*\).*/\1/p' | head -n 1)
    assert_eq "omggb dumped .gbc matches --demo fb_crc" "$demo_fb_crc" "$file_fb_crc"
    assert_eq "omggb dumped .gbc matches --demo audio_crc" "$demo_au_crc" "$file_au_crc"

    # --demo --dmg mode
    dmg_out=$("$GB_W/omggb" --demo --dmg --frames 30 --crc 2>&1 | tr -d '\r')
    dmg_rc=$?
    dmg_fb_crc=$(printf '%s\n' "$dmg_out" | sed -n 's/.*fb_crc=\(0x[0-9a-fA-F]*\).*/\1/p' | head -n 1)
    if [ "$dmg_rc" = 0 ] && [ -n "$dmg_fb_crc" ] && [ "$dmg_fb_crc" != "0x00000000" ]; then
        pass "omggb --demo --dmg renders cleanly ($dmg_fb_crc)"
    else
        fail "omggb --demo --dmg renders cleanly" "$dmg_out"
    fi

    # Two-process TCP Game Link Cable test
    master_rom="$GB_W/link_master.gb"
    slave_rom="$GB_W/link_slave.gb"
    gb_verify link_rom master "$master_rom" >/dev/null
    gb_verify link_rom slave "$slave_rom" >/dev/null

    slave_log="$GB_W/link_slave.out"
    master_log="$GB_W/link_master.out"
    rm -f "$slave_log" "$master_log"

    "$GB_W/omggb" "$slave_rom" --link-host "$GB_LINK_PORT" --frames 120 --serial > "$slave_log" 2>&1 &
    link_pid=$!
    sleep 0.2
    "$GB_W/omggb" "$master_rom" --link-connect "127.0.0.1:$GB_LINK_PORT" --frames 120 --serial > "$master_log" 2>&1
    master_rc=$?
    wait "$link_pid" 2>/dev/null
    slave_rc=$?

    master_ser=$(tr -d '\r' < "$master_log")
    slave_ser=$(tr -d '\r' < "$slave_log")

    assert_eq "TCP Game Link Cable: master and slave exit cleanly" "0:0" "$master_rc:$slave_rc"
    assert_eq "TCP Game Link Cable: master sent ABC and received abc" "ABC:abc" "$master_ser"
    assert_eq "TCP Game Link Cable: slave received ABC" ":ABC" "$slave_ser"
else
    echo "  (omggb CLI tests skipped: tools/gb/omggb.omg not present yet)"
fi

# === Desktop GUI, Menus, File Browser & Modals ===============================
section "Game Boy / GBA: Desktop GUI, menus, File Browser & modals (tools/gb/ui.omg)"

gb_verify_ui() { "$GB_W/verify_ui" "$@" 2>&1 | tr -d '\r'; }

"$OMG_NATIVE" --build tests/gb/verify_ui.omg "$GB_W/verify_ui" >/dev/null 2>&1
if is_executable "$GB_W/verify_ui"; then
    pass "UI verifier builds"
else
    fail "UI verifier builds"
fi

run_gb_ui_test() {
    local sub="$1" label="$2" extra="${3:-}" out code fps
    if [ -n "$extra" ]; then
        out=$(gb_verify_ui "$sub" "$extra")
    else
        out=$(gb_verify_ui "$sub")
    fi
    code=$?
    if [ "$code" = 0 ] && printf '%s\n' "$out" | grep -q "^PASS $sub "; then
        if [ "$sub" = "bench" ]; then
            fps=$(printf '%s\n' "$out" | sed -n 's/.*(\([0-9.]*\) FPS).*/\1/p' | head -n 1)
            if [ -n "$fps" ]; then
                pass "$label (${fps} FPS)"
                return
            fi
        fi
        pass "$label"
    else
        fail "$label" "$out"
    fi
}

UI_FB_DIR="$GB_W/ui_fb_fixture"
rm -rf "$UI_FB_DIR"

run_gb_ui_test menus         "UI menus, dropdown hover/state slots, DMG swatches & global shortcuts"
run_gb_ui_test file_browser  "UI File Browser (ROM/BIOS modes, filter, scroll, paste & error banner)" "$UI_FB_DIR"
run_gb_ui_test modals_resize "UI ROM Info/Controls/About modals, 320x260 resize & live GBA->GBC 4x"
run_gb_ui_test bench         "UI 3x composite render benchmark >= 60 FPS"

if is_executable "$GB_W/omggb"; then
    help_out=$("$GB_W/omggb" --help 2>&1 | tr -d '\r')
    assert_contains "omggb --help mentions --no-ui" "--no-ui" "$help_out"
fi
