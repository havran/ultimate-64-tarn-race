"""python3 spin/build.py: build/spin.crt, a Magic Desk cartridge (128 KB) with the whole race on the map that turns; needs build/font.bin and so on (python3 build.py). build/spin/memory_N.bin: the memory
with track N in it, for tools/profile.py --spin
--disk: only build/disk/turn_N.bin, for disk/disk.py"""
import os
import re
import struct
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import data as gen
import people

ROOT, OUT = gen.ROOT, gen.OUT
BANK, FIRST = 0x2000, 0x400
crt = os.path.join(ROOT, "build", "spin.crt")
if os.path.exists(crt) and "--disk" not in sys.argv:
    os.remove(crt)
gen.main()
packer = gen.above.packer()


def asm(source, out, labels, *more):
    subprocess.run(["64tass", "-a", "-q", "--nostart", "-B", os.path.join(ROOT, "spin", source), "-o", os.path.join(OUT, out), "-l", os.path.join(ROOT, "build", labels + ".lbl"), *more], check=True)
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


def streams_of(program, disk=False):
    """-> the packed parts: 0 the program, 1 the title and the table, 2 the picture of the title, from 3 on the tracks; the labels"""
    image, n = asm("main.asm", program + ".bin", "spin" + "_disk" * disk, *["-D", "DISK=1"] * disk)
    piece = lambda a, b: image[a - FIRST:b - FIRST]
    cut = lambda a, b: [(at, piece(at, min(at + 4096, b))) for at in range(a, b, 4096)]
    first = cut(n["TABLES"], n["program_1"]) + cut(n["SQ"], n["SCREEN_A"]) + cut(n["points"], n["kept"]) + cut(n["CHARS"], n["small_map"]) + cut(n["SPRITES"], n["program_2"]) + cut(n["PANEL"] + 0x400, min(n["program_3"], 0x8000)) \
        + cut(FIRST, n["way_x"])                    # this one is where the text of the start stands
    if disk:                                        # so there it stands again
        text = [gen.above.ORDER.index(c) for c in "LOADING ..."]
        first.insert(0, (n["SCREEN_A"], bytes([10] * 454 + text + [10] * 535)))
    parts = [bytes(p) for p in gen.title_parts()]
    names = people.assemble("spin", "spin" + "_disk" * disk, disk)
    streams = [first, [(n["PEOPLE_AT"], names)] + cut(n["menu"], n["menu_end"]), [(at, p) for at, p in zip((n["T_BITS"], n["T_BITS"] + 2560, n["T_BITS"] + 5760, n["T_SCREEN"]), parts)]]
    for i in range(len(gen.g.tracks.TRACKS)):
        # the title stands where the end of the program is: it comes again with each track
        streams.append(cut(0x8000, max(n["program_3"], 0x8000)) + [(n[at] if isinstance(at, str) else at, data) for at, data in gen.track(i)])
        memory = bytearray(65536)
        for at, data in first + streams[-1]:
            memory[at:at + len(data)] = data
        if not disk:
            with open(os.path.join(OUT, "memory_%d.bin" % (i + 1)), "wb") as f:
                f.write(b"\0\0" + memory)
    with ThreadPoolExecutor(8) as e:
        return [b"".join(e.map(pack, blocks)) for blocks in streams], n


if "--disk" in sys.argv:            # for ../disk/disk.py: a stream ends with "$ffff" and where to start
    sys.path.insert(0, os.path.join(ROOT, "disk"))
    import numbers_of_parts
    numbers_of_parts.write()
    packed, n = streams_of("program_disk", True)
    for i, data in enumerate(packed):
        with open(os.path.join(ROOT, "build", "disk", "turn_%d.bin" % i), "wb") as f:
            f.write(data + b"\xff\xff" + struct.pack("<H", 0 if i else n["start"]))
    assert n["LOADER_ZP"] == numbers_of_parts.LINK_ZP
    with open(os.path.join(ROOT, "build", "disk", "screen.inc"), "w") as f:
        f.write("SCREEN_A = %d\n" % n["SCREEN_A"])
    print("for the disk: packed %s; free: program %d, %d, %d" % ([len(s) for s in packed], n["SQ"] - n["program_1"], n["PANEL"] + (n["PANEL_ROW"] - 1) * 40 - n["program_2"], n["MAP_AT"] - n["program_3"]))
    sys.exit()
packed, n = streams_of("program")
packed = [s + b"\xff" * 4 for s in packed]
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
