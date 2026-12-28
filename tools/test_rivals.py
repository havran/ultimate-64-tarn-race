"""python3 tools/test_rivals.py [--ntsc]: how the three rivals drive, in ue2emu: time of each lap, how far from the middle of the road, and where. We only go straight on."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import gen

label = emu.labels("race_emu")
way = gen.curve()
with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=False) as u:
    u.run("race_emu")
    u.cmd("wait 7000")
    u.cmd("joy 2 fire 100")
    u.cmd("wait 3600")
    far = {r: {} for r in (1, 2, 3)}
    laps = {r: [] for r in far}
    for step in range(3000):
        z = u.read(2, 250)
        n = lambda name, size=1, more=0: int.from_bytes(z[label[name] - 2 + more:label[name] - 2 + more + size], "little")
        t = n("total") / 100 + n("total", 1, 1) + 60 * n("total", 1, 2)
        for r in far:
            p = n("pos_x", 3, 6 * r) / 262144, n("pos_x", 3, 6 * r + 3) / 262144
            d = min(math.dist(p, w) for w in way) * 16
            k = n("nxt", 1, r)
            far[r][k] = max(far[r].get(k, 0), round(d))
            if n("round", 1, r) > len(laps[r]):
                laps[r].append(round(t, 1))
        if t > 85:
            break
        u.cmd("wait 60")
    for r in far:
        print("rival %d: laps end at %s, texels from the middle at each point: %s" % (r, laps[r], [far[r].get(k) for k in range(gen.WAY_N)]))
