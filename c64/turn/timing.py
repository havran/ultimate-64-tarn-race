"""python3 turn/timing.py [--ntsc] [--ram]: the lines of the screen in VICE at which the parts of a picture begin and end"""
import collections
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))
import emu

ram, ntsc = "--ram" in sys.argv, "--ntsc" in sys.argv
name = "turn_ram" if ram else "turn"
names, lines = emu.labels(name), 263 if ntsc else 312
with emu.Vice(os.path.join(emu.ROOT, "build", name + ".crt"), ntsc=ntsc, cycles=400000000, more=() if ram else ("-reu", "-reusize", "1024")) as v:
    def line():
        a = v.read(0xd011, 2)
        return a[1] + (a[0] >> 7 << 8)

    def zp(n, count=2):
        return int.from_bytes(v.read(names[n], count), "little")
    v.run_to(names["main"])
    start, first = zp("frames"), zp("pictures")
    seen = collections.defaultdict(list)
    for k in range(60):
        v.write(names["joy_test"], [(0x04, 0x08, 0x00)[k // 20]]) if "joy_test" in names else None
        for at in ("black", "panel_line", "_done" if 0 else "next_frame"):
            v.run_to(names[at])
            seen[at].append(line())
        v.run_to(names["work"])
        a, f = line(), zp("frames")
        v.run_to(names["worked"])
        seen["work"].append((line() - a + (zp("frames") - f) * lines) % (8 * lines))
        seen["work from"].append(a)
    for k, a in seen.items():
        print("%-12s %3d to %3d, %.0f on average" % (k, min(a), max(a), sum(a) / len(a)))
    print("%d frames, %d pictures" % (zp("frames") - start, zp("pictures") - first))
