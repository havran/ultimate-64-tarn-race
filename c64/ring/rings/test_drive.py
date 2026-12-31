"""python3 test_drive.py [pictures]: the 6502 code of the ground on the views of a race, one after the other (tools/sim.c with POSES), against the model: rows 0 to 3 (0 to 6 in pictures with
"hurry", half of them) may be those of the picture before, moved, but not twice; all others, and the colours of the marks, must be right. After ring/build.py and test_rings.py"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
os.chdir(HERE)
count = sys.argv[1] if len(sys.argv) > 1 else "1500"
lab = {m[1]: m[2] for m in re.finditer(r"(?m)^ *(?:ring\.)?(\w+)\s*=\s*\$([0-9a-f]+)\s*$", open("build/ringtest.lbl").read())}
bad = 0
for track in "1234":
    poses, want = os.path.join(HERE, "build", "drive.txt"), "build/drive_" + track
    subprocess.run([sys.executable, os.path.join(ROOT, "tools", "profile.py"), "--ring", count, "--track", track, "--items"], check=True, stdout=subprocess.DEVNULL, env=dict(os.environ, POSES=poses))
    subprocess.run(["build/rings", "build", "drive", poses, want], check=True, stdout=subprocess.DEVNULL)
    bad += subprocess.run(["build/ringsim", "out", HERE + "/build/ringtest.bin", "build/poses.bin", "1"] + [lab[n] for n in ("draw", "bank_0", "spread", "marks_reset")] + [want]).returncode
    os.remove(want)
sys.exit(bad > 0)
