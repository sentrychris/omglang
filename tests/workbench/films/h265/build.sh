#!/bin/bash
# one joined program, as a file: quicker than make.py for many films
cd /tmp/w/h265/tests/video/h265 && python3 - <<'P'
import sys; sys.path.insert(0,'.')
import make
open('/tmp/hevc/rand/make.omg','w').write(make.joined()+open('/tmp/hevc/rand/facts.omg').read())
P
/tmp/w/h265/bin/omg --build /tmp/hevc/rand/make.omg /tmp/hevc/rand/make
