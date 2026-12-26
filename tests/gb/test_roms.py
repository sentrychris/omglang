#!/usr/bin/env python3
"""Runs the free Game Boy test ROMs and says how many of them pass.

    tests/gb/test_roms.py ROMS [WORDS]

ROMS is the unpacked collection https://github.com/c-sp/game-boy-test-roms
(it is not part of this repository: its parts have licences of their own).
With WORDS, a regular expression, only the tests whose group or path fits it
run. The failed ones are written to fails.txt, beside the pictures that were
drawn, in $GB_TEST_OUT or gb-test-roms in the directory for temporary files.

$OMG builds the player (bin/omg otherwise). With $CC_FLAGS the player is built
through C instead, which is several times as fast:

    CC_FLAGS="-O2" tests/gb/test_roms.py ~/roms

Needs python3 with Pillow and numpy.
The models that are judged are the Game Boy (DMG, chip C) and the Game Boy
Color (CGB, chip C); tests for other models only are left out.
"""
import collections
import os
import re
import shlex
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

AS_IT_SAYS, DMG, CGB = 0, 1, 2
HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent


class Test:
    """One ROM on one model, and how it says that it passed."""

    def __init__(self, group, rom, frames, model, judge, want=None, picture="", keys=""):
        self.group, self.rom, self.frames, self.model = group, rom, frames, model
        self.judge, self.want, self.picture, self.keys = judge, want, picture, keys


# --- How a test says that it passed ------------------------------------------

def by_registers(test, answer, _):
    return answer.verdict == "pass", answer.verdict


def by_ff82(test, answer, _):
    return answer.ff82 == "1", "0xFF82 is " + answer.ff82


def by_text(test, answer, _):
    text = answer.serial + " " + answer.memory
    return "Passed" in text or answer.memory.startswith("[0]"), text[-90:].strip()


def read_picture(path):
    return np.asarray(Image.open(path).convert("RGB")).astype(int)


def shades(picture):
    """Numbers the greys of a picture from dark to light."""
    light = picture.sum(2)
    return np.searchsorted(np.unique(light), light)


def by_picture(test, answer, _):
    ours, want = read_picture(test.picture), read_picture(test.want)
    if ours.shape != want.shape:
        return False, "another size"
    grey = (want[..., 0] == want[..., 1]).all() and (want[..., 1] == want[..., 2]).all()
    if test.group.startswith("gambatte") and not grey:
        # Those pictures mix the colours the way that emulator shows them.
        r, g, b = (ours[..., i] >> 3 for i in range(3))
        ours = np.stack([(r * 13 + g * 2 + b) >> 1, (g * 3 + b) << 1, (r * 3 + g * 2 + b * 11) >> 1], 2)
    if grey and len(np.unique(want.sum(2))) <= 4:
        same = shades(ours) == shades(want)
        if len(np.unique(ours.sum(2))) != len(np.unique(want.sum(2))):
            same = ours.sum(2) // 200 == want.sum(2) // 200
    else:
        same = np.abs(ours - want).max(2) <= 8
    return same.mean() >= 0.9999, "%.1f%% of the picture" % (same.mean() * 100)


def by_figures(test, answer, font):
    *rows, swing = map(int, answer.tiles.split(","))
    if test.want.startswith("audio"):
        return (swing > 200) == (test.want[-1] == "1"), "want %s, sound moves by %d" % (test.want, swing)
    got = "".join(font.get(tuple(rows[i:i + 8]), ".") for i in range(0, 128, 8))
    return got.startswith(test.want), "want %s, got %s" % (test.want, got.rstrip("."))


def learn_font(tests, answers):
    """Which figure each square of a gambatte test shows: what most tests that
    want a figure show in its place."""
    votes = collections.defaultdict(collections.Counter)
    for test, answer in zip(tests, answers):
        if test.judge is by_figures and answer and not test.want.startswith("audio"):
            rows = list(map(int, answer.tiles.split(",")))
            for i, figure in enumerate(test.want):
                votes[figure][tuple(rows[i * 8:i * 8 + 8])] += 1
    return {seen.most_common(1)[0][0]: figure for figure, seen in votes.items()}


# --- What there is to run ----------------------------------------------------

