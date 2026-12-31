"""Assembles src/people.asm (names, list, the file in the Ultimate) for one of the 2D races; build.py and spin/build.py call it. The labels that it takes from the race come out of the race's own list"""
import os
import re
import subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUILD = os.path.join(ROOT, "build")
SECTIONS = {"race": 0xb0, "spin": 0x120, "ring": 0x190}        # where the best of all for this race begin in the file, see ../../src/book.asm


def labels(name):
    with open(os.path.join(BUILD, name + ".lbl")) as f:
        return {m[1]: int(m[3], 16 if m[2] else 10) for m in re.finditer(r"^(\w+)\s*=\s*(\$?)([0-9a-f]+)\s*$", f.read(), re.M)}


def assemble(program, labels_of=None, disk=False):
    """program: race or spin. -> the bytes for PEOPLE_AT. disk: for ../disk"""
    folder = os.path.join(BUILD, "people_" + program + "_disk" * disk)
    os.makedirs(folder, exist_ok=True)
    source = os.path.join(ROOT, "src", "people.asm")
    with open(source) as f:
        text = "\n".join(line.split(";")[0] for line in f)
    known = labels(labels_of or program)
    more = ""
    if disk:
        with open(os.path.join(ROOT, "disk", "put.asm")) as f:
            more = "\n".join(line.split(";")[0] for line in f)
    words, own = set(re.findall(r"\w+", text + more)), set(re.findall(r"^(\w+)", text, re.M))
    with open(os.path.join(folder, "game.inc"), "w") as f:
        f.write("SECTION = $%x\n" % SECTIONS[program] + "".join("%s = $%x\n" % (w, known[w]) for w in sorted(words - own) if w in known))
    out = os.path.join(folder, "people.bin")
    if os.path.exists(out):
        os.remove(out)
    subprocess.run(["64tass", "-a", "-q", "-C", "-B", "--nostart", "-I", folder, source, "-o", out, "-l", os.path.join(BUILD, "people_%s.lbl" % (program + "_disk" * disk))] + ["-D", "DISK=1"] * disk, check=True)
    with open(out, "rb") as f:
        return f.read()
