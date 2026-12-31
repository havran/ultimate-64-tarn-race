"""python3 spin/test_results.py [--ntsc] [--turbo] [--above]: the table after a race, in ue2emu (4 minutes). The races are short: from the start on it is the last lap for us and for the rivals (written into the memory).
Are the times in order, the numbers behind "+" the differences, our time that of the panel, the words below right; do right, fire and down what they say; what if a rival needs another lap, or never comes? Then the cup: four such races, the points.
--above: the race seen from above (build/race.prg), --ring: the one in 3D (build/ring.crt), else the map that turns. Pictures: build/results_*.png"""
import os
import re
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import look
import emu
import robot

LETTERS = {10: " ", **{11 + i: chr(65 + i) for i in range(26)}, **{i: str(i) for i in range(10)}, 37: ":", 38: ".", 40: "!", 41: "-", 42: "#", 44: "+"}
GETS = 10, 8, 6, 5, 4, 3, 2, 1
NAMES = "YOU", "CINDER", "BRINE", "THISTLE", "SULPHUR", "GLACIER", "CORAL", "LICHEN"
above = "--above" in sys.argv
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


def until(u, ready, tries=100):
    for _ in range(tries):
        if ready():
            return True
        u.cmd("wait 100")
    return False


def rows_of(u):
    screen = u.read(0x4000, 1000)
    return ["".join(LETTERS.get(c, "?") for c in screen[y * 40:y * 40 + 40]) for y in range(25)]


def there(u):
    if look.KIND == "ring":                 # behind the finish, at the place of the sky: who is here already
        on = u.of("state"), u.of("rows_on")
        if on == (3, 1) and not (u.sky and u.sky[7][2] == "8"):     # the last one stays for 2.5 s only: not before we have seen it
            u.again("PUT", "machine:writemem?address=%04x&data=00" % u.names["rows_seen"])
        rows = "".join(LETTERS.get(c, "?") for c in u.read(0xc000, 320))
        rows = [rows[y:y + 40] for y in range(0, 320, 40)]
        if rows[0][:3] == "  1" and on == (3, 1) == (u.of("state"), u.of("rows_on")) and u.read(0xd011)[0] & 16:
            u.sky = rows
    r = rows_of(u)
    return re.fullmatch("THE FINISH|THE CUP - RACE . OF 4", r[1].strip()) and "LAP RECORD" in r[22] and r[17][2] == "8" and r[24].strip().startswith("FIRE")


def in_title(u):
    if above:
        return u.read(0xd018)[0] & 0xfe == 8 and u.read(0xd015)[0] == 255
    return u.read(u.names["menu"], 3) == u.title() and u.read(0xd015)[0] == 255


def steps(text):
    m = re.fullmatch(r"(\d):(\d\d)\.(\d\d)", text)
    return (int(m[1]) * 6000 + int(m[2]) * 100 + int(m[3])) if m else None


def short(u, rounds=None):
    """In the countdown: the last lap for all, but some (their numbers) have made only so many"""
    u.sky = None
    assert until(u, lambda: u.of("state") == 1), "no countdown"
    done = [3] * 8
    for i, n in (rounds or {}).items():
        done[i] = n
    for name, data in ("lap", [3]), ("round", done):
        u.again("PUT", "machine:writemem?address=%04x&data=%s" % (u.names[name], bytes(data).hex()))
    assert u.of("lap") == 3 and list(u.read(u.names["round"], 8)) == done, "not written"
    assert until(u, lambda: u.of("state") == 3), "no finish"
    return u.of("place")


def table(u, name, place, missing=(), record=None):
    u.cmd("wait 300")
    u.cmd("png " + os.path.join(emu.ROOT, "build", "results_%s.png" % name))
    r = rows_of(u)
    lines = [r[3 + 2 * i] for i in range(8)]
    print("\n".join("      |%s|" % x for x in [r[1], *lines, r[19], r[21], r[22], r[24]]))
    if look.KIND == "ring" and u.sky is None:
        print("      the rows in the sky were gone before we could look: the emulator answered too late")
    elif look.KIND == "ring":
        u.skies = getattr(u, "skies", 0) + 1
        n = sum(x[2] != " " for x in u.sky)
        check(n >= place and (n == 8 or name in ("lap", "never")) and [x[2:] for x in u.sky[:n]] == [x[2:] for x in lines[:n]], "in the race itself: %d rows, the same" % n + "".join("\n      |%s| there, not |%s|" % (a[2:], b[2:]) for a, b in zip(u.sky[:n], lines) if a[2:] != b[2:]))
    names, times, gaps = [x[7:15].strip() for x in lines], [steps(x[17:24]) for x in lines], [x[28] + str(steps(x[29:36])) if x[28] != " " else "" for x in lines]
    check([x[2] for x in lines] == list("12345678") and sorted(names) == sorted(NAMES), "eight places, eight names")
    here = [t for t in times if t is not None]
    check(here == sorted(here) and times[len(here):] == [None] * len(missing) and names[len(here):] == [NAMES[i] for i in missing], "the times are in order, without a time: %s" % (list(missing) or "nobody"))
    check(gaps == [""] + ["+%d" % (t - here[0]) for t in here[1:]] + [""] * len(missing), "how much later")
    own = u.read(u.names["total"], 3)
    we = names.index("YOU")
    check(we + 1 == place, "our place is that of the panel: %d" % place)
    check(times[we] == own[2] * 6000 + own[1] * 100 + own[0], "our time is that of the panel")
    heads = [" YOU WIN!", "2ND PLACE", "3RD PLACE"] + ["%dTH PLACE" % k for k in range(4, 9)]
    other = we - 1 if we else 1
    gap = abs(times[we] - times[other])
    check(r[19][1:10] == heads[we] and steps(r[19][15:22]) == gap and r[19][23:31].strip() == ("BEHIND" if we else "AHEAD OF") and r[19][32:].strip() == names[other], "the line below: " + r[19].strip())
    best = u.read(u.names["best"], 3)
    lap, before, record = steps(r[21][12:19]), record, steps(r[22][12:19])
    check(lap == best[2] * 6000 + best[1] * 100 + best[0] and record == min(lap, before or lap) and (r[22][20:].strip() == "- NEW!") == (before is None or lap < before), "best lap and record: %s, %s" % (r[21].strip(), r[22].strip()))
    return record, names


