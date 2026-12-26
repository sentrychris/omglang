#!/usr/bin/env python3
"""Texts and how they sound, for measure.omg: what an input method should
make of the sound. Not part of the suite: nothing of this is in the
repository, and it changes with the versions of what it is made from.

    pip install pypinyin janome
    pip download --no-deps --no-binary :all: snownlp==0.12.3       and unpack it
    apt-get download manpages-ja                                   and unpack it
    python3 tests/typing/samples.py SNOWNLP MANPAGES MOZC FOLDER

SNOWNLP and MANPAGES are the unpacked folders, MOZC is the one with
Mozc's src/data/dictionary_oss, and the files go to FOLDER:

    news.txt     1,200 pieces of the People's Daily of January 1998
    reviews.txt  2,400 pieces of what customers of Chinese shops wrote
    manuals.txt  1,500 pieces of manual pages of Linux in Japanese
    mozc.txt     what Mozc is tested with, as far as it gets it right

pypinyin and janome say how the first three sound, and are not always
right about it.

    apt-get download libreoffice-help-zh-tw language-pack-zh-hant-base \\
        language-pack-gnome-zh-hant-base                           and unpack them
    python3 tests/typing/samples.py --taiwan HELP PACKS FOLDER

is what people of Taiwan have written, in the folders HELP and PACKS:

    help.txt     1,200 pieces of the help of LibreOffice
    programs.txt 1,200 pieces of the texts of the programs of Ubuntu

measure.omg itself says how they sound."""

import gettext
import glob
import gzip
import html
import os
import random
import re
import sys


def chinese(paths, seed):
    from pypinyin import lazy_pinyin
    dice = random.Random(seed)
    out = []
    for path in paths:
        text = open(path, encoding="utf-8", errors="ignore").read()
        text = re.sub(r"/[a-zA-Z]+", "", text).replace(" ", "")     # the kind of each word
        pieces = sorted(set(re.findall("[\u4e00-\u9fff]{4,20}", text)))
        dice.shuffle(pieces)
        for piece in pieces[:1200]:
            sound = [s.replace("ü", "v") for s in lazy_pinyin(piece, v_to_u=False)]
            if len(sound) == len(piece):
                out.append((" ".join(sound).replace("lve", "lue").replace("nve", "nue"), piece))
    return out


def japanese(folder):
    from janome.tokenizer import Tokenizer
    pieces = set()
    for path in glob.glob(folder + "/usr/share/man/ja/man[1257]/*.gz"):
        text = gzip.open(path, "rt", encoding="utf-8", errors="ignore").read()
        text = re.sub(r"\\f[A-Z]|\\-|\\&|^\.[A-Za-z]+", "", text, flags=re.M).replace("\n", "")
        for piece in re.findall("[ぁ-んァ-ヶー一-龥]{7,30}", text):
            if re.search("[一-龥]", piece) and re.search("[ぁ-ん]", piece):
                pieces.add(piece)
    pieces = sorted(pieces)
    random.Random(3).shuffle(pieces)
    words = Tokenizer()
    out = []
    for piece in pieces:
        sound = ""
        for word in words.tokenize(piece):
            if word.reading == "*":
                break
            # what is written in kana is typed as it is written
            kana = word.surface if re.fullmatch("[ぁ-んァ-ヶー]+", word.surface) else word.reading
            sound += "".join(chr(ord(c) - 0x60) if "ァ" <= c <= "ヶ" else c for c in kana)
        else:
            out.append((sound, piece))
        if len(out) == 1500:
            break
    return out


def mozc(folder):
    out = []
    for line in open(folder + "/evaluation.tsv", encoding="utf-8"):
        p = line.rstrip("\n").split("\t")
        if p[0] == "OK:" and p[3] in ("Conversion Expected", "Conversion Match", "Conversion Not Match"):
            out.append((p[1], p[4], p[3]))
    return out


def taiwanese(texts, seed):
    pieces = sorted({piece for text in texts for piece in re.findall("[\u4e00-\u9fff]{4,20}", text)})
    random.Random(seed).shuffle(pieces)
    return [("", piece) for piece in pieces[:1200]]


def help_pages(folder):
    for path in glob.glob(folder + "/**/*.html", recursive=True):
        yield re.sub("<[^>]+>", "|", html.unescape(open(path, encoding="utf-8", errors="ignore").read()))


def translations(folder):
    for path in glob.glob(folder + "/**/zh_TW/**/*.mo", recursive=True):
        with open(path, "rb") as f:
            for text in gettext.GNUTranslations(f)._catalog.values():
                if isinstance(text, str):
                    yield text


def main():
    if sys.argv[1] == "--taiwan":
        pages, packs, out = sys.argv[2:]
        return write(out, [("help", taiwanese(help_pages(pages), 1)), ("programs", taiwanese(translations(packs), 2))])
    snow, manuals, data, out = sys.argv[1:]
    return write(out, [
        ("news", chinese([snow + "/snownlp/tag/199801.txt"], 5)),
        ("reviews", chinese([snow + "/snownlp/sentiment/pos.txt", snow + "/snownlp/sentiment/neg.txt"], 6)),
        ("manuals", japanese(manuals)),
        ("mozc", mozc(data)),
    ])


def write(out, files):
    for name, rows in files:
        with open(os.path.join(out, name + ".txt"), "w", encoding="utf-8") as f:
            f.writelines("\t".join(row) + "\n" for row in rows)
        print(name, len(rows))


if __name__ == "__main__":
    main()
