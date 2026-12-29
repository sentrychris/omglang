#!/usr/bin/env python3
"""Presentations through LibreOffice and through tools/apps/slides.

    python3 tests/slides/compare.py drawn FILE...       # our slides beside those of LibreOffice
    python3 tests/slides/compare.py again MODE FILE...  # written again: do they still look the same to us
    python3 tests/slides/compare.py open MODE FILE...   # and to LibreOffice (after `again MODE`)
    python3 tests/slides/compare.py whole MODE          # are they whole: parts, relations, types, numbers of shapes

MODE is one of again.omg. Everything comes into the folder COMPARE_IN, or ./compare-slides: PDF files, slides
as pictures, and a table of how far each file is apart, 0 to 255 for a pixel of a picture made smaller, so
that a letter that is a pixel off counts for little. This is not a test that passes or fails. Needs LibreOffice,
pdftoppm and Pillow; `whole` needs python-pptx. Files of the same name in two folders get in each other's way.
"""
import collections, concurrent.futures, glob, os, posixpath, shutil, subprocess, sys, zipfile
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
WORK = os.path.abspath(os.environ.get("COMPARE_IN", "compare-slides"))
ENV = dict(os.environ, OMG_FONTS=os.path.join(ROOT, "tools/draw/fonts"), OMG_LANGUAGE="en")
JOBS = os.cpu_count() or 1
WIDE = 640


