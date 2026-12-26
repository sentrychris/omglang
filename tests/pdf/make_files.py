#!/usr/bin/env python3
"""Makes the documents in tests/pdf/files that no other program makes.

    python3 tests/pdf/make_files.py tests/pdf/files

It wants reportlab, Pillow (with OpenJPEG), fontTools, and the programs
jbig2 (jbig2enc), tiffcp (libtiff) and qpdf. README.md says where the other
documents come from. Everything in the pictures is worked out here, and the
only fonts are those of tools/draw/fonts and two that are made here.
"""
import base64, io, math, os, struct, subprocess, sys, tempfile, zlib
from PIL import Image, ImageCms, ImageDraw, ImageFont

OUT = sys.argv[1]
HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(HERE, '..', '..', 'tools', 'draw', 'fonts')


class Pdf:
    """A document, written as plainly as possible."""
    def __init__(self):
        self.objects = []
        self.pages = []

    def add(self, text, data=None):
        if data is not None:
            data = data if isinstance(data, bytes) else data.encode('latin-1')
            text = f'<< {text} /Length {len(data)} >>'.encode('latin-1') + b'\nstream\n' + data + b'\nendstream'
        else:
            text = text.encode('latin-1')
        self.objects.append(text)
        return len(self.objects)

    def page(self, content, resources='', size=(200, 200), more=''):
        c = self.add('', content)
        self.pages.append((c, resources, size, more))

    def save(self, name, info='', root=''):
        kids = []
        tree = len(self.objects) + len(self.pages) + 1
        for c, resources, size, more in self.pages:
            box = '' if size is None else f'/MediaBox [0 0 {size[0]} {size[1]}]'
            kids.append(self.add(f'<< /Type /Page /Parent {tree} 0 R {box} /Resources << {resources} >> /Contents {c} 0 R {more} >>'))
        assert self.add(f'<< /Type /Pages /Count {len(kids)} /Kids [{" ".join(f"{k} 0 R" for k in kids)}] >>') == tree
        top = self.add(f'<< /Type /Catalog /Pages {tree} 0 R {root} >>')
        about = self.add(f'<< {info} >>') if info else 0
        out = io.BytesIO()
        out.write(b'%PDF-1.7\n%\xe2\xe3\xcf\xd3\n')
        where = []
        for i, o in enumerate(self.objects):
            where.append(out.tell())
            out.write(f'{i + 1} 0 obj\n'.encode() + o + b'\nendobj\n')
        at = out.tell()
        out.write(f'xref\n0 {len(where) + 1}\n0000000000 65535 f \n'.encode())
        for w in where:
            out.write(f'{w:010} 00000 n \n'.encode())
        extra = f'/Info {about} 0 R' if about else ''
        out.write(f'trailer\n<< /Size {len(where) + 1} /Root {top} 0 R {extra} >>\nstartxref\n{at}\n%%EOF\n'.encode())
        with open(os.path.join(OUT, name), 'wb') as f:
            f.write(out.getvalue())


