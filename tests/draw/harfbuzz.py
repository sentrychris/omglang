#!/usr/bin/env python3
"""Makes tests/draw/shapes.txt: made-up words of several scripts, and which
outlines HarfBuzz takes for them and where it puts them.

    pip install uharfbuzz
    python3 tests/draw/harfbuzz.py > tests/draw/shapes.txt
    python3 tests/draw/harfbuzz.py --seed 5 --times 100 > more.txt
    draw_test FOLDER --shapes more.txt

A line is: font, script as Unicode calls it, the characters, and for each
outline from left to right "outline,character,width,x,y" in font units.
"""

import argparse
import os
import random

import uharfbuzz as hb

FONTS = os.path.join(os.path.dirname(__file__), "../../tools/draw/fonts/")


def chars(*parts):
    out = []
    for part in parts:
        out += range(part[0], part[1] + 1) if isinstance(part, tuple) else [part]
    return out


ARABIC = (chars((0x621, 0x63A), (0x640, 0x64A), 0x679, 0x67E, 0x686, 0x688, 0x691, 0x6A9, 0x6AF, 0x6BA, 0x6BE, 0x6C1, 0x6CC, 0x6D2),
          chars((0x64B, 0x655), 0x670, 0x6D6, 0x6DC, 0x6E3, 0x6E7))
HEBREW = (chars((0x5D0, 0x5EA)), chars((0x5B0, 0x5BD), 0x5BF, 0x5C1, 0x5C2, 0x5C7, 0x591, 0x596, 0x5A3))
THAI = (chars((0xE01, 0xE30), 0xE32, 0xE33, 0xE33, (0xE40, 0xE45)), chars(0xE31, (0xE34, 0xE3A), (0xE47, 0xE4D)))
LATIN = (chars(*[ord(c) for c in "AVToeiaufnyjgsEOUI .,-"], 0xE9, 0xFC, 0xC5, 0x1EA5, 0x131, 0x142),
         chars((0x300, 0x304), (0x306, 0x308), 0x30A, 0x30C, 0x323, 0x327, 0x328, 0x331))
WORDS = "السلام عليكم ورحمة الله وبركاته محمد لا إله إلا الأزهر بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ لأ لإ لآ كتاب ۱۲۳ (نص) كَلَّا".split()

# font, script, its tag, letters and marks, direction, how many words
WANTED = [
    ("NotoSansArabic-Regular", "Arabic", "Arab", ARABIC, "rtl", 110),
    ("NotoSansArabic-Bold", "Arabic", "Arab", ARABIC, "rtl", 20),
    ("NotoSansHebrew-Regular", "Hebrew", "Hebr", HEBREW, "rtl", 50),
    ("LiberationSans-Regular", "Hebrew", "Hebr", HEBREW, "rtl", 30),
    ("NotoSansThai-Regular", "Thai", "Thai", THAI, "ltr", 60),
    ("Inter-Regular", "Latin", "Latn", LATIN, "ltr", 40),
    ("LiberationSerif-Regular", "Latin", "Latn", LATIN, "ltr", 20),
]


def word(script, letters, marks):
    if script == "Arabic" and random.random() < 0.3:
        return [ord(c) for c in " ".join(random.choice(WORDS) for _ in range(random.randint(1, 3)))]
    out = []
    for _ in range(random.randint(1, 9)):
        out.append(random.choice(letters))
        while random.random() < 0.3:
            out.append(random.choice(marks))
        r = random.random()
        if r < 0.06:
            out.append(32)
        elif r < 0.09:
            out.append(random.choice([0x200C, 0x200D]))
        elif r < 0.11:
            out.append(random.choice([ord("("), ord(")"), ord("."), ord("1")]))
    # A joiner before the Thai vowel AM means nothing. HarfBuzz leaves its
    # ring where the pen is then, and we put it on the letter before.
    return [c for i, c in enumerate(out) if c not in (0x200C, 0x200D) or out[i + 1:i + 2] != [0xE33]]


def main():
    ask = argparse.ArgumentParser()
    ask.add_argument("--seed", type=int, default=1)
    ask.add_argument("--times", type=int, default=1, help="so many times as many words")
    options = ask.parse_args()
    random.seed(options.seed)
    for name, script, tag, (letters, marks), direction, many in WANTED:
        font = hb.Font(hb.Face(hb.Blob.from_file_path(FONTS + name + ".ttf")))
        space = font.get_nominal_glyph(32)
        for _ in range(many * options.times):
            text = word(script, letters, marks)
            buffer = hb.Buffer()
            buffer.add_codepoints(text)
            buffer.script, buffer.direction, buffer.language = tag, direction, "en"
            # tools/draw leaves these out for Latin: see STAGES_PLAIN
            plain = dict.fromkeys(["liga", "clig", "calt", "rclt"], False)
            hb.shape(font, buffer, plain if script == "Latin" else {})
            out = []
            for info, pos in zip(buffer.glyph_infos, buffer.glyph_positions):
                # it leaves a space without width for what is not to be seen
                if info.codepoint == space and pos.x_advance == 0:
                    continue
                out.append(f"{info.codepoint},{info.cluster},{pos.x_advance},{pos.x_offset},{pos.y_offset}")
            print(name, script, ",".join(f"{c:x}" for c in text), *out)


main()
