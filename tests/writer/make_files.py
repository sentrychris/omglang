#!/usr/bin/env python3
"""Makes the documents in tests/writer/files, and what LibreOffice does with them.

    python3 tests/writer/make_files.py

report.docx and letter.odt are written here by hand, piece of XML by piece, and LibreOffice turns
each into the other kind (report.odt, letter.docx): so there are documents of two programs that are
not ours. tests/writer/expected has where LibreOffice puts every word of them, worked out with
compare.py. review.docx has comments and suggested changes and becomes review.odt in the same way.
lost.docx and lost.odt have one of everything that the word processor cannot keep.
Needs LibreOffice (soffice) and pdfminer.six. All texts and pictures are made up here.
"""
import os, shutil, struct, subprocess, sys, tempfile, zipfile, zlib

HERE = os.path.dirname(os.path.abspath(__file__))
FILES, EXPECTED = os.path.join(HERE, "files"), os.path.join(HERE, "expected")

W = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"'
SPACES = W + (' xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"'
              ' xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing"'
              ' xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"'
              ' xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"'
              ' xmlns:m="http://schemas.openxmlformats.org/officeDocument/2006/math"'
              ' xmlns:v="urn:schemas-microsoft-com:vml" xmlns:o="urn:schemas-microsoft-com:office:office"'
              ' xmlns:c="http://schemas.openxmlformats.org/drawingml/2006/chart"')
HEAD = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
OFFICE = "http://schemas.openxmlformats.org/officeDocument/2006/relationships/"
MAIN = "application/vnd.openxmlformats-officedocument.wordprocessingml."

TALE = ("A small language can be read in an evening, and its whole toolchain in a week. ",
        "That is the point of it: nothing is hidden behind a door that only a few people can open. ",
        "Whoever wants to know how a loop becomes four instructions finds the place, reads it, and changes it. ",
        "The computer that runs the result needs no other compiler, no other library and no network. ",
        "It rebuilds itself while the kettle is still warming up. ")


def tale(n, start=0):
    return "".join(TALE[(start + i) % len(TALE)] for i in range(n)).strip()


