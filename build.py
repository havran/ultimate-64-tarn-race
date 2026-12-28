"""python3 build.py: makes build/race.prg for the real Ultimate and build/race_emu.prg for ue2emu, which shows the pixels at another time"""
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, "build", "race")
subprocess.run([sys.executable, os.path.join(ROOT, "tools", "gen.py")], check=True)
asm = shutil.which("64tass") or sys.exit("64tass is not on the PATH")
for out, more in (OUT, []), (OUT + "_emu", ["-D", "SHIFT=140"]):
    for end in ".prg", ".lbl":
        if os.path.exists(out + end):
            os.remove(out + end)
    subprocess.run([asm, "-a", "-q", os.path.join(ROOT, "src", "main.asm"), "-o", out + ".prg", "-l", out + ".lbl"] + more, check=True)
    print("%s: %d bytes" % (os.path.relpath(out + ".prg", ROOT), os.path.getsize(out + ".prg")))
