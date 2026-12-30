"""python3 spin/build.py: build/spin.crt, a Magic Desk cartridge (128 KB) with the whole race on the map that turns; needs build/font.bin and so on (python3 build.py). build/spin/memory_N.bin: the memory
with track N in it, for tools/profile.py --spin"""
import os
import re
import struct
import subprocess
from concurrent.futures import ThreadPoolExecutor

import data as gen
import people

ROOT, OUT = gen.ROOT, gen.OUT
BANK, FIRST = 0x2000, 0x400
crt = os.path.join(ROOT, "build", "spin.crt")
if os.path.exists(crt):
    os.remove(crt)
gen.main()
packer = gen.above.packer()


def asm(source, out, labels):
    subprocess.run(["64tass", "-a", "-q", "--nostart", "-B", os.path.join(ROOT, "spin", source), "-o", os.path.join(OUT, out), "-l", os.path.join(ROOT, "build", labels + ".lbl")], check=True)
    with open(os.path.join(ROOT, "build", labels + ".lbl")) as f:
        names = {m[1]: int(m[3], 16 if m[2] else 10) for m in re.finditer(r"^(\w+)\s*=\s*(\$?)([0-9a-f]+)\s*$", f.read(), re.M)}
    with open(os.path.join(OUT, out), "rb") as f:
        return f.read(), names


def pack(block):
    """(where it goes, the bytes) -> what stands in the stream; kept until the bytes change"""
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


image, n = asm("main.asm", "program.bin", "spin")
piece = lambda a, b: image[a - FIRST:b - FIRST]
cut = lambda a, b: [(at, piece(at, min(at + 4096, b))) for at in range(a, b, 4096)]
program = cut(n["TABLES"], n["program_1"]) + cut(n["SQ"], n["SCREEN_A"]) + cut(n["points"], n["kept"]) + cut(n["CHARS"], n["small_map"]) + cut(n["SPRITES"], n["program_2"]) + cut(n["PANEL"] + 0x400, min(n["program_3"], 0x8000)) \
    + cut(FIRST, n["way_x"])                    # this one is where the text of the start stands
parts = [bytes(p) for p in gen.title_parts()]
names = people.assemble("spin")
streams = [program, [(n["PEOPLE_AT"], names)] + cut(n["menu"], n["menu_end"]), [(at, p) for at, p in zip((n["T_BITS"], n["T_BITS"] + 2560, n["T_BITS"] + 5760, n["T_SCREEN"]), parts)]]
for i in range(len(gen.g.tracks.TRACKS)):
    # the title stands where the end of the program is: it comes again with each track
    streams.append(cut(0x8000, max(n["program_3"], 0x8000)) + [(n[at] if isinstance(at, str) else at, data) for at, data in gen.track(i)])
    memory = bytearray(65536)
    for at, data in program + streams[-1]:
        memory[at:at + len(data)] = data
    with open(os.path.join(OUT, "memory_%d.bin" % (i + 1)), "wb") as f:
        f.write(b"\0\0" + memory)
with ThreadPoolExecutor(8) as e:
    packed = [b"".join(e.map(pack, blocks)) + b"\xff" * 4 for blocks in streams]
banks = lambda data: [data[i:i + BANK].ljust(BANK, b"\0") for i in range(0, len(data), BANK)]
rom, first = [b""], []
for s in packed:
    first.append(len(rom))
    rom += banks(s)
with open(os.path.join(OUT, "cart.inc"), "w") as f:
    f.write("START = %d\nLOADER_ZP = %d\nSCREEN_A = %d\nFIRST_BANKS = [%s]\n" % (n["start"], n["LOADER_ZP"], n["SCREEN_A"], ", ".join(map(str, first))))
rom[0] = asm("cart.asm", "cart.bin", "spin_cart")[0]
assert len(rom[0]) == BANK
used, size = len(rom), next(s for s in (8, 16, 32, 64) if s >= len(rom))
rom += [b"\xff" * BANK] * (size - used)
with open(os.path.join(OUT, "rom.bin"), "wb") as f:         # for ../cart.py
    f.write(b"".join(rom[:used]))
with open(crt, "wb") as f:
    f.write(b"C64 CARTRIDGE   " + struct.pack(">IHHBB6x", 64, 0x100, 19, 0, 1) + b"TARN RACE".ljust(32, b"\0"))
    for i, data in enumerate(rom):
        f.write(b"CHIP" + struct.pack(">IHHHH", 16 + BANK, 0, i, 0x8000, BANK) + data)
print("build/spin.crt: %d of %d banks, packed %s; free: zero page %d, program %d, %d, %d" % (
    used, size, [len(s) for s in packed], 256 - n["zp_end"], n["SQ"] - n["program_1"], n["PANEL"] + (n["PANEL_ROW"] - 1) * 40 - n["program_2"], n["MAP_AT"] - n["program_3"]))
