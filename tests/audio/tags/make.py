#!/usr/bin/env python3
"""Make files at random that say what their music is.

    make.py FOLDER SEED COUNT

Each has notes of one or more kinds, written in all the ways that are allowed
and in some that are not but that programs have used: ID3 versions 1, 2.2, 2.3
and 2.4, APE notes, the comments of FLAC, Ogg Vorbis and Opus, MP4, WAV and
AIFF. There is no music in them. list.txt in the folder says what a reader has
to find: the name, then title, artist, album, artist of the album, genre, year,
track, tracks, disc, discs, decibels for the song and for the album, how long
the picture is and a sum of its bytes, with tabs between them.

../README.md says how to compare them with other programs.
"""
import base64, os, random, struct, sys, zlib

GENRES = {0: 'Blues', 8: 'Jazz', 13: 'Pop', 17: 'Rock', 32: 'Classical', 52: 'Electronic', 80: 'Folk', 147: 'Synthpop', 191: 'Psybient'}

LETTERS = {
    'plain': 'abcdefghijklmnopqrstuvwxyz ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789 .,;:!?\'"()[]&+-/',
    'latin': 'aeiou nrst ÄÖÜäöüßéèêëàâçñøåæþðÿ¿¡«»',
    'windows': 'aeiou nrst ÄÖÜé€‘’“”–—…™Œœšž',
    'many': 'aé ЖщюяабвгΩλπ中文字日本語かなカナ한국어 עברית العربية',
    'more': 'a é中😀🎵𝄞𠀀',
}


def words(r, kind, most=40):
    out = ''.join(r.choice(LETTERS[kind]) for i in range(r.choice([1, 3, 12, r.randint(1, most)])))
    out = ' '.join(out.split())
    return out or 'x'


def number(r, most):
    return r.randint(1, most)


class Song:
    """What the file is to say."""
    def __init__(self, r, kind):
        self.r = r
        self.title = words(r, kind)
        self.artists = [words(r, kind) for i in range(r.choice([1, 1, 2, 3]))]
        self.artists = list(dict.fromkeys(self.artists))
        self.album = words(r, kind)
        self.album_artist = words(r, kind)
        self.year = r.randint(1000, 2999)
        self.track, self.tracks = number(r, 99), r.choice([0, number(r, 99)])
        self.disc, self.discs = number(r, 9), r.choice([0, number(r, 9)])
        self.genre = r.choice(sorted(GENRES))
        self.gain = r.randint(-2000, 2000) / 100
        self.album_gain = r.randint(-2000, 2000) / 100
        self.picture = r.choice([b'\xff\xd8\xff', b'\x89PNG\r\n\x1a\n']) + r.randbytes(r.choice([1, 50, 300]))
        self.has = {k for k in FIELDS if r.random() < 0.7}


FIELDS = ['title', 'artist', 'album', 'album_artist', 'genre', 'year', 'track', 'disc', 'gain', 'album_gain', 'picture']


def date(r, year):
    return r.choice(['%d', '%d', '%d-03-01', '%d-12-31T23:59:59', '%d ']) % year


def pair(a, b):
    return '%d/%d' % (a, b) if b else '%d' % a


# --- ID3 ----------------------------------------------------------------------------------------

def soft(n):
    return bytes([n >> 21 & 127, n >> 14 & 127, n >> 7 & 127, n & 127])


def loose(b):
    """A zero behind each 0xFF that would look like the beginning of music."""
    out = bytearray()
    for i, v in enumerate(b):
        out.append(v)
        if v == 255 and (i + 1 == len(b) or b[i + 1] == 0 or b[i + 1] >= 0xE0):
            out.append(0)
    return bytes(out)


def looks_like_utf8(b):
    try:
        b.decode()
    except UnicodeDecodeError:
        return False
    return True


