#!/usr/bin/env python3
# Asks LibreOffice what the formulas of formulas.txt come to, and writes expected.txt:
#
#     python3 tests/sheet/compare.py [FOLDER]
#
# It needs soffice and the Python package openpyxl, so the suite does not run it: it reads
# expected.txt. The values are taken from an .xlsx file that LibreOffice has written, with all digits.
import os, subprocess, sys, tempfile
import openpyxl
from openpyxl.worksheet.formula import ArrayFormula

here = os.path.dirname(os.path.abspath(__file__))
work = sys.argv[1] if len(sys.argv) > 1 else tempfile.mkdtemp()
os.makedirs(work, exist_ok=True)

NEW = set("""BETA.DIST BETA.INV BINOM.DIST BINOM.DIST.RANGE BINOM.INV CEILING.MATH CEILING.PRECISE FLOOR.MATH FLOOR.PRECISE CHISQ.DIST CHISQ.DIST.RT CHISQ.INV CHISQ.INV.RT CHISQ.TEST
CONFIDENCE.NORM CONFIDENCE.T COVARIANCE.P COVARIANCE.S EXPON.DIST F.DIST F.DIST.RT F.INV F.INV.RT F.TEST GAMMA.DIST GAMMA.INV GAMMALN.PRECISE HYPGEOM.DIST LOGNORM.DIST LOGNORM.INV
MODE.MULT MODE.SNGL NEGBINOM.DIST NORM.DIST NORM.INV NORM.S.DIST NORM.S.INV PERCENTILE.EXC PERCENTILE.INC PERCENTRANK.EXC PERCENTRANK.INC POISSON.DIST QUARTILE.EXC QUARTILE.INC RANK.AVG
RANK.EQ STDEV.P STDEV.S T.DIST T.DIST.2T T.DIST.RT T.INV T.INV.2T T.TEST VAR.P VAR.S WEIBULL.DIST Z.TEST ERF.PRECISE ERFC.PRECISE SKEW.P GAMMA GAUSS PHI PERMUTATIONA COMBINA MUNIT ARABIC BASE
DECIMAL ACOT ACOTH COT COTH CSC CSCH SEC SECH BITAND BITOR BITXOR BITLSHIFT BITRSHIFT NUMBERVALUE UNICHAR UNICODE XOR IFNA IFS SWITCH DAYS ISOWEEKNUM PDURATION RRI FORMULATEXT ISFORMULA
SHEET SHEETS CONCAT TEXTJOIN MAXIFS MINIFS FORECAST.LINEAR UNIQUE RANDARRAY SEQUENCE SORTBY AGGREGATE XLOOKUP XMATCH IMCOSH IMCOT IMCSC IMCSCH IMSEC IMSECH IMSINH IMTAN ENCODEURL""".split())

def for_file(text):
    out, k = "", 0
    import re
    quoted = False
    parts = re.split(r'("(?:[^"]|"")*")', text)
    for i, part in enumerate(parts):
        if i % 2: out += part; continue
        def name(m):
            n = m.group(1)
            if n in ("FILTER", "SORT"): return "_xlfn._xlws." + n + "("
            return ("_xlfn." if n in NEW else "") + n + "("
        out += re.sub(r"([A-Z][A-Z0-9.]*)\(", name, part)
    return out

def formulas():
    for line in open(here + "/formulas.txt", encoding="utf-8"):
        line = line.rstrip("\n")
        if line and line[0] != "#": yield line

def fill(sheet):
    for line in open(here + "/data.txt", encoding="utf-8"):
        line = line.rstrip("\n")
        if not line or line[0] == "#": continue
        at, value = line.split("\t")
        if value[:1] == "'": value = value[1:]
        elif value in ("TRUE", "FALSE"): value = value == "TRUE"
        elif value[:1] != "=": value = float(value)
        cell = sheet[at]
        cell.value = value
        if isinstance(value, str) and value[:1] != "=": cell.data_type = "s"

def shown(x):
    if x is None: return "none"
    if x is True or x is False: return "TRUE" if x else "FALSE"
    if isinstance(x, (int, float)): return repr(float(x))
    if isinstance(x, str) and x[:1] == "#" and x[-1:] in "!?A": return x
    return '"' + str(x).replace("\\", "\\\\").replace("\n", "\\n").replace("\t", "\\t") + '"'

def ask(list, name="formulas", array=False):
    book = openpyxl.Workbook()
    sheet = book.active
    sheet.title = "Test"
    fill(book.create_sheet("Data"))
    for i, text in enumerate(list):
        at = "A%d" % (i + 1)
        sheet[at] = ArrayFormula(at, "=" + for_file(text)) if array else "=" + for_file(text)
    path = f"{work}/{name}.xlsx"
    book.save(path)
    os.makedirs(work + "/out", exist_ok=True)
    subprocess.run(["soffice", "--headless", f"-env:UserInstallation=file://{work}/profile", "--convert-to", "xlsx:Calc MS Excel 2007 XML", "--outdir", work + "/out", path], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    back = openpyxl.load_workbook(f"{work}/out/{name}.xlsx", data_only=True)["Test"]
    out = []
    for i in range(len(list)):
        cell = back["A%d" % (i + 1)]
        x = cell.value
        if hasattr(x, "year") or hasattr(x, "hour") or hasattr(x, "days"):
            from openpyxl.utils.datetime import to_excel
            x = to_excel(x)
        out.append(shown(x))
    return out

if __name__ == "__main__":
    list = [*formulas()]
    one = ask(list)
    with open(here + "/expected.txt", "w", encoding="utf-8") as out:
        for text, x in zip(list, one): out.write(x + "\t" + text + "\n")
    print(len(list), "formulas")
