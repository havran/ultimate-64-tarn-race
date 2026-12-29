"""python3 build.py [track] [--measure]: makes build/race.prg, the game for a plain C64. --measure: build/race_m.prg for tools/timing.py"""
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
BUILD = os.path.join(ROOT, "build")
measure = "--measure" in sys.argv
name = "race_m" if measure else "race"
out = os.path.join(BUILD, name + ".prg")
if os.path.exists(out):         # an old one would be worse than none
    os.remove(out)
subprocess.run([sys.executable, os.path.join(ROOT, "tools", "gen.py")] + [a for a in sys.argv[1:] if a[0] != "-"], check=True)
asm = shutil.which("64tass") or sys.exit("64tass is not on the PATH")
subprocess.run([asm, "-a", "-q", "-B", os.path.join(ROOT, "src", "main.asm"), "-o", out, "-l", os.path.join(BUILD, name + ".lbl")]
               + (["-D", "MEASURE=1"] if measure else []), check=True)
print("build/%s.prg: %d bytes" % (name, os.path.getsize(out)))