def find_tests(roms):
    tests = []

    def add(*args, **more):
        tests.append(Test(*args, **more))

    def add_picture(group, rom, want, frames, model, keys=""):
        rom, want = roms / rom, roms / want
        if rom.exists() and want.exists():
            add(group, rom, frames, model, by_picture, want=want, picture=True, keys=keys)

    def files(pattern):
        return sorted(p for p in roms.glob(pattern) if p.suffix in (".gb", ".gbc"))

    for rom in files("mooneye-test-suite/**/*"):
        name, path = rom.stem, str(rom)
        if re.search("manual-only|utils|madness", path) or re.search(r"-(dmg0|mgb|sgb|sgb2|S|cgb0|A)$", name):
            continue
        colour_only = "/misc/" in path or re.search(r"-(cgb\w*|C)$", name)
        if not colour_only:
            add("mooneye-dmg", rom, 900, DMG, by_registers)
        if colour_only or not re.search(r"-(dmg\w*|G|GS|S|sgb)$", name):
            add("mooneye-cgb", rom, 900, CGB, by_registers)
    for rom in files("same-suite/**/*"):
        add("same-suite", rom, 300, AS_IT_SAYS, by_registers)
    for rom in files("gbmicrotest/*"):
        add("gbmicrotest", rom, 30, DMG, by_ff82)

    for rom in files("age-test-roms/**/*"):
        if "ncm" in rom.stem:
            continue
        pictures = sorted(rom.parent.glob(rom.stem + "*.png"))
        for want in pictures:
            if "ncm" in want.name or re.search("cgbD?E", want.name):
                continue
            if "dmg" in want.name:
                add_picture("age-picture", rom, want, 60, DMG)
            elif "cgb" in want.name:
                add_picture("age-picture", rom, want, 60, AS_IT_SAYS)
        if not pictures and "dmgC" in rom.stem:
            add("age-dmg", rom, 300, DMG, by_registers)
        if not pictures and "cgb" in rom.stem and "cgbE" not in rom.stem:
            add("age-cgb", rom, 300, AS_IT_SAYS, by_registers)

    for folder, frames, model in (
            ("cpu_instrs/individual", 2000, AS_IT_SAYS), ("mem_timing/individual", 300, AS_IT_SAYS),
            ("mem_timing-2/rom_singles", 400, AS_IT_SAYS), ("dmg_sound/rom_singles", 1500, DMG),
            ("cgb_sound/rom_singles", 1500, AS_IT_SAYS), ("oam_bug/rom_singles", 1500, DMG)):
        for rom in files("blargg/" + folder + "/*"):
            add("blargg-" + folder.split("/")[0], rom, frames, model, by_text)
    for rom in files("blargg/instr_timing/*"):
        add("blargg-other", rom, 300, AS_IT_SAYS, by_text)
    # These two only write on the screen.
    for name, picture, model in (("halt_bug", "halt_bug-dmg-cgb", DMG), ("halt_bug", "halt_bug-dmg-cgb", AS_IT_SAYS),
                                 ("interrupt_time/interrupt_time", "interrupt_time/interrupt_time-dmg", DMG),
                                 ("interrupt_time/interrupt_time", "interrupt_time/interrupt_time-cgb", AS_IT_SAYS)):
        add_picture("blargg-other", "blargg/%s.gb" % name, "blargg/%s.png" % picture, 300, model)

    add_picture("acid", "dmg-acid2/dmg-acid2.gb", "dmg-acid2/dmg-acid2-dmg.png", 60, DMG)
    add_picture("acid", "cgb-acid2/cgb-acid2.gbc", "cgb-acid2/cgb-acid2.png", 60, AS_IT_SAYS)
    add_picture("acid", "cgb-acid-hell/cgb-acid-hell.gbc", "cgb-acid-hell/cgb-acid-hell.png", 60, AS_IT_SAYS)
    for rom in files("mealybug-tearoom-tests/ppu/*"):
        add_picture("mealybug-dmg", rom, rom.with_name(rom.stem + "_dmg_blob.png"), 60, DMG)
        if rom.read_bytes()[0x143] & 0x80:
            add_picture("mealybug-cgb", rom, rom.with_name(rom.stem + "_cgb_c.png"), 60, AS_IT_SAYS)
    add_picture("mbc3-tester", "mbc3-tester/mbc3-tester.gb", "mbc3-tester/mbc3-tester-dmg.png", 200, DMG)
    for keys, name, frames in (("A", "basic-tests", 1100), ("DA", "range-tests", 800), ("DDA", "sub-second-writes", 1900)):
        add_picture("rtc3test", "rtc3test/rtc3test.gb", "rtc3test/rtc3test-%s-dmg.png" % name, frames, DMG, keys)
    add_picture("bully", "bully/bully.gb", "bully/bully.png", 200, DMG)
    add_picture("strikethrough", "strikethrough/strikethrough.gb", "strikethrough/strikethrough-dmg.png", 60, DMG)
    for name in ("lycscx", "lycscy"):
        folder = "scribbltests/" + name + "/"
        add_picture("scribbltests", folder + name + ".gb", folder + name + "-cgb-dmg.png", 60, DMG)
    for rom in files("turtle-tests/*/*"):
        add_picture("turtle-tests", rom, rom.with_suffix(".png"), 60, DMG)
    add_picture("little-things", "little-things-gb/firstwhite.gb", "little-things-gb/firstwhite-dmg-cgb.png", 60, DMG)
    add_picture("little-things", "little-things-gb/tellinglys.gb", "little-things-gb/tellinglys-dmg.png", 700, DMG,
                "RLUDABES")

    for rom in files("gambatte/**/*"):
        colour = rom.read_bytes()[0x143] & 0x80
        for model, name in ((DMG, "dmg08"), (CGB, "cgb04c")):
            if re.search("x" + name + "|" + name + "_xout", rom.stem):
                continue
            group = "gambatte-" + name[:3] if model == DMG or colour else "gambatte-dmg-on-cgb"
            figures = "out(audio[01]|[0-9A-F]+)"
            says = (re.search(r"(?:_|^)(?:dmg08_|cgb04c_)*" + name + "_(?:cgb04c_)?" + figures, rom.stem)
                    or re.search(name + r"\w*?_" + figures, rom.stem))
            if says:
                add(group, rom, 16, model, by_figures, want=says.group(1), picture="tiles")
                continue
            for end in ("_" + name, "_dmg08_cgb04c", "_cgb04c_dmg08"):
                want = rom.with_name(rom.stem + end + ".png")
                if want.exists():
                    add_picture(group, rom, want, 16, model)
                    break
    return tests


