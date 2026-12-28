"""python3 tools/test_packed.py [--ntsc]: the packed program in ue2emu: does it unpack itself, and is the same in the memory as with the other one?"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import gen

label = emu.labels("race_emu")
seen = []
PAGES = list(range(0x800, 0x2f00, 256)) + [0x3600, 0xf100, 0xf200, 0xfb00]
for name in "race_emu", "race_emu_packed":
    with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=True) as u:
        u.run(name)
        t = 0
        while t < 20000 and (u.read(gen.TILE_PAGE * 256, 3) != bytes([0xa2, 0, 0x86]) or not u.read(label["beat"])[0]):      # the title is there and counts
            u.cmd("wait 100")
            t += 100
        u.cmd("wait 1000")
        u.cmd("png " + os.path.join(emu.ROOT, "build", "test_%s.png" % name))
        seen.append([u.read(a, 256) for a in PAGES])
        print(name, "the title after about %d ms" % t)
wrong = sum(x != y for a, b in zip(*seen) for x, y in zip(a, b))
print(wrong, "bytes differ:", " ".join("%04x:%02x,%02x" % (p + k, a[k], b[k]) for p, a, b in zip(PAGES, *seen) for k in range(256) if a[k] != b[k])[:600])
sys.exit(wrong > 60)            # what the title counts
