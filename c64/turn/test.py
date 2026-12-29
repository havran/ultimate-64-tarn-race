"""python3 turn/test.py [--ntsc] [--turbo] [--ram] [SECONDS]: a robot drives in ue2emu; after each moment the screen is compared with the contents of the REU (build/turn/reu.bin), and pictures are counted. --turbo: with the fast loading of an Ultimate 64"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import look

RAM = "--ram" in sys.argv
with open(os.path.join(look.emu.ROOT, "build", "turn", "reu.bin"), "rb") as f:
    REU = f.read()


def table(u, name):
    return u.read(u.names[name], 64)


if __name__ == "__main__":
    seconds = next((int(a) for a in sys.argv[1:] if a.isdigit()), 30)
    rnd = random.Random(1)
    with look.Turn(ram=RAM, ntsc="--ntsc" in sys.argv, turbo="--turbo" in sys.argv) as u:
        u.go()
        u.cmd("wait 300")
        print("loading took about %.1f s" % u.loading)
        t = {} if RAM else {k: table(u, k) for k in ("wide", "at_lo", "at_mid", "at_hi")}
        first, right, wrong, late = u.state(), 0, 0, 0
        s = first
        while s["frames"] - first["frames"] < seconds * (60 if "--ntsc" in sys.argv else 50):
            look.play(u, "hold " + rnd.choice(("left", "right", "up", "left+fire", "right")))
            u.cmd("wait %d" % rnd.randrange(100, 700))
            if RAM:                             # turn/test_ram.py looks at its pictures
                s = u.state()
                continue
            screen, d = u.read(0x4000, 640), u.zp()
            a, wide = d[u.names["angle"]], t["wide"]
            for angle in {a} | {(a + k) % 64 for k in (-1, 1)}:        # the next picture may be calculated already
                start = t["at_lo"][angle] | t["at_mid"][angle] << 8 | t["at_hi"][angle] << 16
                at = REU.find(screen[:40], start, start + 128 * wide[angle])
                while at >= 0 and any(REU[at + r * wide[angle]:at + r * wide[angle] + 40] != screen[r * 40:r * 40 + 40] for r in range(16)):
                    at = REU.find(screen[:40], at + 1, start + 128 * wide[angle])
                if at >= 0:
                    right += 1
                    break
            else:
                wrong += 1
            s = u.state()
        frames, pictures = s["frames"] - first["frames"], s["pictures"] - first["pictures"]
        print("%d pictures of the screen are right, %d wrong; %d frames, %d pictures: %.1f a second" % (right, wrong, frames, pictures, pictures * (60 if "--ntsc" in sys.argv else 50) / frames))
        print({k: round(v, 1) if isinstance(v, float) else v for k, v in s.items()})