def points_page(u, k, points, names):
    """The second page in the cup, after race k (1 to 4) with this order"""
    for name, gets in zip(names, GETS):
        points[name] = points.get(name, 0) + gets
    title = "THE CUP AFTER %d OF 4" % k if k < 4 else "THE CUP OF TARN IS YOURS!" if max(points, key=points.get) == "YOU" else "THE CUP IS OVER"
    check(until(u, lambda: rows_of(u)[1].strip() == title and rows_of(u)[24].strip().startswith("FIRE")), "the points: " + title)
    u.cmd("wait 300")
    u.cmd("png " + os.path.join(emu.ROOT, "build", "results_cup_%d.png" % k))
    r = rows_of(u)
    lines = [r[3 + 2 * i] for i in range(8)]
    print("\n".join("      |%s|" % x for x in [r[1], *lines, r[24]]))
    order = [x[7:15].strip() for x in lines]
    want = sorted(names, key=lambda n: -points[n])                                                     # those with as many stay in the order of the race
    check(order == want and [x[2] for x in lines] == list("12345678"), "who has most comes first")
    check([x[18:33] for x in lines] == ["%2d POINTS   %3s" % (points[n], "+%d" % GETS[names.index(n)]) for n in order], "the points of each")


with (Above if above else look.Spin)(ntsc="--ntsc" in sys.argv, turbo="--turbo" in sys.argv) as u:
    u.go(1)
    place = short(u)
    check(until(u, lambda: there(u)), "all are there: the table comes by itself")
    record, _ = table(u, "all", place)
    check(u.of("track") == 0, "the first track")
    u.cmd("wait 1000")
    u.cmd("joy 2 fire 100")
    check(until(u, lambda: u.of("state") == 1), "fire: again")
    check(u.of("track") == 0, "on the same track")
    place = short(u, {7: 2})
    u.cmd("wait 1700")
    begin = time.time()
    u.cmd("joy 2 fire 100")
    k = 0
    while not there(u) and k < 200:
        u.cmd("wait 100")
        k += 1
    check(k < 200, "one needs another lap, fire: the table comes after %.1f seconds" % (k / 10))
    record, _ = table(u, "lap", place, record=record)
    u.cmd("wait 1000")
    u.cmd("joy 2 right 100")
    check(until(u, lambda: u.of("state") == 1), "right: a race")
    check(u.of("track") == 1, "on the next track")
    place = short(u, {3: 0})
    u.cmd("wait 1700")
    u.cmd("joy 2 fire 100")
    check(until(u, lambda: there(u), 300), "one needs three laps, fire: the table comes")
    record_2, _ = table(u, "never", place, missing=[3])
    u.cmd("wait 1000")
    u.cmd("joy 2 down 100")
    check(until(u, lambda: in_title(u)), "down: the title")
    u.cmd("wait 1000")
    u.cmd("png " + os.path.join(emu.ROOT, "build", "results_title.png"))
    for _ in range(3):                  # track 2 is chosen: to the cup
        u.cmd("joy 2 right 100")
        u.cmd("wait 900")
    u.cmd("joy 2 fire 100")
    points = {}
    for k in range(4):
        if k and look.KIND == "ring":       # before the start: who must be beaten
            said = lambda: "".join(LETTERS.get(c, "?") for c in u.read(0xc000 + 966, 28))
            until(u, lambda: u.of("state") == 1 and said().lstrip().startswith("YOU ARE"), 30)
            best = max(NAMES[1:], key=lambda n: points[n])
            more = points["YOU"] - points[best]
            check(said().split() == ("YOU ARE EVEN WITH %s" % best if not more else "YOU ARE %d %s %s" % (abs(more), "AHEAD OF" if more > 0 else "BEHIND", best)).split(), "|%s| %s" % (said(), points))
        place = short(u)
        check((u.of("track"), u.of("cup")) == (k, k + 1), "the cup, race %d" % (k + 1))
        check(until(u, lambda: there(u)), "its table")
        _, names = table(u, "race_%d" % (k + 1), place, record=record if k == 0 else record_2 if k == 1 else None)
        u.cmd("wait 1000")
        u.cmd("joy 2 fire 100")
        points_page(u, k + 1, points, names)
        u.cmd("joy 2 fire 100")             # too early
        u.cmd("wait 1600")
        check(u.of("cup") == k + 1 and not in_title(u), "the points stay until a new press")
        u.cmd("joy 2 fire 100")
    check(until(u, lambda: in_title(u)), "behind the cup: the title")
    if look.KIND == "ring":
        check(getattr(u, "skies", 0) > 4, "the rows in the sky were seen in %d races" % getattr(u, "skies", 0))
sys.exit(bad > 0)
