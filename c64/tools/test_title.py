"""python3 tools/test_title.py [--ntsc] [--cart]: in VICE, the title of the 2D race or (--cart) the first screen of build/tarn-race.crt: is the title at each "wait_line" before that line comes, also when the choice changes all the time? Lines that are left, at least"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
from vice import ids_of, registers, stick

ntsc = "--ntsc" in sys.argv
lines = 263 if ntsc else 312
cart = "--cart" in sys.argv
names = emu.labels("cart" if cart else "race")
STICKS = (4, 0, 16, 0, 8, 0, 1, 0, 2, 0) if cart else (0, 8, 0, 8, 0, 1, 0, 4, 0, 2)     # cart: fire only on 3D, that says what is missing
left = {}
with emu.Vice(os.path.join(emu.ROOT, "build", "tarn-race.crt" if cart else "race.prg"), ntsc, cycles=400000000) as v:
    ids = ids_of(v)
    v.run_to(names["wait_line" if cart else "title"])          # the cartridge starts at once: "launcher" would be over
    for i in range(2500):
        v.run_to(names["wait_line"])
        r = registers(v)
        want, now = r[ids["A"]], r[ids["LIN"]]
        if i > 0:
            slack = want - now if want != 74 or now <= 74 else want + lines - now
            left[want] = min(left.get(want, 999), slack)
        v.run_to(names["wait_line"] + 5)            # behind its loop
        if want == 251 and i % 3 == 0:
            stick(v, STICKS[i // 3 % 10])
print("cart" if cart else "title", "NTSC" if ntsc else "PAL", "lines left:", left)
sys.exit(min(left.values()) < 1)
