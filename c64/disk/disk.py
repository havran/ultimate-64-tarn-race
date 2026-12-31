"""python3 disk/disk.py: build/tarn-race.d64, the disk with 2D, 2D TURN and 3D for an Ultimate 64 (the 3D race for any C64 needs its cartridge all the time). Before it: python3 build.py --disk, python3 spin/build.py --disk,
python3 ../build.py --disk.
drive.asm runs in the disk drive, loader.asm loads, boot.asm is the file to start, ../src/cart.asm the first screen."""
import os
import re
import struct
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [HERE, os.path.join(ROOT, "tools")]
import gen
import pace
import title
from image import Disk
from numbers_of_parts import FIRST, LINK_ZP, NAMES, P2D, P3D, SPIN

BUILD = os.path.join(ROOT, "build")
OUT = os.path.join(BUILD, "disk")
# where a sector comes: while the first screen, 2D or 3D is loaded nothing else is at $bf00, while the race that turns is, its second screen
os.makedirs(OUT, exist_ok=True)
BLOCK = 4096                # one step of the bar


def asm(source, out, *more):
    subprocess.run(["64tass", "-a", "-q", "-C", "-B", os.path.join(ROOT, source), "-o", os.path.join(OUT, out), "-l", os.path.join(OUT, out.rsplit(".", 1)[0] + ".lbl"), *more], check=True)
    with open(os.path.join(OUT, out), "rb") as f:
        return f.read()


def labels(name):
    with open(os.path.join(OUT, name)) as f:
        return {m[1]: int(m[3], 16 if m[2] else 10) for m in re.finditer(r"^(\w+)\s*=\s*(\$?)([0-9a-f]+)\s*$", f.read(), re.M)}


def read(*path):
    with open(os.path.join(ROOT, *path), "rb") as f:
        return f.read()


def write(name, text):
    with open(os.path.join(OUT, name), "w") as f:
        f.write(text)


def block(name, at, data):
    return struct.pack("<HH", at, len(data)) + gen.packed(name, data)


def stream(name, pieces, start):
    """pieces: (address, bytes); start: where to go at the end"""
    pieces = [(at + i, data[i:i + BLOCK]) for at, data in pieces for i in range(0, len(data), BLOCK)]
    with ThreadPoolExecutor(8) as e:
        return b"".join(e.map(lambda p: block("disk/%s_%d" % (name, p[0]), *p[1]), enumerate(pieces))) + b"\xff\xff" + struct.pack("<H", start)


def program(name, *path):
    data = read(*path)
    assert data[:2] == b"\x01\x08"
    return stream(name, [(0x801, data[2:])], int(re.match(rb"....\x9e *(\d+)", data[2:], re.S)[1]))


turning = [read("build", "disk", "turn_%d.bin" % i) for i in range(NAMES - SPIN)]
number = lambda n: int(re.search(r"^%s = (\d+)" % n, read("build", "disk", "screen.inc").decode(), re.M)[1])

line, screen = 0x400 + 13 * 40 + 4, number("SCREEN_A")
bars = [line] * (SPIN + 1) + [screen + 40 * 24] * 2 + [screen + 40 * 14 + 12] * (len(turning) - 3)
write("loader.inc", "LINK_ZP = %d\nBUFFER_1 = $bf00\nBUFFER_2 = $4500\nTURNING = %d\nPLAIN = %d\nFIRST_SCREEN = %d\nBARS = [%s]\n" % (LINK_ZP, SPIN, SPIN + 1, FIRST, ", ".join(map(str, bars))))
write("cart.inc", "LINK_PART = %d\nlink = %d\nPART_2D = %d\nPART_3D = %d\nPART_SPIN = %d\n    .enc \"race\"\n" % (LINK_ZP + 1, LINK_ZP, P2D, P3D, SPIN)
      + "".join('    .cdef "%s%s", %d\n' % (c, c, i) for i, c in enumerate(gen.ORDER)))
loader = asm("disk/loader.asm", "loader.bin", "-b")
picture = bytes(title.launcher((6, 16, 26), (0, 1, 3)))
first = asm("src/cart.asm", "first.bin", "-b", "-D", "DISK=1")
parts = [stream("first", [(0x8000, picture), (0xc000, first)], 0xc000), program("2d", "build", "race_d.prg"), program("3d", "..", "build", "race_disk.prg"), *turning, bytes(508)]
titles = ["FIRST SCREEN", "2D", "3D TURBO"] + ["2D TURN %d" % (i + 1) for i in range(len(turning))] + ["NAMES"]

disk = Disk("TARN RACE")
where = {}
work = lambda i: () if i == NAMES else pace.unpacking(parts[i])
disk.add("TARN RACE", bytes(2500), tracks=[17])         # its place; the bytes come last: they know where all others are
for i in NAMES, FIRST:
    where[i] = disk.add(titles[i], parts[i], "USR", [17, 16], work(i))
track = 19                  # the race that turns: a track of the disk for each part, so that nothing has to go far
for i in range(SPIN, NAMES):
    where[i] = disk.add(titles[i], parts[i], "USR", range(track, 36), work(i))
    if i != SPIN + 1:       # the title and its picture come one behind the other
        track = disk.files[-1][2][-1][0] + 1
where[P2D] = disk.add(titles[P2D], parts[P2D], "USR", range(16, 0, -1), work(P2D))
where[P3D] = disk.add(titles[P3D], parts[P3D], "USR", range(1, 17), work(P3D))
write("parts.inc", "TRACKS_OF = [%s]\nSECTORS_OF = [%s]\n" % tuple(", ".join(str(where[i][k]) for i in range(len(parts))) for k in (0, 1)))
asm("disk/drive.asm", "drive.bin", "-b")
print("the program in the drive: %d of 512 bytes, the loader %d of 512" % (labels("drive.lbl")["ends"] - 0x400, len(loader)))
boot = asm("disk/boot.asm", "boot.prg")
chain = disk.files[0][2]
assert len(boot) <= 2500
used = (len(boot) + 253) // 254
for i in range(used):
    a, piece = disk.at(*chain[i]), boot[254 * i:254 * i + 254]
    disk.data[a:a + 256] = ((bytes(chain[i + 1]) if i + 1 < used else bytes((0, len(piece) + 1))) + piece).ljust(256, b"\0")
for place in chain[used:]:
    disk.data[disk.at(*place):disk.at(*place) + 256] = bytes(256)
    disk.free.add(place)
del chain[used:]
with open(os.environ.get("IMAGE", os.path.join(BUILD, "tarn-race.d64")), "wb") as f:
    f.write(disk.image())
print("build/tarn-race.d64: %d blocks free" % sum(t != 18 for t, _ in disk.free))
