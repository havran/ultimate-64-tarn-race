"""python3 tools/test_race.py [--track 1] [--ntsc] [--drift] [--items] [--wait 5000] [--pictures folder]: a robot drives the whole race in ue2emu, with drifts, using its items.
Prints the times of the laps, how much of the time was spent beside the road, the slowest picture and the lines that came too late."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play

label = emu.labels("race_emu")
way = play.Way()
robot = play.Robot(way, "--drift" in sys.argv, "--items" in sys.argv)
folder = sys.argv[sys.argv.index("--pictures") + 1] if "--pictures" in sys.argv else None


with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=True) as u:
    play.start(u, wait=int(sys.argv[sys.argv.index("--wait") + 1]) if "--wait" in sys.argv else 5000)    # the time in the menu decides who is fast
    places, near = [], []
    lap, worst, off, count, top, shots, wide = 0, 0, 0, 0, 0, 0, 0
    for step in range(6000):
        n = play.Look(u)
        state = n("state")
        if state == 3 or state == 0 and step > 20:
            break
        worst = max(worst, int.from_bytes(u.read(label["took"], 3), "little"))
        if state == 2:
            count += 1
            off += n("surface") > 0 and n("lift", 2) < 256
            top = max(top, n("speed", 2))
        if n("lap") != lap:
            lap = n("lap")
            print("place %d, points passed %s" % (n("place"), list(n.bytes("key_h", play.CRAFTS))))
            b = n("best", 3)
            print("lap %d begins, total %d:%02d.%02d, best lap %d:%02d.%02d" % (lap, n("total", 3) >> 16, n("total", 3) >> 8 & 255, n("total", 3) & 255, b >> 16, b >> 8 & 255, b & 255), flush=True)
        x, y = n.place(0)
        for r in range(1, play.CRAFTS):             # are the rivals on the road?
            wide = max(wide, round(way.far(*n.place(r))))
        if state == 2:                              # how much company do we have?
            places.append(n("place"))
            near.append(sum(math.dist((x, y), n.place(r)) < 200 for r in range(1, play.CRAFTS)))
        robot.steer(u, n)
        u.cmd("wait 40")
        if folder and step % 60 == 30:
            u.cmd("png " + os.path.abspath(os.path.join(folder, "r%02d.png" % shots)))
            shots += 1
    u.cmd("joy-release 2")
    u.cmd("wait 500")
    n = play.Look(u)
    t = n("total", 3)
    print("place %d, points passed %s, worst push off the track of a rival %d texels" % (n("place"), list(n.bytes("key_h", play.CRAFTS)), wide))
    print("state %d, total %d:%02d.%02d, beside the road %.0f %%, top speed %d, drifts %d, worst picture %.1f ms, late lines %d, pictures a second %d"
          % (n("state"), t >> 16, t >> 8 & 255, t & 255, 100 * off / max(1, count), top >> 8, robot.slides, worst / 1000, n("slips"), n("rate")))
    print("on average place %.1f, %.1f rivals within 200 texels, alone %.0f %% of the time" % (sum(places) / len(places), sum(near) / len(near), 100 * near.count(0) / len(near)))
    rows, times = play.table(u)
    print("\n".join(rows))
    print("speeds", [speed for speed in u.read(label["speeds"], play.CRAFTS)], "first to second %.2f s" % (times[1] - times[0]))
    fine = times == sorted(times) and times[-1] < 9999
    if folder:
        u.cmd("png " + os.path.abspath(os.path.join(folder, "end.png")))
    harm = play.letters(u)
    print("wrong bytes in the characters: %d" % harm)
sys.exit(n("state") != 3 or harm > 0 or not fine)
