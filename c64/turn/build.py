"""python3 turn/build.py [--ram]: build/turn.crt, a Magic Desk cartridge with the map that turns and what it needs in the REU; --ram: build/turn_ram.crt, without a REU"""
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
    subprocess.run([sys.executable, os.path.join(ROOT, "turn", "gen_ram.py")], check=True)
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
packer = os.path.join(OUT, "pack")
subprocess.run(["rustc", "-O", "-A", "warnings", "-o", packer, os.path.join(ROOT, "tools", "pack.rs")], check=True)
if ram:
    with open(os.path.join(OUT, "ram_map.json")) as f:
        parts = [(first * 256, bytes.fromhex(data)) for first, data in json.load(f)] + [(0x400, read("ram_way.bin"))]
    blocks = [(at + i, data[i:i + BANK]) for at, data in parts for i in range(0, len(data), BANK)]
else:
    with open(os.path.join(OUT, "blocks.json")) as f:
        places = json.load(f)
    reu = read("reu.bin")
    blocks = [(at, reu[at:at + size]) for at, size in places]

def pack(block):
    at, data = block
    path = os.path.join(OUT, "block_%06x" % at)
    with open(path, "wb") as f:
        f.write(data)
    subprocess.run([packer, "data", path, path + ".p"], check=True, stdout=subprocess.DEVNULL)
    with open(path + ".p", "rb") as f:
        return at.to_bytes(3, "little") + len(data).to_bytes(2, "little") + f.read()
with ThreadPoolExecutor(8) as e:
    stream = b"".join(e.map(pack, blocks)) + b"\xff" * 5
labels = dict(re.findall(r"^(\w+)\s*=\s*(\$?[0-9a-f]+)\s*$", read("../%s.lbl" % name).decode(), re.M))
image = banks(program)
with open(os.path.join(OUT, "cart.inc"), "w") as f:
    f.write("RAM = %d\nBEGIN = %s\nPAGES = %d\nSTREAM = %d\n" % (ram, labels["begin"], (len(program) + 255) // 256, 1 + len(image)))
asm("cart.asm", "cart.bin")
rom = banks(read("cart.bin")) + image + banks(stream)
size = next(s for s in (8, 16, 32, 64) if s >= len(rom))
used = len(rom)
rom += [b"\xff" * BANK] * (size - used)
with open(crt, "wb") as f:
    f.write(b"C64 CARTRIDGE   " + struct.pack(">IHHBB6x", 64, 0x100, 19, 0, 1) + b"TARN RACE TURN".ljust(32, b"\0"))
    for i, data in enumerate(rom):
        f.write(b"CHIP" + struct.pack(">IHHHH", 16 + BANK, 0, i, 0x8000, BANK) + data)
print("build/%s.crt: %d of %d banks, program %d bytes, packed %d" % (name, used, size, len(program), len(stream)))
