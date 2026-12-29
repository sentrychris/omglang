# Holds what against.omg says about every character ("omg against.omg more") against
# Python: the title letter, the form for comparing, the value of a digit, the class of a
# mark, and the character without its marks. Python knows fewer characters, so those that it does not know are left out.
import sys
import unicodedata

wrong = checked = 0
for line in open(sys.argv[1], encoding="ascii"):
    cp, title, fold, digit, plain = line.rstrip("\n").split(";")
    c = chr(int(cp, 16))
    if unicodedata.category(c) == "Cn":
        continue
    checked += 1
    text = lambda s: "".join(chr(int(x, 16)) for x in s.split())
    said = [text(title), text(fold), digit]
    if any(unicodedata.category(x) == "Cn" for x in said[0] + said[1]):
        continue    # a capital letter that came later
    theirs = [c.title(), c.casefold(), str(unicodedata.decimal(c, ""))]
    # Which marks go is a choice of std/unicode: those above, below and through a letter and
    # the points of Hebrew and Arabic, by their classes. Signs of Indic letters stay (7 to
    # 9), and vowels and tones of Thai, Lao, Tibetan and Telugu (84 to 199).
    loose = lambda k: k == 1 or 10 <= k <= 36 or k >= 200
    said.append(text(plain))
    theirs.append(unicodedata.normalize("NFC", "".join(
        x for x in unicodedata.normalize("NFD", c) if not loose(unicodedata.combining(x)))))
    if said != theirs:
        wrong += 1
        if wrong <= 10:
            print(cp, said, theirs)
print("wrong:" if wrong else "all right:", checked if not wrong else wrong)
