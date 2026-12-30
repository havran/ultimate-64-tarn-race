"""python3 tools/test_edge.py [--ntsc] [--track N] [--measure] [PICTURES]: in VICE: does "open" write to $d011 always in the same cycle, just behind what is seen of line 75? And "gap" always in line 66?
--measure (after build.py --measure): how many pictures came too late; no REST stops the CPU here.
At the end it gets wrong values of the timer, as if something had stopped the CPU: that must not crash (it did, found by the cup on NTSC)."""
import collections
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
from vice import ids_of, registers, stick

ntsc = "--ntsc" in sys.argv
track = int(sys.argv[sys.argv.index("--track") + 1]) if "--track" in sys.argv else 1
count = int(next((a for a in sys.argv[1:] if a.isdigit() and int(a) > 4), 400))
program = "race_m" if "--measure" in sys.argv else "race"
names = emu.labels(program)


with emu.Vice(os.path.join(emu.ROOT, "build", program + ".prg"), ntsc) as v:
    ids = ids_of(v)
    v.run_to(names["read_joy"])
    for i in range(30):
        v.run_to(names["read_joy"])
    stick(v, 16, program)
    v.run_to(names["load_track"])
    stick(v, 0, program)
    v.write(names["track"], [track - 1])
    found, gaps = collections.Counter(), collections.Counter()
    for i in range(count):
        v.run_to(names["gap"])
        r = registers(v)
        gaps[r[ids["LIN"]], r[ids["CYC"]] // 8 * 8] += 1
        v.run_to(names["open_done"])
        r = registers(v)
        found[r[ids["LIN"]], r[ids["CYC"]]] += 1
        if r[ids["CYC"]] != 56:
            print("picture", i, "line", r[ids["LIN"]], "cycle", r[ids["CYC"]])
        if i > 200:
            stick(v, (0, 8, 0, 24, 0, 4)[i // 40 % 6], program)
    print("NTSC" if ntsc else "PAL", "behind the write: (line, cycle): how often", dict(found), "sprites at the edge:", v.read(names["next_y"], 8).hex(), "gap", dict(gaps))
    if program == "race_m":
        d = v.read(names["longs"], 4)
        print("too late:", d[0] | d[1] << 8, "of", d[2] | d[3] << 8)
    right = v.read(names["seen"], 1)
    for i in range(256):
        v.run_to(names["gap"])
        v.write(names["seen"], [i])
        v.run_to(names["open_done"])
    v.write(names["seen"], right)
    good = 0
    for i in range(50):
        v.run_to(names["gap"])
        v.run_to(names["open_done"])
        good += registers(v)[ids["CYC"]] == 56
    print("after 256 wrong values of the timer:", good, "of 50 right again")
