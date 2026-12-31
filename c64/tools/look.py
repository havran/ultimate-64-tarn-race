"""python3 tools/look.py [--ntsc] "wait 3000; shot a; joy 2 fire 100; say": runs the game in ue2emu with these commands of its control port; "shot x" saves build/look_x.png,
"say" prints what happens, "poke NAME value" writes a variable"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu


def say(u, names):
    low, racers = u.read(2, 0xfe), u.read(0x200, 0xe0)
    at = lambda n, c=1: int.from_bytes(low[names[n] - 2:names[n] - 2 + c], "little") if names[n] < 256 else racers[names[n] - 0x200]
    print({n: at(n) for n in ("state", "track", "cup", "timer", "lap", "place", "surface", "tile", "drift", "boost", "item", "shield", "nxt", "px_h", "py_h", "missed")},
          "speed %d yaw %d" % (at("speed", 2) >> 8, at("yaw", 2) >> 8), "cam", at("cam_x", 2), at("cam_y", 2), flush=True)


if __name__ == "__main__":
    ntsc = "--ntsc" in sys.argv
    with emu.Ultimate(ntsc=ntsc, turbo=False, commands=False, reu=False) as u:
        names = emu.labels("race")
        u.run("race")
        for line in sys.argv[-1].split(";"):
            word = line.split()
            if word[0] == "shot":
                u.cmd("png " + os.path.join(emu.ROOT, "build", "look_%s.png" % word[1]))
            elif word[0] == "say":
                say(u, names)
            elif word[0] == "poke":
                u.again("PUT", "machine:writemem?address=%04x&data=%02x" % (names[word[1]], int(word[2])))
            else:
                u.cmd(line.strip())
