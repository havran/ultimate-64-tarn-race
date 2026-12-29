"""python3 tools/timing.py [--ntsc] [--track N] [SECONDS]: how long the parts of a picture take, interrupts included (build.py --measure), while a simple robot drives in ue2emu"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import robot

ntsc = "--ntsc" in sys.argv
track = int(sys.argv[sys.argv.index("--track") + 1]) if "--track" in sys.argv else 1
seconds = int(next((a for a in sys.argv[1:] if a.isdigit() and int(a) > 4), 30))
names = emu.labels("race_m")
with emu.Ultimate(ntsc=ntsc, turbo=False, commands=False, reu=False) as u:
    u.run("race_m")
    robot.start(u, "race_m", track)
    robot.drive(u, "race_m", seconds, talk=False)
    data = u.read(names["longs"], 24)
longs, pictures = data[0] | data[1] << 8, data[2] | data[3] << 8
print("%s: %d pictures, %d of them with more than one step (at the start 1)" % ("NTSC" if ntsc else "PAL", pictures, longs))
for i, part in enumerate(("steps", "camera, sprites", "ground", "panel")):
    total = sum(data[4 + 4 * k + i] << 8 * k for k in range(3))
    print("%-16s %6d on average, %6d at most" % (part, total / max(pictures, 1), data[16 + i] | data[20 + i] << 8))
