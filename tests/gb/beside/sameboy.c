/* The same as play.omg in SameBoy, for games of the Game Boy and the Color:
 *
 *     sameboy ROM PICTURES EVERY SEED OUT
 *
 * BOOT_ROMS names the directory with SameBoy's own dmg_boot.bin and cgb_boot.bin. */
#include <Core/gb.h>
#include <Core/random.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static GB_gameboy_t gb;
static uint32_t dots[256 * 224];
static unsigned seed;

static unsigned pick(unsigned n)
{
    seed = (seed * 1103515245u + 12345) & 0x7FFFFFFF;
    return (seed >> 8) % n;
}

static uint32_t colour(GB_gameboy_t *g, uint8_t red, uint8_t green, uint8_t blue)
{
    return red << 16 | green << 8 | blue;
}

static void on_vblank(GB_gameboy_t *g, GB_vblank_type_t type) {}
static void on_log(GB_gameboy_t *g, const char *text, GB_log_attributes_t how) {}

static void press(void)
{
    static const int keys[] = {GB_KEY_RIGHT, GB_KEY_LEFT, GB_KEY_UP, GB_KEY_DOWN,
                               GB_KEY_A, GB_KEY_B, GB_KEY_SELECT, GB_KEY_START};
    unsigned b = pick(20);
    if (b < 8) {
        GB_set_key_state(&gb, keys[b], true);
    }
    else {
        for (int i = 0; i < 8; i++) GB_set_key_state(&gb, keys[i], false);
    }
}

static bool lcd_on(void) { return gb.io_registers[GB_IO_LCDC] & 0x80; }
static bool in_vblank(void) { return (gb.io_registers[GB_IO_STAT] & 3) == 1 && lcd_on(); }

/* Runs the start program, then sets what differs from core.omg, which begins
 * with the game: the line, the count of clocks, and memory full of zeros. */
static void start(const char *rom)
{
    FILE *f = fopen(rom, "rb");
    if (!f) { perror(rom); exit(1); }
    fseek(f, 0x143, SEEK_SET);
    bool color = fgetc(f) & 0x80;
    fclose(f);
    GB_init(&gb, color ? GB_MODEL_CGB_C : GB_MODEL_DMG_B);
    GB_set_log_callback(&gb, on_log);
    char path[1000];
    snprintf(path, sizeof path, "%s/%s_boot.bin", getenv("BOOT_ROMS") ? getenv("BOOT_ROMS") : ".",
             color ? "cgb" : "dmg");
    if (GB_load_boot_rom(&gb, path) || GB_load_rom(&gb, rom)) {
        fprintf(stderr, "cannot read %s or %s\n", path, rom);
        exit(1);
    }
    GB_set_rgb_encode_callback(&gb, colour);
    GB_set_vblank_callback(&gb, on_vblank);
    GB_set_pixels_output(&gb, dots);
    GB_set_color_correction_mode(&gb, GB_COLOR_CORRECTION_DISABLED);
    GB_set_palette(&gb, &GB_PALETTE_GREY);
    GB_set_rtc_mode(&gb, GB_RTC_MODE_ACCURATE);
    GB_set_turbo_mode(&gb, true, true);
    while (!gb.boot_rom_finished || gb.pc != 0x100) GB_run(&gb);

    int line = color ? 144 : 153, rest = (color ? 168 : 400) / 4, last;
    do {
        last = gb.io_registers[GB_IO_LY];
        gb.pc = 0xC800;
        GB_run(&gb);
    } while (gb.io_registers[GB_IO_LY] != line || last != line - 1);
    while (rest-- > 0) { gb.pc = 0xC800; GB_run(&gb); }
    gb.pc = 0x100;
    gb.io_registers[GB_IO_IF] = 0xE1;
    memset(gb.hram, 0, sizeof gb.hram);
    if (color) memcpy(gb.hram, gb.rom + 0x104, 48);
    memset(gb.ram, 0, gb.ram_size);
    gb.div_counter = color ? 0x1EA0 : 0xABCC;
    GB_set_emulate_joypad_bouncing(&gb, false);
    GB_set_allow_illegal_inputs(&gb, true);
}

int main(int argc, char **argv)
{
    if (argc != 6) { fprintf(stderr, "usage: sameboy ROM PICTURES EVERY SEED OUT\n"); return 1; }
    int pictures = atoi(argv[2]), every = atoi(argv[3]);
    seed = atoi(argv[4]);
    GB_random_set_enabled(false);
    start(argv[1]);
    FILE *out = fopen(argv[5], "wb");
    if (!out) { perror(argv[5]); return 1; }

    /* A picture ends with the vertical blank, or after its time when the LCD is
     * off, as core.omg has it. SameBoy counts two for each clock. */
    long now = 0, turns = 0, begun = 0;
    int picture = 1;
    bool before = false, ends = false;
    while (picture <= pictures) {
        now += GB_run(&gb);
        if (now >= 2 * (70224 * turns + 3000)) {
            if (turns++ % 8 == 0) press();
        }
        bool blank = in_vblank();
        if (blank && !before && now - begun >= 912) ends = true;
        before = blank;
        if (!ends && now - begun < 2 * (70224 + (lcd_on() ? 456 : 0))) continue;
        if (picture % every == 0) {
            bool white = !lcd_on() || (!ends && gb.frame_skip_state == GB_FRAMESKIP_LCD_TURNED_ON);
            for (int i = 0; i < 160 * 144; i++) {
                uint32_t c = white ? 0xFFFFFF : dots[i];
                unsigned v = (c >> 19 & 31) | (c >> 11 & 31) << 5 | (c >> 3 & 31) << 10;
                fputc(v & 255, out);
                fputc(v >> 8, out);
            }
        }
        picture++;
        begun = now;
        ends = false;
        before = in_vblank();
    }
    fclose(out);
    return 0;
}
