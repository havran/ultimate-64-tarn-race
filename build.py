"""python3 build.py [--quick] [--disk]: makes build/race.prg for the real Ultimate and build/race_emu.prg for ue2emu, which shows the pixels at another time. --quick: only race_emu.prg.
--disk: only build/race_disk.prg, for c64/disk/disk.py (with --emu as race_emu.prg).
Both are packed: a part of the program lies under the I/O, so it cannot be loaded as it is. raw.prg and raw_emu.prg are not packed (tools/test_packed.py)"""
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


def pack(name, raw):
    with open(os.path.join(BUILD, name + ".lbl")) as f:
        entry = re.search(r"^boot\s*= (\$?)(\w+)", f.read(), re.M)
    entry = int(entry[2], 16 if entry[1] else 10)
    subprocess.run([packer, os.path.join(BUILD, raw + ".prg"), os.path.join(BUILD, name + ".prg"), "%x" % entry, os.path.join(BUILD, "unpacker.bin")], check=True)


quick, disk = "--quick" in sys.argv, "--disk" in sys.argv
EMU = ["-D", "SHIFT=140"]
kinds = [("race_disk", "raw_disk", ["-D", "DISK=1"] + EMU * ("--emu" in sys.argv))] if disk else [("race_emu", "raw_emu", EMU)] + ([] if quick else [("race", "raw", [])])
if disk:
    sys.path.insert(0, os.path.join(ROOT, "c64", "disk"))
    import numbers_of_parts
    numbers_of_parts.write()
for name in ["race_disk.prg"] if disk else ["race.prg", "race_emu.prg"]:        # an old one would be worse than none
    if os.path.exists(os.path.join(BUILD, name)):
        os.remove(os.path.join(BUILD, name))
source, packer = os.path.join(ROOT, "tools", "pack.rs"), os.path.join(BUILD, "pack")
if not os.path.exists(packer) or os.path.getmtime(packer) < os.path.getmtime(source):
    subprocess.run(["rustc", "-O", "-o", packer, source], check=True)
assemble("unpacker.asm", os.path.join(BUILD, "unpacker.bin"), "-b")
for name, raw, more in kinds:
    assemble("main.asm", os.path.join(BUILD, raw + ".prg"), "-l", os.path.join(BUILD, name + ".lbl"), *more)
    pack(name, raw)
for name in sorted(os.listdir(BUILD)):
    if name.startswith("race") and name.endswith(".prg"):
        print("build/%s: %d bytes" % (name, os.path.getsize(os.path.join(BUILD, name))))
