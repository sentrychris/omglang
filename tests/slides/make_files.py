#!/usr/bin/env python3
"""Makes the presentations in tests/slides/files. Needs python-pptx, Pillow and LibreOffice.

    python3 tests/slides/make_files.py
"""
import io, os, subprocess, tempfile

from PIL import Image
from pptx import Presentation
from pptx.chart.data import CategoryChartData
from pptx.dml.color import RGBColor
from pptx.enum.chart import XL_CHART_TYPE
from pptx.enum.shapes import MSO_CONNECTOR, MSO_SHAPE
from pptx.util import Pt

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "files")
p = Presentation()
p.slide_width, p.slide_height = Pt(960), Pt(540)

s = p.slides.add_slide(p.slide_layouts[0])
s.shapes.title.text = "Trees of the park"
s.placeholders[1].text = "What grows where, and since when"
s.notes_slide.notes_text_frame.text = "Say hello first.\nThen the map."

s = p.slides.add_slide(p.slide_layouts[1])
s.shapes.title.text = "What we counted"
f = s.placeholders[1].text_frame
f.text = "Oaks"
for text, level in (("in the north", 1), ("Birches", 0), ("near the water", 1), ("since 1987", 2)):
    q = f.add_paragraph()
    q.text, q.level = text, level
r = f.paragraphs[2].add_run()
r.text, r.font.bold, r.font.color.rgb = " and others", True, RGBColor(0xC0, 0x20, 0x20)

s = p.slides.add_slide(p.slide_layouts[5])
s.shapes.title.text = "Shapes"
a = s.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Pt(60), Pt(180), Pt(180), Pt(90))
a.text_frame.text = "A box"
b = s.shapes.add_shape(MSO_SHAPE.RIGHT_ARROW, Pt(420), Pt(330), Pt(220), Pt(110))
b.rotation = 20
b.fill.gradient()
c = s.shapes.add_connector(MSO_CONNECTOR.ELBOW, 0, 0, 0, 0)
c.begin_connect(a, 3)
c.end_connect(b, 1)
g = s.shapes.add_group_shape()
for k in range(3):
    o = g.shapes.add_shape(MSO_SHAPE.OVAL, Pt(700 + k * 60), Pt(200 + k * 40), Pt(70), Pt(70))
    o.fill.solid()
    o.fill.fore_color.rgb = RGBColor(40 + 90 * k, 120, 200 - 60 * k)
# its places count in a way of their own
g.width, g.height = int(g.width * 1.2), int(g.height * 0.8)
im = Image.new("RGB", (40, 30))
im.putdata([(x * 6, y * 8, 128) for y in range(30) for x in range(40)])
png = io.BytesIO()
im.save(png, "PNG")
s.shapes.add_picture(png, Pt(60), Pt(330), Pt(160), Pt(120))

s = p.slides.add_slide(p.slide_layouts[5])
s.shapes.title.text = "A table and a chart"
t = s.shapes.add_table(4, 3, Pt(50), Pt(170), Pt(380), Pt(160)).table
for y, row in enumerate((("Tree", "1990", "2020"), ("Oak", "12", "31"), ("Birch", "40", "22"), ("Willow", "7", "9"))):
    for x, text in enumerate(row):
        t.cell(y, x).text = text
data = CategoryChartData()
data.categories = ["Oak", "Birch", "Willow"]
data.add_series("1990", (12, 40, 7))
data.add_series("2020", (31, 22, 9))
s.shapes.add_chart(XL_CHART_TYPE.COLUMN_CLUSTERED, Pt(480), Pt(160), Pt(430), Pt(320), data)

s = p.slides.add_slide(p.slide_layouts[6])
x = s.shapes.add_textbox(Pt(80), Pt(80), Pt(500), Pt(60))
r = x.text_frame.paragraphs[0].add_run()
r.text = "Back to the shapes"
x.click_action.target_slide = p.slides[2]
p.core_properties.title, p.core_properties.author = "Trees", "Somebody"
p.save(os.path.join(HERE, "trees.pptx"))
with tempfile.TemporaryDirectory() as d:
    subprocess.run(["soffice", f"-env:UserInstallation=file://{d}/user", "--headless", "--convert-to", "odp", "--outdir", HERE, os.path.join(HERE, "trees.pptx")], check=True, stdout=subprocess.DEVNULL)