def run(*args):
    subprocess.run(args, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


# --- pictures ---------------------------------------------------------------

def scene(w, h):
    """A picture in which each corner looks different."""
    im = Image.new('RGB', (w, h))
    for y in range(h):
        for x in range(w):
            im.putpixel((x, y), (255 * x // (w - 1), 255 * y // (h - 1), 128 if (x // 8 + y // 8) % 2 else 40))
    d = ImageDraw.Draw(im)
    d.ellipse((w * .55, h * .1, w * .9, h * .5), fill=(255, 255, 255))
    d.polygon([(w * .1, h * .9), (w * .3, h * .55), (w * .5, h * .9)], fill=(0, 0, 0))
    return im


def words():
    """Black on white, with letters that come again and again."""
    im = Image.new('1', (240, 160), 1)
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(os.path.join(FONTS, 'LiberationSans-Regular.ttf'), 20)
    for i, line in enumerate(['banana bandana', 'a nab a band', 'dab and ban', 'ananas and dan']):
        d.text((10, 8 + i * 26), line, font=f, fill=0)
    d.rectangle((10, 122, 230, 124), fill=0)
    for x in range(10, 230):
        for y in range(130, 152):
            if (x * 7 + y * 13 + x * y) % 5 < 2:
                d.point((x, y), fill=0)
    return im


def bits(rows, depth):
    out = b''
    for row in rows:
        n, k, line = 0, 0, bytearray()
        for v in row:
            n = n << depth | v
            k += depth
            if k == 8:
                line.append(n)
                n = k = 0
        if k:
            line.append(n << (8 - k))
        out += bytes(line)
    return out


def lzw(data):
    """The most simple way: starts anew before a code has more than nine bits."""
    acc, k, out, count = 0, 0, bytearray(), 0

    def put(v):
        nonlocal acc, k
        acc = acc << 9 | v
        k += 9
        while k >= 8:
            k -= 8
            out.append(acc >> k & 255)
    put(256)
    table, cur = {bytes([i]): i for i in range(256)}, b''
    for b in data:
        c = cur + bytes([b])
        if c in table:
            cur = c
            continue
        put(table[cur])
        table[c] = 258 + count
        count += 1
        cur = bytes([b])
        if count == 250:
            put(256)
            table, count = {bytes([i]): i for i in range(256)}, 0
    if cur:
        put(table[cur])
    put(257)
    if k:
        out.append(acc << (8 - k) & 255)
    return bytes(out)


def runs(data):
    out, i = bytearray(), 0
    while i < len(data):
        n = 1
        while i + n < len(data) and n < 128 and data[i + n] == data[i]:
            n += 1
        if n > 2:
            out += bytes([257 - n, data[i]])
        else:
            n = min(20, len(data) - i)
            out += bytes([n - 1]) + data[i:i + n]
        i += n
    return bytes(out) + b'\x80'


def filtered(raw, wide, each):
    """The five filters of PNG in turn."""
    out, above = b'', bytes(wide)
    for y in range(len(raw) // wide):
        row = raw[y * wide:(y + 1) * wide]
        kind = y % 5
        line = bytearray([kind])
        for x in range(wide):
            a = row[x - each] if x >= each else 0
            b, c = above[x], above[x - each] if x >= each else 0
            p = a + b - c
            near = min((abs(p - a), 0, a), (abs(p - b), 1, b), (abs(p - c), 2, c))[2]
            line.append((row[x] - [0, a, b, (a + b) // 2, near][kind]) & 255)
        out += bytes(line)
        above = row
    return out


def pictures():
    pdf = Pdf()
    im = scene(48, 48)
    w, h = im.size
    rgb = im.tobytes()
    gray = im.convert('L').tobytes()
    names = []

    def image(dict_, data, size=(w, h)):
        n = pdf.add(f'/Type /XObject /Subtype /Image /Width {size[0]} /Height {size[1]} {dict_}', data)
        names.append(n)
        return n

    def show(size):
        """Three in a row on yellow, each pixel of theirs one of the page at 72 to the inch."""
        many = len(names)
        wide, high = 3 * (size[0] + 8) + 8, (many + 2) // 3 * (size[1] + 8) + 8
        out = [f'1 1 0.6 rg 0 0 {wide} {high} re f 0 0.3 0.8 rg']
        for i in range(many):
            out.append(f'q {size[0]} 0 0 {size[1]} {8 + i % 3 * (size[0] + 8)} {high - (i // 3 + 1) * (size[1] + 8)} cm /I{i} Do Q')
        pdf.page('\n'.join(out), '/XObject << ' + ' '.join(f'/I{i} {n} 0 R' for i, n in enumerate(names)) + ' >>', (wide, high))
        names.clear()

    # How the numbers are packed.
    base = '/ColorSpace /DeviceRGB /BitsPerComponent 8 '
    image(base + '/Filter /FlateDecode', zlib.compress(rgb))
    image(base + '/Filter /ASCIIHexDecode', rgb.hex() + '>')
    image(base + '/Filter [/ASCII85Decode /FlateDecode]', base64.a85encode(zlib.compress(rgb)) + b'~>')
    image(base + '/Filter /LZWDecode', lzw(rgb))
    image('/ColorSpace /DeviceGray /BitsPerComponent 8 /Filter /RunLengthDecode', runs(gray))
    image(base + f'/Filter /FlateDecode /DecodeParms << /Predictor 15 /Colors 3 /Columns {w} >>', zlib.compress(filtered(rgb, w * 3, 3)))
    tiff = bytes((rgb[i] - (rgb[i - 3] if i % (w * 3) >= 3 else 0)) & 255 for i in range(len(rgb)))
    image(base + f'/Filter /FlateDecode /DecodeParms << /Predictor 2 /Colors 3 /Columns {w} >>', zlib.compress(tiff))
    b = io.BytesIO(); im.save(b, 'JPEG', quality=85); image(base + '/Filter /DCTDecode', b.getvalue())
    b = io.BytesIO(); im.convert('L').save(b, 'JPEG', quality=85, progressive=True); image('/ColorSpace /DeviceGray /BitsPerComponent 8 /Filter /DCTDecode', b.getvalue())
    b = io.BytesIO(); im.convert('CMYK').save(b, 'JPEG', quality=85); image('/ColorSpace /DeviceCMYK /BitsPerComponent 8 /Decode [1 0 1 0 1 0 1 0] /Filter /DCTDecode', b.getvalue())
    b = io.BytesIO(); im.save(b, 'JPEG2000', irreversible=False); image('/Filter /JPXDecode', b.getvalue())
    b = io.BytesIO(); im.save(b, 'JPEG2000', irreversible=True, quality_mode='rates', quality_layers=[8], codeblock_size=(16, 16), progression='RPCL'); image('/Filter /JPXDecode', b.getvalue())
    show((w, h))

    # How many bits, and what they stand for.
    for depth in (1, 2, 4):
        rows = [[gray[y * w + x] >> (8 - depth) for x in range(w)] for y in range(h)]
        image(f'/ColorSpace /DeviceGray /BitsPerComponent {depth} /Filter /FlateDecode', zlib.compress(bits(rows, depth)))
    image('/ColorSpace /DeviceRGB /BitsPerComponent 16 /Filter /FlateDecode', zlib.compress(b''.join(bytes([v, 77]) for v in rgb)))
    p = im.quantize(16)
    table = bytes(p.getpalette()[:48]).hex()
    image(f'/ColorSpace [/Indexed /DeviceRGB 15 <{table}>] /BitsPerComponent 4 /Filter /FlateDecode',
          zlib.compress(bits([[p.getpixel((x, y)) for x in range(w)] for y in range(h)], 4)))
    image('/ColorSpace /DeviceCMYK /BitsPerComponent 8 /Filter /FlateDecode', zlib.compress(im.convert('CMYK').tobytes()))
    image('/ColorSpace [/Lab << /WhitePoint [0.9642 1 0.8249] /Range [-100 100 -100 100] >>] /BitsPerComponent 8 /Filter /FlateDecode',
          zlib.compress(bytes(v for y in range(h) for x in range(w) for v in (255 * y // h, 255 * x // w, 128))))
    f = pdf.add('<< /FunctionType 2 /Domain [0 1] /C0 [0 0 0 0] /C1 [0 0.8 1 0.1] /N 1 >>')
    image(f'/ColorSpace [/Separation /Own /DeviceCMYK {f} 0 R] /BitsPerComponent 8 /Decode [1 0] /Filter /FlateDecode', zlib.compress(gray))
    srgb = ImageCms.ImageCmsProfile(ImageCms.createProfile('sRGB')).tobytes()
    icc = pdf.add('/N 3 /Alternate /DeviceRGB /Filter /FlateDecode', zlib.compress(srgb))
    image(f'/ColorSpace [/ICCBased {icc} 0 R] /BitsPerComponent 8 /Filter /FlateDecode', zlib.compress(rgb))
    # See-through in three ways, and a stencil.
    m = pdf.add(f'/Type /XObject /Subtype /Image /Width {w} /Height {h} /ColorSpace /DeviceGray /BitsPerComponent 8 /Filter /FlateDecode',
                zlib.compress(bytes(255 * x // (w - 1) for y in range(h) for x in range(w))))
    image(base + f'/SMask {m} 0 R /Filter /FlateDecode', zlib.compress(rgb))
    image(base + '/Mask [250 255 250 255 250 255] /Filter /FlateDecode', zlib.compress(rgb))
    ring = bits([[int(not 14 < math.hypot(x - 23.5, y - 23.5) < 22) for x in range(w)] for y in range(h)], 1)
    image('/ImageMask true /BitsPerComponent 1 /Filter /FlateDecode', zlib.compress(ring))
    show((w, h))

    # Black and white: fax and JBIG2.
    page = words()
    size = page.size
    with tempfile.TemporaryDirectory() as t:
        page.save(f'{t}/w.tif')
        page.save(f'{t}/w.png')
        ways = [('g4', '/K -1'), ('g3:1d', '/K 0'), ('g3:2d', '/K 4')]
        for how, k in ways:
            run('tiffcp', '-c', how, '-r', str(size[1]), f'{t}/w.tif', f'{t}/f.tif')
            with Image.open(f'{t}/f.tif') as im2:
                at, n = im2.tag_v2[273][0], im2.tag_v2[279][0]
                black = 'false' if im2.tag_v2[262] == 0 else 'true'
                order = im2.tag_v2.get(266, 1)
            data = open(f'{t}/f.tif', 'rb').read()[at:at + n]
            assert order == 1
            image(f'/ColorSpace /DeviceGray /BitsPerComponent 1 /Filter /CCITTFaxDecode /DecodeParms << {k} /Columns {size[0]} /Rows {size[1]} /BlackIs1 {black} >>', data, size)
        for how in (['-p'], ['-p', '-d']):
            data = subprocess.run(['jbig2', *how, f'{t}/w.png'], check=True, capture_output=True).stdout
            image('/ColorSpace /DeviceGray /BitsPerComponent 1 /Filter /JBIG2Decode', data, size)
        run('jbig2', '-s', '-p', '-b', f'{t}/s', f'{t}/w.png')
        shared = pdf.add('', open(f'{t}/s.sym', 'rb').read())
        image(f'/ColorSpace /DeviceGray /BitsPerComponent 1 /Filter /JBIG2Decode /DecodeParms << /JBIG2Globals {shared} 0 R >>', open(f'{t}/s.0000', 'rb').read(), size)
    show(size)
    pdf.save('pictures.pdf')


# --- shapes and colours -------------------------------------------------------

def colors():
    pdf = Pdf()
    pdf.page('''
1 0 0 rg 10 150 40 40 re f
0 0 1 RG 4 w 60 152 36 36 re S
0 0.6 0 rg 0 0 0 RG 1 w 125 190 m 145 150 l 105 150 l h B
q 0.5 g 175 170 m 175 181 166 190 155 190 c 155 150 l 175 150 l h f Q
% a star: once with each rule
1 0.5 0 rg 30 145 m 42 105 l 10 130 l 50 130 l 18 105 l h f
80 145 m 92 105 l 60 130 l 100 130 l 68 105 l h f*
% ends, corners and dashes of lines
0 0 0 RG 8 w 0 J 0 j 110 140 m 130 110 l 150 140 l S
1 J 1 j 160 140 m 175 110 l 190 140 l S
3 w 0 J [9 4] 0 d 10 95 m 190 95 l S
2 J [1 7] 3 d 10 87 m 190 87 l S [] 0 d 0 J
0.2 w 10 80 m 190 80 l S
% through a hole
q 10 10 50 60 re 20 20 30 40 re W* n 0 0.7 0.7 rg 0 0 100 100 re f Q
q 100 40 m 100 51 91 60 80 60 c 69 60 60 51 60 40 c 60 29 69 20 80 20 c 91 20 100 29 100 40 c W n
0.8 0 0.8 rg 60 20 40 20 re f 1 0.8 0 rg 60 40 40 20 re f Q
q 0.7 0.7 -0.7 0.7 140 10 cm 0 0 1 rg 0 0 30 30 re f 0 0 0 RG 2 w 0 0 30 30 re S Q
0.2 0.9 0.4 0.1 k 170 20 20 40 re f''')

    # Functions and shadings, one for each kind.
    two = pdf.add('<< /FunctionType 2 /Domain [0 1] /C0 [1 0 0] /C1 [0 0 1] /N 1 >>')
    bent = pdf.add('<< /FunctionType 2 /Domain [0 1] /C0 [1 1 0] /C1 [0 0.5 0] /N 2.5 >>')
    three = pdf.add(f'<< /FunctionType 3 /Domain [0 1] /Functions [{two} 0 R {bent} 0 R] /Bounds [0.4] /Encode [0 1 1 0] >>')
    table = pdf.add('/FunctionType 0 /Domain [0 1] /Range [0 1 0 1 0 1] /Size [4] /BitsPerSample 8', bytes([255, 0, 0, 0, 255, 0, 0, 0, 255, 255, 255, 255]))
    waves = pdf.add('/FunctionType 4 /Domain [0 1 0 1] /Range [0 1 0 1 0 1]', '{ 2 copy 360 mul sin 2 div 0.5 add exch 360 mul cos 2 div 0.5 add 3 2 roll mul 0.2 }')
    shades = [
        f'<< /ShadingType 2 /ColorSpace /DeviceRGB /Coords [0 0 50 50] /Function {three} 0 R /Extend [true true] >>',
        f'<< /ShadingType 2 /ColorSpace /DeviceRGB /Coords [10 0 40 0] /Function {table} 0 R /Extend [false true] >>',
        f'<< /ShadingType 3 /ColorSpace /DeviceRGB /Coords [20 30 5 28 25 24] /Function {two} 0 R /Extend [true false] >>',
        f'<< /ShadingType 3 /ColorSpace /DeviceRGB /Coords [12 25 4 38 25 10] /Function {bent} 0 R /Extend [true true] >>',
        f'<< /ShadingType 1 /ColorSpace /DeviceRGB /Matrix [50 0 0 50 0 0] /Function {waves} 0 R >>',
    ]
    numbers = [pdf.add(s) for s in shades]
    mesh = '/ColorSpace /DeviceRGB /BitsPerCoordinate 8 /BitsPerComponent 8 /BitsPerFlag 8 /Decode [0 50 0 50 0 1 0 1 0 1]'
    corner = lambda f, x, y, *c: bytes([f, x * 255 // 50, y * 255 // 50, *c])
    numbers.append(pdf.add('/ShadingType 4 ' + mesh, corner(0, 2, 2, 255, 0, 0) + corner(0, 48, 5, 0, 255, 0) + corner(0, 25, 47, 0, 0, 255) + corner(1, 49, 49, 255, 255, 0)))
    lattice = mesh.replace('/BitsPerFlag 8 ', '') + ' /VerticesPerRow 3'
    numbers.append(pdf.add('/ShadingType 5 ' + lattice, b''.join(corner(0, 2 + 23 * i, 3 + 21 * j + 3 * (i % 2), 80 * i, 100 * j, 255 - 100 * i)[1:] for j in range(3) for i in range(3))))
    edge = [(5, 5), (0, 20), (12, 30), (5, 45), (20, 38), (30, 50), (45, 45), (50, 30), (38, 20), (45, 5), (30, 12), (20, 0)]
    inner = [(15, 15), (15, 35), (35, 35), (35, 15)]
    tones = bytes([255, 0, 0, 0, 255, 0, 0, 0, 255, 255, 255, 0])
    spots = lambda list_: b''.join(bytes([x * 255 // 50, y * 255 // 50]) for x, y in list_)
    numbers.append(pdf.add('/ShadingType 6 ' + mesh, b'\0' + spots(edge) + tones))
    numbers.append(pdf.add('/ShadingType 7 ' + mesh, b'\0' + spots(edge + inner) + tones))
    out = [f'q 1 0 0 1 {10 + i % 3 * 62} {140 - i // 3 * 62} cm 0 0 50 50 re W n /S{i} sh Q' for i in range(len(numbers))]
    pdf.page('\n'.join(out), '/Shading << ' + ' '.join(f'/S{i} {n} 0 R' for i, n in enumerate(numbers)) + ' >>')

    # Patterns, layers that one sees through, and the ways to mix colours.
    tile = pdf.add('/Type /Pattern /PatternType 1 /PaintType 1 /TilingType 1 /BBox [0 0 10 10] /XStep 12 /YStep 12 /Resources << >>',
                   '1 0 0 rg 0 0 5 5 re f 0 0 1 rg 5 5 5 5 re f')
    plain = pdf.add('/Type /Pattern /PatternType 1 /PaintType 2 /TilingType 1 /BBox [0 0 8 8] /XStep 8 /YStep 8 /Matrix [0.7 0.7 -0.7 0.7 0 0] /Resources << >>',
                    '0 0 8 3 re f')
    smooth = pdf.add(f'<< /Type /Pattern /PatternType 2 /Shading << /ShadingType 2 /ColorSpace /DeviceRGB /Coords [130 0 190 0] /Function {two} 0 R >> >>')
    modes = ['Multiply', 'Screen', 'Overlay', 'Darken', 'Lighten', 'ColorDodge', 'ColorBurn', 'HardLight', 'SoftLight', 'Difference', 'Exclusion', 'Hue', 'Saturation', 'Color', 'Luminosity']
    states = ' '.join(f'/M{i} << /BM /{m} >>' for i, m in enumerate(modes))
    group = '/Type /XObject /Subtype /Form /BBox [0 0 60 40] /Group << /S /Transparency /CS /DeviceRGB %s >> /Resources << >>'
    pair = '1 0 0 rg 0 0 40 25 re f 0 0.7 0 rg 20 15 40 25 re f'
    together = pdf.add(group % '/I true', pair)
    fade = pdf.add(f'/Type /XObject /Subtype /Form /BBox [0 0 200 200] /Group << /S /Transparency /CS /DeviceGray >> /Resources << /Shading << /S << /ShadingType 2 /ColorSpace /DeviceGray /Coords [130 0 190 0] /Function << /FunctionType 2 /Domain [0 1] /C0 [1] /C1 [0] /N 1 >> >> >> >>', '/S sh')
    out = ['/Pattern cs /P0 scn 10 130 50 60 re f', '/PC cs 0 0.5 0 /P1 scn 70 130 50 60 re f', '/Pattern cs /P2 scn 160 160 m 190 160 l 175 190 l 130 190 l 130 130 l h f',
           '0.5 g 0 80 200 45 re f q /Half gs 1 0 0 1 5 82 cm /G Do Q q /Each gs 1 0 0 1 70 82 cm ' + pair + ' Q',
           'q /Fade gs 0 0 0 rg 130 84 60 36 re f Q',
           '0.9 0.6 0.2 rg 5 5 190 34 re f 0.2 0.3 0.8 rg 5 39 190 34 re f']
    for i in range(len(modes)):
        out.append(f'q /M{i} gs 0.7 0.2 0.5 rg {8 + i * 12.4:.1f} 10 10 55 re f Q')
    pdf.page('\n'.join(out), f'/Pattern << /P0 {tile} 0 R /P1 {plain} 0 R /P2 {smooth} 0 R >> /ColorSpace << /PC [/Pattern /DeviceRGB] >> /XObject << /G {together} 0 R >> '
             f'/ExtGState << {states} /Half << /ca 0.5 >> /Each << /ca 0.5 >> /Fade << /SMask << /S /Luminosity /G {fade} 0 R >> >> >>')
    pdf.save('colors.pdf')


# --- fonts --------------------------------------------------------------------

def locked(data, key):
    """The lock on Type 1 fonts, which everybody has the key to."""
    out = bytearray()
    for b in b'\0\0\0\0' + data:
        c = b ^ key >> 8
        key = (c + key) * 52845 + 22719 & 65535
        out.append(c)
    return bytes(out)


def type1():
    """A font of four signs: a square with a hole, a triangle, a drop, and both."""
    def code(*words):
        ops = {'hsbw': [13], 'rmoveto': [21], 'hmoveto': [22], 'vmoveto': [4], 'rlineto': [5], 'hlineto': [6], 'vlineto': [7], 'rrcurveto': [8],
               'closepath': [9], 'endchar': [14], 'callsubr': [10], 'return': [11], 'seac': [12, 6], 'vhcurveto': [30], 'hvcurveto': [31], 'div': [12, 12]}
        out = bytearray()
        for w in words:
            if w in ops:
                out += bytes(ops[w])
            elif -107 <= w <= 107:
                out.append(w + 139)
            elif 108 <= w <= 1131:
                out += bytes([(w - 108 >> 8) + 247, w - 108 & 255])
            elif -1131 <= w <= -108:
                out += bytes([(-w - 108 >> 8) + 251, -w - 108 & 255])
            else:
                out += b'\xff' + struct.pack('>i', w)
        return locked(bytes(out), 4330)
    subrs = [code(3, 0, 'callsubr', 'return'), code('return'), code('return'), code('return'), code(400, 'hlineto', 400, 'vlineto', -400, 'hlineto', 'closepath', 'return')]
    signs = {
        '.notdef': code(0, 500, 'hsbw', 'endchar'),
        'A': code(50, 700, 'hsbw', 600, 'hlineto', 600, 'vlineto', -600, 'hlineto', 'closepath', 150, 150, 'rmoveto', 300, 'vlineto', 300, 'hlineto', -300, 'vlineto', 'closepath', 'endchar'),
        'B': code(50, 500, 'hsbw', 400, 'hlineto', -200, 700, 'rlineto', 'closepath', 'endchar'),
        'C': code(100, 600, 'hsbw', 200, 'vmoveto', 110, 90, 90, 110, 'vhcurveto', 110, 0, 90, -90, 0, -110, 'rrcurveto', -200, 700, 'rlineto', 'closepath', 'endchar'),
        'acute': code(200, 500, 'hsbw', 750, 'vmoveto', 100, 'hlineto', 100, 150, 'rlineto', -100, 'hlineto', 'closepath', 'endchar'),
        'Aacute': code(50, 700, 'hsbw', 200, 350, 0, 65, 194, 'seac', 'endchar'),
        'D': code(100, 600, 'hsbw', 0, 'hmoveto', 4, 'callsubr', 'endchar'),
    }
    private = b'dup /Private 8 dict dup begin /RD {string currentfile exch readstring pop} executeonly def /ND {def} def /NP {put} def\n/BlueValues [] def /password 5839 def /MinFeature {16 16} def /lenIV 4 def\n'
    private += b'/Subrs %d array\n' % len(subrs) + b''.join(b'dup %d %d RD ' % (i, len(s)) + s + b' NP\n' for i, s in enumerate(subrs)) + b'ND\n'
    private += b'2 index /CharStrings %d dict dup begin\n' % len(signs) + b''.join(b'/%s %d RD ' % (n.encode(), len(s)) + s + b' ND\n' for n, s in signs.items())
    private += b'end end readonly put noaccess put dup /FontName get exch definefont pop mark currentfile closefile\n'
    head = b'''%!PS-AdobeFont-1.0: OwnSigns 1.0
11 dict begin /FontInfo 2 dict dup begin /version (1.0) def end def /FontName /OwnSigns def /PaintType 0 def /FontType 1 def
/FontMatrix [0.001 0 0 0.001 0 0] def /Encoding 256 array 0 1 255 {1 index exch /.notdef put} for
dup 65 /A put dup 66 /B put dup 67 /C put dup 68 /Aacute put dup 69 /D put readonly def /FontBBox {0 0 700 900} def currentdict end currentfile eexec
'''
    body = locked(private, 55665)
    tail = b'\n' + (b'0' * 64 + b'\n') * 8 + b'cleartomark\n'
    return head, body, tail


def cff():
    """Letters of Liberation Serif with curves of the third degree."""
    from fontTools.fontBuilder import FontBuilder
    from fontTools.pens.t2CharStringPen import T2CharStringPen
    from fontTools.pens.qu2cuPen import Qu2CuPen
    from fontTools.ttLib import TTFont
    font = TTFont(os.path.join(FONTS, 'LiberationSerif-Italic.ttf'))
    glyphs, map_ = font.getGlyphSet(), font.getBestCmap()
    names = ['.notdef'] + [map_[ord(c)] for c in 'ACFQadefgirstw']
    b = FontBuilder(2048, isTTF=False)
    b.setupGlyphOrder(names)
    b.setupCharacterMap({c: n for c, n in map_.items() if n in names})
    out = {}
    for n in names:
        pen = T2CharStringPen(glyphs[n].width, None)
        glyphs[n].draw(Qu2CuPen(pen, 1.0, all_cubic=True))
        out[n] = pen.getCharString()
    b.setupCFF('OwnCurves', {'FullName': 'Own Curves'}, out, {})
    b.setupHorizontalMetrics({n: (glyphs[n].width, 0) for n in names})
    b.setupHorizontalHeader(ascent=1800, descent=-400)
    f = io.BytesIO()
    b.setupPost()
    b.font.save(f)
    f.seek(0)
    whole = TTFont(f)
    raw = whole.reader['CFF ']
    return raw, [glyphs[n].width * 1000 / 2048 for n in names], names


def letters():
    from fontTools import subset
    from fontTools.ttLib import TTFont
    pdf = Pdf()
    head, body, tail = type1()
    file1 = pdf.add(f'/Length1 {len(head)} /Length2 {len(body)} /Length3 {len(tail)} /Filter /FlateDecode', zlib.compress(head + body + tail))
    d1 = pdf.add(f'<< /Type /FontDescriptor /FontName /OwnSigns /Flags 4 /FontBBox [0 0 700 900] /ItalicAngle 0 /Ascent 900 /Descent 0 /CapHeight 700 /StemV 80 /FontFile {file1} 0 R >>')
    f1 = pdf.add(f'<< /Type /Font /Subtype /Type1 /BaseFont /OwnSigns /FirstChar 65 /LastChar 69 /Widths [700 500 600 700 600] /FontDescriptor {d1} 0 R >>')

    raw, wide, names = cff()
    file2 = pdf.add('/Subtype /Type1C /Filter /FlateDecode', zlib.compress(raw))
    d2 = pdf.add(f'<< /Type /FontDescriptor /FontName /OwnCurves /Flags 96 /FontBBox [-200 -300 1100 950] /ItalicAngle -16 /Ascent 890 /Descent -216 /CapHeight 660 /StemV 80 /FontFile3 {file2} 0 R >>')
    spots = {n: w for n, w in zip(names, wide)}
    widths = ' '.join(f'{spots.get(chr(c), 0):.0f}' for c in range(65, 120))
    f2 = pdf.add(f'<< /Type /Font /Subtype /Type1 /BaseFont /OwnCurves /Encoding /WinAnsiEncoding /FirstChar 65 /LastChar 119 /Widths [{widths}] /FontDescriptor {d2} 0 R >>')

    text = 'Žluťoučký kůň €5 שלום'
    o = subset.Options()
    o.retain_gids, o.layout_features, o.notdef_outline = False, [], True
    font = TTFont(os.path.join(FONTS, 'LiberationSans-Regular.ttf'))
    s = subset.Subsetter(o)
    s.populate(text=text)
    s.subset(font)
    b = io.BytesIO()
    font.save(b)
    order, map_ = font.getGlyphOrder(), font.getBestCmap()
    file3 = pdf.add(f'/Length1 {len(b.getvalue())} /Filter /FlateDecode', zlib.compress(b.getvalue()))
    d3 = pdf.add(f'<< /Type /FontDescriptor /FontName /AAAAAA+LiberationSans /Flags 4 /FontBBox [-500 -300 1300 980] /ItalicAngle 0 /Ascent 905 /Descent -212 /CapHeight 729 /StemV 80 /FontFile2 {file3} 0 R >>')
    ws = ' '.join(f'{font["hmtx"][n][0] * 1000 / 2048:.0f}' for n in order)
    below = pdf.add(f'<< /Type /Font /Subtype /CIDFontType2 /BaseFont /AAAAAA+LiberationSans /CIDSystemInfo << /Registry (Adobe) /Ordering (Identity) /Supplement 0 >> /W [0 [{ws}]] /CIDToGIDMap /Identity /FontDescriptor {d3} 0 R >>')
    back = {order.index(map_[ord(c)]): c for c in set(text)}
    lines = '\n'.join(f'<{g:04x}> <{c.encode("utf-16-be").hex()}>' for g, c in sorted(back.items()))
    uni = pdf.add('', f'/CIDInit /ProcSet findresource begin 12 dict begin begincmap /CMapName /Own def 1 begincodespacerange <0000> <ffff> endcodespacerange {len(back)} beginbfchar\n{lines}\nendbfchar endcmap end end')
    f3 = pdf.add(f'<< /Type /Font /Subtype /Type0 /BaseFont /AAAAAA+LiberationSans /Encoding /Identity-H /DescendantFonts [{below} 0 R] /ToUnicode {uni} 0 R >>')
    # What goes from right to left is written the way it is seen.
    seen = text[:17] + text[17:][::-1]
    codes = ''.join(f'{order.index(map_[ord(c)]):04x}' for c in seen)

    boxes = [pdf.add('', '600 0 0 0 500 500 d1 0 0 500 500 re f'), pdf.add('', '600 0 d0 1 0 0 rg 0 0 m 500 0 l 250 500 l f'),]
    f4 = pdf.add(f'<< /Type /Font /Subtype /Type3 /FontBBox [0 0 600 600] /FontMatrix [0.001 0 0 0.001 0 0] /FirstChar 97 /LastChar 98 /Widths [600 600] /Encoding << /Differences [97 /box /tent] >> /CharProcs << /box {boxes[0]} 0 R /tent {boxes[1]} 0 R >> /Resources << >> >>')
    usual = {k: pdf.add(f'<< /Type /Font /Subtype /Type1 /BaseFont /{n} /Encoding /WinAnsiEncoding >>') for k, n in [('H', 'Helvetica'), ('T', 'Times-Bold'), ('C', 'Courier-Oblique')]}
    odd = {k: pdf.add(f'<< /Type /Font /Subtype /Type1 /BaseFont /{n} >>') for k, n in [('S', 'Symbol'), ('Z', 'ZapfDingbats')]}
    changed = pdf.add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding << /BaseEncoding /WinAnsiEncoding /Differences [1 /Lslash /odieresis /Euro] >> >>')
    fonts = f'/Font << /F1 {f1} 0 R /F2 {f2} 0 R /F3 {f3} 0 R /F4 {f4} 0 R /D {changed} 0 R ' + ' '.join(f'/{k} {n} 0 R' for k, n in {**usual, **odd}.items()) + ' >>'
    pdf.page(f'''BT /F1 24 Tf 10 230 Td (ABCDE) Tj ET
BT /F2 24 Tf 10 200 Td (A test for Curves Qf) Tj ET
BT /F3 18 Tf 10 175 Td <{codes}> Tj ET
BT /F4 20 Tf 0 0.4 0.8 rg 10 150 Td (abab) Tj ET 0 g
BT /H 14 Tf 10 130 Td (Helvetica, not embedded: \\344\\366\\374 \\200) Tj 0 -16 Td /T 14 Tf (Times in bold) Tj 100 0 Td /C 12 Tf (Courier) Tj ET
BT /S 14 Tf 10 96 Td (abgd \\345) Tj /Z 14 Tf 60 0 Td (\\0634\\110) Tj /D 14 Tf 60 0 Td (\\001\\363d\\237 \\002 \\003) Tj ET
BT /H 12 Tf 10 78 Td [(T) 120 (ogether and) -1500 (apart)] TJ ET
BT /H 12 Tf 2 Tc 10 62 Td (spread) Tj 0 Tc 10 Tw 60 0 Td (far words here) Tj 0 Tw ET
BT /H 12 Tf 60 Tz 10 46 Td (narrow letters) Tj 100 Tz 60 0 Td (E = mc) Tj 5 Ts /H 8 Tf (2) Tj 0 Ts /H 12 Tf ( up) Tj ET
BT /H 28 Tf 1 Tr 0.7 w 10 16 Td (Lines) Tj 2 Tr 0.9 0.9 0.2 rg 80 0 Td (Both) Tj ET
q BT /H 28 Tf 7 Tr 160 16 Td (Hole) Tj ET 1 0 0 rg 160 10 80 12 re f 0 0 1 rg 160 22 80 20 re f Q
BT /H 10 Tf 3 Tr 0 g 200 240 Td (unseen) Tj ET
BT /H 10 Tf 0 Tr 0.866 0.5 -0.5 0.866 190 150 Tm (slanted) Tj 0 1 -1 0 236 170 Tm (upwards) Tj ET''', fonts, (240, 260))
    pdf.save('letters.pdf', '/Title (Letters of every kind) /Author <feff00c1006400e1006d> /Trapped /False /Own (what is not usual) /CreationDate (D:20260301101500+01\'00\')')


# --- what documents have around their pages -----------------------------------

def paths():
    """Pages of any size and place, a table of contents, links, labels, fields."""
    from reportlab.pdfgen import canvas
    c = canvas.Canvas(os.path.join(OUT, 'paths.pdf'), pagesize=(300, 200), invariant=1)
    c.setTitle('Ways through a document')
    c.setAuthor('Ada Example')
    c.setSubject('Links')
    c.setKeywords(['one', 'two'])
    c.bookmarkPage('start')
    c.addOutlineEntry('Start', 'start', 0, 0)
    c.setFont('Times-Roman', 18)
    c.drawString(20, 160, 'First page')
    c.setFont('Helvetica', 11)
    c.drawString(20, 130, 'to the end')
    c.linkRect('', 'end', (18, 126, 80, 142), relative=0, thickness=1)
    c.drawString(20, 110, 'to example.org')
    c.linkURL('https://example.org/a?b=c', (18, 106, 100, 122), relative=0)
    form = c.acroForm
    form.textfield(name='name', value='typed in', x=20, y=60, width=100, height=20, borderStyle='inset', forceBorder=True)
    form.checkbox(name='yes', checked=True, x=140, y=60, size=20, buttonStyle='check')
    form.checkbox(name='no', checked=False, x=170, y=60, size=20)
    form.choice(name='pick', value='Two', options=['One', 'Two'], x=200, y=60, width=60, height=20)
    c.showPage()
    c.bookmarkHorizontalAbsolute('middle', 120)
    c.addOutlineEntry('Middle, half way down', 'middle', 1, 1)
    c.setPageRotation(90)
    c.setFont('Helvetica', 14)
    c.drawString(20, 160, 'Turned page')
    c.circle(200, 60, 30, fill=1)
    c.showPage()
    c.setPageSize((200, 300))
    c.bookmarkPage('end')
    c.addOutlineEntry('End', 'end', 0, 0)
    c.setFont('Courier', 14)
    c.drawString(20, 260, 'Last page')
    c.showPage()
    c.save()


def frames():
    """Frames of pages: beside zero, cut, and turned."""
    pdf = Pdf()
    f = pdf.add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>')
    fonts = f'/Font << /F {f} 0 R >>'
    text = '0.8 0.9 1 rg -100 -100 600 600 re f 0 g 0 0 1 RG 0 0 200 100 re S BT /F 12 Tf 10 80 Td (Above) Tj 0 -70 Td (Below) Tj 150 0 Td (Right) Tj ET 1 0 0 rg 90 40 20 20 re f'
    pdf.page(text, fonts, None, '/MediaBox [-20 -10 220 110]')
    pdf.page(text, fonts, None, '/MediaBox [0 0 200 100] /CropBox [50 20 190 90] /TrimBox [60 30 150 80]')
    for turn in (90, 180, 270, -90):
        pdf.page(text, fonts, (200, 100), f'/Rotate {turn}')
    pdf.save('frames.pdf', root='/PageLabels << /Nums [0 << /S /r >> 2 << /S /D /P (A-) /St 7 >>] >> /Names << /Dests << /Names [(here) [8 0 R /XYZ 10 20 0]] >> >>')


def locks():
    """The same small document behind four kinds of locks."""
    pdf = Pdf()
    f = pdf.add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>')
    pdf.page('BT /F 18 Tf 20 40 Td (The secret is out.) Tj ET', f'/Font << /F {f} 0 R >>', (200, 80))
    pdf.save('secret.pdf', '/Title (Behind the lock)')
    source = os.path.join(OUT, 'secret.pdf')
    same = ['--deterministic-id', '--allow-weak-crypto', '--static-aes-iv']
    for name, bits, more in [('rc4-40', '40', ['--print=n']), ('rc4-128', '128', ['--use-aes=n', '--extract=n']), ('aes-128', '128', ['--use-aes=y', '--modify=none']), ('aes-256', '256', ['--print=none'])]:
        run('qpdf', '--static-id', *same[1:], '--encrypt', 'open', 'owner', bits, *more, '--', source, os.path.join(OUT, f'locked-{name}.pdf'))
    run('qpdf', '--static-id', '--static-aes-iv', '--encrypt', '', 'owner', '256', '--', source, os.path.join(OUT, 'locked-owner.pdf'))
    run('qpdf', '--static-id', '--object-streams=generate', '--linearize', os.path.join(OUT, 'letters.pdf'), os.path.join(OUT, 'packed.pdf'))
    os.remove(source)


for make in (pictures, colors, letters, paths, frames, locks):
    make()