def coded(r, version, texts, plain=False):
    """The texts in one of the ways of writing: its number, and the bytes."""
    ways = []
    for way in range(4 if version == 4 else 2):
        if way == 0:
            try:
                b = '\0'.join(texts).encode('latin-1' if r.random() < 0.7 else 'cp1252')
            except UnicodeEncodeError:
                continue
            if any(looks_like_utf8(t.encode('cp1252', 'replace')) or looks_like_utf8(t.encode('latin-1', 'replace')) for t in texts if not t.isascii()):
                continue
        ways.append(way)
    if not ways or r.random() < 0.1 and version < 4:
        ways.append(0 if r.random() < 0.1 else 1)
    way = r.choice(ways)
    if way == 0:
        try:
            return 0, [t.encode('latin-1') for t in texts], b'\0'
        except UnicodeEncodeError:
            return 0, [t.encode() for t in texts], b'\0'            # not allowed, but done
    if way == 1:
        code, mark = r.choice([('utf-16-le', b'\xff\xfe'), ('utf-16-be', b'\xfe\xff')])
        return 1, [mark + t.encode(code) for t in texts], b'\0\0'
    if way == 2:
        return 2, [t.encode('utf-16-be') for t in texts], b'\0\0'
    return 3, [t.encode() for t in texts], b'\0'


def id3(song, version):
    r = song.r
    names = dict(title=('TT2', 'TIT2'), artist=('TP1', 'TPE1'), album=('TAL', 'TALB'), album_artist=('TP2', 'TPE2'), genre=('TCO', 'TCON'),
                 year=('TYE', 'TYER'), track=('TRK', 'TRCK'), disc=('TPA', 'TPOS'))
    frames = []

    def text(name, texts, end=None):
        way, all, zero = coded(r, version, texts)
        b = bytes([way]) + zero.join(all)
        frames.append((name, b + (zero if r.random() < 0.3 else b'')))

    many = version == 4 or r.random() < 0.3
    for k in FIELDS:
        if k not in song.has:
            continue
        name = names.get(k, ('', ''))[version > 2]
        if k == 'artist':
            text(name, song.artists if many else [', '.join(song.artists)])
        elif k in ('title', 'album', 'album_artist'):
            text(name, [getattr(song, k)])
        elif k == 'genre':
            g = GENRES[song.genre]
            text(name, [r.choice([g, '(%d)' % song.genre, '%d' % song.genre, '(%d)%s' % (song.genre, g)])])
        elif k == 'year':
            if version == 4:
                name = 'TDRC'
            text(name, ['%d' % song.year if version < 4 else date(r, song.year).strip()])
        elif k in ('track', 'disc'):
            text(name, [pair(getattr(song, k), getattr(song, k + 's'))])
        elif k == 'gain' or k == 'album_gain':
            v = getattr(song, k)
            if version == 4 and r.random() < 0.3 and v * 512 == int(v * 512):
                frames.append(('RVA2', (b'track' if k == 'gain' else b'album') + b'\0\1' + struct.pack('>hBB', int(v * 512), 0, 0)))
            else:
                way, all, zero = coded(r, version, [r.choice(['REPLAYGAIN_%s_GAIN', 'replaygain_%s_gain']) % ('TRACK' if k == 'gain' else 'ALBUM'), '%.2f dB' % v])
                frames.append(('TXX' if version == 2 else 'TXXX', bytes([way]) + zero.join(all)))
        elif k == 'picture':
            pics = [(3, song.picture)]
            if r.random() < 0.3:
                pics.insert(r.randrange(2), (r.choice([0, 1, 2, 4, 8]), r.randbytes(20)))
            for kind, b in pics:
                way, all, zero = coded(r, version, [r.choice(['', 'the front', words(r, 'many', 9)])])
                head = b'JPG' if version == 2 else b'image/jpeg\0'
                frames.append(('PIC' if version == 2 else 'APIC', bytes([way]) + head + bytes([kind]) + all[0] + zero + b))
    # what a reader does not know, or has no use for
    for i in range(r.randrange(4)):
        frames.append((r.choice(['COM', 'ULT', 'XYZ'] if version == 2 else ['COMM', 'USLT', 'PRIV', 'XYZ1']), bytes([0]) + r.randbytes(r.choice([5, 60, 200]))))
    r.shuffle(frames)
    whole = version < 4 and r.random() < 0.4 or version == 4 and r.random() < 0.2
    wrong = version == 4 and r.random() < 0.15                      # sizes as in version 3
    body = b''
    for name, b in frames:
        if version == 2:
            body += name.encode() + struct.pack('>I', len(b))[1:] + b
            continue
        flags = 0
        size = len(b)
        front = b''
        if version == 3:
            if r.random() < 0.1:
                flags |= 0x80
                b = zlib.compress(b)
                front += struct.pack('>I', size)
            if r.random() < 0.1:
                flags |= 0x20
                front += b'G'
            body += name.encode() + struct.pack('>I', len(front + b)) + bytes([0, flags]) + front + b
            continue
        if r.random() < 0.1:
            flags |= 0x40
            front += b'G'
        if r.random() < 0.1:
            flags |= 0x08 | 0x01
            b = zlib.compress(b)
        elif r.random() < 0.2:
            flags |= 0x01
        if whole or r.random() < 0.2:
            flags |= 0x02
            b = loose(b)
        if flags & 1:
            front += soft(size)
        b = front + b
        body += name.encode() + (struct.pack('>I', len(b)) if wrong else soft(len(b))) + bytes([0, flags]) + b
    flags = 0
    if version > 2 and r.random() < 0.2 and not wrong:
        flags |= 0x40
        if version == 3:
            more = r.choice([struct.pack('>IHI', 6, 0, 0), struct.pack('>IHII', 10, 0x8000, 0, 77)])
        else:
            more = r.choice([soft(6) + b'\1\0', soft(12) + b'\1\x20\5' + bytes(5)])
        body = more + body
    if whole:
        flags |= 0x80
        if version < 4:
            body = loose(body)
    foot = version == 4 and r.random() < 0.2
    if not foot:
        body += bytes(r.choice([0, 0, 1, 9, 100]))
    else:
        flags |= 0x10
    head = bytes([version, 0, flags]) + soft(len(body))
    return b'ID3' + head + body + (b'3DI' + head if foot else b'')


