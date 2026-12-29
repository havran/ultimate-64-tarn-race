"""python3 tools/look.py [--ntsc] [--vice]: starts the game, plays a little and saves pictures to build/look_N.png"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu

ntsc = "--ntsc" in sys.argv
with emu.Ultimate(ntsc=ntsc, turbo=False, commands=False, reu=False) as u:
    u.run("race")
    names = emu.labels("race")
    u.cmd("wait 3000")
    for i, (stick, ms) in enumerate([(None, 1000), (None, 2500), (None, 1000), ("right", 400), (None, 800), ("right+fire", 900), (None, 1500)]):
        if stick:
            u.cmd("joy 2 %s %d" % (stick, ms))
        else:
            u.cmd("wait %d" % ms)
        out = os.path.join(emu.ROOT, "build", "look_%s%d.png" % ("n" if ntsc else "", i))
        u.cmd("png " + out)
        zp = u.read(2, 0xfe)
        at = lambda n, c=1: int.from_bytes(zp[names[n] - 2:names[n] - 2 + c], "little")
        print(i, {n: at(n) for n in ("state", "timer", "lap", "place", "surface", "tile", "drift", "boost", "nxt" if names["nxt"] < 256 else "lap", "frames")},
              "speed %d yaw %d" % (at("speed", 2) >> 8, at("yaw", 2) >> 8), "cam", at("cam_x", 2), at("cam_y", 2))
