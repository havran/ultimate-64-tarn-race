"""python3 spin/test_laps.py [--ntsc] [--above | --ring] [TRACK ...]: a robot drives whole races of three laps in ue2emu (3 minutes each; without a number: all four tracks). The short races of test_results.py begin with the last
lap, so they never saw that the end of laps 1 and 2 wrote over the times of the rivals.
In the last lap it lets go of the stick for a moment (LATE), so we are not always first.
All the time: is the place 1 to 8 and the one that the positions tell, does nobody have a time before it made three laps, is nobody "before us at the finish"? Then the table: is our place the one of the race,
is each time the one of the race?
--above: the race seen from above (build/race.prg), --ring: the one in 3D (build/ring.crt), else the map that turns. Pictures: build/laps_*.png"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import look
import emu
import robot

LETTERS = {10: " ", **{11 + i: chr(65 + i) for i in range(26)}, **{i: str(i) for i in range(10)}, 37: ":", 38: ".", 40: "!", 41: "-", 44: "+"}
NAMES = "YOU", "CINDER", "BRINE", "THISTLE", "SULPHUR", "GLACIER", "CORAL", "LICHEN"
above, ntsc = "--above" in sys.argv, "--ntsc" in sys.argv
name = "race" if above else look.KIND
LATE = {1: 0, 2: 1500, 3: 2500, 4: 4000}                # milliseconds
bad = 0


def check(good, what):
    global bad
    bad += not good
    print("ok   " if good else "WRONG", what, flush=True)


class Above(look.Spin):
    def __init__(self, **more):
        super().__init__(**more)
        self.names = emu.labels("race")

    def go(self, track=1, wait=True):
        self.run("race")
        robot.start(self, "race", track)


def steps(text):
    m = re.fullmatch(r"(\d):(\d\d)\.(\d\d)", text)
    return (int(m[1]) * 6000 + int(m[2]) * 100 + int(m[3])) if m else None


def race(u, track):
    n = u.names
    wrong, places, here, slept, first, passed = [], [], {}, [], [0], [0]

    def each(seen, low, racers):
        d = {k: racers[n[k] - n["px_f"]:][:8] for k in ("round", "key_l", "key_h", "before")}                # all from one look at the memory
        d["home_h"] = u.read(n["home_h"], 8)
        state, later = u.of("state"), u.of("place")
        t, lap, place = seen[-1][:3]
        if low[n["state"] - 2] != 2 or state != 2 or t < 0.2:
            return
        if lap == 3 and not slept and d["key_h"][0] > first[0] * 5 // 2:
            slept.append(t)
            u.cmd("wait %d" % LATE[track])
            return
        if lap < 2:
            first[0] = d["key_h"][0]
        key = [d["key_h"][i] * 256 + d["key_l"][i] for i in range(8)]
        ahead = sum(k > key[0] for k in key[1:])
        if d["key_h"][0] == passed[0]:                                                                  # else we just passed a point: key_l is still that of the point before, until "places" runs two steps later
            places.append((t, place, later, ahead + 1))
        passed[0] = d["key_h"][0]
        for i in range(1, 8):
            if d["home_h"][i] != 255:
                here.setdefault(i, t)
                if d["round"][i] < 3 and u.read(n["round"], 8)[i] < 3:
                    wrong.append("%.2f: %s has a time in lap %d" % (t, NAMES[i], d["round"][i] + 1))
        if any(d["before"]):
            wrong.append("%.2f: before us at the finish: %s" % (t, list(d["before"])))
        if not 1 <= place <= 8:
            wrong.append("%.2f: place %d" % (t, place))

    seen = robot.drive(u, name, 400, talk=False, each=each)
    check(u.of("state") == 3 and u.of("lap") == 3, "track %d: three laps, %.2f s, %d looks" % (track, seen[-1][0], len(seen)))
    check(not wrong, "no time and no place that cannot be: " + "; ".join(wrong[:3]))
    late = [p for p in places if not min(p[1:3]) - 1 <= p[3] <= max(p[1:3]) + 1]                        # the place before and after the look at the positions
    check(len(late) < len(places) / 50, "the place is that of the positions: %d of %d not, %s" % (len(late), len(places), late[:3]))
    place, own = u.of("place"), u.read(n["total"], 3)

    def rows():
        screen = u.read(0x4000, 1000)
        return ["".join(LETTERS.get(c, "?") for c in screen[y * 40:y * 40 + 40]) for y in range(25)]

    for _ in range(300):
        u.cmd("wait 100")
        r = rows()
        if r[1].strip() == "THE FINISH" and "LAP RECORD" in r[22] and r[17][2] == "8" and r[24].strip().startswith("FIRE"):
            break
    else:
        return check(False, "no table")
    u.cmd("wait 300")
    u.cmd("png " + os.path.join(emu.ROOT, "build", "laps_%s_%d.png" % (name, track)))
    r = rows()                                                                                          # it was still being written
    lines = [r[3 + 2 * i] for i in range(8)]
    print("\n".join("      |%s|" % x for x in [*lines, r[19], r[21]]))
    names, times = [x[7:15].strip() for x in lines], [steps(x[17:24]) for x in lines]
    we = names.index("YOU")
    check(we + 1 == place, "our place in the table: %d" % (we + 1))
    near = sum(abs(t - times[we]) < 40 for t in times if t is not None) - 1                             # the panel counts by the way to the next point, not by the line
    check(abs(place - places[-1][2]) <= 1 + near, "in the race we were %d, now %d; so many came within 0.4 s of us: %d" % (places[-1][2], place, near))
    check(times[we] == own[2] * 6000 + own[1] * 100 + own[0], "our time")
    check(None not in times and times == sorted(times) and times[7] - times[0] < 3000, "the times are in order, all within 30 s")
    for i, t in here.items():                                                                           # we look every 0.1 s or so
        at = times[names.index(NAMES[i])]
        check(-20 < t * 100 - at < 100, "%s came at %.2f, we saw it at %.2f" % (NAMES[i], at / 100, t))


tracks = [int(a) for a in sys.argv[1:] if a.isdigit()] or [1, 2, 3, 4]
for track in tracks:
    with (Above if above else look.Spin)(ntsc=ntsc) as u:
        u.go(track)
        race(u, track)
sys.exit(bad > 0)