def old(song):
    def text(s):
        return s.encode('latin-1')[:30].ljust(30, song.r.choice([b'\0', b' ']))
    has = song.has
    b = b'TAG' + text(song.title if 'title' in has else '') + text(song.artists[0] if 'artist' in has else '') + text(song.album if 'album' in has else '')
    b += (b'%d' % song.year if 'year' in has else bytes(4)) + bytes(28)
    return b + bytes([0, song.track if 'track' in has else 0, song.genre if 'genre' in has else 255])


def ape(song):
    r = song.r
    items = []
    names = dict(title='Title', artist='Artist', album='Album', album_artist='Album Artist', genre='Genre', year='Year', track='Track', disc='Disc',
                 gain='REPLAYGAIN_TRACK_GAIN', album_gain='REPLAYGAIN_ALBUM_GAIN', picture='Cover Art (Front)')
    for k in FIELDS:
        if k not in song.has:
            continue
        flags = 0
        if k == 'artist':
            b = '\0'.join(song.artists).encode()
        elif k == 'picture':
            flags = 2
            b = b'cover.jpg\0' + song.picture
        elif k == 'genre':
            b = GENRES[song.genre].encode()
        elif k == 'year':
            b = date(r, song.year).encode()
        elif k in ('track', 'disc'):
            b = pair(getattr(song, k), getattr(song, k + 's')).encode()
        elif 'gain' in k:
            b = b'%.2f dB' % getattr(song, k)
        else:
            b = getattr(song, k).encode()
        items.append(struct.pack('<II', len(b), flags) + r.choice([names[k], names[k].upper()]).encode() + b'\0' + b)
    r.shuffle(items)
    body = b''.join(items)
    head = struct.pack('<IIII', 2000, len(body) + 32, len(items), 0xA0000000) + bytes(8)
    foot = struct.pack('<IIII', 2000, len(body) + 32, len(items), 0x80000000) + bytes(8)
    return b'APETAGEX' + head + body + b'APETAGEX' + foot


# --- comments -----------------------------------------------------------------------------------

def picture_block(song, kind, b):
    mime, text = b'image/png', 'über'.encode()
    return struct.pack('>II', kind, len(mime)) + mime + struct.pack('>I', len(text)) + text + struct.pack('>IIIII', 9, 9, 24, 0, len(b)) + b


