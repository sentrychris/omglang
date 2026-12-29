#!/usr/bin/env python3
"""Makes the films of this folder with ffmpeg and ffprobe, and films.txt.

    make.py

Every film says by itself what has to be seen and heard at any moment, so that
a test needs nothing to compare with:

- Picture N of the 75 (25 in a second) is grey, 40 + 2 * N, and its corner
  above on the left is white.
- Sample N of the sound (8000 in a second) is N, and -N in the other track.
  All of it is packed without loss.
- The files in sound/ have three clicks, at 0.1, 0.25 and 0.45 seconds, because
  most of these kinds of sound lose something.

films.txt has what ffprobe finds in the films: for each packet its track, its
time in microseconds, whether it is a key, its bytes and their Adler-32.
"""
import json, math, os, struct, subprocess, tempfile

here = os.path.dirname(os.path.abspath(__file__))
work = tempfile.mkdtemp()


def ffmpeg(*args):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-bitexact", *args], check=True, cwd=here)


def raw(name, values):
    with open(f"{work}/{name}", "wb") as f:
        f.write(struct.pack(f"<{len(values)}h", *values))
    return f"{work}/{name}"


def words(name, lines):
    with open(f"{work}/{name}", "w") as f:
        for i, (a, b, text) in enumerate(lines):
            f.write(f"{i + 1}\n00:00:{a:06.3f} --> 00:00:{b:06.3f}\n{text}\n\n".replace(".", ","))
    return f"{work}/{name}"


SAMPLES = ["-f", "s16le", "-ar", "8000", "-ac", "1", "-i"]
up = raw("up.raw", list(range(24000)))
down = raw("down.raw", [-n for n in range(24000)])
half = raw("half.raw", list(range(8000)))
english = words("en.srt", [(0.5, 1.2, "Good <i>morning</i>"), (1.0, 2.0, "Hello"), (2.4, 2.8, "The end")])
german = words("de.srt", [(0.5, 1.2, "Guten Morgen"), (2.4, 2.8, "Ende")])
picture = ["-f", "lavfi", "-i", "color=black:s=128x72:r=25:d=3,format=yuv420p,geq=lum='if(lt(X,32)*lt(Y,18),235,40+2*N)':cb=128:cr=128"]
h264 = ["-c:v", "libx264", "-preset", "slow", "-crf", "8", "-g", "25", "-bf", "2", "-pix_fmt", "yuv420p", "-threads", "1"]
both = ["-map", "0:v", "-map", "1:a", "-map", "2:a", "-map", "3:s", "-map", "4:s",
        "-metadata:s:a:0", "language=eng", "-metadata:s:a:1", "language=ger", "-metadata:s:s:0", "language=eng", "-metadata:s:s:1", "language=ger"]
inputs = [*picture, *SAMPLES, up, *SAMPLES, down, "-i", english, "-i", german]

ffmpeg(*inputs, *both, *h264, "-c:a", "flac", "-c:s", "srt", "-metadata", "title=A small film", "-metadata:s:a:1", "title=The other way", "film.mkv")
ffmpeg(*inputs, *both, *h264, "-c:a", "alac", "-c:s", "mov_text", "film.mp4")
# as a phone makes them, on its side, and as web sites send them, in pieces
# (without pictures that need a later one: ffmpeg moves the times of those)
ffmpeg(*picture, *SAMPLES, up, "-map", "0:v", "-map", "1:a", *h264, "-bf", "0", "-c:a", "alac", f"{work}/phone.mp4")
ffmpeg("-display_rotation", "270", "-i", f"{work}/phone.mp4", "-c", "copy", "-movflags", "frag_keyframe+empty_moov+default_base_moof", "phone.mp4")
# as from the web: VP8, with pictures that are only there for others to be built from
web = ["-c:v", "libvpx", "-crf", "4", "-b:v", "2M", "-g", "25", "-auto-alt-ref", "1", "-lag-in-frames", "12", "-arnr-maxframes", "3", "-threads", "1"]
ffmpeg(*inputs, *both, *web, "-c:a", "flac", "-c:s", "srt", "-metadata", "title=A film of the web", "web.mkv")
web9 = ["-c:v", "libvpx-vp9", "-crf", "4", "-b:v", "0", "-g", "25", "-auto-alt-ref", "1", "-lag-in-frames", "12", "-arnr-maxframes", "3", "-row-mt", "0", "-threads", "1"]
ffmpeg(*inputs, *both, *web9, "-c:a", "flac", "-c:s", "srt", "-metadata", "title=A newer film of the web", "web9.mkv")
# and AV1, with 10 bits for a sample
av1 = ["-c:v", "libaom-av1", "-crf", "4", "-b:v", "0", "-g", "25", "-cpu-used", "4", "-lag-in-frames", "12", "-row-mt", "0", "-threads", "1", "-pix_fmt", "yuv420p10le"]
ffmpeg(*inputs, *both, *av1, "-c:a", "alac", "-c:s", "mov_text", "av1.mp4")
# VP9 with 10 bits and more light (HDR). Only the file says which curve that has: PQ
hdr = ["-t", "1", "-vf", "format=yuv420p10le,setparams=color_primaries=bt2020:color_trc=smpte2084:colorspace=bt2020nc", *web9, "-pix_fmt", "yuv420p10le"]
for name in ["hdr.mkv", "hdr.mp4"]:
    ffmpeg(*picture, *hdr, name)