def picture(w, h):
    """A PNG in which every corner looks different."""
    rows = b"".join(b"\0" + bytes(v for x in range(w) for v in (255 * x // (w - 1), 255 * y // (h - 1), 200 if (x // 8 + y // 8) % 2 else 60)) for y in range(h))
    piece = lambda kind, data: struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    return b"\x89PNG\r\n\x1a\n" + piece(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + piece(b"IDAT", zlib.compress(rows, 9)) + piece(b"IEND", b"")


def package(path, parts, first=None):
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        if first:
            z.writestr(zipfile.ZipInfo("mimetype", (2026, 1, 1, 0, 0, 0)), first)
        for name, data in parts.items():
            info = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, data)


def docx(path, parts, types, relations, more=""):
    """parts: {name below word/: bytes or text}; types: {name: content type}; relations: [(id, kind, target)]"""
    out = {"[Content_Types].xml": HEAD + '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
           '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/>'
           '<Default Extension="png" ContentType="image/png"/><Default Extension="bin" ContentType="application/vnd.ms-office.vbaProject"/>'
           + "".join(f'<Override PartName="/word/{n}" ContentType="{t}"/>' for n, t in types.items()) + "</Types>",
           "_rels/.rels": HEAD + f'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="{OFFICE}officeDocument" Target="word/document.xml"/></Relationships>',
           "word/_rels/document.xml.rels": HEAD + '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
           + "".join(f'<Relationship Id="{i}" Type="{k if ":" in k else OFFICE + k}" Target="{t}"{" TargetMode=" + chr(34) + "External" + chr(34) if "://" in t else ""}/>' for i, k, t in relations) + "</Relationships>"}
    for name, data in parts.items():
        out["word/" + name] = data if isinstance(data, bytes) else HEAD + data
    package(path, out)


# --- words of .docx ---------------------------------------------------------------------------------

def r(text, looks=""):
    return f'<w:r>{"<w:rPr>" + looks + "</w:rPr>" if looks else ""}<w:t xml:space="preserve">{text}</w:t></w:r>'


def p(inner, shape="", style=""):
    if inner and not inner.startswith("<"):
        inner = r(inner)
    said = (f'<w:pStyle w:val="{style}"/>' if style else "") + shape
    return f'<w:p>{"<w:pPr>" + said + "</w:pPr>" if said else ""}{inner}</w:p>'


def field(code, shown):
    return f'<w:r><w:fldChar w:fldCharType="begin"/></w:r><w:r><w:instrText xml:space="preserve"> {code} </w:instrText></w:r><w:r><w:fldChar w:fldCharType="separate"/></w:r>{r(shown)}<w:r><w:fldChar w:fldCharType="end"/></w:r>'


def drawing(rel, w, h, place=""):
    """w and h in points; place: what stands in an anchor, or nothing for a picture in the line."""
    cx, cy = int(w * 12700), int(h * 12700)
    inner = (f'<wp:extent cx="{cx}" cy="{cy}"/>' + (place and '<wp:effectExtent l="0" t="0" r="0" b="0"/>' + place.split("|")[1]) + '<wp:docPr id="1" name="Picture" descr="Four corners"/>'
             f'<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture"><pic:pic><pic:nvPicPr><pic:cNvPr id="1" name="Picture"/><pic:cNvPicPr/></pic:nvPicPr>'
             f'<pic:blipFill><a:blip r:embed="{rel}"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill><pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="{cx}" cy="{cy}"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic></a:graphicData></a:graphic>')
    if not place:
        return f'<w:r><w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0">{inner}</wp:inline></w:drawing></w:r>'
    return f'<w:r><w:drawing><wp:anchor distT="0" distB="0" distL="114300" distR="114300" simplePos="0" relativeHeight="2" behindDoc="0" locked="0" layoutInCell="1" allowOverlap="1"><wp:simplePos x="0" y="0"/>{place.split("|")[0]}{inner}</wp:anchor></w:drawing></w:r>'


def table(widths, rows, more=""):
    """rows: [[(text, cell properties)...]...]"""
    edge = "".join(f'<w:{s} w:val="single" w:sz="4" w:space="0" w:color="808080"/>' for s in ("top", "left", "bottom", "right", "insideH", "insideV"))
    out = f'<w:tbl><w:tblPr><w:tblW w:w="{sum(widths)}" w:type="dxa"/><w:tblBorders>{edge}</w:tblBorders><w:tblLayout w:type="fixed"/>{more}</w:tblPr><w:tblGrid>' + "".join(f'<w:gridCol w:w="{x}"/>' for x in widths) + "</w:tblGrid>"
    for i, row in enumerate(rows):
        out += "<w:tr>" + ("<w:trPr><w:tblHeader/></w:trPr>" if i == 0 else "")
        at = 0
        for text, said in row:
            n = int(said.split('gridSpan w:val="')[1].split('"')[0]) if "gridSpan" in said else 1
            out += f'<w:tc><w:tcPr><w:tcW w:w="{sum(widths[at:at + n])}" w:type="dxa"/>{said}</w:tcPr>{p(text)}</w:tc>'
            at += n
        out += "</w:tr>"
    return out + "</w:tbl>"


STYLES = f'''<w:styles {W}><w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Arial" w:eastAsia="Calibri"/><w:sz w:val="22"/><w:szCs w:val="22"/><w:lang w:val="en-GB"/></w:rPr></w:rPrDefault>
<w:pPrDefault><w:pPr><w:spacing w:after="160" w:line="259" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults>
<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/></w:style>
<w:style w:type="character" w:default="1" w:styleId="Letters"><w:name w:val="Default Paragraph Font"/></w:style>
<w:style w:type="paragraph" w:styleId="Title"><w:name w:val="Title"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:pPr><w:spacing w:before="0" w:after="240" w:line="240" w:lineRule="auto"/><w:jc w:val="center"/></w:pPr><w:rPr><w:rFonts w:ascii="Cambria" w:hAnsi="Cambria"/><w:sz w:val="52"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Heading1"><w:name w:val="heading 1"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:pPr><w:keepNext/><w:numPr><w:ilvl w:val="0"/><w:numId w:val="3"/></w:numPr><w:spacing w:before="360" w:after="120"/><w:outlineLvl w:val="0"/></w:pPr><w:rPr><w:rFonts w:ascii="Cambria" w:hAnsi="Cambria"/><w:b/><w:color w:val="2F5496"/><w:sz w:val="32"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Heading2"><w:name w:val="heading 2"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:pPr><w:keepNext/><w:numPr><w:ilvl w:val="1"/><w:numId w:val="3"/></w:numPr><w:spacing w:before="240" w:after="80"/><w:outlineLvl w:val="1"/></w:pPr><w:rPr><w:rFonts w:ascii="Cambria" w:hAnsi="Cambria"/><w:b/><w:sz w:val="26"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Quote"><w:name w:val="Quote"/><w:basedOn w:val="Normal"/><w:pPr><w:ind w:left="720" w:right="720"/><w:jc w:val="both"/></w:pPr><w:rPr><w:i/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Header"><w:name w:val="header"/><w:basedOn w:val="Normal"/><w:pPr><w:tabs><w:tab w:val="center" w:pos="4513"/><w:tab w:val="right" w:pos="9026"/></w:tabs><w:spacing w:after="0" w:line="240" w:lineRule="auto"/></w:pPr></w:style>
<w:style w:type="paragraph" w:styleId="FootnoteText"><w:name w:val="footnote text"/><w:basedOn w:val="Normal"/><w:pPr><w:spacing w:after="0" w:line="240" w:lineRule="auto"/></w:pPr><w:rPr><w:sz w:val="20"/></w:rPr></w:style>
<w:style w:type="character" w:styleId="FootnoteReference"><w:name w:val="footnote reference"/><w:rPr><w:vertAlign w:val="superscript"/></w:rPr></w:style>
<w:style w:type="character" w:styleId="Hyperlink"><w:name w:val="Hyperlink"/><w:rPr><w:color w:val="0563C1"/><w:u w:val="single"/></w:rPr></w:style></w:styles>'''


SETTINGS = f'<w:settings {W}><w:defaultTabStop w:val="720"/><w:compat><w:compatSetting w:name="compatibilityMode" w:uri="http://schemas.microsoft.com/office/word" w:val="15"/></w:compat></w:settings>'


def levels(*said):
    return "".join(f'<w:lvl w:ilvl="{i}"><w:start w:val="1"/><w:numFmt w:val="{how}"/>{more}<w:lvlText w:val="{text}"/><w:lvlJc w:val="left"/><w:pPr><w:ind w:left="{left}" w:hanging="{hang}"/></w:pPr>{looks}</w:lvl>'
                   for i, (how, text, left, hang, more, looks) in enumerate(said))


NUMBERS = (f'<w:numbering {W}><w:abstractNum w:abstractNumId="0"><w:multiLevelType w:val="hybridMultilevel"/>'
           + levels(("bullet", "\u2022", 720, 360, "", '<w:rPr><w:rFonts w:ascii="Arial" w:hAnsi="Arial"/></w:rPr>'), ("bullet", "\u2013", 1440, 360, "", '<w:rPr><w:rFonts w:ascii="Arial" w:hAnsi="Arial"/></w:rPr>'))
           + '</w:abstractNum><w:abstractNum w:abstractNumId="1"><w:multiLevelType w:val="multilevel"/>' + levels(("decimal", "%1.", 720, 360, "", ""), ("lowerLetter", "%2)", 1440, 360, "", ""), ("lowerRoman", "%3.", 2160, 360, "", ""))
           + '</w:abstractNum><w:abstractNum w:abstractNumId="2"><w:multiLevelType w:val="multilevel"/>' + levels(("decimal", "%1", 432, 432, '<w:pStyle w:val="Heading1"/>', ""), ("decimal", "%1.%2", 576, 576, '<w:pStyle w:val="Heading2"/>', ""))
           + '</w:abstractNum><w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num><w:num w:numId="2"><w:abstractNumId w:val="1"/></w:num><w:num w:numId="3"><w:abstractNumId w:val="2"/></w:num></w:numbering>')


def item(text, num, level=0):
    return p(text, f'<w:numPr><w:ilvl w:val="{level}"/><w:numId w:val="{num}"/></w:numPr><w:contextualSpacing/>')


def note(i, text):
    return f'<w:footnote w:id="{i}">{p("<w:r><w:rPr><w:rStyle w:val=" + chr(34) + "FootnoteReference" + chr(34) + "/></w:rPr><w:footnoteRef/></w:r>" + r(" " + text), style="FootnoteText")}</w:footnote>'


def page(kind="", w=11906, h=16838, more="", land=False, cols='<w:cols w:space="708"/>'):
    return (f'<w:sectPr>{more}{kind and "<w:type w:val=" + chr(34) + kind + chr(34) + "/>"}<w:pgSz w:w="{h if land else w}" w:h="{w if land else h}"{" w:orient=" + chr(34) + "landscape" + chr(34) if land else ""}/>'
            f'<w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440" w:header="708" w:footer="708" w:gutter="0"/>{cols}{"<w:titlePg/>" if "first" in more else ""}</w:sectPr>')


def report():
    reference = lambda i: f'<w:r><w:rPr><w:rStyle w:val="FootnoteReference"/></w:rPr><w:footnoteReference w:id="{i}"/></w:r>'
    edges = '<w:headerReference w:type="default" r:id="rId4"/><w:headerReference w:type="first" r:id="rId5"/><w:footerReference w:type="default" r:id="rId6"/>'
    beside = ('<wp:positionH relativeFrom="column"><wp:align>right</wp:align></wp:positionH><wp:positionV relativeFrom="paragraph"><wp:posOffset>0</wp:posOffset></wp:positionV>|<wp:wrapSquare wrapText="bothSides"/>')
    shade = lambda c: f'<w:shd w:val="clear" w:color="auto" w:fill="{c}"/>'
    body = [
        p("Notes on a small language", style="Title"),
        p(tale(3)),
        p("Reading", style="Heading1"),
        p(r(tale(1)) + r("Words can be bold", "<w:b/>") + r(", ") + r("slanted", "<w:i/>") + r(", ") + r("underlined", '<w:u w:val="single"/>') + r(", ") + r("struck out", "<w:strike/>") + r(", ") + r("larger", '<w:sz w:val="32"/>')
          + r(", small ") + r("capitals", "<w:smallCaps/>") + r(", red ", '<w:color w:val="C00000"/>') + r("or marked", '<w:highlight w:val="yellow"/>') + r(", and H") + r("2", '<w:vertAlign w:val="subscript"/>') + r("O has its place.")),
        p(r(tale(2, 1)) + reference(2) + r(" " + tale(2, 3)) + reference(3), '<w:jc w:val="both"/>'),
        p("What stands in lists", style="Heading2"),
        item("a point", 1), item("another one, which is long enough to need a second line of its own, because it goes on and on until it has reached the edge of the page", 1), item("one below it", 1, 1), item("and back", 1),
        item("first", 2), item("second", 2), item("with a letter", 2, 1), item("and one more", 2, 1), item("with a small number", 2, 2), item("third", 2),
        p("Quoting", style="Heading2"),
        p(tale(3, 2), style="Quote"),
        p("Exactly eighteen points from line to line. " + tale(2), '<w:spacing w:line="360" w:lineRule="exact"/><w:ind w:firstLine="567"/>'),
        p("Tables", style="Heading1"),
        table([3000, 3000, 3026], [
            [("What", shade("D9E2F3")), ("How much", shade("D9E2F3")), ("Since when", shade("D9E2F3"))],
            [("The compiler", ""), ("one file", ""), ("the beginning", '<w:vAlign w:val="center"/>')],
            [("Both of these in one cell", '<w:gridSpan w:val="2"/>'), ("a cell that needs more than a single line of its column", "")],
            [("below one another", '<w:vMerge w:val="restart"/>'), ("above", ""), ("1", "")],
            [("", "<w:vMerge/>"), ("under it", ""), ("2", "")]]),
        p("After the table. " + tale(1, 2), '<w:spacing w:before="240"/>'),
        p("Pictures", style="Heading1"),
        p(r("In the line ") + drawing("rId7", 48, 36) + r(" like a letter. " + tale(1, 1))),
        p(drawing("rId7", 144, 108, beside) + r("Beside the text. " + tale(5))),
        p(tale(4, 1)),
        p(r("From left") + "<w:r><w:tab/></w:r>" + r("to the middle") + "<w:r><w:tab/></w:r>" + r("and 12.50"), '<w:tabs><w:tab w:val="center" w:pos="4000"/><w:tab w:val="right" w:leader="dot" w:pos="9026"/></w:tabs>'),
        p(r("A ") + f'<w:hyperlink r:id="rId8">{r("link", "<w:rStyle w:val=" + chr(34) + "Hyperlink" + chr(34) + "/>")}</w:hyperlink>' + r(" leads elsewhere."), page(more=edges)),
        p("In two columns", style="Heading1"),
        *[p(tale(4, i), '<w:jc w:val="both"/>') for i in range(4)],
        p(tale(1), page("continuous", cols='<w:cols w:num="2" w:space="708" w:sep="1"/>')),
        p("On its side", style="Heading1"),
        p(tale(5)),
        p("The end.", '<w:jc w:val="right"/><w:pBdr><w:top w:val="single" w:sz="8" w:space="4" w:color="auto"/></w:pBdr>'),
        page("nextPage", land=True)]
    types = {"document.xml": "document.main", "styles.xml": "styles", "numbering.xml": "numbering", "footnotes.xml": "footnotes", "header1.xml": "header", "header2.xml": "header", "footer1.xml": "footer", "settings.xml": "settings"}
    docx(os.path.join(FILES, "report.docx"), {
        "document.xml": f'<w:document {SPACES}><w:body>{"".join(body)}</w:body></w:document>',
        "styles.xml": STYLES, "numbering.xml": NUMBERS,
        "footnotes.xml": f'<w:footnotes {W}><w:footnote w:type="separator" w:id="0">{p("<w:r><w:separator/></w:r>")}</w:footnote><w:footnote w:type="continuationSeparator" w:id="1">{p("<w:r><w:continuationSeparator/></w:r>")}</w:footnote>'
                         + note(2, "A week with breaks.") + note(3, "Kettles differ, and so do computers. This note is long enough for a second line, which begins at the edge and not below the first word.") + "</w:footnotes>",
        "header1.xml": f'<w:hdr {W}>{p(r("Notes") + "<w:r><w:tab/><w:tab/></w:r>" + r("draft"), style="Header")}</w:hdr>',
        "header2.xml": f'<w:hdr {W}>{p("Only on the first page", style="Header")}</w:hdr>',
        "footer1.xml": f'<w:ftr {W}>{p(r("Page ") + field("PAGE", "1") + r(" of ") + field("NUMPAGES", "4"), "<w:jc w:val=" + chr(34) + "center" + chr(34) + "/>", "Header")}</w:ftr>',
        "settings.xml": SETTINGS, "media/image1.png": picture(64, 48),
    }, {n: f"{MAIN}{t}+xml" for n, t in types.items()}, [
        ("rId1", "styles", "styles.xml"), ("rId2", "numbering", "numbering.xml"), ("rId3", "footnotes", "footnotes.xml"), ("rId4", "header", "header1.xml"), ("rId5", "header", "header2.xml"),
        ("rId6", "footer", "footer1.xml"), ("rId7", "image", "media/image1.png"), ("rId8", "hyperlink", "https://example.org/"), ("rId9", "settings", "settings.xml")])


def review_docx():
    """Comments, one of them with an answer, and suggestions of two people: letters, ends of paragraphs, text that was moved, rows."""
    count = [100]

    def edit(who, day=1):
        count[0] += 1
        return f'w:id="{count[0]}" w:author="{who}" w:date="2026-03-0{day}T09:30:00Z"'
    new = lambda who, text, looks="": f"<w:ins {edit(who)}>{r(text, looks)}</w:ins>"
    old = lambda who, text: f'<w:del {edit(who, 2)}><w:r><w:delText xml:space="preserve">{text}</w:delText></w:r></w:del>'
    says = lambda n, text: f'<w:commentRangeStart w:id="{n}"/>{text}<w:commentRangeEnd w:id="{n}"/><w:r><w:commentReference w:id="{n}"/></w:r>'
    end = lambda kind, who: f"<w:rPr><w:{kind} {edit(who)}/></w:rPr>"
    line = '<w:tcW w:w="4500" w:type="dxa"/>'
    row = lambda a, b, more="": f'<w:tr>{"<w:trPr>" + more + "</w:trPr>" if more else ""}' + "".join(f"<w:tc><w:tcPr>{line}</w:tcPr>{p(x)}</w:tc>" for x in (a, b)) + "</w:tr>"
    body = [
        p(r("The ") + says(1, says(2, r("kettle"))) + r(" is ") + old("Bob", "cold") + new("Ada", "warm", "<w:b/>") + r(" now.")),
        p("This line and", end("del", "Bob")), p("the next one are to be one."),
        p(new("Ada", "A line that is new."), end("ins", "Ada")),
        p(r("First this, ") + f'<w:moveFromRangeStart w:id="50" w:name="move1" {edit("Bob").split(" ", 1)[1]}/><w:moveFrom {edit("Bob")}>{r("then that, ")}</w:moveFrom><w:moveFromRangeEnd w:id="50"/>' + r("and then what is left, ")
          + f'<w:moveToRangeStart w:id="51" w:name="move1" {edit("Bob").split(" ", 1)[1]}/><w:moveTo {edit("Bob")}>{r("then that, ")}</w:moveTo><w:moveToRangeEnd w:id="51"/>' + r("and tea.")),
        '<w:tbl><w:tblPr><w:tblW w:w="9000" w:type="dxa"/></w:tblPr><w:tblGrid><w:gridCol w:w="4500"/><w:gridCol w:w="4500"/></w:tblGrid>'
        + row("Cups", "4") + row(old("Bob", "Spoons"), old("Bob", "2"), f'<w:del {edit("Bob")}/>') + row(new("Ada", "Plates"), new("Ada", "3"), f'<w:ins {edit("Ada")}/>') + "</w:tbl>",
        p(says(3, r("The last one."))),
        '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440" w:header="708" w:footer="708" w:gutter="0"/></w:sectPr>']
    said = [(1, "Ada", "A", 3, "Is it?"), (2, "Bob", "B", 4, "It is."), (3, "Bob", "B", 5, "Good.")]
    talk = "".join(f'<w:comment w:id="{n}" w:author="{who}" w:date="2026-03-0{day}T09:30:00Z" w:initials="{short}"><w:p w14:paraId="0000000{n}"><w:r><w:t>{text}</w:t></w:r></w:p></w:comment>' for n, who, short, day, text in said)
    w14 = 'xmlns:w14="http://schemas.microsoft.com/office/word/2010/wordml"'
    docx(os.path.join(FILES, "review.docx"), {
        "document.xml": f'<w:document {SPACES}><w:body>{"".join(body)}</w:body></w:document>',
        "styles.xml": STYLES.replace('<w:numPr><w:ilvl w:val="0"/><w:numId w:val="3"/></w:numPr>', "").replace('<w:numPr><w:ilvl w:val="1"/><w:numId w:val="3"/></w:numPr>', ""),
        "comments.xml": f"<w:comments {W} {w14}>{talk}</w:comments>",
        "commentsExtended.xml": '<w15:commentsEx xmlns:w15="http://schemas.microsoft.com/office/word/2012/wordml"><w15:commentEx w15:paraId="00000001" w15:done="1"/><w15:commentEx w15:paraId="00000002" w15:paraIdParent="00000001" w15:done="1"/><w15:commentEx w15:paraId="00000003" w15:done="0"/></w15:commentsEx>',
        "settings.xml": f"<w:settings {W}><w:trackRevisions/></w:settings>",
    }, {"document.xml": f"{MAIN}document.main+xml", "styles.xml": f"{MAIN}styles+xml", "comments.xml": f"{MAIN}comments+xml", "commentsExtended.xml": f"{MAIN}commentsExtended+xml", "settings.xml": f"{MAIN}settings+xml"}, [
        ("rId1", "styles", "styles.xml"), ("rId2", "comments", "comments.xml"), ("rId3", "settings", "settings.xml"), ("rId4", "http://schemas.microsoft.com/office/2011/relationships/commentsExtended", "commentsExtended.xml")])


def lost_docx():
    edited = 'w:id="{}" w:author="Ada" w:date="2026-01-01T00:00:00Z"'
    box = ('<w:r><w:pict><v:shape style="width:100pt;height:40pt"><v:textbox><w:txbxContent>' + p("In a box") + '</w:txbxContent></v:textbox></v:shape></w:pict></w:r>')
    shape = '<w:r><w:pict><v:rect style="width:60pt;height:30pt" fillcolor="red"/></w:pict></w:r>'
    chart = '<w:r><w:drawing><wp:inline><wp:extent cx="1270000" cy="1270000"/><wp:docPr id="5" name="Chart"/><a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/chart"><c:chart r:id="rId5"/></a:graphicData></a:graphic></wp:inline></w:drawing></w:r>'
    body = [
        p('<w:commentRangeStart w:id="1"/>' + r("Somebody has said something about this.") + '<w:commentRangeEnd w:id="1"/><w:r><w:commentReference w:id="1"/></w:r>'),
        p(r("Not everything ") + f'<w:ins {edited.format(2)}>{r("new ")}</w:ins>' + f'<w:del {edited.format(3)}><w:r><w:delText xml:space="preserve">old </w:delText></w:r></w:del>' + r("is agreed.")),
        p(r("You see this") + r(" and not this", "<w:vanish/>")),
        p(r("Seven and one is ") + field("= 7 + 1", "8")),
        p(r("Your name: ") + f'<w:sdt><w:sdtPr><w:text/></w:sdtPr><w:sdtContent>{r("write it here")}</w:sdtContent></w:sdt>'),
        p(r("Boxes: ") + box), p(r("Shapes: ") + shape), p(r("Charts: ") + chart),
        p("<m:oMath><m:r><m:t>E=m</m:t></m:r><m:sSup><m:e><m:r><m:t>c</m:t></m:r></m:e><m:sup><m:r><m:t>2</m:t></m:r></m:sup></m:sSup></m:oMath>"),
        p(r("glows", '<w:shadow/>')),
        p("<w:r><w:object><v:shape style=" + chr(34) + "width:50pt;height:50pt" + chr(34) + "/><o:OLEObject Type=" + chr(34) + "Embed" + chr(34) + " ProgID=" + chr(34) + "Excel.Sheet.12" + chr(34) + " r:id=" + chr(34) + "rId6" + chr(34) + "/></w:object></w:r>"),
        p("The last one."),
        f'<w:sectPr><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440" w:header="708" w:footer="708" w:gutter="0"/><w:pgBorders><w:top w:val="single" w:sz="12" w:space="24" w:color="FF0000"/></w:pgBorders><w:lnNumType w:countBy="1"/></w:sectPr>']
    docx(os.path.join(FILES, "lost.docx"), {
        "document.xml": f'<w:document {SPACES}><w:background w:color="FFF2CC"/><w:body>{"".join(body)}</w:body></w:document>',
        "styles.xml": STYLES.replace('<w:numPr><w:ilvl w:val="0"/><w:numId w:val="3"/></w:numPr>', "").replace('<w:numPr><w:ilvl w:val="1"/><w:numId w:val="3"/></w:numPr>', ""),
        "comments.xml": f'<w:comments {W}><w:comment {edited.format(1)} w:initials="A">{p("Really?")}</w:comment></w:comments>',
        "settings.xml": f'<w:settings {W}><w:displayBackgroundShape/><w:documentProtection w:edit="readOnly" w:enforcement="1"/></w:settings>',
        "charts/chart1.xml": f'<c:chartSpace {SPACES}><c:chart><c:plotArea/></c:chart></c:chartSpace>',
        "embeddings/book.xlsx": b"not a real one", "vbaProject.bin": b"Sub AutoOpen(): this must never run",
    }, {"document.xml": "application/vnd.ms-word.document.macroEnabled.main+xml", "styles.xml": f"{MAIN}styles+xml", "comments.xml": f"{MAIN}comments+xml", "settings.xml": f"{MAIN}settings+xml",
        "charts/chart1.xml": "application/vnd.openxmlformats-officedocument.drawingml.chart+xml", "embeddings/book.xlsx": "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"}, [
        ("rId1", "styles", "styles.xml"), ("rId2", "comments", "comments.xml"), ("rId3", "settings", "settings.xml"), ("rId4", "http://schemas.microsoft.com/office/2006/relationships/vbaProject", "vbaProject.bin"),
        ("rId5", "chart", "charts/chart1.xml"), ("rId6", "package", "embeddings/book.xlsx")])


# --- .odt -------------------------------------------------------------------------------------------

NAMES = {"office": "office", "style": "style", "text": "text", "table": "table", "draw": "drawing", "number": "datastyle", "script": "script", "form": "form", "meta": "meta", "chart": "chart"}
ODF = (" ".join(f'xmlns:{k}="urn:oasis:names:tc:opendocument:xmlns:{v}:1.0"' for k, v in NAMES.items())
       + ' xmlns:fo="urn:oasis:names:tc:opendocument:xmlns:xsl-fo-compatible:1.0" xmlns:svg="urn:oasis:names:tc:opendocument:xmlns:svg-compatible:1.0" xmlns:xlink="http://www.w3.org/1999/xlink"'
         ' xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:ooo="http://openoffice.org/2004/office" office:version="1.3"')
ODT = "application/vnd.oasis.opendocument.text"


def odt(path, automatic, body, masters, layouts, styles, more=None):
    more = more or {}
    parts = {
        "content.xml": HEAD + f'<office:document-content {ODF}><office:automatic-styles>{automatic}</office:automatic-styles><office:body><office:text>{body}</office:text></office:body></office:document-content>',
        "styles.xml": HEAD + f'<office:document-styles {ODF}><office:styles>{styles}</office:styles><office:automatic-styles>{layouts}</office:automatic-styles><office:master-styles>{masters}</office:master-styles></office:document-styles>',
        "meta.xml": HEAD + f'<office:document-meta {ODF}><office:meta><dc:title>A letter</dc:title><meta:initial-creator>Ada</meta:initial-creator></office:meta></office:document-meta>',
        **more}
    parts["META-INF/manifest.xml"] = (HEAD + f'<manifest:manifest xmlns:manifest="urn:oasis:names:tc:opendocument:xmlns:manifest:1.0" manifest:version="1.3"><manifest:file-entry manifest:full-path="/" manifest:version="1.3" manifest:media-type="{ODT}"/>'
                                      + "".join(f'<manifest:file-entry manifest:full-path="{n}" manifest:media-type="{"image/png" if n.endswith("png") else "text/xml"}"/>' for n in parts) + "</manifest:manifest>")
    package(path, parts, ODT)


ODT_STYLES = ('<style:default-style style:family="paragraph"><style:paragraph-properties style:tab-stop-distance="1.25cm" style:writing-mode="page"/><style:text-properties style:font-name="Liberation Serif" fo:font-family="\'Liberation Serif\'" fo:font-size="12pt" fo:language="en" fo:country="GB"/></style:default-style>'
              '<style:style style:name="Standard" style:family="paragraph"/>'
              '<style:style style:name="Text_20_body" style:display-name="Text body" style:family="paragraph" style:parent-style-name="Standard"><style:paragraph-properties fo:margin-top="0cm" fo:margin-bottom="0.25cm" fo:line-height="115%"/></style:style>'
              '<style:style style:name="Heading" style:family="paragraph" style:parent-style-name="Standard" style:next-style-name="Text_20_body"><style:paragraph-properties fo:margin-top="0.42cm" fo:margin-bottom="0.21cm" fo:keep-with-next="always"/><style:text-properties fo:font-family="\'Liberation Sans\'" fo:font-size="14pt"/></style:style>'
              '<style:style style:name="Heading_20_1" style:display-name="Heading 1" style:family="paragraph" style:parent-style-name="Heading" style:next-style-name="Text_20_body" style:default-outline-level="1"><style:text-properties fo:font-size="18pt" fo:font-weight="bold"/></style:style>'
              '<style:style style:name="Footnote" style:family="paragraph" style:parent-style-name="Standard"><style:paragraph-properties fo:margin-left="0.6cm" fo:text-indent="-0.6cm"/><style:text-properties fo:font-size="10pt"/></style:style>'
              '<style:style style:name="Footnote_20_anchor" style:display-name="Footnote anchor" style:family="text"><style:text-properties style:text-position="super 58%"/></style:style>'
              '<text:notes-configuration text:note-class="footnote" text:citation-body-style-name="Footnote_20_anchor" style:num-format="1" text:start-value="0" text:footnotes-position="page" text:start-numbering-at="document"/>')


def layout(name, w="21cm", h="29.7cm", more="", head=""):
    return f'<style:page-layout style:name="{name}"><style:page-layout-properties fo:page-width="{w}" fo:page-height="{h}" fo:margin-top="2cm" fo:margin-bottom="2cm" fo:margin-left="2.5cm" fo:margin-right="2.5cm" {more}><style:footnote-sep style:width="0.018cm" style:distance-before-sep="0.1cm" style:distance-after-sep="0.1cm" style:line-style="solid" style:adjustment="left" style:rel-width="25%" style:color="#000000"/></style:page-layout-properties>{head}</style:page-layout>'


def letter():
    t = lambda text, style="Text_20_body": f'<text:p text:style-name="{style}">{text}</text:p>'
    head = '<style:header-style><style:header-footer-properties fo:min-height="0.6cm" fo:margin-bottom="0.5cm"/></style:header-style><style:footer-style><style:header-footer-properties fo:min-height="0.6cm" fo:margin-top="0.5cm"/></style:footer-style>'
    style = lambda name, shape="", looks="", parent="Text_20_body", more="": f'<style:style style:name="{name}" style:family="paragraph" style:parent-style-name="{parent}"{more}>{shape and "<style:paragraph-properties " + shape + "/>"}{looks and "<style:text-properties " + looks + "/>"}</style:style>'
    letters = lambda name, looks: f'<style:style style:name="{name}" style:family="text"><style:text-properties {looks}/></style:style>'
    automatic = (style("P1", 'fo:text-align="end"') + style("P2", 'fo:text-align="justify" fo:text-indent="1cm"') + style("P3", 'fo:margin-top="1cm" fo:margin-bottom="0.25cm" fo:line-height="0.6cm" fo:background-color="#eeeeee" fo:padding="0.2cm" fo:border="0.05cm solid #336699"')
                 + style("P4", 'fo:break-before="page"', "", "Heading_20_1") + style("P5", 'fo:margin-bottom="0cm"', "", "Standard")
                 + style("P6", 'style:writing-mode="rl-tb" fo:text-align="start"', "fo:font-family=\"'Liberation Sans'\" style:font-family-complex=\"'Liberation Sans'\" style:font-size-complex=\"12pt\"")
                 + letters("T1", 'fo:font-weight="bold"') + letters("T2", 'fo:font-style="italic" fo:color="#a03000"') + letters("T3", 'style:text-underline-style="solid" style:text-underline-width="auto" style:text-underline-color="font-color"') + letters("T4", "fo:font-size=\"16pt\" fo:font-family=\"'Liberation Sans'\"")
                 + '<text:list-style style:name="L1">' + "".join(f'<text:list-level-style-number text:level="{i}" style:num-suffix="." style:num-format="{f}"><style:list-level-properties text:list-level-position-and-space-mode="label-alignment"><style:list-level-label-alignment text:label-followed-by="listtab" text:list-tab-stop-position="{i * 0.75}cm" fo:text-indent="-0.75cm" fo:margin-left="{i * 0.75}cm"/></style:list-level-properties></text:list-level-style-number>' for i, f in ((1, "1"), (2, "a"), (3, "i"))) + "</text:list-style>"
                 + '<style:style style:name="Ta" style:family="table"><style:table-properties style:width="16cm" table:align="margins"/></style:style>'
                 + "".join(f'<style:style style:name="Ta.{c}" style:family="table-column"><style:table-column-properties style:column-width="{w}cm"/></style:style>' for c, w in (("A", 4), ("B", 7), ("C", 5)))
                 + '<style:style style:name="Ce" style:family="table-cell"><style:table-cell-properties fo:padding="0.1cm" fo:border="0.02cm solid #000000" style:vertical-align="middle"/></style:style>'
                 + '<style:style style:name="Ce2" style:family="table-cell"><style:table-cell-properties fo:padding="0.1cm" fo:border="0.02cm solid #000000" fo:background-color="#dde8cb"/></style:style>'
                 + '<style:style style:name="fr1" style:family="graphic"><style:graphic-properties style:wrap="right" style:number-wrapped-paragraphs="no-limit" style:vertical-pos="from-top" style:vertical-rel="paragraph" style:horizontal-pos="from-left" style:horizontal-rel="paragraph" fo:margin-right="0.4cm" fo:margin-bottom="0.2cm" fo:padding="0cm" fo:border="none"/></style:style>')
    cell = lambda text, more="", style="Ce": f'<table:table-cell table:style-name="{style}" office:value-type="string"{more}>{t(text, "P5")}</table:table-cell>'
    body = "".join([
        t("Ada Example<text:line-break/>1 Loop Road<text:line-break/>Turing", "P1"),
        '<text:h text:style-name="Heading_20_1" text:outline-level="1">A letter about nothing much</text:h>',
        t(f'Dear reader, {tale(2)} It can be <text:span text:style-name="T1">loud</text:span>, <text:span text:style-name="T2">quiet</text:span>, <text:span text:style-name="T3">serious</text:span> or <text:span text:style-name="T4">big</text:span>.'),
        t(f'{tale(3, 1)}<text:note text:id="ftn1" text:note-class="footnote"><text:note-citation>1</text:note-citation><text:note-body>{t("A note below the page, with enough words in it that they do not all fit into one line of small letters, and hang.", "Footnote")}</text:note-body></text:note>', "P2"),
        '<text:list text:style-name="L1"><text:list-item>' + t("Bring bread") + '<text:list><text:list-item>' + t("the dark one") + "</text:list-item><text:list-item>" + t("and butter") + "</text:list-item></text:list></text:list-item><text:list-item>" + t("Close the window") + "</text:list-item></text:list>",
        t("In a frame of its own. " + tale(2, 2), "P3"),
        '<table:table table:name="T" table:style-name="Ta"><table:table-column table:style-name="Ta.A"/><table:table-column table:style-name="Ta.B"/><table:table-column table:style-name="Ta.C"/><table:table-header-rows><table:table-row>'
        + cell("Day", style="Ce2") + cell("What happened", style="Ce2") + cell("Weather", style="Ce2") + "</table:table-row></table:table-header-rows><table:table-row>"
        + cell("Monday", ' table:number-rows-spanned="2"') + cell("Nothing at all, and that for a rather long time, so that it takes two lines to say so") + cell("rain") + "</table:table-row><table:table-row><table:covered-table-cell/>"
        + cell("Still nothing, from one side to the other", ' table:number-columns-spanned="2"') + "<table:covered-table-cell/></table:table-row></table:table>",
        t(f'<draw:frame draw:style-name="fr1" draw:name="Picture" text:anchor-type="paragraph" svg:x="0cm" svg:y="0.2cm" svg:width="4cm" svg:height="3cm"><draw:image xlink:href="Pictures/a.png" xlink:type="simple"/><svg:desc>Four corners</svg:desc></draw:frame>{tale(5)}'),
        t("שלום לכולם, זה מכתב קצר בעברית עם 123 מספרים."
          , "P6"),
        '<text:h text:style-name="P4" text:outline-level="1">On another page</text:h>',
        t(tale(4, 3) + "<text:tab/>Tab<text:s text:c=\"3\"/>three spaces."), t("With kind regards", "P1")])
    masters = f'<style:master-page style:name="Standard" style:page-layout-name="Mpm1"><style:header>{t("A letter", "P5x")}</style:header><style:footer>{t("<text:page-number text:select-page=" + chr(34) + "current" + chr(34) + ">1</text:page-number> / <text:page-count>2</text:page-count>", "P5x")}</style:footer></style:master-page>'
    layouts = layout("Mpm1", head=head) + style("P5x", 'fo:text-align="center"', "", "Standard")
    odt(os.path.join(FILES, "letter.odt"), automatic, body, masters, layouts, ODT_STYLES, {"Pictures/a.png": picture(64, 48)})


def lost_odt():
    t = lambda text: f'<text:p text:style-name="Standard">{text}</text:p>'
    when = "<dc:creator>Ada</dc:creator><dc:date>2026-01-01T00:00:00</dc:date>"
    body = "".join([
        f'<text:tracked-changes><text:changed-region text:id="c1"><text:insertion><office:change-info>{when}</office:change-info></text:insertion></text:changed-region></text:tracked-changes>',
        t(f"Somebody<office:annotation>{when}{t('Really?')}</office:annotation> has said something."),
        t('Not everything <text:change-start text:change-id="c1"/>new <text:change-end text:change-id="c1"/>is agreed.'),
        t('Seven and one is <text:expression text:formula="ooow:7+1" office:value-type="float" office:value="8">8</text:expression>.'),
        t('<draw:frame text:anchor-type="as-char" svg:width="4cm" svg:height="1cm"><draw:text-box>' + t("In a box") + "</draw:text-box></draw:frame>"),
        t('<draw:rect text:anchor-type="as-char" svg:width="2cm" svg:height="1cm"/>'),
        t('<draw:frame text:anchor-type="as-char" svg:width="4cm" svg:height="3cm"><draw:object xlink:href="./Object 1" xlink:type="simple"/></draw:frame>'),
        t('<text:hidden-text text:condition="ooow:1" text:string-value="unseen" text:is-hidden="true"/>You see this.'),
        t('Word for the index<text:alphabetical-index-mark text:string-value="index"/>.'),
        t("The last one.")])
    masters = '<style:master-page style:name="Standard" style:page-layout-name="Mpm1"/>'
    odt(os.path.join(FILES, "lost.odt"), "", body, masters, layout("Mpm1", more='fo:border="0.05cm solid #ff0000" fo:background-color="#fff2cc"'), ODT_STYLES,
        {"Basic/Standard/Module1.xml": HEAD + '<module>Sub Main: this must never run</module>', "Object 1/content.xml": HEAD + f"<office:document-content {ODF}><office:body><office:chart/></office:body></office:document-content>"})


def main():
    os.makedirs(FILES, exist_ok=True)
    os.makedirs(EXPECTED, exist_ok=True)
    report()
    letter()
    review_docx()
    lost_docx()
    lost_odt()
    sys.path.insert(0, HERE)
    import compare
    with tempfile.TemporaryDirectory() as folder:
        def office(kind, name):
            subprocess.run(["soffice", f"-env:UserInstallation=file://{folder}/user", "--headless", "--convert-to", kind, "--outdir", folder, os.path.join(FILES, name)], check=True, capture_output=True, timeout=180)
            return os.path.join(folder, name.rsplit(".", 1)[0] + "." + kind)
        shutil.copy(office("odt", "report.docx"), os.path.join(FILES, "report.odt"))
        shutil.copy(office("docx", "letter.odt"), os.path.join(FILES, "letter.docx"))
        shutil.copy(office("odt", "review.docx"), os.path.join(FILES, "review.odt"))
        for name in ("report.docx", "report.odt", "letter.odt", "letter.docx"):
            pages, fonts = compare.letters_of_pdf(office("pdf", name))
            words, n = compare.words(pages)
            with open(os.path.join(EXPECTED, name + ".txt"), "w", encoding="utf-8") as f:
                f.write(f"{n} pages\n" + "".join(f"{page + 1}\t{x:.1f}\t{y:.1f}\t{text}\n" for page, _, x, y, text in words))
            print(name, n, "pages,", len(words), "words,", ", ".join(fonts))


main()
