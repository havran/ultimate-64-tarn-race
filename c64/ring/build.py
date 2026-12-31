"""python3 ring/build.py: build/ring.crt, a Magic Desk cartridge with the whole 3D race for a plain C64; needs build/font.bin and so on (python3 build.py, python3 spin/build.py). build/ring/memory_N.bin: the memory
with track N in it. Banks: the loader, the programs of the rows of the ground, the images, then packed blocks"""
import os
import re
import struct
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import data as gen

sys.path.insert(0, os.path.join(gen.ROOT, "tools"))
import people

ROOT, OUT = gen.ROOT, gen.OUT
BANK, FIRST = 0x2000, 0x400
crt = os.path.join(ROOT, "build", "ring.crt")
if os.path.exists(crt):
    os.remove(crt)
sheets = gen.main()
packer = gen.above.packer()
rams, rings = gen.rings_in.main.rams, gen.rings_in.main.banks


def asm(source, out, labels, *more):
    subprocess.run(["64tass", "-a", "-q", "--nostart", "-B", *more, os.path.join(ROOT, source), "-o", os.path.join(OUT, out), "-l", os.path.join(ROOT, "build", labels + ".lbl")], check=True)
    names = people.labels(labels)
    with open(os.path.join(OUT, out), "rb") as f:
        return f.read(), names


def pack(block):
    """(where it goes, the bytes) -> what stands in the stream"""
    at, data = block
    path = os.path.join(OUT, "block_%04x_%d" % (at, hash(data) & 0xffffffff))
    with open(path, "wb") as f:
        f.write(data)
    subprocess.run([packer, "data", path, path + ".p"], check=True, stdout=subprocess.DEVNULL)
    with open(path + ".p", "rb") as f:
        out = f.read()
    os.remove(path)
    os.remove(path + ".p")
    return struct.pack("<HH", at, len(data)) + out


image, n = asm("ring/main.asm", "program.bin", "ring")
memory = bytearray(65536)
memory[FIRST:FIRST + len(image)] = image
for a, b in (0x6000, 0x6340), (0x6800, 0x6c00), (0x7800, 0x7c00), (0xd000, 0xe800):       # tables of the drawing, kerbs, characters
    memory[a:b] = rams[0][a:b]
with open(os.path.join(ROOT, "build", "font.bin"), "rb") as f:
    letters = f.read()
memory[0xe000:0xe000 + len(letters)] = letters
cut = lambda a, b, m=memory: [(at, bytes(m[at:min(at + 4096, b)])) for at in range(a, b, 4096)]
parts = [bytes(p) for p in gen.title_parts()]
streams = [cut(0x6000, 0x8000) + cut(0xd000, 0xe800) + cut(FIRST, 0x1000),                # the last one goes to the place of the text of the start
           [(0x5000, letters), (n["PEOPLE_AT"], people.assemble("ring"))] + cut(n["menu"], n["menu_end"]),
           [(at, p) for at, p in zip((n["T_BITS"], n["T_BITS"] + 2560, n["T_BITS"] + 5760, n["T_SCREEN"]), parts)], cut(0x8000, n["program_end"])]
for i in range(4):
    streams.append(cut(0x1000, 0x3700, rams[i]) + cut(0x3700, 0x6000, rams[i]) + [(0xc000, gen.matrices(i))])
    for at, data in streams[0] + streams[3] + streams[-1]:
        memory[at:at + len(data)] = data
    with open(os.path.join(OUT, "memory_%d.bin" % (i + 1)), "wb") as f:
        f.write(b"\0\0" + memory)
with ThreadPoolExecutor(8) as e:
    packed = [b"".join(e.map(pack, blocks)) + b"\xff" * 4 for blocks in streams]
banks = lambda data: [data[i:i + BANK].ljust(BANK, b"\0") for i in range(0, len(data), BANK)]
themes = [b"".join(s["images"][128:]) for s in sheets]
assert all(len(t) <= 4096 for t in themes) and all(s["images"][:128] == sheets[0]["images"][:128] for s in sheets)
rom, first = [b""] + rings, []
assert len(rom) == gen.rings_in.IMAGES
rom += banks(b"".join(sheets[0]["images"][:128])) + banks(b"".join(t.ljust(4096, b"\0") for t in themes)) + banks(b"".join(gen.pictures.effects()))
for s in packed:
    first.append(len(rom))
    rom += banks(s)
with open(os.path.join(OUT, "cart.inc"), "w") as f:
    f.write("START = %d\nLOADER_ZP = %d\nSCREEN_A = %d\nMAPS = $3700\nFIRST_BANKS = [%s]\n" % (n["start"], n["LOADER_ZP"], n["SCREEN_A"], ", ".join(map(str, first))))
rom[0] = asm("spin/cart.asm", "cart.bin", "ring_cart", "-D", "RING=1")[0]
assert len(rom[0]) == BANK
used, size = len(rom), next(s for s in (8, 16, 32, 64) if s >= len(rom))
rom += [b"\xff" * BANK] * (size - used)
with open(os.path.join(OUT, "rom.bin"), "wb") as f:         # for ../cart.py
    f.write(b"".join(rom[:used]))
with open(crt, "wb") as f:
    f.write(b"C64 CARTRIDGE   " + struct.pack(">IHHBB6x", 64, 0x100, 19, 0, 1) + b"TARN RACE".ljust(32, b"\0"))
    for i, b in enumerate(rom):
        f.write(b"CHIP" + struct.pack(">IHHHH", 16 + BANK, 0, i, 0x8000, BANK) + b)
print("build/ring.crt: %d of %d banks, packed %s; free: zero page %d, resident %d, interrupts %d, program %d, menu %d" % (
    used, size, [len(s) for s in packed], 256 - n["zp_end"], 0x6800 - n["resident_end"], 0x8000 - n["irq_end"], 0xc000 - n["program_end"], 0xd000 - n["menu_end"]))
