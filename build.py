"""python3 build.py [--quick]: makes build/race.prg for the real Ultimate, packed, and build/race_emu.prg for ue2emu, which shows the pixels at another time.
race_emu.prg is not packed; race_emu_packed.prg is the same as race.prg but for ue2emu (tools/test_packed.py). --quick: only race_emu.prg"""
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
BUILD = os.path.join(ROOT, "build")
subprocess.run([sys.executable, os.path.join(ROOT, "tools", "gen.py")], check=True)
asm = shutil.which("64tass") or sys.exit("64tass is not on the PATH")


def assemble(source, out, *more):
    if os.path.exists(out):
        os.remove(out)
    subprocess.run([asm, "-a", "-q", os.path.join(ROOT, "src", source), "-o", out] + list(more), check=True)


def pack(name, out):
    with open(os.path.join(BUILD, name + ".lbl")) as f:
        entry = re.search(r"^boot\s*= (\$?)(\w+)", f.read(), re.M)
    entry = int(entry[2], 16 if entry[1] else 10)
    subprocess.run([packer, os.path.join(BUILD, name + ".prg"), os.path.join(BUILD, out + ".prg"), "%x" % entry, os.path.join(BUILD, "unpacker.bin")], check=True)


quick = "--quick" in sys.argv
for name in ["race.prg", "race_emu_packed.prg"]:        # an old one would be worse than none
    if os.path.exists(os.path.join(BUILD, name)):
        os.remove(os.path.join(BUILD, name))
for name, more in [("race_emu", ["-D", "SHIFT=140"])] + ([] if quick else [("race_raw", [])]):
    assemble("main.asm", os.path.join(BUILD, name + ".prg"), "-l", os.path.join(BUILD, name + ".lbl"), *more)
if not quick:
    source, packer = os.path.join(ROOT, "tools", "pack.rs"), os.path.join(BUILD, "pack")
    if not os.path.exists(packer) or os.path.getmtime(packer) < os.path.getmtime(source):
        subprocess.run(["rustc", "-O", "-o", packer, source], check=True)
    assemble("unpacker.asm", os.path.join(BUILD, "unpacker.bin"), "-b")
    pack("race_raw", "race")
    pack("race_emu", "race_emu_packed")
for name in sorted(os.listdir(BUILD)):
    if name.startswith("race") and name.endswith(".prg"):
        print("build/%s: %d bytes" % (name, os.path.getsize(os.path.join(BUILD, name))))
