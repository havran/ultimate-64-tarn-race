"""For now: the rings of the demo of the consultant (LAGOON only), out of its cartridge"""
import os
import re

DEMO = "/srv/c64/tarn-race-3d-tries/rings/demo/"
IMAGES = 21                             # the first bank behind the rings


def main(out):
    crt = open(DEMO + "ring_lagoon.crt", "rb").read()[64:]
    banks = [crt[i + 16:i + 0x2010] for i in range(0, len(crt), 0x2010)]
    ram, at = bytearray(65536), 1
    for a, b in (0x800, 0x2800), (0x2800, 0x4800), (0x4800, 0x6800), (0x6800, 0x8000), (0x8000, 0xa000), (0xa000, 0xc000), (0xc000, 0xe000), (0xe000, 0x10000):
        ram[a:b] = banks[at][:b - a]
        at += 1
    text = open(DEMO + "consts.inc").read()
    ring = banks[9:29]
    shift = lambda m: m[1] + ",".join(str(int(v) - 9 + 1) for v in m[2].split(","))
    text = re.sub(r"(?m)^(bank_[01] \.byte )(.*)$", shift, text)
    with open(os.path.join(out, "rings.inc"), "w") as f:
        f.write(text)
    with open(DEMO + "ringcode.asm") as g, open(os.path.join(out, "ringcode.asm"), "w") as f:
        f.write(g.read())
    with open(os.path.join(out, "pan.bin"), "wb") as f:
        f.write(open(DEMO + "pan.bin", "rb").read())
    main.ram, main.banks = ram, ring
    return dict(EVENTS="$7400", SKY_D018=8, TEXT_LINE=219, GROUND_LINE=108, BEGIN=104, MATRICES="[$c000, $c400, $c800, $cc00]", IMAGES_BANK=IMAGES)
