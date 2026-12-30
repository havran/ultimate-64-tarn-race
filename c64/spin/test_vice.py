"""python3 spin/test_vice.py [--ntsc] [TRACK [PICTURES]]: a race in VICE, driven by a robot in the program (it steers itself at the points of the way): how many frames each picture is seen, and whether each row
of a picture is ready before the beam comes to it (the last rows are drawn when the picture may be shown already)"""
import collections
import math
import os
import sys

import look
import emu
import vice

LINES = 312, 263
EARLY = 8 if "--ntsc" in sys.argv else 6      # view.asm

if __name__ == "__main__":
    words = [int(a) for a in sys.argv[1:] if a.isdigit()]
    track, count = (words + [1, 400][len(words):])[:2]
    n = emu.labels("spin")
    with emu.Vice(os.path.join(emu.ROOT, "build", "spin.crt"), ntsc="--ntsc" in sys.argv, cycles=3 * 10 ** 9) as v:
        ids = vice.ids_of(v)

        def pc(address):
            v.send(0x32, b"\0" + (1).to_bytes(2, "little") + bytes((3, ids["PC"])) + address.to_bytes(2, "little"))
            v.answer(0x31)
        v.run_to(n["title"])
        v.write(n["track"], [track - 1])
        pc(n["again"])
        v.run_to(n["main"])
        v.write(n["timer"], [1])            # GO
        looks, stick = [], n["read_joy"] + v.read(n["read_joy"], 20).index(b"\xae\x00\xdc")         # ldx $dc00
        wn = v.read(n["way_n"])[0]
        wx, wy = v.read(n["way_x"], wn), v.read(n["way_y"], wn)
        seen, late, rows, least, shown = collections.Counter(), 0, 0, 999, None
        for k in range(count):
            v.run_to(n["main"])
            low, px, py = b"\0\0" + v.read(2, 0xfe), v.read(n["px_h"])[0], v.read(n["py_h"])[0]
            f, p = (int.from_bytes(low[n[x]:n[x] + 2], "little") for x in ("frames", "pictures"))
            if shown and p != shown[1]:
                seen[(f - shown[0]) / (p - shown[1])] += 1
            shown = f, p
            looks.append((f, low[n["look"]], low[n["yaw"] + 1]))
            i = v.read(n["nxt"])[0]
            if math.hypot(wx[i] - px, wy[i] - py) < 14:
                i = (i + 1) % wn
            off = (math.atan2(wx[i] - px, py - wy[i]) * 128 / math.pi - low[n["yaw"] + 1] + 128) % 256 - 128
            v.write(stick, (0xa2, 255 - (8 if off > 5 else 4 if off < -5 else 0), 0xea))
            for row in range(EARLY + 1, 17) if k % 8 == 0 else [16]:        # so many rows are ready
                if row < 16:
                    v.run_to(n["row_done"])
                    while v.read(n["row"])[0] != row - 1:
                        v.run_to(n["row_done"])
                else:
                    v.run_to(n["drawn"])
                if v.read(n["ready"])[0] == 0:                              # it is seen already, from the next upper border on
                    line = vice.registers(v)[ids["LIN"]]
                    age = v.read(n["age"])[0]
                    begins = 48 + (row - 1) * 8 + (v.read(n["now_d011"])[0] & 7)
                    space = begins - line + (0 if line < 186 and age == 0 else LINES["--ntsc" in sys.argv] if age == 0 else -999)
                    rows += 1
                    least = min(least, space)
                    late += space < 1
        total = sum(seen.values())
        print("track %d, %d pictures: frames for each %s, so %.1f a second; %d of %d rows too late, the nearest was ready %d lines before the beam" % (
            track, total, dict(sorted(seen.items())), (60 if "--ntsc" in sys.argv else 50) / (sum(k * c for k, c in seen.items()) / total), late, rows, least))
        turn = lambda k: [((b[k] - a[k] + 128) % 256 - 128) * 360 / 256 / max(1, b[0] - a[0]) for a, b in zip(looks, looks[1:])]     # degrees a frame
        jerk = lambda t: (sum((b - a) ** 2 for a, b in zip(t, t[1:])) / len(t)) ** .5
        print("   the turning changes from picture to picture by %.2f degrees a frame (the hovercraft itself: %.2f)" % (jerk(turn(1)), jerk(turn(2))))
        sys.exit(late > 0)
