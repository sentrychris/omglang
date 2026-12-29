#!/usr/bin/env python3
"""The same documents through LibreOffice and through the word processor of OMG OS.

    python3 tests/writer/compare.py CONVERT FILE...        # a line for each document
    python3 tests/writer/compare.py -v CONVERT FILE...     # and the first words that stand elsewhere

CONVERT is tools/apps/writer/convert.omg, built. What is compared is where every word stands: on
which page, in which line, and how many points apart. The PDF files of LibreOffice are kept in
the folder COMPARE_IN, or a new one. Needs LibreOffice (soffice) and pdfminer.six. This is not a
test that passes or fails: two programs that lay out text never agree everywhere, and Word is
a third one.
"""
import concurrent.futures, difflib, json, os, re, statistics, subprocess, sys, tempfile

from pdfminer.converter import PDFLayoutAnalyzer
from pdfminer.layout import LTChar
from pdfminer.pdfinterp import PDFPageInterpreter, PDFResourceManager
from pdfminer.pdfpage import PDFPage

HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(HERE, "..", "..", "tools", "draw", "fonts")

# fonts that both have; where LibreOffice takes another one, words cannot stand in the same places
OURS = ("Liberation", "Carlito", "Caladea", "OpenSymbol")
# signs that LibreOffice takes from its own fonts for symbols
SAME = {"\uf0b7": "\u2022", "\uf0a7": "\u25aa", "\uf0d8": "\u27a2", "\uf0fc": "\u2713"}


class Letters(PDFLayoutAnalyzer):
    def __init__(self, manager):
        super().__init__(manager, laparams=None)
        self.pages = []
        self.fonts = set()

    def receive_layout(self, page):
        out = []

        def look(item):
            if isinstance(item, LTChar):
                m = item.matrix
                self.fonts.add(item.fontname.split("+")[-1])
                out.append((page.height - m[5], m[4], item.adv, item.size, item.get_text()))
            elif hasattr(item, "__iter__"):
                for kid in item:
                    look(kid)

        look(page)
        self.pages.append(out)


def letters_of_pdf(path):
    manager = PDFResourceManager()
    device = Letters(manager)
    interpreter = PDFPageInterpreter(manager, device)
    with open(path, "rb") as f:
        for page in PDFPage.get_pages(f):
            interpreter.process_page(page)
    return device.pages, sorted(device.fonts)


def letters_of_ours(path):
    pages = []
    for line in open(path, encoding="utf-8", errors="replace").read().split("\n"):
        if line.startswith("pages "):
            pages += [[] for _ in range(int(line[6:]) - len(pages))]
        if line.count("\t") < 5:
            continue
        n, y, size, end, at, text = line.split("\t", 5)
        while len(pages) <= int(n):
            pages.append([])
        xs = [float(x) if x else None for x in at.split(" ")]
        edges = sorted({x for x in xs if x is not None} | {float(end)})
        for i, c in enumerate(text[: len(xs)]):
            if xs[i] is None:
                continue
            after = next((x for x in edges if x > xs[i]), xs[i])      # also in text from right to left
            pages[int(n)].append((float(y), xs[i], after - xs[i], float(size), c))
    return pages


def no_dots(word, places):
    """What stands around the dots of a table of contents, and where: (x, text)."""
    at = 0
    for dots in re.finditer(r"\.{4,}|_{4,}|-{4,}|$", word):
        if dots.start() > at:
            yield places[at], word[at:dots.start()]
        at = dots.end()


def words(pages):
    """[page, line, x, y, text] of every word, lines counted by their height."""
    out = []
    for n, letters in enumerate(pages):
        rows = {}
        for y, x, adv, size, text in letters:
            for key in rows:
                if abs(key - y) < 1.0:
                    rows[key].append((x, adv, size, text))
                    break
            else:
                rows[y] = [(x, adv, size, text)]
        for k, y in enumerate(sorted(rows)):
            word, places, end = "", [], None
            for x, adv, size, text in sorted(rows[y], key=lambda r: r[0]):
                if text.strip() == "" or end is not None and x - end > size * 0.18:
                    out += [(n, k, start, y, part) for start, part in no_dots(word, places)]
                    word, places, end = "", [], None
                    if text.strip() == "":
                        continue
                places += [x] * len(SAME.get(text, text))
                word += SAME.get(text, text)
                end = x + adv
            out += [(n, k, start, y, part) for start, part in no_dots(word, places)]
    return out, len(pages)


def theirs(path, folder):
    name = os.path.splitext(os.path.basename(path))[0]
    pdf = os.path.join(folder, name + ".pdf")
    if not os.path.exists(pdf):
        subprocess.run(["soffice", "--headless", "--convert-to", "pdf", "--outdir", folder, path], capture_output=True, timeout=180)
    if not os.path.exists(pdf):
        return None
    kept = pdf + ".json"
    if os.path.exists(kept) and os.path.getmtime(kept) > os.path.getmtime(pdf):
        return json.load(open(kept))
    pages, fonts = letters_of_pdf(pdf)
    out = [*words(pages), all(f.startswith(OURS) for f in fonts)]
    json.dump(out, open(kept, "w"))
    return out


