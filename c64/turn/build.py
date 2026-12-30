"""python3 turn/build.py [--ram]: build/turn.crt, a Magic Desk cartridge with the map that turns and what it needs in the REU; --ram: build/turn_ram.crt, without a REU, with all tracks"""
import json
import os
import re
import struct
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "build", "turn")
ram = "--ram" in sys.argv
name = "turn_ram" if ram else "turn"
crt = os.path.join(ROOT, "build", name + ".crt")
if os.path.exists(crt):
    os.remove(crt)
subprocess.run([sys.executable, os.path.join(ROOT, "turn", "gen.py")], check=True)
if ram:
    import gen_ram
    gen_ram.main()
BANK = 0x2000


def asm(source, out, *more):
    subprocess.run(["64tass", "-a", "-q", "--nostart", "-B", os.path.join(ROOT, "turn", source), "-o", os.path.join(OUT, out), "-l", os.path.join(ROOT, "build", name + ".lbl" if source == "main.asm" else name + "_cart.lbl"), *more], check=True)


def read(name):
    with open(os.path.join(OUT, name), "rb") as f:
        return f.read()


asm("main.asm", "program.bin", "-D", "RAM=%d" % ram)
program = read("program.bin")
banks = lambda data: [data[i:i + BANK].ljust(BANK, b"\0") for i in range(0, len(data), BANK)]
# what goes to the REU, or into the memory: each block packed by itself
labels = dict(re.findall(r"^(\w+)\s*=\s*(\$?[0-9a-f]+)\s*$", read("../%s.lbl" % name).decode(), re.M))
packer = os.path.join(OUT, "pack")
subprocess.run(["rustc", "-O", "-A", "warnings", "-o", packer, os.path.join(ROOT, "tools", "pack.rs")], check=True)


def pack(job):
    """A block of a stream: where it goes, how long it is, the packed bytes"""
    of, at, data = job
    path = os.path.join(OUT, "block_%d_%06x" % (of, at))
    with open(path, "wb") as f:
        f.write(data)
    subprocess.run([packer, "data", path, path + ".p"], check=True, stdout=subprocess.DEVNULL)
    with open(path + ".p", "rb") as f:
        return at.to_bytes(3, "little") + len(data).to_bytes(2, "little") + f.read()


if ram:                                         # a stream for each track, for the memory. $c000 is where the blocks are unpacked: the last one stays there
    number = lambda n: int(labels[n].lstrip("$"), 16 if labels[n][0] == "$" else 10)
    streams = []
    for k in range(len(gen_ram.tracks.TRACKS)):
        t = gen_ram.track(k)
        jobs = [(k, 0x400, t["way"]), (k, number("LETTERS") + 8 * gen_ram.SMALL_AT, t["small"]), (k, number("track_data"), t["track_data"])]
        for at, data in t["segments"]:
            cuts = [at] + [c for c in range(0, 0x10000, 4096) if at < c < at + len(data)] + [at + len(data)]
            jobs += [(k, a, data[a - at:b - at]) for a, b in zip(cuts, cuts[1:])]
        streams.append(sorted(jobs, key=lambda j: j[1] == 0xc000))
    names = [t["name"] for t in gen_ram.tracks.TRACKS]
else:                                           # for the REU
    with open(os.path.join(OUT, "blocks.json")) as f:
        reu, places = read("reu.bin"), json.load(f)
    streams, names = [[(0, at, reu[at:at + size]) for at, size in places]], ["LAGOON LOOP"]
with ThreadPoolExecutor(8) as e:
    streams = [b"".join(e.map(pack, jobs)) + b"\xff" * 5 for jobs in streams]
image = banks(program)
rom, first = image, []
for s in streams:
    first.append(1 + len(rom))
    rom = rom + banks(s)
with open(os.path.join(OUT, "cart.inc"), "w") as f:
    f.write("RAM = %d\nBEGIN = %s\nPAGES = %d\nTRACKS = %d\nfirst_banks .macro\n    .byte %s\n    .endm\nnames .macro\n%s    .endm\n" % (
        ram, labels["begin"], (len(program) + 255) // 256, len(streams), ",".join(map(str, first)), "".join('    .text "%s"\n' % n.lower().ljust(16) for n in names)))
asm("cart.asm", "cart.bin")
rom = banks(read("cart.bin")) + rom
size = next(s for s in (8, 16, 32, 64) if s >= len(rom))
used = len(rom)
rom += [b"\xff" * BANK] * (size - used)
with open(crt, "wb") as f:
    f.write(b"C64 CARTRIDGE   " + struct.pack(">IHHBB6x", 64, 0x100, 19, 0, 1) + b"TARN RACE TURN".ljust(32, b"\0"))
    for i, data in enumerate(rom):
        f.write(b"CHIP" + struct.pack(">IHHHH", 16 + BANK, 0, i, 0x8000, BANK) + data)
print("build/%s.crt: %d of %d banks, program %d bytes, packed %s" % (name, used, size, len(program), [len(s) for s in streams]))
