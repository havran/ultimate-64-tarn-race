"""python3 test_rings.py [views for each track]: the real 6502 code (simulator) against the model, on all four tracks: views as one drives, anywhere in any direction, near the marks. Cycles without interrupts and bad lines.
Behind it: where the time goes, average of a picture"""
import bisect
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
os.chdir(HERE)
count = int(sys.argv[1]) if len(sys.argv) > 1 else 3000
run = lambda *a: subprocess.run(a, check=True)
run("gcc", "-O2", "-w", "-o", "build/ringsim", "ringsim.c")
run("build/rings", "build", "poses", "build/poses.bin", str(count))
run("64tass", "-a", "-q", "-b", "ringtest.asm", "-o", "build/ringtest.bin", "-l", "build/ringtest.lbl")
lab = {m[1]: int(m[2], 16) for m in re.finditer(r"(?m)^ *([\w.]+)\s*=\s*\$([0-9a-f]+)\s*$", open("build/ringtest.lbl").read())}
find = lambda n: next(v for k, v in lab.items() if k in (n, "ring." + n))
bad = subprocess.run(["build/ringsim", "out", HERE + "/build/ringtest.bin", "build/poses.bin", str(count)] + ["%x" % find(n) for n in ("draw", "bank_0", "spread", "marks_reset")]).returncode
places = sorted((v, k) for k, v in lab.items() if 0x800 <= v < 0x1000 or 0x6c00 <= v < 0x7800)
parts = {}
for line in open("build/prof.txt"):
    a, c, _ = line.split()
    a = int(a, 16)
    name = "cartridge" if a >= 0x8000 else places[bisect.bisect(places, (a, "~")) - 1][1]
    parts[name] = parts.get(name, 0) + float(c)
print(", ".join("%s %d" % (k.replace("ring.", ""), v) for k, v in sorted(parts.items(), key=lambda q: -q[1])))
sys.exit(bad)