def ours(convert, path, folder):
    out = os.path.join(folder, os.path.splitext(os.path.basename(path))[0] + ".words")
    run = subprocess.run([convert, path, out], capture_output=True, env=dict(os.environ, OMG_FONTS=FONTS), timeout=60)
    if run.returncode != 0:
        return None, "fails: " + (run.stderr.decode("utf-8", "replace").strip().split("\n") or [""])[-1]
    return words(letters_of_ours(out)), run.stdout.decode("utf-8", "replace").strip().split("lost ")[-1]


def compare(convert, path, folder, talk):
    """[name, what there is to say, numbers or None, more lines]"""
    name = os.path.basename(path)
    mine, lost = ours(convert, path, folder)
    if mine is None:
        return name, lost, None, []
    other = theirs(path, folder)
    if other is None:
        return name, "LibreOffice makes no PDF of it", None, []
    (a, pages_a), (b, pages_b, known) = mine, other
    if not a and not b:
        return name, f"no text, pages {pages_a}/{pages_b}", None, []
    match = difflib.SequenceMatcher(None, [w[4] for w in a], [w[4] for w in b], autojunk=False)
    pairs = [(a[m.a + k], b[m.b + k]) for m in match.get_matching_blocks() for k in range(m.size)]
    common = len(pairs) * 2 / (len(a) + len(b))
    numbers = {"common": common, "pages": pages_a == pages_b, "lines": 0.0, "near": 0.0, "words": len(b), "known": known}
    more = []
    if not pairs:
        return name, f"pages {pages_a}/{pages_b}, no words in common ({len(a)}, {len(b)}); {lost}", numbers, more
    same_page = sum(p[0] == q[0] for p, q in pairs) / len(pairs)
    # does the word begin a line in both, or only in one?
    first = lambda l: {id(w) for i, w in enumerate(l) if i == 0 or list(l[i - 1][:2]) != list(w[:2])}
    fa, fb = first(a), first(b)
    begins = [e for e in ((id(p) in fa, id(q) in fb) for p, q in pairs) if e[0] or e[1]]
    numbers["lines"] = sum(x and y for x, y in begins) / max(1, len(begins))
    on = [(p[2] - q[2], p[3] - q[3]) for p, q in pairs if p[0] == q[0]]
    dx = statistics.quantiles([abs(d[0]) for d in on], n=20)[-1] if len(on) > 1 else 0
    dy = statistics.quantiles([abs(d[1]) for d in on], n=20)[-1] if len(on) > 1 else 0
    numbers["near"] = sum(abs(d[0]) < 1 and abs(d[1]) < 1 for d in on) * 2 / (len(a) + len(b))
    says = ("" if known else "other fonts, ") + f"pages {pages_a}/{pages_b}, words {len(a)}/{len(b)}, in common {common:.1%}, same page {same_page:.1%}, same line begins {numbers['lines']:.1%}, within 1 pt {numbers['near']:.1%}, 95% within {dx:.1f} x {dy:.1f} pt; {lost}"
    if talk:
        last = (0, 0, 0)
        for p, q in pairs:
            d = (p[2] - q[2], p[3] - q[3], p[0] - q[0])
            if (abs(d[0] - last[0]) > 0.6 or abs(d[1] - last[1]) > 0.6 or d[2] != last[2]) and len(more) < talk:
                more.append(f"    {p[4][:20]!r:24} page {p[0] + 1}/{q[0] + 1} at {p[2]:.1f},{p[3]:.1f}  theirs {q[2]:.1f},{q[3]:.1f}  apart {d[0]:.1f},{d[1]:.1f}")
            last = d
        for tag, i1, i2, j1, j2 in match.get_opcodes():
            if tag != "equal" and len(more) < talk * 2:
                more.append(f"    {tag}: {' '.join(w[4] for w in a[i1:i2])[:70]!r} / {' '.join(w[4] for w in b[j1:j2])[:70]!r}")
    return name, says, numbers, more


def one(job):
    try:
        return compare(*job)
    except subprocess.TimeoutExpired:
        return os.path.basename(job[1]), "takes too long", None, []
    except Exception as e:
        return os.path.basename(job[1]), f"cannot be compared: {type(e).__name__} {e}"[:200], None, []


def main():
    args = sys.argv[1:]
    talk = 0
    if args[0].startswith("-v"):
        talk = int(args[0][2:] or 12)
        args = args[1:]
    folder = os.environ.get("COMPARE_IN") or tempfile.mkdtemp(prefix="writer-compare-")
    os.makedirs(folder, exist_ok=True)
    all_ = []
    with concurrent.futures.ProcessPoolExecutor(3) as pool:
        for name, says, numbers, more in pool.map(one, [(args[0], p, folder, talk) for p in args[1:]], chunksize=4):
            print(f"{name}: {says}", flush=True)
            for line in more:
                print(line)
            if numbers:
                all_.append(numbers)
    for all_, which in (all_, "with text"), ([n for n in all_ if n["known"]], "with fonts that both have"):
        if len(all_) < 2:
            continue
        print(f"{len(all_)} documents {which}: all words in common in {sum(n['common'] > 0.9999 for n in all_)}, as many pages in {sum(n['pages'] for n in all_)}, "
              f"lines that begin with the same word {statistics.mean(n['lines'] for n in all_):.1%}, words within 1 pt {statistics.mean(n['near'] for n in all_):.1%} (median {statistics.median(n['near'] for n in all_):.1%})")


if __name__ == "__main__":
    main()
