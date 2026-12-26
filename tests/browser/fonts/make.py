# Makes the fonts of this folder: python3 make.py (needs the package fonttools).
#
# Each of them has one shape for all its letters, a box, and says by the width of that which
# font it is: in w5.ttf letters are half as wide as the font is large, in w8.ttf eight
# tenths. So a test need not look at pictures to know which font a letter came from.
#   w4 ... w15     Latin letters
#   greek, cyr     Greek ones, 1.7 wide, and Cyrillic ones, 1.8 wide
#   tall           with a line of 2.3 times the size
#   var            its weight slides from 100 to 900 and its width from 50 to 200
import os
import sys

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib.tables.TupleVariation import TupleVariation


def box(width, height):
    pen = TTGlyphPen(None)
    pen.moveTo((50, 0))
    for at in ((50, height), (width - 50, height), (width - 50, 0)):
        pen.lineTo(at)
    pen.closePath()
    return pen.glyph()


def make(name, width, letters, rise=800, drop=-200, gap=0, axes=None):
    fb = FontBuilder(1000, isTTF=True)
    fb.setupGlyphOrder(['.notdef', 'space', 'a'])
    fb.setupCharacterMap({c: 'space' if c in (32, 160) else 'a' for c in letters})
    fb.setupGlyf({'.notdef': box(width, 700), 'space': TTGlyphPen(None).glyph(), 'a': box(width, 600)})
    fb.setupHorizontalMetrics({'.notdef': (width, 50), 'space': (width, 0), 'a': (width, 50)})
    fb.setupHorizontalHeader(ascent=rise, descent=drop, lineGap=gap)
    fb.setupNameTable({'familyName': name, 'styleName': 'Regular', 'uniqueFontIdentifier': name, 'fullName': name,
                       'psName': name, 'version': '1.0'})
    fb.setupOS2(sTypoAscender=rise, sTypoDescender=drop, sTypoLineGap=gap, usWinAscent=rise, usWinDescent=-drop,
                sxHeight=600, sCapHeight=700)
    fb.setupPost()
    if axes:
        # how much wider letters are at the end of each axis
        fb.setupFvar([(tag, least, usual, most, tag) for tag, least, usual, most, wider in axes], [])
        fb.setupGvar({
            glyph: [TupleVariation({tag: (0, 1, 1)}, [(0, 0)] * points + [(0, 0), (wider, 0), (0, 0), (0, 0)])
                    for tag, least, usual, most, wider in axes]
            for glyph, points in (('.notdef', 4), ('space', 0), ('a', 4))})
    fb.font['head'].created = fb.font['head'].modified = 3_800_000_000
    fb.font.recalcTimestamp = False
    fb.save(os.path.join(os.path.dirname(os.path.abspath(sys.argv[0])), name + '.ttf'))


LATIN = [*range(32, 127), *range(0xA0, 0x180)]
for tenths in range(4, 16):
    make(f'w{tenths}', tenths * 100, LATIN)
make('greek', 1700, [32, *range(0x370, 0x400)])
make('cyr', 1800, range(0x400, 0x460))
make('tall', 1000, LATIN, 1500, -500, 300)
make('var', 500, LATIN, axes=[('wght', 100, 400, 900, 500), ('wdth', 50, 100, 200, 1000)])
