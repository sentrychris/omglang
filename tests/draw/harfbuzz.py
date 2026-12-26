#!/usr/bin/env python3
"""Makes tests/draw/shapes.txt: made-up words of several scripts, and which
outlines HarfBuzz takes for them and where it puts them.

    pip install uharfbuzz
    python3 tests/draw/harfbuzz.py > tests/draw/shapes.txt
    python3 tests/draw/harfbuzz.py --seed 5 --times 100 > more.txt
    draw_test FOLDER --shapes more.txt

With --emoji and Unicode's emoji-test.txt it makes tests/draw/emoji.txt from
every N-th line of that: the characters, and the outline of our font for
emoji, or "letter" for what is to be drawn like a letter.

    python3 tests/draw/harfbuzz.py --emoji emoji-test.txt --every 16 > tests/draw/emoji.txt

A line is: font, script as Unicode calls it, the characters, and for each
outline from left to right "outline,character,width,x,y" in font units.
"""

import argparse
import os
import random
import unicodedata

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

# Scripts that are written in syllables, or whose letters join: font, script,
# its tag, where its characters are, how many words.
SYLLABLES = [
    ("NotoSansDevanagari-Regular", "Devanagari", "Deva", (0x900, 0x97F), 40),
    ("NotoSansDevanagari-Bold", "Devanagari", "Deva", (0x900, 0x97F), 10),
    ("NotoSansBengali-Regular", "Bengali", "Beng", (0x980, 0x9FE), 30),
    ("NotoSansGurmukhi-Regular", "Gurmukhi", "Guru", (0xA00, 0xA76), 20),
    ("NotoSansGujarati-Regular", "Gujarati", "Gujr", (0xA80, 0xAFF), 20),
    ("NotoSansOriya-Regular", "Oriya", "Orya", (0xB00, 0xB77), 20),
    ("NotoSansTamil-Regular", "Tamil", "Taml", (0xB80, 0xBFA), 20),
    ("NotoSansTelugu-Regular", "Telugu", "Telu", (0xC00, 0xC7F), 20),
    ("NotoSansKannada-Regular", "Kannada", "Knda", (0xC80, 0xCF2), 20),
    ("NotoSansMalayalam-Regular", "Malayalam", "Mlym", (0xD00, 0xD7F), 30),
    ("NotoSansSinhala-Regular", "Sinhala", "Sinh", (0xD80, 0xDF4), 20),
    ("NotoSansLao-Regular", "Lao", "Laoo", (0xE80, 0xEDF), 10),
    ("NotoSerifTibetan-Regular", "Tibetan", "Tibt", (0xF00, 0xFDA), 20),
    ("NotoSansMyanmar-Regular", "Myanmar", "Mymr", (0x1000, 0x109F), 40),
    ("NotoSansEthiopic-Regular", "Ethiopic", "Ethi", (0x1200, 0x137C), 5),
    ("NotoSansKhmer-Regular", "Khmer", "Khmr", (0x1780, 0x17F9), 40),
    ("NotoSansTifinagh-Regular", "Tifinagh", "Tfng", (0x2D30, 0x2D7F), 10),
    ("NotoSansJavanese-Regular", "Javanese", "Java", (0xA980, 0xA9DF), 20),
    ("NotoSansMeeteiMayek-Regular", "Meetei_Mayek", "Mtei", (0xABC0, 0xABF9), 10),
    ("NotoSansSyriac-Regular", "Syriac", "Syrc", (0x700, 0x74F), 20),
    ("NotoSansThaana-Regular", "Thaana", "Thaa", (0x780, 0x7B1), 10),
    ("NotoSansNKo-Regular", "Nko", "Nkoo", (0x7C0, 0x7FF), 15),
    ("NotoSansAdlam-Regular", "Adlam", "Adlm", (0x1E900, 0x1E95F), 10),
]
FROM_RIGHT = ("Syriac", "Thaana", "Nko", "Adlam")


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
    return ring_after_letter(out)


