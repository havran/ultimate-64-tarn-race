"""python3 build.py [--measure] [--disk]: makes build/race.prg, the game for a plain C64. --measure: build/race_m.prg for tools/timing.py; --disk: build/race_d.prg for disk/disk.py"""
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
BUILD = os.path.join(ROOT, "build")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import gen
import people

measure = "--measure" in sys.argv
disk = "--disk" in sys.argv
name = "race_m" if measure else "race_d" if disk else "race"
out = os.path.join(BUILD, name + ".prg")
os.makedirs(BUILD, exist_ok=True)
if disk:
    sys.path.insert(0, os.path.join(ROOT, "disk"))
    import numbers_of_parts
    numbers_of_parts.write()
if os.path.exists(out):         # an old one would be worse than none
    os.remove(out)
subprocess.run([sys.executable, os.path.join(ROOT, "tools", "gen.py")], check=True)
asm = shutil.which("64tass") or sys.exit("64tass is not on the PATH")


def assemble():
    subprocess.run([asm, "-a", "-q", "-B", os.path.join(ROOT, "src", "main.asm"), "-o", out, "-l", os.path.join(BUILD, name + ".lbl")]
                   + ["-D", "MEASURE=1"] * measure + ["-D", "DISK=1"] * disk, check=True)
    with open(os.path.join(BUILD, name + ".lbl")) as f:
        return f.read()


def parts(data, rooms):
    """names and records, packed, in as many pieces as there are holes for them (src/packed.asm): as much as fits into each"""
    for i, room in enumerate(rooms):
        low, high = 0, len(data)
        while low < high:
            middle = (low + high + 1) // 2
            if len(gen.packed("people_%d" % (i + 1), data[:middle])) <= room:
                low = middle
            else:
                high = middle - 1
        packed = gen.packed("people_%d" % (i + 1), data[:low] or b"\0")     # one byte too many at the end does not matter
        print("names and records, part %d: %d bytes packed %d of %d" % (i + 1, low, len(packed), room))
        data = data[low:]
    if data:
        sys.exit("no room for the last %d bytes of src/people.asm" % len(data))


for i in range(4):              # first without it: it needs the labels of the race
    gen.write("people_%d.pck" % (i + 1), b"")
    if os.path.exists(os.path.join(BUILD, "people_%d.raw" % (i + 1))):
        os.remove(os.path.join(BUILD, "people_%d.raw" % (i + 1)))
rooms = [int(v, 0) for v in re.search(r"^PEOPLE_ROOM\s*=\s*\[(.*)\]", assemble().replace("$", "0x"), re.M)[1].split(",")]
names = people.assemble("race", name, disk)
parts(names, rooms)
assemble()
if people.assemble("race", name, disk) != names:
    sys.exit("the labels have moved")
print("build/%s.prg: %d bytes" % (name, os.path.getsize(out)))
