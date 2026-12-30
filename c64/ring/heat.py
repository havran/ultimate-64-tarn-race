"""python3 ring/heat.py LABEL [LABEL]: the lines of the program from LABEL to the next one (or to LABEL 2) with their cycles a picture; after python3 tools/profile.py --ring"""
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import people

names = people.labels("ring")
listing = os.path.join(ROOT, "build", "ring", "listing.txt")
subprocess.run(["64tass", "-a", "-q", "-w", "--nostart", "-B", os.path.join(ROOT, "ring", "main.asm"), "-o", "/dev/null", "-L", listing], check=True)
with open(os.path.join(ROOT, "build", "ring.prof")) as f:
    cost = {int(a, 16): (float(c), float(n)) for a, c, n in map(str.split, f)}
a = names[sys.argv[1]]
b = names[sys.argv[2]] if len(sys.argv) > 2 else min(v for v in names.values() if v > a)
with open(listing) as f:
    for line in f:
        m = re.match(r"[.>]([0-9a-f]{4})\s", line)
        if m and a <= int(m[1], 16) < b:
            if sum(cost.get(int(m[1], 16), (0, 0))) > 0 or "--all" in sys.argv:
                print("%8.1f %6.2f  %s" % (*cost.get(int(m[1], 16), (0, 0)), line.rstrip()))
