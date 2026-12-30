"""python3 ring/walk.py: title, choice of a track, the race, the end and the table in VICE, with pictures in build/walk_*.png"""
import os
import sys

import play
import emu

B = os.path.join(emu.ROOT, "build", "walk_%s.png")
with play.Ring("--ntsc" in sys.argv) as v:
    n = v.n

    def frames(count):
        for _ in range(count):
            v.run_to(n["title_move"])
    v.run_to(n["title"])
    frames(12)
    v.picture(B % "title")
    print("title")
    v.write(n["read_joy"], (0xa9, 255 - 8, 0xea))
    frames(3)
    v.write(n["read_joy"], (0xa9, 255, 0xea))
    frames(9)
    v.picture(B % "title_2")
    v.write(n["read_joy"], (0xa9, 255 - 16, 0xea))
    v.run_to(n["race_on"])
    print("race, track", v.read(n["track"])[0], "turned", v.read(n["turned"])[0], "level", v.read(n["level"])[0])
    v.write(n["read_joy"], (0xa9, 255, 0xea))
