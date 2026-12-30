"""python3 spin/test_race.py [--ntsc] [--turbo] [--whole] [back] [single] [cup]: what comes before and behind the races on the map that turns, in ue2emu, in the time of the real machine (the cup: 8 minutes).
back: RUN/STOP with RESTORE from the title, a race and the table; single: a race, the table, again, the menu; cup: four races by a robot, the points in the table must be right. --whole: in build/tarn-race.crt. Pictures: build/spin_after_*.png"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import look
import robot

GETS = 10, 8, 6, 5, 4, 3, 2, 1
bad = 0


def check(good, what):
    global bad
    bad += not good
    print("ok   " if good else "WRONG", what, flush=True)


def until(u, ready, tries=60):
    for _ in range(tries):
        if ready():
            return True
        u.cmd("wait 200")
    return False


def in_title(u):
    return u.read(u.names["menu"], 3) == u.title() and u.read(0xd015)[0] == 255


def race(u):
    u.cmd("wait 1000")
    while u.of("state") != 3:           # (one reading of the memory in many is wrong)
        robot.drive(u, "spin", 400, talk=False)
    u.cmd("wait 2000")
    u.cmd("joy 2 fire 100")
    u.cmd("wait 2500")


def rows(u):
    screen = u.read(0x4000, 1000)
    letters = {10: " ", **{11 + i: chr(65 + i) for i in range(26)}, **{i: str(i) for i in range(10)}, 37: ":", 38: ".", 41: "-", 44: "+"}
    return ["".join(letters.get(c, "?") for c in screen[y * 40:y * 40 + 40]) for y in range(25)]


def table(u, points, races, name):
    """The order and the times, as they stand on the screen; in the cup the points on the next page. More about them: test_results.py"""
    until(u, lambda: "LAP RECORD" in rows(u)[22])
    u.cmd("wait 1200")                  # it takes the stick after a second
    u.shot(name)
    lines = rows(u)[3:18:2]
    print("\n".join("      " + x for x in lines), flush=True)
    names, times = [x[7:15].strip() for x in lines], [x[17:24] for x in lines]
    check(len(set(names)) == 8 and "YOU" in names and times == sorted(times), "the table: " + " ".join(names))
    if points is not None:
        for name, gets in zip(names, GETS):
            points[name] = points.get(name, 0) + gets
        u.cmd("joy 2 fire 100")
        u.cmd("wait 1000")
        u.shot("after_points_%d" % races)
        check(all(int(x[18:20]) == points[x[7:15].strip()] for x in rows(u)[3:18:2]), "the points after race %d: %s" % (races, points))


def back(u):
    for c in "hold runstop", "wait 60", "restore 60", "wait 100", "restore 60", "wait 30", "restore 60", "wait 100", "release runstop", "wait 1000":
        u.cmd(c)
    if u.whole:
        u.choose()
    return until(u, lambda: in_title(u))


words = [w for w in sys.argv[1:] if not w.startswith("--")] or ["back", "single", "cup"]
with look.Spin(ntsc="--ntsc" in sys.argv, turbo="--turbo" in sys.argv) as u:
    u.go(0)
    if "back" in words:
        check(back(u), "RUN/STOP and RESTORE in the title")
        u.start(2)
        u.cmd("wait 5000")
        check(back(u), "RUN/STOP and RESTORE in a race")
    if "single" in words:
        u.start(1)
        race(u)
        table(u, None, 1, "after_single")
        u.cmd("joy 2 fire 100")
        check(until(u, lambda: u.of("state") == 1), "fire: the same race again")
        u.cmd("wait 3500")
        u.shot("after_again")
        race(u)
        u.cmd("wait 1000")
        u.cmd("joy 2 down 150")
        check(until(u, lambda: in_title(u)), "down: the title")
        u.shot("after_title")
        if "back" in words:
            u.start(1)
            race(u)
            check(back(u), "RUN/STOP and RESTORE in the table")
    if "cup" in words:
        u.start(5)
        points = {}
        for k in range(4):
            check((u.of("track"), u.of("cup")) == (k, k + 1), "race %d is on track %d" % (k + 1, k + 1))
            race(u)
            table(u, points, k + 1, "after_cup_%d" % (k + 1))
            u.cmd("wait 1800")
            u.cmd("joy 2 fire 100")
            if k < 3:
                check(until(u, lambda: u.of("state") == 1 and u.of("track") == k + 1), "the next race")
        check(until(u, lambda: in_title(u)), "behind the cup: the title")
sys.exit(bad > 0)