def comments(song, how):
    r = song.r
    out = []
    has = song.has

    def add(name, text):
        out.append((r.choice([name, name.lower(), name.title()]) + '=' + text).encode())

    if 'title' in has:
        add('TITLE', song.title)
    if 'artist' in has:
        for a in song.artists:
            add('ARTIST', a)
    if 'album' in has:
        add('ALBUM', song.album)
    if 'album_artist' in has:
        add(r.choice(['ALBUMARTIST', 'ALBUM ARTIST']), song.album_artist)
    if 'genre' in has:
        add('GENRE', GENRES[song.genre])
    if 'year' in has:
        add('DATE', date(r, song.year))
    for k, name in (('track', 'TRACK'), ('disc', 'DISC')):
        if k in has:
            n, all = getattr(song, k), getattr(song, k + 's')
            if all and r.random() < 0.5:
                add(name + 'NUMBER', pair(n, all))
            else:
                add(name + 'NUMBER', r.choice(['%d', '%02d']) % n)
                if all:
                    add(r.choice([name + 'TOTAL', 'TOTAL' + name + 'S']), '%d' % all)
    for k, name in (('gain', 'TRACK'), ('album_gain', 'ALBUM')):
        if k in has:
            if how == 'opus':
                v = round((getattr(song, k) - 5) * 256)
                setattr(song, k, v / 256 + 5)
                add('R128_%s_GAIN' % name, '%d' % v)
            else:
                add('REPLAYGAIN_%s_GAIN' % name, '%.2f dB' % getattr(song, k))
    if 'picture' in has and how != 'flac':
        out.append(b'METADATA_BLOCK_PICTURE=' + base64.b64encode(picture_block(song, 3, song.picture)))
        if r.random() < 0.3:
            out.append(b'METADATA_BLOCK_PICTURE=' + base64.b64encode(picture_block(song, 4, b'other')))
    if r.random() < 0.3:
        out.append(b'COMMENT=a=b=c')
    if r.random() < 0.1:
        out.append(b'no sign in here')
    if r.random() < 0.7:
        # those with the same name have to stay in order
        first = [c for c in out if not c.lower().startswith(b'artist=')]
        r.shuffle(first)
        out = first + [c for c in out if c.lower().startswith(b'artist=')]
    maker = r.choice([b'', b'make.py'])
    return struct.pack('<I', len(maker)) + maker + struct.pack('<I', len(out)) + b''.join(struct.pack('<I', len(c)) + c for c in out)


def flac(song):
    r = song.r
    blocks = [(0, bytes.fromhex('10001000000000000000') + bytes([0x0A, 0xC4, 0x42, 0xF0]) + bytes(20))]
    more = [(4, comments(song, 'flac'))]
    if 'picture' in song.has:
        more.append((6, picture_block(song, 3, song.picture)))
        if r.random() < 0.3:
            more.append((6, picture_block(song, 1, b'icon')))
    if r.random() < 0.5:
        more.append((1, bytes(r.choice([0, 100, 8000]))))
    r.shuffle(more)
    blocks += more
    out = b'fLaC'
    for i, (kind, b) in enumerate(blocks):
        out += bytes([kind | (i + 1 == len(blocks)) << 7]) + struct.pack('>I', len(b))[1:] + b
    return out


def crc(b):
    v = 0
    for x in b:
        v ^= x << 24
        for k in range(8):
            v = ((v << 1) ^ 0x04C11DB7 if v >> 31 else v << 1) & 0xFFFFFFFF
    return v


def pages(stream, packets):
    """The first packet on a page of its own, the others on the next ones."""
    out = []

    def page(sizes, body, goes_on, begins, whole):
        b = bytearray(b'OggS\0' + bytes([goes_on | begins << 1]) + struct.pack('<qIII', 0 if whole else -1, stream, len(out), 0) + bytes([len(sizes)]) + bytes(sizes) + body)
        b[22:26] = struct.pack('<I', crc(b))
        out.append(bytes(b))

    page([len(packets[0])], packets[0], False, True, True)
    sizes, body, goes_on = [], b'', False
    for b in packets[1:]:
        for at in range(0, len(b) + 1, 255):
            if len(sizes) == 255:
                page(sizes, body, goes_on, False, any(s < 255 for s in sizes))
                goes_on = sizes[-1] == 255
                sizes, body = [], b''
            part = b[at:at + 255]
            sizes.append(len(part))
            body += part
    page(sizes, body, goes_on, False, True)
    return b''.join(out)


