"""The ground of the race, made by rings/rings.py: its banks, tables, characters and code. And the mountains"""
import glob
import os
import subprocess
import sys

import pan

RINGS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "rings")
SKY = 23                                # the bank with the mountains (pan.py), behind the rings; then come the images
IMAGES = SKY + 1


def main(out):
    made = os.path.join(RINGS, "out", "rings.inc")
    sources = glob.glob(os.path.join(RINGS, "*.*")) + [os.path.join(pan.TOP, "tools", name) for name in ("gen.py", "tracks.py")]
    if not os.path.exists(made) or max(map(os.path.getmtime, sources)) > os.path.getmtime(made):
        if os.path.exists(made):
            os.remove(made)
        subprocess.run([sys.executable, os.path.join(RINGS, "rings.py")], check=True)

    def read(*name):
        with open(os.path.join(RINGS, *name), "rb") as f:
            return f.read()
    data = read("out", "rings.bin")
    main.banks = [data[i:i + 8192] for i in range(0, len(data), 8192)]
    assert len(main.banks) == SKY       # in the last one is a part of the marks (ringpaint.asm)
    program, sky = pan.main()
    assert not any(a and b for a, b in zip(program, main.banks[-1]))
    main.banks[-1] = bytes(a | b for a, b in zip(program, main.banks[-1]))
    main.rams = []                      # for each track: the memory with its maps, from $1000 on
    for i in range(4):
        ram = bytearray(65536)
        ram[0x1000:0x7c00] = read("out", "track_%d.bin" % (i + 1))
        ram[0xd000:0xd800] = read("out", "chars.bin")
        ram[0xe000 + 72 * 8:0xe000 + 72 * 8 + len(sky)] = sky
        ram[0xe7f8:0xe800] = b"\xff" * 8        # the last line of the sky is sea, 255, before the characters of the ground come too
        main.rams.append(bytes(ram))
    for name in "ringcode.asm", os.path.join("out", "rings.inc"):
        with open(os.path.join(out, os.path.basename(name)), "wb") as f:
            f.write(read(name))
    return dict(SKY_D018=8, GROUND_LINE=108, BEGIN=104, MATRICES="[$c000]", IMAGES_BANK=IMAGES)