# --- Building and running ----------------------------------------------------

def build(out):
    player, source = out / "test_roms", HERE / "test_roms.omg"
    omg = os.environ.get("OMG", str(REPO / "bin" / "omg"))
    if "CC_FLAGS" in os.environ:
        subprocess.run([omg, "--emit-c", source, out / "test_roms.c"], check=True, stdout=subprocess.DEVNULL)
        subprocess.run([os.environ.get("CC", "cc"), *shlex.split(os.environ["CC_FLAGS"]), "-w",
                        "-I", REPO / "bin", "-o", player, out / "test_roms.c", "-lm"], check=True)
    else:
        subprocess.run([omg, "--build", source, player], check=True, stdout=subprocess.DEVNULL)
    return player


Answer = collections.namedtuple("Answer", "verdict ff82 serial memory tiles")


def run(player, tests, out):
    """Plays the tests with a player for each processor; an answer for each."""
    parts, running = os.cpu_count() or 1, []
    for i, test in enumerate(tests):
        if test.picture is True:
            test.picture = str(out / ("%d.ppm" % i))
    for part in range(parts):
        todo = out / ("list%d" % part)
        todo.write_text("".join("%s;%d;%d;%s;%s\n" % (t.rom, t.frames, t.model, t.picture, t.keys)
                                for t in tests[part::parts]))
        running.append(subprocess.Popen([player, todo], stdout=subprocess.PIPE, text=True, errors="replace"))
    answers = [None] * len(tests)
    for part, player in enumerate(running):
        for k, line in enumerate(player.communicate()[0].splitlines()):
            answers[part + k * parts] = Answer(*line.split(";"))
    return answers


def main():
    if len(sys.argv) < 2 or not Path(sys.argv[1]).is_dir():
        sys.exit(__doc__)
    out = Path(os.environ.get("GB_TEST_OUT", Path(tempfile.gettempdir()) / "gb-test-roms")).resolve()
    out.mkdir(parents=True, exist_ok=True)
    tests = find_tests(Path(sys.argv[1]).resolve())
    if len(sys.argv) > 2:
        tests = [t for t in tests if re.search(sys.argv[2], t.group + " " + str(t.rom))]
    if not tests:
        sys.exit("no tests found in " + sys.argv[1])
    answers = run(build(out), tests, out)
    font = learn_font(tests, answers)
    counts, fails = collections.OrderedDict(), []
    for test, answer in zip(tests, answers):
        passed, why = test.judge(test, answer, font) if answer else (False, "the player stopped")
        count = counts.setdefault(test.group, [0, 0])
        count[0] += passed
        count[1] += 1
        if not passed:
            fails.append("%s  %s  %s\n" % (test.group, test.rom, why))
    (out / "fails.txt").write_text("".join(fails))
    for group, (passed, total) in counts.items():
        print("%-22s %5d of %d" % (group, passed, total))
    print("%-22s %5d of %d" % ("all", len(tests) - len(fails), len(tests)))


main()