def ogg(song):
    if song.r.random() < 0.5:
        head = b'OpusHead' + struct.pack('<BBHIhB', 1, 2, 312, 48000, 0, 0)
        return pages(7, [head, b'OpusTags' + comments(song, 'opus')])
    head = b'\1vorbis' + struct.pack('<IBIiiiBB', 0, 2, 44100, 0, 128000, 0, 0xB8, 1)
    return pages(7, [head, b'\3vorbis' + comments(song, 'vorbis') + b'\1', b'\5vorbis'])


# --- MP4, WAV, AIFF -----------------------------------------------------------------------------

def box(kind, body):
    return struct.pack('>I', len(body) + 8) + kind + body


def mp4(song):
    r = song.r
    items = []

    def data(kind, b):
        return box(b'data', struct.pack('>II', kind, 0) + b)

    def add(name, texts):
        items.append(box(name, b''.join(data(2, t.encode('utf-16-be')) if r.random() < 0.1 else data(1, t.encode()) for t in texts)))

    has = song.has
    if 'title' in has:
        add(b'\xa9nam', [song.title])
    if 'artist' in has:
        add(b'\xa9ART', song.artists)
    if 'album' in has:
        add(b'\xa9alb', [song.album])
    if 'album_artist' in has:
        add(b'aART', [song.album_artist])
    if 'genre' in has:
        if r.random() < 0.5:
            add(b'\xa9gen', [GENRES[song.genre]])
        else:
            items.append(box(b'gnre', data(0, struct.pack('>H', song.genre + 1))))
    if 'year' in has:
        add(b'\xa9day', [date(r, song.year)])
    if 'track' in has:
        items.append(box(b'trkn', data(0, struct.pack('>HHHH', 0, song.track, song.tracks, 0))))
    if 'disc' in has:
        items.append(box(b'disk', data(0, struct.pack('>HHH', 0, song.disc, song.discs))))
    for k, name in (('gain', b'track'), ('album_gain', b'album')):
        if k in has:
            items.append(box(b'----', box(b'mean', bytes(4) + b'com.apple.iTunes') + box(b'name', bytes(4) + b'replaygain_' + name + b'_gain')
                             + data(1, b'%.2f dB' % getattr(song, k))))
    if 'picture' in has:
        items.append(box(b'covr', data(13, song.picture) + (data(13, b'second') if r.random() < 0.3 else b'')))
    if r.random() < 0.3:
        items.append(box(b'\xa9too', data(1, b'make.py')))
    r.shuffle(items)
    handler = box(b'hdlr', bytes(8) + b'mdirappl' + bytes(9))
    meta = box(b'meta', (b'' if r.random() < 0.2 else bytes(4)) + handler + box(b'ilst', b''.join(items)) + box(b'free', bytes(50)))
    moov = box(b'moov', box(b'mvhd', bytes(100)) + box(b'udta', box(b'name', b'x') + meta))
    data = box(b'mdat', bytes(99))
    if r.random() < 0.2:
        data = struct.pack('>I4sQ', 1, b'mdat', 16 + 99) + bytes(99)
    return box(b'ftyp', b'M4A \0\0\0\0') + (moov + data if r.random() < 0.5 else data + moov)


def chunk(back, name, b, whole=True):
    return name + struct.pack('>I' if back else '<I', len(b)) + b + bytes(len(b) & 1)


