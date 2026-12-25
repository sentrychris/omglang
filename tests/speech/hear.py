#!/usr/bin/env python3
"""How much of what a voice says do programs understand that write down speech?

    hear.py [--show] [--vosk DIR] SENTENCES COMMAND [ARGUMENT]...

SENTENCES is a file with one on each line. The command says one of them: it is
run with the sentence as its last argument, and {} stands for the sound file
that it has to write. --show prints what was misheard. See README.md.
"""
import argparse
import json
import math
import os
import re
import subprocess
import tempfile

import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly

RATE = 16000
# what the programs write in digits
NUMBERS = {"0": "zero", "1": "one", "2": "two", "3": "three", "4": "four", "5": "five", "9": "nine", "10": "ten",
           "12": "twelve", "50": "fifty", "70": "seventy", "70%": "seventy percent"}


def load(path):
    rate, x = wavfile.read(path)
    x = x.astype(np.float32) / 32768
    if x.ndim > 1:
        x = x[:, 0]
    g = math.gcd(rate, RATE)
    return resample_poly(x, RATE // g, rate // g).astype(np.float32)


def words(text):
    text = re.sub(r"[^a-z0-9%' ]", " ", text.lower().replace("checkbox", "check box"))
    return " ".join(NUMBERS.get(w, w) for w in text.split()).split()


def mistakes(a, b):
    """How many words have to be changed, left out or put in to make b of a."""
    d = list(range(len(b) + 1))
    for i, x in enumerate(a):
        before, d = d, [i + 1]
        for j, y in enumerate(b):
            d.append(min(before[j] + (x != y), before[j + 1] + 1, d[j] + 1))
    return d[-1]


def whisper(sounds):
    from faster_whisper import WhisperModel
    model = WhisperModel("base.en", device="cpu", compute_type="int8")
    for x in sounds:
        x = np.concatenate([np.zeros(RATE // 4, np.float32), x, np.zeros(RATE // 2, np.float32)])
        parts, _ = model.transcribe(x, beam_size=5, temperature=0, language="en", condition_on_previous_text=False)
        yield " ".join(p.text.strip() for p in parts)


def vosk(sounds, folder):
    import vosk
    vosk.SetLogLevel(-1)
    model = vosk.Model(folder)
    for x in sounds:
        ears = vosk.KaldiRecognizer(model, RATE)
        x = np.concatenate([x, np.zeros(RATE // 2, np.float32)])
        data = (x * 32767).clip(-32768, 32767).astype(np.int16).tobytes()
        text = []
        for i in range(0, len(data), 8000):
            if ears.AcceptWaveform(data[i:i + 8000]):
                text.append(json.loads(ears.Result())["text"])
        text.append(json.loads(ears.FinalResult())["text"])
        yield " ".join(text)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--show", action="store_true")
    p.add_argument("--vosk", metavar="DIR")
    p.add_argument("sentences")
    p.add_argument("command", nargs=argparse.REMAINDER)
    a = p.parse_args()
    with open(a.sentences) as f:
        said = [line.strip() for line in f if line.strip() and not line.startswith("#")]
    sounds = []
    with tempfile.TemporaryDirectory() as folder:
        for i, s in enumerate(said):
            path = os.path.join(folder, f"{i}.wav")
            subprocess.run([x.replace("{}", path) for x in a.command] + [s], check=True, stdout=subprocess.DEVNULL)
            sounds.append(load(path))
    seconds = sum(len(x) for x in sounds) / RATE
    print(f"{len(said)} sentences, {60 * sum(len(words(s)) for s in said) / seconds:.0f} words a minute")
    for name, ears in [("whisper", whisper)] + ([("vosk", lambda x: vosk(x, a.vosk))] if a.vosk else []):
        wrong = total = 0
        for s, h in zip(said, ears(sounds)):
            n = mistakes(words(s), words(h))
            wrong += n
            total += len(words(s))
            if n and a.show:
                print(f"  {name} {n}: {s}  ->  {h}")
        print(f"{name}: {wrong} of {total} words wrong, {100 * wrong / total:.0f} %")


if __name__ == "__main__":
    main()
