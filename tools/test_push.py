"""python3 tools/test_push.py: puts rival 1 onto us, in ue2emu: do they push each other away?"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play

label = emu.labels("race_emu")
with emu.Ultimate(turbo=True, reu=True) as u:
    play.run(u)
    u.cmd("wait 1000")
    u.cmd("joy 2 fire 100")
    u.cmd("wait 6000")
    p = u.read(label["pos_x"], 6)
    q = bytes([p[0], p[1], (p[2] + 1) & 255, p[3], p[4], p[5]])
    u.ask("PUT", "machine:writemem?address=%04x&data=%s" % (label["pos_x"] + 6, q.hex()))
    out = []
    for i in range(8):
        z = u.read(label["pos_x"], 12)
        n = lambda k: (z[k + 1] | z[k + 2] << 8) / 64
        out.append((round(n(6) - n(0), 1), round(n(9) - n(3), 1)))
        u.cmd("wait 60")
    print("rival 1 beside us, texels:", out)
sys.exit(max(map(abs, out[-1])) < 8)