def wav(song):
    """RIFF knows few of the fields; an ID3 in it knows all."""
    r = song.r
    parts = [chunk(False, b'fmt ', struct.pack('<HHIIHH', 1, 1, 8000, 16000, 2, 16)), chunk(False, b'data', bytes(r.choice([0, 7, 100])))]
    if r.random() < 0.5:
        song.has &= {'title', 'artist', 'album', 'genre', 'year', 'track'}
        song.artists = song.artists[:1]
        song.tracks = 0
        names = dict(title=b'INAM', artist=b'IART', album=b'IPRD', genre=b'IGNR', year=b'ICRD', track=r.choice([b'ITRK', b'IPRT']))
        info = b'INFO'
        for k in names:
            if k in song.has:
                v = song.artists[0] if k == 'artist' else GENRES[song.genre] if k == 'genre' else str(getattr(song, k))
                info += chunk(False, names[k], v.encode() + bytes(r.choice([0, 1, 2])))
        parts.insert(r.choice([1, 2]), chunk(False, b'LIST', info))
    else:
        parts.insert(r.choice([1, 2]), chunk(False, r.choice([b'id3 ', b'ID3 ']), id3(song, r.choice([3, 4]))))
    body = b'WAVE' + b''.join(parts)
    return b'RIFF' + struct.pack('<I', len(body)) + body


def aiff(song):
    r = song.r
    parts = [chunk(True, b'COMM', struct.pack('>hIh', 1, 0, 16) + b'\x40\x0b\xfa' + bytes(7)), chunk(True, b'SSND', bytes(8))]
    if r.random() < 0.3:
        song.has &= {'title', 'artist'}
        song.artists = song.artists[:1]
        if 'title' in song.has:
            parts.append(chunk(True, b'NAME', song.title.encode()))
        if 'artist' in song.has:
            parts.append(chunk(True, b'AUTH', song.artists[0].encode()))
    else:
        parts.insert(r.choice([1, 2]), chunk(True, b'ID3 ', id3(song, r.choice([2, 3, 4]))))
    body = b'AIFF' + b''.join(parts)
    return b'FORM' + struct.pack('>I', len(body)) + body


# --- a file -------------------------------------------------------------------------------------

def expected(name, song):
    has = song.has
    b = song.picture if 'picture' in has else b''
    sum = 0
    for v in b:
        sum = sum * 31 + v & 0xFFFFFFFF
    out = [name, song.title if 'title' in has else '', ', '.join(song.artists) if 'artist' in has else '', song.album if 'album' in has else '',
           song.album_artist if 'album_artist' in has else '', GENRES[song.genre] if 'genre' in has else '', song.year if 'year' in has else 0]
    out += [song.track, song.tracks] if 'track' in has else [0, 0]
    out += [song.disc, song.discs] if 'disc' in has else [0, 0]
    out += ['%.2f' % getattr(song, k) if k in has else 'false' for k in ('gain', 'album_gain')]
    return '\t'.join(map(str, out + [len(b), sum]))


def write(r):
    kind = r.choice(['mp3', 'mp3', 'mp3', 'flac', 'ogg', 'm4a', 'wav', 'aiff'])
    song = Song(r, r.choice(list(LETTERS)))
    if kind != 'mp3':
        data = dict(flac=flac, ogg=ogg, m4a=mp4, wav=wav, aiff=aiff)[kind](song)
        return kind, data, song
    music = b'\xff\xfb\x90\x64' + bytes(413)
    way = r.randrange(6)
    if way < 4:
        data = id3(song, r.choice([2, 3, 4]))
        if r.random() < 0.1:
            data = b'ID3\4\0\0\0\0\0\0' + data
        data += music
        if way == 0:                    # an old one that says less
            other = Song(r, 'plain')
            other.has = set()
            data += old(other)
        return kind, data, song
    if way == 4:
        return kind, music + ape(song), song
    # the old kind: 30 letters
    short = Song(r, 'plain')
    short.artists = [' '.join(short.artists[0][:30].split())]
    short.title, short.album = ' '.join(short.title[:30].split()), ' '.join(short.album[:30].split())
    short.has -= {'album_artist', 'disc', 'gain', 'album_gain', 'picture'}
    short.tracks = 0
    return kind, music + old(short), short


if __name__ == '__main__':
    folder, seed, count = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    os.makedirs(folder, exist_ok=True)
    lines = []
    for i in range(count):
        kind, data, song = write(random.Random(seed * 1000003 + i))
        name = 'odd-%d-%d.%s' % (seed, i, kind)
        with open(os.path.join(folder, name), 'wb') as f:
            f.write(data)
        lines.append(expected(name, song) + '\n')
    with open(os.path.join(folder, 'list.txt'), 'w') as f:
        f.writelines(lines)
