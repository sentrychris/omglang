#!/usr/bin/env python3
"""Start a card in the emulated handheld, press keys and take pictures of its screen.

  drive.py QEMU CARD.img OUT STEP...

QEMU is a qemu-system-aarch64 with the machine rg35xxsp (see README.md in tools/rg35xxsp).
The card is written to, so give it a copy (cp --sparse=always). OUT gets serial.txt and the
pictures. The steps, one after the other:

  wait:TEXT      until TEXT is in serial.txt, 90 s at most; "Starting kernel" is a good first
  sleep:N        N seconds
  key:NAME       press and let go: z=A x=B f3=X f4=Y q=L1 e=R1 p=L2 tab=R2 ret=START
                 backspace=SELECT f1=MENU f12=POWER equal,minus=volume up,down,left,right
  down:NAME up:NAME   hold and let go; l is the lid (down:l closes it)
                 h held down makes the chip 100 degrees hot, each j takes 4 % out of the battery
  shot:NAME.png  a picture of the screen
  hmp:COMMAND    a command of QEMU's monitor: "eject -f sd0", "change sd0 CARD.img raw"

A new card first asks "Can you read this?": down:q down:e sleep:2 up:q up:e answers that.
With MACHINE=chips=lpddr3 in the environment it has the other kind of memory.
"hmp:qom-set /machine adapter true" plugs an adapter into its USB-C socket, with what QEMU
options in EXTRA have put there (-device usb-kbd,bus=usb-bus.0); false pulls it out.
"""
import json
import os
import socket
import subprocess
import sys
import time

if len(sys.argv) < 4:
    sys.exit(__doc__)
qemu, card, out = sys.argv[1:4]
os.makedirs(out, exist_ok=True)
where = os.path.join(out, "qmp")
if os.path.exists(where):
    os.remove(where)
serial = os.path.join(out, "serial.txt")
machine = ",".join(["rg35xxsp"] + ([os.environ["MACHINE"]] if os.environ.get("MACHINE") else []))
run = subprocess.Popen([qemu, "-M", machine, "-drive", f"if=sd,index=0,format=raw,file={card}", "-display", "none",
                        "-serial", f"file:{serial}", "-qmp", f"unix:{where},server,nowait", *os.environ.get("EXTRA", "").split()])
link = socket.socket(socket.AF_UNIX)
for _ in range(50):
    try:
        link.connect(where)
        break
    except OSError:
        time.sleep(0.1)
talk = link.makefile("rw")
talk.readline()


def do(command, **arguments):
    talk.write(json.dumps({"execute": command, "arguments": arguments}) + "\n")
    talk.flush()
    for line in talk:
        answer = json.loads(line)
        if "return" in answer or "error" in answer:
            return answer
    return {"error": "the machine is off"}


def press(names, down):
    do("input-send-event", events=[{"type": "key", "data": {"down": down, "key": {"type": "qcode", "data": name}}}
                                   for name in names.split(",")])


do("qmp_capabilities")
for step in sys.argv[4:]:
    what, _, how = step.partition(":")
    if run.poll() is not None:
        print("the machine is off before", step)
        break
    if what == "sleep":
        time.sleep(float(how))
    elif what == "wait":
        end = time.time() + 90
        while time.time() < end and how not in open(serial, errors="replace").read():
            time.sleep(0.2)
    elif what == "key":
        for down in (True, False):
            press(how, down)
            time.sleep(0.12)
    elif what in ("down", "up"):
        press(how, what == "down")
    elif what == "shot":
        do("screendump", filename=os.path.abspath(os.path.join(out, how)), format="png")
    elif what == "hmp":
        print(step, do("human-monitor-command", **{"command-line": how}).get("return", ""))
    else:
        print("not known:", step)
try:
    run.wait(3)
    print("it switched itself off")
except subprocess.TimeoutExpired:
    print("still running, stopped")
    run.kill()
