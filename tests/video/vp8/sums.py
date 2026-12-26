#!/usr/bin/env python3
"""The Adler-32 of every picture that is shown, as another decoder makes it.

    python3 sums.py DECODER FILE...     # DECODER: libvpx or vp8 (that of ffmpeg)

One line for each file: its name without .ivf, and the sums. sums.txt was made
this way, with libvpx.
"""

import os
import subprocess
import sys

for path in sys.argv[2:]:
    said = subprocess.run(
        ["ffmpeg", "-nostdin", "-v", "error", "-c:v", sys.argv[1], "-i", path, "-autoscale", "0",
         "-fps_mode", "passthrough", "-f", "framecrc", "-"], capture_output=True, text=True).stdout
    sums = [str(int(line.split(",")[5], 16)) for line in said.split("\n") if line and line[0] != "#"]
    print(os.path.basename(path)[:-4], *sums)