# the sound begins a second later than the pictures, and is over before them
ffmpeg(*picture, "-itsoffset", "1", *SAMPLES, half, "-map", "0:v", "-map", "1:a", *h264, "-c:a", "flac", "late.mkv")
# with chapters, one of them without a name; MP4 has them twice, and one of the two lists leaves that out
marks = f"{work}/marks.txt"
with open(marks, "w") as f:
    f.write(";FFMETADATA1\n")
    for a, b, name in [(0, 1000, "The beginning"), (1000, 2200, "Größer; 森"), (2200, 3000, "")]:
        f.write(f"[CHAPTER]\nTIMEBASE=1/1000\nSTART={a}\nEND={b}\n" + (f"title={name}\n".replace(";", "\\;") if name else ""))
ffmpeg(*picture, "-i", marks, "-map", "0:v", "-map_chapters", "1", *h264, "chapters.mp4")
# nothing here can be shown
ffmpeg(*picture, *SAMPLES, up, "-map", "0:v", "-map", "1:a", "-c:v", "mpeg4", "-q:v", "20", "-c:a", "flac", "strange.mkv")

clicks = [0] * 28800
for at in (4800, 12000, 21600):
    for k in range(-60, 61):
        clicks[at + k] = round(24000 * math.exp(-(k / 12) ** 2))
clicks = raw("clicks.raw", clicks)
for name, codec in [("aac.mp4", ["aac", "-b:a", "96k"]), ("mp3.mkv", ["libmp3lame", "-b:a", "96k"]), ("opus.webm", ["libopus", "-b:a", "64k"]), ("vorbis.webm", ["libvorbis", "-q:a", "3"]),
                    ("big.mov", ["pcm_s24be"]), ("float.mkv", ["pcm_f32le"]), ("ac3.mkv", ["ac3", "-b:a", "96k"]), ("eac3.mp4", ["eac3", "-b:a", "96k"])]:
    ffmpeg("-f", "s16le", "-ar", "48000", "-ac", "1", "-i", clicks, "-t", "0.6", "-ar", "8000" if codec[0][:3] == "pcm" else "48000", "-c:a", *codec, f"sound/{name}")

# as a camcorder and as television have them: two fields in a picture, and the clicks. The
# subtitles are pictures too, those of a film made at random.
fields = ["-f", "s16le", "-ar", "48000", "-ac", "1", "-i", clicks]
ffmpeg(*picture, *fields, "-map", "0:v", "-map", "1:a", *h264, "-x264-params", "tff=1:threads=1", "-c:a", "ac3", "-b:a", "96k", "-mpegts_m2ts_mode", "1", "-f", "mpegts", "camera.m2ts")
ffmpeg(*picture, *fields, "-i", "../video/drawn/10447.mkv", "-map", "0:v", "-map", "1:a", "-map", "2:s:1", "-t", "3", "-c:v", "mpeg2video", "-flags", "+ilme+ildct+bitexact", "-g", "12", "-bf", "2", "-q:v", "2",
       "-threads", "1", "-c:a", "mp2", "-b:a", "96k", "-c:s", "dvbsub", "-metadata:s:s:0", "language=eng", "-f", "mpegts", "tv.ts")

with open(f"{here}/films.txt", "w", newline="\n") as out:
    for name in ["film.mkv", "film.mp4", "phone.mp4", "web.mkv", "web9.mkv", "av1.mp4", "hdr.mkv", "hdr.mp4", "late.mkv"]:
        said = subprocess.run(["ffprobe", "-v", "error", "-of", "json", "-show_packets", "-show_data_hash", "adler32", name], capture_output=True, text=True, cwd=here, check=True).stdout
        print(name, file=out)
        for p in sorted(json.loads(said)["packets"], key=lambda p: p["stream_index"]):
            print(p["stream_index"] + 1, round(float(p["pts_time"]) * 1e6), 1 if "K" in p["flags"] else 0, p["size"], int(p["data_hash"].split(":")[1], 16), file=out)
