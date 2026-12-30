"""python3 cart.py: build/tarn-race.crt, one cartridge with the four races: 2D from above, 2D on the map that turns (spin/), 3D (ring/), 3D for an Ultimate 64 (..). src/cart.asm chooses.

Magic Desk (type 19), 64 banks of 8 KB: 0 the launcher, 1 its picture, then the programs 2D and 3D for 64 MHz without their load address, then the banks of build/spin/rom.bin and build/ring/rom.bin. Build all four before."""
import os
import re
import struct
import subprocess
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "tools"))
import gen
import title

ROOT = os.path.dirname(os.path.abspath(__file__))
BUILD = os.path.join(ROOT, "build")
BANK, BANKS = 0x2000, 64
PROGRAMS = {"2D": os.path.join(BUILD, "race.prg"), "3D": os.path.join(ROOT, "..", "build", "race.prg")}
HOME = 12               # "home" in spin/cart.asm: the number of its first bank

rom, lines = [bytes(title.launcher()).ljust(BANK, b"\xff")], []
for name, path in PROGRAMS.items():
    with open(path, "rb") as f:
        data = f.read()
    if data[:2] != b"\x01\x08":
        sys.exit(path + " does not begin at $0801")
    data = data[2:]
    if 0x801 + len(data) + 255 > 0xc000:
        sys.exit(path + " is too long: the launcher is at $c000")
    start = int(re.match(rb"....\x9e *(\d+)", data, re.S)[1])       # SYS
    lines += ["FIRST_%s = %d" % (name, 1 + len(rom)), "PAGES_%s = %d" % (name, (len(data) + 255) // 256), "START_%s = %d" % (name, start)]
    rom += [data[i:i + BANK].ljust(BANK, b"\xff") for i in range(0, len(data), BANK)]
    print("%s: %d bytes, starts at $%04x" % (name, len(data), start))
for name in "spin", "ring":
    with open(os.path.join(BUILD, name, "rom.bin"), "rb") as f:
        data = bytearray(f.read())
    if data[HOME] or len(data) % BANK:
        sys.exit("build/%s/rom.bin is not what it should be" % name)
    data[HOME] = 1 + len(rom)
    lines.append("FIRST_%s = %d" % (name.upper(), 1 + len(rom)))
    rom += [bytes(data[i:i + BANK]) for i in range(0, len(data), BANK)]
    print("%s: %d banks" % (name, len(data) // BANK))
with open(os.path.join(BUILD, "cart.inc"), "w") as f:
    f.write("\n".join(lines) + "\n    .enc \"race\"\n" + "".join('    .cdef "%s%s", %d\n' % (c, c, i) for i, c in enumerate(gen.ORDER)))
subprocess.run(["64tass", "-a", "-q", "--nostart", "-C", "-B", "src/cart.asm", "-o", "build/cart.bin", "-l", "build/cart.lbl"], cwd=ROOT, check=True)
with open(os.path.join(BUILD, "cart.bin"), "rb") as f:
    rom.insert(0, f.read())
if len(rom) > BANKS or len(rom[0]) != BANK:
    sys.exit("%d banks, the first one %d bytes" % (len(rom), len(rom[0])))
used = len(rom)
rom += [b"\xff" * BANK] * (BANKS - used)
crt = b"C64 CARTRIDGE   " + struct.pack(">IHHBB6x", 64, 0x100, 19, 0, 1) + b"TARN RACE".ljust(32, b"\0")
for i, data in enumerate(rom):
    crt += b"CHIP" + struct.pack(">IHHHH", 16 + BANK, 0, i, 0x8000, BANK) + data
with open(os.path.join(BUILD, "tarn-race.crt"), "wb") as f:
    f.write(crt)
print("build/tarn-race.crt: %d bytes, %d of %d banks used" % (len(crt), used, BANKS))