def ring_after_letter(out):
    """A joiner before the vowel AM of Thai and Lao means nothing. HarfBuzz
    leaves its ring where the pen is then, and we put it on the letter before."""
    return [c for i, c in enumerate(out) if c not in (0x200C, 0x200D) or out[i + 1:i + 2] not in ([0xE33], [0xEB3])]


def kinds(first, last):
    """The characters of a script by what they do in a syllable."""
    out = {"letter": [], "vowel": [], "stack": [], "sign": [], "all": []}
    for c in range(first, last + 1):
        name = unicodedata.name(chr(c), "")
        # characters of a later Unicode than that of tools/draw are left out
        if not name or c in (0xC5C, 0xCDC, 0x1C89):
            continue
        out["all"].append(c)
        if unicodedata.category(chr(c))[0] == "L":
            out["letter"].append(c)
        elif name.endswith(("VIRAMA", "COENG", "PANGKON", "HALANTA")):
            out["stack"].append(c)
        elif "VOWEL SIGN" in name:
            out["vowel"].append(c)
        elif unicodedata.category(chr(c))[0] == "M":
            out["sign"].append(c)
    return out


def syllables(of):
    out = []

    def add(chance, kind):
        if of[kind] and random.random() < chance:
            out.append(random.choice(of[kind]))

    for _ in range(random.randint(1, 3)):
        if random.random() < 0.1:
            # anything, in any order
            out += random.choices(of["all"] + [0x200C, 0x200D, 0x25CC, 32], k=random.randint(1, 4))
            continue
        add(1, "letter")
        while of["stack"] and random.random() < 0.4:
            add(1, "stack")
            if random.random() < 0.1:
                out.append(random.choice([0x200C, 0x200D]))
            add(0.95, "letter")
        add(0.2, "sign")
        add(0.55, "vowel")
        add(0.08, "vowel")
        add(0.2, "sign")
        if random.random() < 0.08:
            out.append(32)
    return out


def main():
    ask = argparse.ArgumentParser()
    ask.add_argument("--seed", type=int, default=1)
    ask.add_argument("--times", type=int, default=1, help="so many times as many words")
    ask.add_argument("--emoji", help="Unicode's emoji-test.txt")
    ask.add_argument("--every", type=int, default=1, help="only some of its lines")
    options = ask.parse_args()
    if options.emoji:
        return emoji(options.emoji, options.every)
    random.seed(options.seed)
    for name, script, tag, (letters, marks), direction, many in WANTED:
        words = [word(script, letters, marks) for _ in range(many * options.times)]
        shape(name, script, tag, direction, words)
    for name, script, tag, (first, last), many in SYLLABLES:
        of = kinds(first, last)
        words = [ring_after_letter(syllables(of)) for _ in range(many * options.times)]
        shape(name, script, tag, "rtl" if script in FROM_RIGHT else "ltr", words)


def emoji(path, every):
    font = hb.Font(hb.Face(hb.Blob.from_file_path(FONTS + "Twemoji.ttf")))
    rows = [line.split("#")[0].split(";") for line in open(path, encoding="utf-8") if ";" in line and line[0] != "#"]
    for chars, kind in rows[::every]:
        text = [int(c, 16) for c in chars.split()]
        if kind.strip() == "unqualified" and len(text) == 1:
            # but for the wavy dash, which no other font of ours has
            if text != [0x3030]:
                print(f"{text[0]:x} letter")
            continue
        buffer = hb.Buffer()
        buffer.add_codepoints(text)
        buffer.guess_segment_properties()
        hb.shape(font, buffer, {})
        shown = [str(i.codepoint) for i, p in zip(buffer.glyph_infos, buffer.glyph_positions) if p.x_advance != 0]
        print(",".join(f"{c:x}" for c in text), *shown)


def shape(name, script, tag, direction, words):
    font = hb.Font(hb.Face(hb.Blob.from_file_path(FONTS + name + ".ttf")))
    space = font.get_nominal_glyph(32)
    for text in words:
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
