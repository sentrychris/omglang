# Makes the fonts of this folder: python3 make.py (needs the package fonttools).
#
# Each of them has one shape for all its letters, a box, and says by the width of that which
# font it is: in w5.ttf letters are half as wide as the font is large, in w8.ttf eight
# tenths. So a test need not look at pictures to know which font a letter came from.
#   w4 ... w15     Latin letters
#   greek, cyr     Greek ones, 1.7 wide, and Cyrillic ones, 1.8 wide
#   tall           with a line of 2.3 times the size
#   var            its weight slides from 100 to 900 and its width from 50 to 200
#   icons          letters 0.5 wide, but "home" is one box 1.5 wide and "arrow_back" one
#                  2.5 wide and lower, as in fonts of icons; "ff" is one 0.8 wide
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


def make(name, width, letters, rise=800, drop=-200, gap=0, axes=None, words=None):
    fb = FontBuilder(1000, isTTF=True)
    # words that become one shape need letters that differ
    words = words or {}
    own = sorted({c for word in words for c in word})
    whole = ['_'.join(f'u{ord(c)}' for c in word) for word in words]
    fb.setupGlyphOrder(['.notdef', 'space', 'a', *(f'u{ord(c)}' for c in own), *whole])
    fb.setupCharacterMap({c: 'space' if c in (32, 160) else f'u{c}' if chr(c) in own else 'a' for c in letters})
    fb.setupGlyf({'.notdef': box(width, 700), 'space': TTGlyphPen(None).glyph(), 'a': box(width, 600),
                  **{f'u{ord(c)}': box(width, 600) for c in own},
                  **{name: box(*size) for name, size in zip(whole, words.values())}})
    fb.setupHorizontalMetrics({'.notdef': (width, 50), 'space': (width, 0), 'a': (width, 50),
                               **{f'u{ord(c)}': (width, 50) for c in own},
                               **{name: (size[0], 50) for name, size in zip(whole, words.values())}})
    if words:
        fb.addOpenTypeFeatures('feature liga {' + ' '.join(
            f"sub {' '.join(f'u{ord(c)}' for c in word)} by {name};" for word, name in zip(words, whole)) + '} liga;')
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
make('icons', 500, LATIN, words={'home': (1500, 600), 'arrow_back': (2500, 300), 'ff': (800, 600)})