def parts(items, most=12):
    k = max(1, min(most, len(items) // (JOBS * 3)))
    return [items[i : i + k] for i in range(0, len(items), k)]


def many(fn, items):
    with concurrent.futures.ThreadPoolExecutor(JOBS) as pool:
        return list(pool.map(fn, items))


def program(name):
    to = os.path.join(WORK, name)
    subprocess.run([os.path.join(ROOT, "bin/omg"), "--build", os.path.join(HERE, name + ".omg"), to], check=True, stdout=subprocess.DEVNULL)
    return to


def to_pdf(files, folder):
    """NAME.pdf for each NAME, those that are not there yet"""
    os.makedirs(folder, exist_ok=True)
    left = [f for f in files if not os.path.exists(f"{folder}/{os.path.basename(f)}.pdf")]

    def some(job):
        k, group = job
        there = f"{folder}/in-{k}"
        os.makedirs(there, exist_ok=True)
        # names that differ only by their end would meet
        for f in group:
            shutil.copy(f, f"{there}/{os.path.basename(f)}{os.path.splitext(f)[1]}")
        call = ["soffice", f"-env:UserInstallation=file://{WORK}/user-{k}", "--headless", "--convert-to", "pdf", "--outdir", folder]
        try:
            subprocess.run(call + glob.glob(glob.escape(there) + "/*"), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60 + 20 * len(group))
        except subprocess.TimeoutExpired:
            pass
        shutil.rmtree(there)

    many(some, enumerate(left[k::JOBS] for k in range(JOBS) if left[k::JOBS]))


def shots(pdf, folder):
    os.makedirs(folder, exist_ok=True)
    if not glob.glob(glob.escape(folder) + "/lo-*.png") and os.path.exists(pdf):
        subprocess.run(["pdftoppm", "-r", "60", "-scale-to-x", str(WIDE), "-scale-to-y", "-1", "-l", "12", "-png", pdf, folder + "/lo"], stderr=subprocess.DEVNULL)
    return sorted(glob.glob(glob.escape(folder) + "/lo-*.png"))


def apart(a, b, sheet=None):
    from PIL import Image, ImageChops

    worst, rows = 0, []
    for x, y in zip(a[:12], b[:12]):
        x, y = Image.open(x).convert("RGB"), Image.open(y).convert("RGB")
        y = y if y.size == x.size else y.resize(x.size)
        small = (x.width // 8, max(1, x.height // 8))
        diff = ImageChops.difference(x.resize(small, Image.BOX), y.resize(small, Image.BOX)).convert("L")
        worst = max(worst, sum(diff.tobytes()) / (small[0] * small[1]))
        rows.append((x, y))
    if sheet and rows:
        out = Image.new("RGB", (WIDE * 2 + 8, sum(x.height + 8 for x, _ in rows)), "red")
        at = 0
        for x, y in rows:
            out.paste(x, (0, at))
            out.paste(y, (WIDE + 8, at))
            at += x.height + 8
        out.save(sheet)
    return worst


def table(name, rows):
    rows.sort(reverse=True)
    with open(f"{WORK}/{name}.txt", "w") as f:
        f.writelines("%8.3f %s\n" % r for r in rows)
    v = [r[0] for r in rows]
    print(f"{name}: {len(v)} files; below 0.1: {sum(x < 0.1 for x in v)}, below 1: {sum(x < 1 for x in v)}, below 2: {sum(x < 2 for x in v)}, below 5: {sum(x < 5 for x in v)}")
    print("".join("%8.3f %s\n" % r for r in rows[:25]), end="")


def drawn(files):
    look = program("look")
    to_pdf(files, WORK + "/pdf")

    def one(f):
        name = os.path.basename(f)
        theirs = shots(f"{WORK}/pdf/{name}.pdf", f"{WORK}/pictures/{name}")
        for o in glob.glob(f"{glob.escape(WORK)}/pictures/{glob.escape(name)}/our-*.png"):
            os.remove(o)
        r = subprocess.run([look, "-o", f"{WORK}/pictures/{name}/our", f], capture_output=True, text=True, timeout=170, env=ENV)
        ours = sorted(glob.glob(f"{glob.escape(WORK)}/pictures/{glob.escape(name)}/our-*.png"), key=lambda p: int(p.rsplit("-", 1)[1][:-4]))
        if not ours or not theirs:
            return (999.0, f"{name} {len(theirs)}/{len(ours)} {(r.stdout + r.stderr).strip()[-160:]}")
        return (apart(theirs, ours, f"{WORK}/pictures/{name}.png"), f"{name} {len(theirs)}/{len(ours)}")

    table("drawn", many(one, files))


def again(mode, files):
    program_ = program("again")
    os.makedirs(f"{WORK}/again-{mode}", exist_ok=True)
    out = "".join(many(lambda some: subprocess.run([program_, mode, f"{WORK}/again-{mode}", *some], capture_output=True, text=True, env=ENV).stdout, parts(files)))
    table("again-" + mode, [(float(l.split(" ", 1)[0]), l.split(" ", 1)[1]) for l in out.splitlines() if l])


def opened(mode, files):
    to_pdf(files, WORK + "/pdf")
    there = f"{WORK}/again-{mode}"
    shutil.rmtree(there + "-pdf", ignore_errors=True)
    to_pdf([f for f in (f"{there}/{os.path.basename(f)}" for f in files) if os.path.exists(f)], there + "-pdf")

    def one(f):
        name = os.path.basename(f)
        a = shots(f"{WORK}/pdf/{name}.pdf", f"{WORK}/pictures/{name}")
        b = shots(f"{there}-pdf/{name}.pdf", f"{there}-pdf/{name}")
        return (apart(a, b) if a and len(a) == len(b) else 998.0, f"{name} {len(a)}/{len(b)}")

    table("open-" + mode, many(one, files))


def whole(mode):
    from pptx import Presentation

    found = collections.defaultdict(list)
    names = sorted(glob.glob(f"{glob.escape(WORK)}/again-{mode}/*"))
    for f in names:
        say = lambda what, more="": found[what].append(f"{os.path.basename(f)} {more}"[:200])
        z = zipfile.ZipFile(f)
        have = z.namelist()
        low = {n.lower() for n in have}
        if len(low) != len(have):
            say("a part twice")
        ends, types = {"xml"}, set()
        for e in ET.fromstring(z.read("[Content_Types].xml")):
            if e.tag.endswith("Default"):
                ends.add(e.get("Extension").lower())
            else:
                types.add(e.get("PartName").lower()[1:])
        for n in have:
            if n.endswith("/") or n == "[Content_Types].xml":
                continue
            if n.lower() not in types and n.rsplit(".", 1)[-1].lower() not in ends:
                say("no type", n)
            if not n.endswith((".xml", ".rels")):
                continue
            try:
                t = ET.fromstring(z.read(n))
            except ET.ParseError as e:
                say("XML", f"{n} {e}")
                continue
            if n.endswith(".rels"):
                folder = posixpath.dirname(posixpath.dirname(n))
                if len({e.get("Id") for e in t}) != len(t):
                    say("a relation twice", n)
                for e in t:
                    to = e.get("Target").split("#")[0]
                    if e.get("TargetMode") != "External" and to and posixpath.normpath(posixpath.join("/" + folder, to)).lower()[1:] not in low:
                        say("leads to nothing", f"{n} {to}")
                continue
            rels = posixpath.join(posixpath.dirname(n), "_rels", posixpath.basename(n) + ".rels")
            ids = {e.get("Id") for e in ET.fromstring(z.read(rels))} if rels in have else set()
            for e in t.iter():
                for k, v in e.attrib.items():
                    if "officeDocument/2006/relationships}" in k and v and v not in ids:
                        say("an unknown relation", f"{n} {v}")
            if n.startswith("ppt/slide"):
                numbers = collections.Counter(e.get("id") for e in t.iter("{http://schemas.openxmlformats.org/presentationml/2006/main}cNvPr"))
                if numbers and max(numbers.values()) > 1:
                    say("a number of a shape twice", n)
        try:
            for s in Presentation(f).slides:
                [h.shape_type for h in s.shapes], s.slide_layout.name, s.has_notes_slide and s.notes_slide.notes_text_frame
        except NotImplementedError:
            pass
        except Exception as e:
            say("python-pptx", f"{type(e).__name__} {e}")
    print(f"whole-{mode}: {len(names)} files, {sum(len(v) for v in found.values())} complaints")
    for k, v in found.items():
        print(f"  {k}: {len(v)}", *v[:5], sep="\n      ")


if __name__ == "__main__":
    os.makedirs(WORK, exist_ok=True)
    what, rest = (sys.argv[1], sys.argv[2:]) if len(sys.argv) > 1 else ("", [])
    if what == "drawn" and rest:
        drawn(rest)
    elif what in ("again", "open") and len(rest) > 1:
        (again if what == "again" else opened)(rest[0], rest[1:])
    elif what == "whole" and rest:
        whole(rest[0])
    else:
        sys.exit(__doc__)
