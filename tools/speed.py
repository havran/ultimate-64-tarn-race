"""python3 tools/speed.py [--track 1] [--players 2] [--ntsc]: how long a picture takes and the late lines, in ue2emu, nearly without reading memory
(that stops the CPU). We drive straight on with the stick a little to the left now and then, so mostly in the crowd or beside the road."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play

label = play.LABEL
players = 2 if "--players" in sys.argv else 1
with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=True) as u:
    play.start(u, players)
    u.cmd("wait 4000")
    before, took, rates = u.read(label["slips"])[0], [], []
    for k in range(40):
        for port in (2, 1)[:players]:
            u.cmd("joy %d left 60" % port)
        u.cmd("wait 1000")
        a, low, high = label["took"], *[label[x] for x in ("rate", "slips")]
        took.append(int.from_bytes(u.read(a, 2), "little") / 1000)
        rates.append(u.read(low)[0])
    late = u.read(high)[0] - before
    took.sort()
    print("track %d, %d players, %s: a picture takes %.1f ms in the middle, %.1f at most; %d pictures a second at least, %d late lines (120 readings)"
          % (play.TRACK, players, "NTSC" if "--ntsc" in sys.argv else "PAL", took[len(took) // 2], took[-1], min(rates), late))
