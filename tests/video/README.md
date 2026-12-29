# Test clips for tools/video

Small H.264 videos, and for each the checksum of every decoded
picture; and two clips with AAC sound ([below](#sound)). `tests/video.sh` decodes them with `tools/video/h264.omg` and
compares.

The clips and the checksums both come from ffmpeg, so the referee is a
decoder other than the one being tested. H.264 decoding is exact:
every correct decoder gives the same pictures.

| File | What it is |
| ---- | ---------- |
| `clip.mp4` | 82x66 (so the pictures are cropped), 20 pictures, an I picture every 10, up to 3 reference pictures, 2 slices a picture |
| `stream.h264` | a raw stream, 64x48, 8 pictures, intra refresh instead of I pictures, constrained intra prediction, deblocking offsets |
| `main.mp4` | Main profile: 80x64, 18 pictures, CABAC, B pictures, a fade-in coded with weighted prediction |
| `high.mp4` | High profile: 80x64, 18 pictures, CAVLC, 8x8 transforms, the JVT quantisation matrices, B pictures used as references, motion derived in time, 2 slices a picture |
| `bframes.h264` | a raw High profile stream, 64x48, 12 pictures, CABAC, B pictures: the decoder has to put the pictures in the order they are shown |
| `*.frames` | per picture: its number, and the Adler-32 checksum of its Y, U and V planes |

How they were made (ffmpeg 6.1 with libx264):

```sh
ffmpeg -f lavfi -i "testsrc2=size=82x66:rate=15" -frames:v 20 \
    -c:v libx264 -profile:v baseline -pix_fmt yuv420p \
    -g 10 -refs 3 -slices 2 -crf 30 -movflags +faststart clip.mp4

ffmpeg -f lavfi -i "mandelbrot=size=64x48:rate=10" -frames:v 8 \
    -c:v libx264 -profile:v baseline -pix_fmt yuv420p \
    -x264-params "intra-refresh=1:constrained-intra=1:deblock=2,-1" \
    -crf 26 -bsf:v h264_mp4toannexb -f h264 stream.h264

ffmpeg -f lavfi -i "testsrc2=size=80x64:rate=15" -frames:v 18 -vf "fade=in:0:12" \
    -c:v libx264 -profile:v main -pix_fmt yuv420p -g 12 -bf 2 -refs 3 \
    -x264-params "weightp=2:weightb=1:direct=auto:b-pyramid=none" \
    -crf 28 -movflags +faststart main.mp4

ffmpeg -f lavfi -i "mandelbrot=size=80x64:rate=15" -frames:v 18 \
    -c:v libx264 -profile:v high -coder 0 -pix_fmt yuv420p -bf 3 -refs 3 -slices 2 \
    -x264-params "direct=temporal:b-pyramid=normal:cqm=jvt:weightp=0" \
    -crf 24 -movflags +faststart high.mp4

ffmpeg -f lavfi -i "mandelbrot=size=64x48:rate=10" -frames:v 12 \
    -c:v libx264 -profile:v high -pix_fmt yuv420p -bf 2 -g 6 \
    -x264-params "b-pyramid=none:open-gop=0" \
    -crf 22 -bsf:v h264_mp4toannexb -f h264 bframes.h264

# the checksums: the sixth column of framecrc, as a decimal number
ffmpeg -i clip.mp4 -an -fps_mode passthrough -f framecrc - | grep -v '^#' |
    gawk -F, '{ printf "%d %d\n", NR - 1, strtonum($6) }' > clip.mp4.frames
```

To check a clip of your own the same way:

```sh
omg tools/video/mp4info.omg your.mp4 --frames
```

## Clips at random

`clips/` has seven clips with settings of the encoder picked at random: profile,
kinds of motion search, B pictures, weights, slices, filters, sizes that are cropped,
quality from very low to very high. There were 160, all decoded to the pictures of
ffmpeg. To choose from them, 179 small mistakes were put into `h264.omg`, one at a
time: a number in a line picked at random was changed a little. The 160 clips noticed
159 of them, and so do these seven. Of the other 20 most change nothing (0 and 1 are the
same as a border for "less than nothing"), and some are in what x264 never writes.

The same can be done after a large change of the decoder: make many clips, compare all
of them, and see which mistakes nobody would notice.

## Pictures made of two fields

`fields/` has 17 raw H.264 films as camcorders and television make them. The eleven whose names begin with `fld`
come from `fields/make.py FOLDER FROM TO`, which writes films at random: pictures of one field, of two, and those
that mix both, in any order, every way to cut a square, references to fields and frames of all kinds in lists that are
put in another order, long-term ones, weights, all kinds of direct prediction. No encoder at hand writes single
fields. The six with an `x` are interlaced films of libx264 with settings picked at random; they have what
the others leave out, the numbers of the transform and the arithmetic coder.

1,200 and 237 of them were the same as from ffmpeg 6.1.1, with two things to know:

- **`ffmpeg -threads 1`**: with several threads it gives other pictures for some of these films, and not always the same ones;
- in the second field of a B picture that is built from the first, it reads for direct prediction what lay there before.
  `make.py` leaves that out.

Of 600 small mistakes in the lines that are new for fields, 436 changed one of 260 films, and these 17 notice all of them.
The others are mostly in what is only for damaged films or for several processors, or only make a buffer larger.

## MPEG-2 and MPEG-1

`mpeg2/make.py OUT SEED [old]` writes a film at random that uses what the standard allows for 4:2:0: pictures of one and of
two fields, all kinds of motion, both scans and both tables of codes, matrices, vectors that hide errors. `old` is
MPEG-1. 14 are checked in (`2-SEED.pk`, `1-SEED.pk`: each picture with its length in front), and `sums.txt` has the Adler-32
of each picture, all three planes one after the other. The standard leaves open how exactly the transform is
rounded, so two right decoders differ a little. This one was therefore compared in four ways:

- **The transform alone, with the exact formula**: `python3 mpeg2/exact.py` follows IEEE 1180, which says how good
  a transform has to be. It is never more than 1 beside, for about one sample in a thousand; the mean square error is 0.0011,
  and 0.02 are allowed. `mpeg2_test.omg` looks that the decoder's quicker way has the same results as the sums in there.
- **Films of an encoder, with ffmpeg 6.1.1 as it is** (`-idct faani`, which calculates with fractions): eight films of
  ffmpeg's encoder, 800 pictures. No sample is more than 2 beside, and at most 0.24 % differ at all. The same holds for
  three real recordings of television from ffmpeg's test files (`scte20.ts`, `mpeg2_field_encoding.ts`, `mp3ac325-4864-small.ts`,
  246 pictures), but for two pictures of which a part is missing: each decoder fills holes in its own way.
- **Random films, with ffmpeg repaired in three places**, but with its own transform: 240 films, 1,853 pictures, no
  sample more than 1 beside. Random films go to limits that encoders stay away from, and there ffmpeg 6.1.1 does not do
  what the standard says: it does not limit the numbers of a block to -2048 to 2047, does not leave a 0 as it is in
  MPEG-1, and takes vectors in whole samples for halves where a B picture of MPEG-1 leaves out squares. As it is, it differs
  a lot in such films. Nobody has told its makers.
- **Random films, with this repaired ffmpeg and our own transform in it**, written plainly: 1,000 films, all the same. That
  finds every mistake outside of the transform, and says nothing about the transform.

`sums.txt` comes from the last of these. Of 500 small mistakes in the decoder, 399 changed one of 181 films, or stopped it, and these 14 notice all of those. `mpeg2_test.omg` also decodes damaged films twice, with
others in between: the same must come out.

## Recordings

`ts/` has five recordings made with ffmpeg, and beside each what a reader has to find in it: how long it is, its tracks, all
packets with their times, length and sum, and the sums of the pictures.

| File | What it is |
| ---- | ---------- |
| `camera.m2ts` | as from a camcorder: pieces of 192 bytes, interlaced H.264, AC-3 |
| `wrap.ts` | interlaced MPEG-2 and MP2 in German; the clock starts anew in the middle, as it does every 26 hours |
| `joined.ts` | two recordings one behind the other, so the clock jumps by five minutes; H.264 and AAC |
| `latm.ts` | AAC packed as European stations do (LATM) |
| `subtitles.ts` | MPEG-2 with the subtitles of television |

`ts_test.omg FOLDER` compares them, jumps in them, and reads 60 of which pieces are lost, wrong or too many. `--make FILE`
writes what it finds, which was compared with ffprobe and ffmpeg (for MPEG-2 with the one that has our transform, see above).

`odd_test.omg` makes its recordings itself. Their pictures and sound cannot be decoded, but each says at which moment it was
made, so the test knows whether the reader gives the right time, and whether after a jump both rows begin where they should.
In them single times are wrong by 3 seconds to 5 hours, recordings were joined or a piece was cut out, the
film is 24 or 30 hours long, or its end is still empty. Others ask for very much with few bytes: a table that changes 600 times
and names 264 rows, 160,000 pictures of 25 bytes, 20,000 sets of parameters. With `--few` it does only what
is quick on every way to run it.

## VP8

`vp8/` has 27 tiny films, 1 to 40 pixels wide and high, and `sums.txt` the Adler-32 of
each of their pictures. `web_test.omg` decodes them, then once more without the
pictures that no other one needs, and then with some bytes changed: whatever comes out
of those has to be the same the second time, with other films in between.

They are made at random. `vp8/make.py FOLDER SEED FILMS [LARGEST SIDE]` chooses all
that stands in the head of a picture, and lets the macroblocks be random bytes, which
always mean something. So these films have what encoders do not write. To compare a
thousand others after a change of the decoder:

```sh
python3 tests/video/vp8/make.py many 1 1000
bin/omg --build tests/video/web_test.omg web_test
python3 tests/video/vp8/sums.py libvpx many/*.ivf > many/sums.txt
./web_test vp8 many
./web_test vp8 tests/video/vp8 --broken 1 10000      # and damaged ones
```

Two kinds of difference are not mistakes of ours. Films with large steps have numbers
that do not fit into 16 bits, about one film in twenty; every decoder makes something else
of those. And in films of kind 3 (the fourth, with chroma only by whole samples)
libvpx leaves out the chroma of some macroblocks that lie just outside of the picture:
one film in 25 of this kind.
ffmpeg differs from libvpx, and so from ours, where a step or a level of smoothing is
out of range before the last thing is added to it.

The 27 were chosen from 600 as [the clips of H.264](#clips-at-random) were: 1,500 small
mistakes in the decoder, one at a time. 1,314 of them changed something in some film,
and all of those are noticed by the 27. The bytes that nothing reads were cut off.

## VP9

`vp9/` is the same for VP9, and so are the commands, with `vp9` in place of `vp8` and
`libvpx-vp9` in place of `libvpx`. Its films are up to 100 pixels wide and high, or
1,100 wide and flat for pictures in several tiles. Every picture may have another size than the
one before.

The 31 were chosen from 718 with 1,600 small mistakes, one at a time. 1,463 of them changed
something in some film or in the blocks below, and the 31 films and those blocks notice all of
them. The first round had shown what the random films left out, because nobody noticed
mistakes there: the longest vectors, segments without numbers, and many large numbers. Now
`make.py` writes them. Of the 136 that nobody notices, nearly all change nothing (what a list
holds before it is filled, `<` or `<=` where both are the same), and a few turn the last
digit of a cosine.

Again one film in twenty has numbers of more than 16 bits, of which libvpx, ffmpeg and we
make three different things. For smaller ones there are two ways to turn a block,
a quick one and that of the standard, and films seldom need the second.
So `web_test vp9` also turns 5,000 random blocks in both ways.

`certain.omg` asks the compiler what it knows of the busiest loops of all three decoders
in the program that decodes for the player. `vp9.Stream()` instead of `alloc make :=
vp9.Stream` and `make()` changes no picture, but it hides the whole module from the
compiler, and VP9 took 30 ms for a picture of 1280 x 720 instead of 18.

libvpx's own test films (`vp90-2-*.webm` and others, 159 of profile 0) are too large to be
here. They were decoded like libvpx after each step of the work.

### 10 and 12 bits

`vp9/make.py FOLDER SEED FILMS SIDE BITS` makes films with 10 or 12 bits a sample when `BITS` says so. A libvpx that can
decode them has to be built with `--enable-vp9-highbitdepth`; the one in ffmpeg of Debian and Ubuntu is.
The films 33 to 41 are such ones, chosen as above from 699 with 1,000 small mistakes in the parts of the decoder
that are only for them: 909 were noticed, and those by these nine films or the tests with blocks and edges below.
87 changed no picture of any film, as `<` or `<=` where both are the same, or what a list holds before it is filled; and 4
let the decoder run without end.
The sums are of the samples as they were packed, two bytes each. `web_test` also looks whether what
the player gets is the same picture with 8 bits, rounded.

`web_test vp9` smooths 5,000 random edges with 8, 10 and 12 bits, four samples at once as the decoder does, beside
the formula of the standard for one sample, and some of the random blocks that are turned in both ways have
10 and 12 bits.

One film in 300 has numbers of more than 20 bits, which no film may have. Our decoder and libvpx make different
things of them. ffmpeg's own decoder differs from libvpx in one random film of ten, because of steps and
levels that are out of range.

Two mistakes with 8 bits that nobody had noticed came out here. When a film changed its size
by so little that the number of its blocks stayed, the decoder kept what it knew of their segments (film 32, one of two
that show it among 10,000 with 8 bits). And a film that was opened and closed again and again, as a player does when somebody
jumps, kept a few megabytes each time.

## AV1

`av1/` has 13 small films from three encoders, libaom, SVT-AV1 and rav1e, made of test patterns of ffmpeg with
8, 10 and 12 bits, 4:2:0, 4:2:2 and 4:4:4, grain, screen content, tiles, and sizes that change on the way, and
`av1/random/` has 97 tiny ones made at random (153 KB). `sums.txt` has a sum for each picture (Adler-32 of its samples, two bytes each, beginning with 0).
They come from our decoder, on a day when all samples of these films were the same as those of `dav1d` 1.4.1.

`av1/make.py FOLDER SEED FILMS [LARGEST SIDE] [BITS] [COLOURS] [MOST PICTURES]` makes them. Nearly every bit
of an AV1 film is packed by an arithmetic coder whose odds change with each one, and what the next bit means depends on
all before it. So the maker is the decoder itself: `make.py` puts `writer.omg` in the place of
the procs that read a bit in a copy of it. Whenever that copy asks for a value, the writer picks one, writes it down
in the way the reader expects, and answers with it. It knows the names of the questions in the heads
of films and pictures, and keeps to the few values that the standard allows there (which pictures can be shown again,
which sizes fit, how far a vector may point). So a film uses whatever the decoder can read, and a value that no
decoder may meet does not get into one.

That finds what the decoder does wrong with a value it has understood. If it asked for the wrong thing, the film would be
wrong in the same way; then the other decoders would lose the thread at once.

`dav1d` 1.4.1 and `aomdec` of libaom 3.8.2 decoded 23,500 such films, and all samples are the same as ours, also with two, three, five
and seven processors in 4,000 of them. The first 400 showed one mistake. A film counts its pictures in few bits and begins again at 0, and of two that are half of the way
round apart each counts as the earlier one. We asked the wrong way round, and mirrored the vectors of such a picture. All 120 films of encoders
had been right.

To do the same after a change:

```sh
python3 tests/video/av1/make.py MANY 1 500        # 500 films
omg --build tests/video/av1_test.omg av1_test
for f in MANY/*.ivf; do
    ./av1_test --raw $f ours.yuv; dav1d -q -i $f -o theirs.yuv
    cmp ours.yuv theirs.yuv || echo $f
done
```

The 97 were chosen as above, with 4,353 mistakes in the decoder: 400 random films of 64 samples a side at most noticed
3,548 of them, and 300 others of up to 400 a side 210 of the rest. The 97 notice all of these 3,758. Of those that nobody noticed we read
all: most change nothing, some only matter for damaged films or several processors, and about 220 are in the exact way
that is there for blocks with very large numbers. Films seldom have such blocks. So `av1_ways_test.omg` gives
random blocks to the quick way and to the exact one and compares: this notices about half of the 220, and it found a mistake that no
film had shown. With 12 bits and the sharpest filter in both directions, samples that should have been white
became black where the brightest and the darkest samples alternate in a certain way. 400,000 blocks of each kind agree now.

Random films go through every line of the decoder but for films in several layers, of which it takes the largest picture as
other decoders do, and what only several processors need.

`av1_test tests/video/av1 --broken SEED FILMS` damages films, decodes them twice with others in between,
and complains if something differs or if a mistake is not one that the decoder knows.
Of the films that a player can show, a second decoder leaves out the pictures that no other one needs, and has to get
the same for the rest. Several processors are tested with the [film player](../films/README.md).

## H.265

`h265/` has 71 tiny films, and `h265_test.omg` does with them what `web_test.omg` does
with those above. [`../h265.sh`](../h265.sh) is a suite of its own, because
[OMG does not come with this decoder](../../docs/10-video.md#patents).

```sh
python3 tests/video/h265/make.py many 1 1000                # up to 136 pixels wide, 8 bits
python3 tests/video/h265/make.py many 1001 200 72 10 9      # 72, 10 bits, colours with 9
python3 tests/video/h265/make.py many 1201 100 72 8 0       # in black and white
bin/omg --build tests/video/h265/h265_test.omg h265_test
./h265_test --sums many/*.h265
./h265_test tests/video/h265 --broken 1 10000               # damaged ones
```

Random bytes make poor films in H.265: most say after a few squares that the picture
ends. So here the decoder itself chooses. `make.py` takes `h265.omg`, puts the procs of `writer.omg`
in place of those that read a bit or a number, and these choose what they give back and
write it down. The film is then all right for any decoder, and has everything the format
allows, as often as `writer.omg` wants. Heads, sets of pictures and slices are chosen before
that. (What the decoder understands wrongly is written wrongly too. Another decoder notices.)

The sums are of what [libde265](https://github.com/strukturag/libde265) 1.0.15 makes of them,
after more than 20,000 films were compared. It had mistakes that no usual film shows, which
were repaired for this: the pictures after an "end of bitstream" are not a new film to
it, P slices with weights use the switch for B slices, films with more than 8 bits are cut in the wrong
place, black and white ones make its program crash, offsets next to tiles and slices take the
order of the picture for that of decoding, and the weights of blocks of 32 are taken from the wrong
list. ffmpeg 6.1 shows some of these films in another way too, mostly where a picture has several slices
or tiles; its pictures were right where libde265 was wrong, and the other way round. The
178 official test films that ours can decode come out as from ffmpeg.

The 71 were chosen from 990 as [the clips of H.264](#clips-at-random) were, with one small
mistake at each of the 8,500 places where the decoder has a number, a comparison or a plus or minus.
6,821 of them changed something in some film, and the 71 notice all of those. The others
were read one by one. Most change nothing, but some showed what the random films left out, and when
`writer.omg` had learned that, the films showed a mistake in the decoder: vectors into the
same picture were stretched if it was more than 64 pictures away.

`quick.omg` compares the ways to do four samples at once with the plain ones, with numbers that
films seldom have. `programs_test.omg` is for the two programs that the film player and the
picture viewer start.

## HEIC photos

`heic/` has 13 small photos made by `heic/make.py`, with ffmpeg and x265: grids, overlays,
frames, turns and mirrors in any order, alpha, small copies, what a camera writes, and the
many ways to say in such a file where something is.

```sh
python3 tests/video/heic/make.py many 1 500
bin/omg --build tests/video/heic/heic_test.omg heic_test
./heic_test --sums many/*.heic
./heic_test --broken 1 10000 many/*.heic
```

600 were compared with [libheif](https://github.com/strukturag/libheif) 1.23.7, which had to
unpack them without turning and cutting, and numpy did that: no sample was more than 3 of 255 away.
libheif itself moves the colours by half a pixel when it cuts at an odd place, and it refuses files
that turn a picture twice. It uses other numbers for photos that do not say which colours they
have, but that they keep to the rules called MIAF; and it leaves wide colours and
HDR to the program that uses it. The photos of phones that ours was tried with (iPhones from 8 Plus to 13 Pro, a Samsung and a
Xiaomi, from the tests of other programs) are not here.

The 13 were chosen from 170 as above: of 928 mistakes in `heif.omg` and `heic.omg`, 676 changed one of
the 170, and the 13 notice all of those. The others change nothing, or only for damaged files;
for four of them `heic_test.omg` has checks of its own.

## AVIF photos

`avif/` has 16 small AVIF files, and `sums.txt` for each its size and a sum of its pixels, and the same of the small
copy in it, or of the photo where there is none. `make.py FOLDER SEED HOW_MANY` writes such files at random, with
libaom through ffmpeg and the boxes of `../heic/make.py`: black and white, 4:2:0, 4:2:2 and 4:4:4, 8, 10 and 12 bits,
the formulas for colours that AVIF allows (also green, blue and red without loss), with transparency, also already
multiplied into the colours, grids, turned, mirrored, cut, with a small copy. `layers.avif` and `progressive.avif` hold several pictures of one photo, one
better than the other. They are from the encoder of libavif, `avifenc`.

186 photos at random were compared with those of libavif 1.0.4 (`avifdec -d 16 -u nearest`, turned and cut by the
script that compared them, since avifdec does not). Those of 8 bits were at most 1 of 255 away, those of 10 and 12
bits at most 3, because OMG makes 8 bits of the samples before it works out the colours. In one photo that is
almost transparent and has its colours multiplied already, the difference was 5. With `-d 8` avifdec takes a faster
way that is less exact, up to 20 of 255. By default it also mixes the colours of neighbours where there are fewer
than pixels; OMG takes the nearest, as in films. Not compared, because avifdec does something else or refuses them:
photos put together from others lying over each other, photos with a colour profile and those whose colours go
further than those of screens. The checks of HEIC cover that code.

The 16 were chosen from 300 as above: of 1,100 mistakes in `avif.omg`, `photos.omg`, `heif.omg` and the part of `colour.omg` that photos
use, 845 changed one of the 300, and the 16 notice all of those. The others change nothing, or only for damaged
files, or for what is in HEIC files only, of which the 13 in `heic/` see more. `avif_test --broken SEED FILES FILE...` damages files; 9,000 ended with a
picture or with an error that the reader knows.

## Matroska files at random

`mkv/make.py FOLDER FROM TO` writes Matroska files that use what the format allows, and
beside each what a reader has to find in it. Eight are checked in, and
[`../films/films_test.omg`](../films/README.md) reads them. 2,000 others
were read right before it was checked in.

## Subtitles that are pictures

`drawn/make.py FOLDER FROM TO` writes Matroska files with two tracks of them, as on Blu-ray and as on
DVD, the same as files of their own (`.sup`; `.idx` with `.sub`, in two languages), and beside each what
has to be shown when: the place, the size and a sum of the pixels of every picture. Eleven are checked in, and
[`../films/films_test.omg`](../films/README.md) reads them, jumps in them, and reads damaged ones. 3,000 others were read
right before it was checked in.

The program that makes them and the one that reads them are by the same author, so what both take for right had to
be compared with somebody else: 544 pictures, the film once with them laid over black by ffmpeg 6.1 and once over
white, which gives the colours and how much each pixel covers. None was more than 2 of 255 away. ffmpeg does some
things in another way, and `make.py` has switches to leave them out (`CUT`, `UNNAMED`, `LATE`):

- it does not cut a part out of a Blu-ray picture;
- a colour that a new part of the film does not name has the value from before. Here it is transparent, as nothing
  from before is to be used;
- it begins with nothing when a disc says that its next file goes on with what is there;
- it does not show a DVD picture that has no end, and takes other colours when the film names none.

The eleven were chosen from 80 as above: of 869 mistakes in `drawn.omg`, 559 changed one of the 80, and the eleven
notice all of those. The others change nothing, or only for damaged files, or are in what makes a picture smaller and
larger; for that `films_test.omg` has checks of its own.

Television sends subtitles as pictures too. `drawn/television.py FOLDER FROM TO` makes films with those (DVB, by ETSI
EN 300 743) and what has to be seen when: regions, objects used several times, all ways to pack rows, colours that change.
3,400 came out as expected, 1,120 pictures of 300 films were the same as from ffmpeg 6.1.1, and so were the 66 of a real
recording. With `FFMPEG=1` it leaves out what ffmpeg does in another way: a colour that "changes nothing" shifts what follows, a
last short colour is ignored, and an object that no region shows ends the packet. Pictures packed as in PNG
(`object_coding_method` 2) are only in our own films; ffmpeg does not read them. `drawn/television/` has eleven,
chosen as above: of 569 small mistakes 485 were noticed by any film, and these eleven notice all of those.

## Sound

| File | What it is |
| ---- | ---------- |
| `sound.mp4` | 82x66, 12 pictures, with a sound track: AAC-LC, two channels at 48000 Hz, 39 blocks. Left a rising tone with bursts of noise (so the encoder switches to short blocks), right a tone that starts and stops |
| `mono.m4a` | sound only: AAC-LC, one channel at 22050 Hz, 14 blocks, decaying notes over noise, coded with noise substitution |
| `*.sound` | per block of sound: its number, and the Adler-32 checksum of its samples as 16-bit little-endian bytes |

AAC decoding is not exact as H.264 decoding is: two correct decoders
may differ in the last bit of a sample. So the `.sound` files hold what
`tools/video/aac.omg` itself gives (`tools/video/aacinfo.omg` prints
them), and `tests/video.sh` checks that every back end reproduces
them. That they are right was checked once, against ffmpeg, allowing
for that last bit:

```sh
ffmpeg -f lavfi -i "testsrc2=size=82x66:rate=15" \
    -f lavfi -i "aevalsrc=0.4*sin(2*PI*(300+900*t)*t)+0.3*random(0)*lt(mod(t\,0.2)\,0.02)|0.4*sin(2*PI*440*t)*gt(mod(t\,0.25)\,0.12):s=48000" \
    -t 0.8 -c:v libx264 -profile:v baseline -pix_fmt yuv420p -g 10 -crf 32 \
    -c:a aac -b:a 96k -movflags +faststart sound.mp4

ffmpeg -f lavfi -i "aevalsrc=0.5*sin(2*PI*220*t)*exp(-3*mod(t\,0.3))+0.1*random(1):s=22050" \
    -t 0.6 -c:a aac -b:a 32k -aac_pns 1 mono.m4a

# the comparison: both decoders' samples, which may differ by 1 at most
omg tools/video/aacinfo.omg sound.mp4 --pcm ours.raw
ffmpeg -ignore_editlist 1 -i sound.mp4 -vn -f s16le theirs.raw
python3 -c "
import numpy as np
a = np.fromfile('ours.raw', '<i2').astype(int)
b = np.fromfile('theirs.raw', '<i2').astype(int)
print(len(a), len(b), abs(a - b).max())"     # 79872 79872 1
```

## HE-AAC

`heaac/` has 36 tiny files, and `heaac_test.omg` does with them what `web_test.omg` does with the films
above: every block has to have the sum that is written down, and damaged files have to sound the same twice. [`../heaac.sh`](../heaac.sh) is a
suite of its own, because [OMG does not come with this decoder](../../docs/10-video.md#patents).

`make.omg` writes such files. The AAC with the lower half of the pitches comes from a file, and what is said about the upper half is drawn: headers, how a
block is divided, codes, loudness, noise, tones, the stereo of version 2. Its first lines list what can be asked for.

```sh
ffmpeg -f lavfi -i "aevalsrc=0.05*(random(0)-0.5)+0.01*sin(2*PI*t*1700):s=24000:d=2" \
    -c:a aac -b:a 20k -cutoff 12000 -aac_pns 0 core.aac      # one channel; for version 2 it has to be one
bin/omg --build tests/video/heaac/make.omg make
bin/omg --build tests/video/heaac/heaac_test.omg heaac_test
./make core.aac 1.aac 1 40                                   # seed 1, 40 blocks
./make core.aac 2.aac 2 40 ps                                # version 2
./heaac_test --sums 1.aac 2.aac 1.aac:jump
./heaac_test tests/video/heaac --broken 1 10000              # damaged ones
```

The sums are what our decoder gives, after it had been compared without rounding. About 1,000 files made at random, with
18 kinds of AAC in them, were compared with ffmpeg 6.1.1. That differs from the standard (ISO/IEC 14496-3), or from
Fraunhofer's decoder (fdk-aac 2.0.2) where the standard can be read in two ways, in places that no usual file shows, and was changed there for this:

- Single tones stay at their pitch when the bands change. ffmpeg keeps the number of the band.
- Two channels that are coupled share how much less tonal their bands are made, but only for the bands that there are.
- When a header turns the smoothing of the loudness on, the blocks before it count.
- The lowest bands of version 2 are mirrored, and so is the way from one set of numbers to the next, at both of its ends.
- A block that says nothing about the two sides goes on with the numbers from before. The phases are smoothed in any case, there are none
  if the header does not promise them, and none are left over from a header with 34 groups. The echo of bands that are no longer there fades by itself.
- What makes the copies less tonal is worked out with 64 bits.

Then all but a dozen were the same: no block was more than a five-thousandth of its loudness away. The dozen has 44100 or 48000 in the AAC and bands
without any sound, which are made up to 100,000 times louder, and the rounding of ffmpeg's 32 bits with them. That it is the rounding was tried with AAC
of clear tones, where 34 of 72 files differ by up to a two-hundredth: when a ten-millionth of the loudest band is added to our own
bands by chance, our sound changes in the same blocks by as much. All 71
files of the standard's conformance set whose names begin with `al_sbr` came out the same too, and so did five for which ffmpeg's own tests
have the sound of the reference decoder (at most 1.5 of 32,768 away), and 12 files of Fraunhofer's encoder in all three decoders.
Ubuntu's copy of Fraunhofer's library refuses HE-AAC; ours was built from its source.

The bands themselves were compared in another 306 files with a header in every block, 18,000 of them. `heaac_test.omg` works out the
bands of 18,432 headers and compares the sum of all.

The 36 were chosen from 450 as [the clips of H.264](#clips-at-random) were, with one small mistake at a time: they notice 733 of 796. The
other 63 were read one by one. They change nothing, or only what is done with damaged files. One showed what the random files left out, namely clicks out of silence, for which a rule
of the standard is made; three files have them now. A name
in `sums.txt` may have a word behind it. `:half` is the same file with the word that its rate is not to be doubled, `:late` is without its
first two blocks and so without a header, and `:jump` begins again in the middle after its end.

`clip.mp4`, `clip.mkv`, `v1.m4a` and `v2.aac` are for `programs_test.omg`, which plays them with the parts of OMG Music and OMG Films, with and without
the program that they start. The pictures are those of `../clip.mp4`, the sound is from `make.omg`.
